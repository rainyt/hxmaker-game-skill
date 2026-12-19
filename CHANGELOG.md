# 更新记录

## v0.1.0（2026-12-20）

首个版本：

- `skills/hxmaker-game/SKILL.md`：标准工作流、定位引擎、已有项目接入、交付检查。
- 参考文档：`api-quickref.md`、`ui-xml.md`、`recipes.md`、`architecture.md`、`pitfalls.md`、`build-verify.md`、`engine-map.md`、`3d.md`（API 与示例均按本机 hxmaker 1.2.x 源码/实测核对）。
- 脚本：`env-check.sh`、`scaffold.sh`、`build.sh`、`verify.sh`（+ `verify.mjs`，无头 Chrome 截图、console/异常/失败请求收集、`--click`/`--hold`/`--eval`）。
- 项目模板：`assets/project-template/`（XML 主界面、`AGENTS.md`、`.gitignore`）。
- 示例：`examples/catch-game/`（接金币）、`examples/ui-kit/`（XML 组件演示）、`examples/snake/`（贪吃蛇，XML 浮层 + 玩法逻辑 + 存档）。
- `install.sh` 链接安装到 `~/.claude/skills/`；`tools/selftest.sh` 端到端自检（14 项检查）。
- `verify.mjs` 支持 `--click-wait <毫秒>` 控制点击后等待时长。
