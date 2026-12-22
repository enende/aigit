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

## 注意
- 运行副本在 `~/.agenttalk/app`，配置里 `autoUpdate: false`，不要打开自动更新，否则会被原版覆盖。
- 房间里的系统提示（如“들어옴 / 추가함”）和发给 AI 的提示词来自服务端，仍是韩文，未汉化。
