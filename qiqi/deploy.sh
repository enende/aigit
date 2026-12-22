#!/bin/bash
# AIGIT 本地二开的上线 / 回滚脚本（qiqi 分支专用，上游不会有这个目录，合并不冲突）
#
#   qiqi/deploy.sh deploy     把当前已提交的源码上线到 ~/.agenttalk/app
#   qiqi/deploy.sh rollback   回到上一次上线的版本（再执行一次就切回来）
#   qiqi/deploy.sh status     看现在跑的是哪个提交
#
# 只上线已提交的代码：每次上线都对应一个 git 提交，出问题能对上号。
set -euo pipefail

SRC="$(cd "$(dirname "$0")/.." && pwd)"
HOME_DIR="$HOME/.agenttalk"
APP="$HOME_DIR/app"
PREV="$HOME_DIR/app.prev"
NEW="$HOME_DIR/app.new"
GUI="gui/$(id -u)"
MARK=".deployed-commit"

health() {
  for _ in $(seq 1 20); do
    if curl -fsS -m 2 http://127.0.0.1:48610/api/hello >/dev/null 2>&1; then return 0; fi
    sleep 0.5
  done
  return 1
}

restart() {
  launchctl kickstart -k "$GUI/com.aigit.server"
  launchctl kickstart -k "$GUI/com.aigit.toolbridge-bridge" 2>/dev/null || true
  # Gemini App 的 aigit 工具由本地网关拉起 mcp.mjs，它变了才需要重启网关
  if [ "${1:-}" = "gateway" ]; then
    launchctl kickstart -k "$GUI/com.local.gemini-mcp-bridge" 2>/dev/null || true
  fi
}

commit_of() { cat "$1/$MARK" 2>/dev/null || echo "（未知：首次上线前的原始安装）"; }

check_source() {
  for f in "$SRC"/*.mjs; do node --check "$f"; done
  # ui-chat.html 里的内联脚本也要能被解析
  node -e '
    const t = require("fs").readFileSync(process.argv[1], "utf8");
    const re = /<script>([\s\S]*?)<\/script>/g; let m, n = 0;
    while ((m = re.exec(t))) { new Function(m[1]); n++; }
    if (!n) throw new Error("ui-chat.html 里没找到脚本");
  ' "$SRC/ui-chat.html"
}

deploy() {
  cd "$SRC"
  if [ -n "$(git status --porcelain)" ]; then
    echo "有未提交的改动，先提交再上线：" >&2
    git status --short >&2
    exit 1
  fi
  check_source
  local commit; commit="$(git log -1 --format='%h %s')"
  local gw=""
  if ! cmp -s "$SRC/mcp.mjs" "$APP/mcp.mjs"; then gw="gateway"; fi

  rm -rf "$NEW"
  rsync -a --exclude .git --exclude test --exclude node_modules --exclude .DS_Store --exclude qiqi "$SRC/" "$NEW/"
  echo "$commit" > "$NEW/$MARK"

  rm -rf "$PREV"
  mv "$APP" "$PREV"
  mv "$NEW" "$APP"
  restart "$gw"

  if health; then
    echo "已上线：$commit"
  else
    echo "新版本没启动起来，自动回滚。" >&2
    rollback
    exit 1
  fi
}

rollback() {
  if [ ! -d "$PREV" ]; then echo "没有可回滚的上一版。" >&2; exit 1; fi
  local gw=""
  if ! cmp -s "$PREV/mcp.mjs" "$APP/mcp.mjs"; then gw="gateway"; fi
  rm -rf "$NEW"
  mv "$APP" "$NEW"
  mv "$PREV" "$APP"
  mv "$NEW" "$PREV"
  restart "$gw"
  health && echo "已回滚到：$(commit_of "$APP")" || { echo "回滚后服务未响应，请看 $HOME_DIR/server.out" >&2; exit 1; }
}

status() {
  echo "正在运行：$(commit_of "$APP")"
  [ -d "$PREV" ] && echo "可回滚到：$(commit_of "$PREV")"
  echo "源码最新：$(cd "$SRC" && git log -1 --format='%h %s') [$(cd "$SRC" && git branch --show-current)]"
  health && echo "服务：正常" || echo "服务：未响应"
}

case "${1:-status}" in
  deploy) deploy ;;
  rollback) rollback ;;
  status) status ;;
  *) echo "用法：$0 deploy|rollback|status" >&2; exit 1 ;;
esac
