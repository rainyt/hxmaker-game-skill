# {{PROJECT_NAME}} 开发约定

本项目是使用 Hxmaker（Haxe + OpenFL 后端）开发的游戏。

## 结构

- `Source/Main.hx`：入口，`init(GameStage, 设计宽, 设计高)` 决定逻辑分辨率。
- `Source/GameStage.hx`：主舞台，`onStageInit()` 创建节点，`onUpdate(dt)` 每帧逻辑（`dt` 秒）。
- `Source/ui/*.hx`：`@:build(hx.macro.UIBuilder.build("assets/ui/xxx.xml"))` 绑定 XML 界面，`UILoadScene` 在 `onLoaded()` 后才能访问控件。
- `assets/ui/*.xml`：界面布局；`assets/` 下其他文件为图片、音频、JSON 等，运行时路径为 `assets/...`。
- `project.xml`：窗口大小、宏开关（3D 需 `hxmaker_3d`）、资源映射。

## 约定

- 对话、文档、注释用简体中文；类名、变量名、函数名用英文。
- 静态界面优先用 XML；XML 属性只写引擎解析器支持的（未知属性会被静默忽略）。`id` 必须是合法且唯一的 Haxe 字段名。
- 引擎类型在 `hx.*`（几何类型在 `hx.geom`，不是 `openfl.geom`）；拿不准字段名时查 `haxelib libpath hxmaker` 下的 `src/`。
- 常见坑：`Label` 内容属性是 `data`（XML 仍写 `text`）；`Quad` 颜色属性是 `data`；`Label.stroke(color, size)` 先颜色后粗细；`Timer.getInstance().setTimeout(cb, 秒)`；`Assets.load*` 只接受路径，完成后 `UIManager.bindAssets(assets)`。
- 没有真实素材时用 `Quad`、`Graphics`、`Label` 画占位，不要引用不存在的资源文件。
- 不在测试里打开可见窗口；验证用无头方式。

## 构建

```bash
haxelib run openfl build project.xml html5   # 产物在 Export/html5/bin
```
不要提交 `Export/`、`.hxmaker-build.log`、`verify*.png`。
