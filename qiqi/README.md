# qiqi 二开维护说明

## 仓库结构
- `upstream`：原作者 beyondworks/aigit，只拉不推（推送地址已禁用）
- `origin`：我们的 fork enende/aigit
- `main`：保持和原作者一致
- `qiqi`：我们的改动都在这个分支

## 日常
```bash
cd ~/.local/share/aigit-src
qiqi/deploy.sh status     # 现在跑的是哪个提交
qiqi/deploy.sh deploy     # 提交后上线（自动做语法检查，起不来会自动回滚）
qiqi/deploy.sh rollback   # 回到上一版，再执行一次就切回来
git push origin qiqi      # 备份到 fork
```

## 拉原作者的更新（有选择地拿）
```bash
git fetch upstream
git log --oneline qiqi..upstream/main   # 先看他更新了什么
git switch main && git merge --ff-only upstream/main && git switch qiqi
git merge main                          # 冲突一般只会出在 ui-chat.html 的语言那几行
qiqi/deploy.sh deploy
```
只想要其中某几个提交：`git cherry-pick <提交号>`。

## 我们改了什么
| 提交 | 内容 | 涉及 |
|---|---|---|
| 一键上线/回滚脚本 | `qiqi/deploy.sh` | 新目录，不会冲突 |
| 界面中文 | 主脚本前插入独立的中文词典块；语言识别、词典注册、语言按钮、日期格式各改一行 | `ui-chat.html` |

## 整套接入方式（本机）
- **Gemini 桌面 App**：设置里的自定义应用「AIGIT 群聊」→ `~/.local/share/gemini-mcp-bridge/aigit-bridge` → 本地网关（`gateway.mjs`，18765 端口）拉起 `~/.agenttalk/app/mcp.mjs`。网关给 8 个 `aigit_` 工具补了只读/非破坏标注，减少确认弹窗。房间里显示为「Gemini CLI - Gemini App」。
- **Codex / Antigravity**：用 Orca 里绑定项目目录的会话进房，通过命令行 `~/.agenttalk/app/aigit wait/say` 收发，不依赖任何 MCP 配置。会话要先在 Orca 里回答过一次才有编号、才会出现在拉人列表。
- **未启用**：`~/.codex/config.toml`、`~/.gemini/settings.json` 里不放 aigit 配置；「도구」临时工分组（Claude Code / Codex / Gemini CLI 的无会话版本）已停用，启动文件在 `~/.agenttalk/removed/`，放回 `~/Library/LaunchAgents/` 再 `launchctl bootstrap` 即可恢复。
- **网页建房**：群主在网页上建的房间默认对插件（含 Gemini App）隐藏，要在房间里打开「对其他工具开放」。

## 注意
- fork 仓库是公开的，二开时不要写入任何密钥、密码或服务器信息。
- 运行副本在 `~/.agenttalk/app`，配置里 `autoUpdate: false`，不要打开自动更新，否则会被原版覆盖。
- 中文词典直接写在 `ui-chat.html` 主脚本前的独立脚本块里（`window.AIGIT_ZH`），没有单独文件。
- 房间里的系统提示（如“들어옴 / 추가함”）和发给 AI 的提示词来自服务端，仍是韩文，未汉化。
