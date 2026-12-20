# 更新记录

## v0.2.0（2026-12-20）

面向“生成较完整的游戏”的能力升级：

- 新增 `references/complete-game-playbook.md`：四层完成度模型（闭环/内容/系统/反馈）、完整性检查表、六步制作流程（一页纸设计 → 空流程壳 → 核心手感 → 内容与成长 → Juice 打磨 → 场景验收）、玩具病处方、可测试性设计与工程规模参考。
- 新增 `references/production-patterns.md`：状态机与子步模拟、XML 浮层+回调、HUD 缓存与进度条、对象池、图层顺序、Fx（粒子/飘字/震屏/闪白）、数据驱动敌人与强化、离散按键与去重、音效加载/静音、Storage 存档、调试查询参数、场景脚本写法。
- `verify.mjs` 新增场景模式：`--steps` / `--steps-file`，步骤 `wait / shot / click / hold / keydown / keyup / eval / expect / waitFor`，支持多张截图与基于 trace 的断言（`expects`）；`eval` 错误会上报；步骤文件按行解析；自动创建截图目录。
- 新增完整示例 **`examples/starcore/`（星核幸存者）**：状态机（Menu/Playing/LevelUp/Paused/GameOver）、4 种敌人与精英计时、8 种可升级强化三选一、经验吸取与回复心、最佳纪录存档、音效与静音开关、粒子/飘字/震屏/闪白/冲刺残影、对象池、子步模拟、调试参数（`?speed` `?hp` `?nolevel`）与两份场景脚本；配套预览截图与 README。
- 更新 `SKILL.md`、`build-verify.md`、`pitfalls.md`（补充键盘焦点与离散按键、XML 不解析属性、玩家遮挡图层顺序、UILoadScene 就绪回调等实测坑）与 `tools/selftest.sh`（新增 starcore 两条场景，共 16 项检查）。

## v0.1.0（2026-12-20）

首个版本：

- `skills/hxmaker-game/SKILL.md`：标准工作流、定位引擎、已有项目接入、交付检查。
- 参考文档：`api-quickref.md`、`ui-xml.md`、`recipes.md`、`architecture.md`、`pitfalls.md`、`build-verify.md`、`engine-map.md`、`3d.md`（API 与示例均按本机 hxmaker 1.2.x 源码/实测核对）。
- 脚本：`env-check.sh`、`scaffold.sh`、`build.sh`、`verify.sh`（+ `verify.mjs`，无头 Chrome 截图、console/异常/失败请求收集、`--click`/`--hold`/`--eval`）。
- 项目模板：`assets/project-template/`（XML 主界面、`AGENTS.md`、`.gitignore`）。
- 示例：`examples/catch-game/`（接金币）、`examples/ui-kit/`（XML 组件演示）、`examples/snake/`（贪吃蛇，XML 浮层 + 玩法逻辑 + 存档）。
- `install.sh` 链接安装到 `~/.claude/skills/`；`tools/selftest.sh` 端到端自检（14 项检查）。
- `verify.mjs` 支持 `--click-wait <毫秒>` 控制点击后等待时长。
