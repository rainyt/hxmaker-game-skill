# hxmaker 游戏开发 Agent Skill

让 AI 在 **Claude Code** 中更顺手地用 [Hxmaker](https://github.com/rainyt/hxmaker)（Haxe + OpenFL 2D 游戏引擎）做游戏：从建项、写 Haxe 代码与 XML 界面，到编译 HTML5、无头 Chrome 截图验证，形成闭环。

本仓库包含 Claude Code Skill：`skills/hxmaker-game/`。

## 它解决什么问题

- **API 容易写错**：引擎文档部分滞后于源码（例如 `Label` 内容属性实际是 `data` 不是 `text`，`Assets.load*` 已不接受 id 参数）。技能里附了按当前源码核实过的 API 速查和「文档过时点」清单，并要求 AI 拿不准时先 grep 引擎源码。
- **项目初始化太素**：自带脚手架只有 3 个文件。技能提供增强模板：`project.xml`、`Source/Main.hx`、`Source/GameStage.hx`、`Source/ui/MainView.hx`、`assets/ui/main.xml`、项目级 `AGENTS.md` 约定。
- **写完无法自查**：技能自带无头验证脚本（`verify.mjs`，Node 22+ + 无头 Chrome），本地起服务打开 HTML5 产物，截图并收集 console、未捕获异常、404 请求，AI 看截图和日志迭代修复。
- **示例太简单？**：技能提供 `complete-game-playbook.md`（四层完成度模型、完整性检查表、六步制作流程、玩具病处方）与 `production-patterns.md`（状态机、XML 浮层、对象池、图层顺序、HUD 缓存、粒子/飘字/震屏、数据驱动强化、音效/存档、调试开关），并带一个完整游戏参考实现 `examples/starcore/`（星核幸存者）。`verify.mjs` 新增场景模式（`--steps` / `--steps-file`），可一次走完 开始→游玩→升级→暂停→结算→重开→菜单 并逐步断言与截图。

## 目录结构

```
skills/hxmaker-game/
  SKILL.md                     # 技能主入口：原则、工作流、参考文档索引、交付检查
  references/
    api-quickref.md            # 按源码核实的 Haxe API 速查（显示对象/布局/事件/资源/场景/流程/动画…）
    ui-xml.md                  # XML 界面规范精简版 + 属性白名单 + 自查清单
    recipes.md                 # 经过编译与运行验证的玩法骨架（按钮、键盘移动、场景切换、资源加载、列表、存档、动画、矢量绘图）
    complete-game-playbook.md  # 完整游戏制作手册：完成度模型、检查表、六步流程、玩具病处方、可测试性设计
    production-patterns.md     # 完整游戏常用系统写法：状态机、XML 浮层、对象池、Juice、数据驱动强化、按键/音效/存档/调试开关/场景脚本
    pitfalls.md                # 踩坑清单与文档过时点
    build-verify.md            # 构建、报错定位、单张截图与场景模式（--steps/--steps-file）验证
    engine-map.md              # 引擎文档与源码包地图
    3d.md                      # 3D 主场景（可选，-Dhxmaker_3d）
  scripts/
    env-check.sh               # 环境检查，输出 haxelib libpath
    api-lookup.sh              # 按类名查引擎源码公开成员（api-lookup.sh Label stroke）
    scaffold.sh                # 创建新项目
    build.sh                   # 编译 html5（自动处理 Apple Silicon 上 lime 架构回退）
    verify.sh                  # 无头验证：截图 + console/异常/失败请求
    verify.mjs                 # 上述验证的 Node 实现（CDP）
  assets/project-template/     # 增强版项目模板
install.sh                     # 链接安装到 ~/.claude/skills
```

## 安装

```bash
git clone https://github.com/rainyt/hxmaker-game-skill.git
cd hxmaker-game-skill
./install.sh          # 符号链接安装到 ~/.claude/skills/hxmaker-game；--target 可改目录，--copy 复制
```

也可以只在某个游戏项目里启用：把 `skills/hxmaker-game/` 复制或链接到该项目根目录的 `.claude/skills/hxmaker-game`。

## 使用

在 Claude Code 里直接说需求即可自动触发技能，例如：

- 「用 hxmaker 做一个贪吃蛇小游戏」
- 「给这个 hxmaker 项目加一个设置界面，用 XML 写」
- 「我的 hxmaker 项目编译报错：xxx，帮我修好并截图确认」

手动调用：`/hxmaker-game`。

技能会按以下流程工作：环境检查 → 脚手架（已有项目跳过）→ 读参考文档/查源码 → 写代码 → `build.sh` 编译 → `verify.sh` 无头截图 → 看截图修到符合需求。

### 脚本也可以单独使用

```bash
S=~/.claude/skills/hxmaker-game/scripts

bash "$S/env-check.sh"                          # 检查 haxe / haxelib / node / Chrome / 引擎路径
bash "$S/api-lookup.sh" Label                     # 查某个类的公开 API（第二个参数可按成员名过滤）
bash "$S/scaffold.sh" MyGame                    # 在当前目录创建 MyGame（可加第 3、4 参数指定设计宽高）
bash "$S/build.sh" MyGame                       # 编译 html5 到 MyGame/Export/html5/bin
bash "$S/verify.sh" MyGame --out MyGame/shot.png --wait 2500
bash "$S/verify.sh" MyGame --out MyGame/click.png --click 105,133   # 点击后再截图
```

`verify.sh` 参数：`--out` 截图路径、`--wait` 加载后等待毫秒、`--width/--height` 窗口尺寸、`--click X,Y` 先点击一次、`--click-wait` 点击后等待毫秒、`--hold KeyD:600` 按住某键指定毫秒后松开、`--eval "js"` 页面求值、`--query "?a=1"`；或用 **场景模式** `--steps "wait:500;click:640,512;shot:menu.png"` / `--steps-file verify-scenario.txt`（步骤：`wait` `shot` `click` `hold` `keydown` `keyup` `eval` `expect` `waitFor`，详见 `references/build-verify.md`）。输出 JSON，`ok`、`exceptions`、`failedRequests` 一目了然；无头浏览器可通过 `CHROME_PATH` 指定。

## 示例项目

- [`examples/catch-game/`](examples/catch-game/)：接金币小游戏，只用 `Quad`/`Label`、键盘控制、碰撞计分、游戏结束与重开，已用无头验证确认可运行。
- [`examples/ui-kit/`](examples/ui-kit/)：XML 组件演示，覆盖 HBox、Button、居中面板、InputLabel、Stack 分页、Scroll、Graphics 矢量与点击绑定。
- [`examples/starcore/`](examples/starcore/)：**星核幸存者**，完整游戏参考实现：菜单/HUD/升级三选一/暂停/结算，4 种敌人、8 种可叠加强化、经验与回复掉落、精英计时、最高纪录存档、静音开关、粒子/飘字/震屏/受击闪白、程序生成音效；自带 `verify-scenario.txt` 与 `verify-scenario-gameover.txt` 两份场景脚本。
- [`examples/snake/`](examples/snake/)：贪吃蛇，演示 XML 界面层（HUD、开始/结束浮层）与 Haxe 玩法逻辑分离、Storage 最高分、`--click-wait` 验证状态流转。

## 自检

```bash
bash tools/selftest.sh
```
在临时目录跑通：环境检查 → 脚手架 → 编译 → 无头验证（初始画面、点击按钮后画面变化）→ 示例项目（编译、按键输入、点击切换页面、贪吃蛇进食与结算），共 13 项检查。

## 环境要求

- Haxe 4.x、haxelib；已安装并可用 `haxelib libpath hxmaker` 找到引擎源码
- `hxmaker`、`hxmaker-openfl`、`openfl`、`lime`、`actuate`、`vector-math`、`openfl-glsl`
- Node 22+（`verify.mjs` 使用内置 `fetch` 与 `WebSocket`）
- Chrome / Chromium / Edge 之一（无头验证）
- Apple Silicon 上如果本机 lime 原生库只有 x86_64，`build.sh` 会自动改用 `arch -x86_64` 重试

## 维护与更新

- 引擎 API 变化后，优先更新 `references/api-quickref.md`、`references/pitfalls.md` 和 `assets/project-template/`；模板与 `recipes.md` 的片段都经过 `build.sh` + `verify.sh` 验证。
- 新增玩法骨架前，先在真实项目里编译并用无头验证跑通，再写入 `recipes.md`。
- `SKILL.md` 保持简短，细节放 `references/`，按需读取。
- 修改脚本或模板后运行 `bash tools/selftest.sh` 确认端到端仍然通过。

## 许可

[MIT](LICENSE)
