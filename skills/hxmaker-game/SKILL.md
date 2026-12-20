---
name: hxmaker-game
description: 使用 Hxmaker（Haxe + OpenFL 后端）2D 游戏引擎开发游戏：创建项目、编写 Haxe 与 XML UI 代码、编译 HTML5 并用无头 Chrome 截图验证。适用于用户提到 hxmaker、hxmaker-openfl、GameStage、UILoadScene、UIBuilder、XML UI，或要求在 hxmaker 项目中新增玩法、界面、修复运行时报错时。
---

# Hxmaker 游戏开发

用 Hxmaker（Haxe + OpenFL 后端）从零做出可运行、可验证的游戏。本文件所在目录记为 `<skill>`（Claude Code 加载技能时会给出基目录，通常是 `~/.claude/skills/hxmaker-game/` 或仓库里的 `skills/hxmaker-game/`）。

## 核心原则

1. **源码优先于文档**：引擎文档部分滞后于源码，字段名和参数顺序可能过时。不确定的 API 先查引擎源码（见「定位引擎」），不要凭记忆或只照抄文档示例。
2. **先编译，再截图**：编译通过后必须无头验证并查看截图，确认画面与交互符合需求才算完成。
3. **XML 写静态界面，Haxe 管交互**：界面默认用 XML + `UILoadScene` + `@:build(UIBuilder.build("assets/ui/xxx.xml"))`；动态控件和业务逻辑写 Haxe。
3.5 **做“完整游戏”而非单机制演示**：用户要的是一款游戏时，按 `references/complete-game-playbook.md` 先写一页纸设计，再依次完成 空流程壳（菜单/暂停/结算/重开）→ 核心手感 → 内容与成长（表驱动敌人/强化/掉落/难度曲线）→ 反馈打磨（闪白/粒子/飘字/震屏/音效）→ 场景化验证。参考实现是 `examples/starcore/`（星核幸存者）。
4. **不虚构素材**：没有图片/音频资源时，用 `Quad`、`Graphics` 矢量、`Label`、粒子搭出可玩效果；需要图片时在 `assets/` 下真实生成文件（PNG 等）再引用。
5. **语言约定**：对话、文档、代码注释用简体中文；类名/变量名/函数名用英文。
6. **只做无头测试**：不要把游戏拉到可见窗口里测试，一律用 `verify.sh`（无头 Chrome）。

## 定位引擎

```bash
ENGINE=$(haxelib libpath hxmaker | head -1)          # 引擎根目录（含 src/ doc/ docs/ samples/）
BACKEND=$(haxelib libpath hxmaker-openfl | head -1)  # OpenFL 后端（HxmakerApplication、Engine 在这里）
ls "$ENGINE/doc"                                      # 官方文档
```
查 API：
```bash
bash <skill>/scripts/api-lookup.sh Label          # 列出 hx/display/Label.hx 的公开成员
bash <skill>/scripts/api-lookup.sh Label stroke   # 只找成员名含 stroke 的声明
grep -rn "关键字" "$ENGINE/src/hx" | head -20      # 按关键字搜整个源码
```

## 标准工作流

1. **环境检查**：`bash <skill>/scripts/env-check.sh`
2. **创建项目**（已有项目跳过）：`bash <skill>/scripts/scaffold.sh MyGame`
   生成 `project.xml`、`Source/Main.hx`、`Source/GameStage.hx`、`Source/ui/MainView.hx`、`assets/ui/main.xml`。
3. **查清 API**：按要用的功能读下面的参考文档；涉及细节时 grep 引擎源码确认。
4. **实现**：写 Haxe / XML。需要玩法骨架时用 `references/recipes.md` 里经过编译验证的写法。
5. **编译**：`bash <skill>/scripts/build.sh MyGame`（默认 html5；失败时读输出的编译错误逐条修）。
6. **无头验证**：两种方式：
   - 单张截图：`bash <skill>/scripts/verify.sh MyGame --out shot.png --wait 2500`，加 `--click X,Y`、`--hold KeyD:600`、`--eval` 等单步操作；
   - **完整流程场景**（完整游戏必须做）：`bash <skill>/scripts/verify.sh MyGame --query "?speed=3" --steps-file verify-scenario.txt --out shots/last.png`，脚本里用 `wait`、`click`、`hold`、`shot`、`expect:TRACE文本`、`waitFor:TRACE文本:超时` 走完 开始→游玩→升级/交互→暂停→结算→重开→返回菜单，断言每个状态并在每个关键状态截图（写法见 `examples/starcore/verify-scenario*.txt`）。
   看输出的 `exceptions`、`console`、`failedRequests`、`expects`，再用 Read 工具逐张查看截图。
7. **迭代**：改代码 → 重新编译 → 重新截图，直到画面和日志都符合需求；最后汇报改了哪些文件、截图路径和验证结果。

## 接入已有项目（不是 scaffold 生成的也能用）

1. 在项目根目录找 `project.xml`（确认 `<source path>`、主类 `<app main>`、资源映射 `<assets ... rename="assets">`、是否启用了 `hxmaker_3d` 等宏）和入口类（`this.init(GameStage, 宽, 高)` 给出设计分辨率）。
2. 先不改代码，跑 `bash <skill>/scripts/build.sh <项目目录>` 与 `verify.sh` 拿到基线（是否本来就能编译/运行、报什么错）。
3. 读现有代码风格与资源组织（XML 放哪、界面如何绑定、有没有自定义属性解析或 `moudle.xml`），新代码沿用；不要重命名已有 `id`、别覆盖现有文件。
4. 运行时路径按项目实际映射写（常见是 `assets/...`）；改了资源要把文件真实放进对应目录。

## 参考文档索引（按需读取，不要一次全读）

| 文档 | 什么时候读 |
| --- | --- |
| `references/api-quickref.md` | 查 Haxe API：显示对象、文本、布局、事件、资源、场景、流程、动画、音频、存档（均按当前源码核实） |
| `references/ui-xml.md` | 新建/修改 XML 界面：标签、属性白名单与交付自查清单 |
| `references/recipes.md` | 需要完整玩法骨架：按钮点击、键盘移动、场景切换、加载资源、列表、存档、动画、矢量绘图、用 Python 生成 PNG 素材 |
| `references/complete-game-playbook.md` | **做“较完整的游戏”时必读**：四层完成度模型、完整性检查表、六步制作流程、玩具病处方、可测试性设计与工程规模 |
| `references/production-patterns.md` | 完整游戏常用系统写法：状态机、XML 浮层+回调、HUD 缓存、对象池、图层顺序、Juice/Fx、数据驱动强化、离散按键、音效/存档、调试开关、场景脚本 |
| `references/architecture.md` | 中等规模项目的结构建议：状态机、每帧顺序、碰撞、数据存档、清理、可验证性 |
| `references/pitfalls.md` | 坑与文档过时点；写完代码后对照检查 |
| `references/build-verify.md` | 构建命令、报错含义、无头验证参数与常见问题 |
| `references/engine-map.md` | 找官方文档或引擎源码位置（doc 列表、包结构、关键类） |
| `references/3d.md` | 需要 3D 主场景（`-Dhxmaker_3d`）时读；默认只做 2D |

## 项目约定（scaffold 生成）

```text
MyGame/
  project.xml              # OpenFL 项目配置：主类 Main；assets/ 映射为运行时 assets/
  Source/Main.hx           # extends hx.core.HxmakerApplication，init(GameStage, 宽, 高)
  Source/GameStage.hx      # extends hx.display.Stage，onStageInit / onUpdate(dt)
  Source/ui/MainView.hx    # extends hx.display.UILoadScene + @:build(UIBuilder.build("assets/ui/main.xml"))
  assets/ui/main.xml       # 界面 XML；运行时路径 assets/ui/main.xml，宏在编译期也按此路径找文件
```

- 设计分辨率在 `Main.hx` 的 `init(GameStage, 1920, 1080)`；窗口大小由 `project.xml` 的 `<window width height>` 控制，两者独立。
- 资源放 `assets/`，配置里 `<assets path="assets" rename="assets" embed="false" />`，代码与 XML 里用 `"assets/..."` 路径。
- 编译产物在 `Export/html5/bin/`，不要把 `Export/`、`verify*.png`、`.hxmaker-build.log` 提交进 Git。
- 可直接运行的示例（仓库内）：`<skill>/../../examples/starcore/`（**星核幸存者：完整游戏参考实现** —— 菜单/HUD/升级三选一/暂停/结算、4 种敌人、8 种强化、存档、音效、粒子/飘字/震屏，自带两份场景脚本）、`examples/snake/`（贪吃蛇）、`examples/catch-game/`（接金币）、`examples/ui-kit/`（XML 组件演示）；仓库地址 https://github.com/rainyt/hxmaker-game-skill 。

## 交付前硬性检查

- [ ] `build.sh` 退出码 0，无编译错误。
- [ ] `verify.sh` 输出 `"ok": true`，`exceptions` 为空，`failedRequests` 为空。
- [ ] 已用 Read 查看最新截图，文字、位置、交互结果符合需求。
- [ ] 代码注释是中文，标识符是英文。
- [ ] 没有引用不存在的资源路径；文档里见过的写法已与 `pitfalls.md` 对照。
