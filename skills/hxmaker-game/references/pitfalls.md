# 踩坑清单与文档过时点

## A. 文档示例 ≠ 当前源码（写代码前必看）

以下都是 `$ENGINE/doc/` 里的示例与当前源码不一致的地方（已按 2026-12 源码核实）。**以本文为准，拿不准就 grep 源码。**

| 文档里的写法 | 当前正确写法（源码位置） |
| --- | --- |
| `label.text = "你好"` | `label.data = "你好"`；XML 里仍然写 `text="..."`（`UIManager` 会转成 `data`）（`src/hx/display/Label.hx`） |
| `label.stroke(3, 0x000000)`（宽度, 颜色） | `label.stroke(0x000000, 3)`，第一个参数是颜色、第二个是粗细（`Label.hx`）；XML 用 `stroke="3" strokeColor="0x000000"` |
| `quad.color = 0xFF0000` | `quad.data = 0xFF0000`；构造 `new Quad(w, h, color)`；XML 用 `color="0xFF0000"`（`Quad.hx`） |
| `TextFormat` 的 `bold` / `italic` 字段 | 没有这两个字段；只有 `font`、`size`、`color`、`outline`、`outlineColor`（`TextFormat.hx`） |
| `g.beginFill(0xFF0000, 1.0)`、`g.drawLine(x1,y1,x2,y2,width)`、`drawCircle` 的旧参数 | `beginFill(color:Int)` 只有一个参数；`drawRect(x,y,w,h,alpha=1)`、`drawCircle(x,y,radius,smooth=10,alpha=1)`、`drawLine(x1,y1,x2,y2,alpha=1)`、`beginLineStyle(color, lineWidth)`、`drawLines(lines:Array<Point>, alpha=1)`（`Graphics.hx`） |
| `Timer.delay(cb, ms)` | 不存在；用 `Timer.getInstance().setTimeout(cb, 秒)` / `setInterval(cb, 秒)` / `nextFrame(cb)`（`hx/utils/Timer.hx`） |
| `assets.loadBitmapData("texture", "assets/x.png")`、`assets.loadSound("bgm","a.mp3")` | 当前只接受路径：`assets.loadBitmapData("assets/x.png")`、`assets.loadSound("assets/a.mp3", isMusic)`；名称自动取文件名（`Assets.hx`） |
| `assets.onComplete = function(loadedAssets:Assets){...}` | Future 风格：`assets.onComplete((result:AssetObject<Assets>) -> { var loaded = result.data; ... })`；`onProgress((p:Float)->{})`、`onError((e)->{})`、`start()`（`hx/assets/Future.hx`、`Assets.hx`） |
| `scroll.isOverScrollEnabled` | 源码拼写是 `isOverScrollEnbaled`；构造 `new Scroll(true)`（`Scroll.hx`） |
| 给 `Quad` 设 `mouseClickEnabled` | `Quad` 不是容器、没有该字段；可点击区域用 `Button` 或 `Box`（`mouseClickEnabled = true` + `mouseChildren = false` + `background = new Quad(...)`）。`Quad` 本身可直接 `addEventListener(MouseEvent.CLICK, ...)` |
| `stage.backgroundColor = 0x223344` | `Stage` 没有该属性；加一个全屏 `Quad(stageWidth, stageHeight, color)` 作背景，或使用 `Scene` 的 `sceneBackground.data` |
| 手动 `ProcedureManager.instance.update(dt)` 或手动驱动 Timer | 引擎每帧已经自动调用 `Timer.run(dt)`、`ProcedureManager.instance.update(dt)`、`stage.onUpdate(dt)`（`hxmaker-openfl/src/hx/core/Engine.hx`），业务代码不要再调一遍 |
| `new Image("assets/hero.png")` | `new Image("hero")`（名称经 `UIManager` 查找）或 `new Image(bitmapData)` |

## B. 布局与界面

- **未知 XML 属性会被静默忽略**。只写 `ui-xml.md` 列出的或被项目扩展解析的属性；交互、事件一律写 Haxe（XML 里没有 `onClick`）。
- **`id` 规则**：必须是合法 Haxe 字段名、全局唯一。`UIBuilder` 宏按 `id` 生成成员；重复 `id` 会互相覆盖或编译冲突；`id` 也会写到 `name`。
- **根节点行为**：`UILoadScene` 里根属性应用到场景自身，根用 `<Box width="100%" height="100%">`；`ui.build(host)` 不改宿主类型，根写 `VBox` 不会让宿主纵排。
- **锚点拉伸**：父容器 `layout == null` 才会自动装 `AnchorLayout`；父级已有 HBox/VBox 等排列布局时，不要依赖子项锚点。同一轴 `left`+`right` 会拉伸宽度，`left`+`centerX` 也会拉伸，别混写冲突约束。
- **百分比依赖父尺寸**：`width="100%"` 的父级必须有明确尺寸（Scene 有舞台尺寸；普通 Box 要先设 `width/height`）。
- **AnchorLayoutData 字段名**：`horizontalCenter` / `verticalCenter`（不是 `centerX/centerY`）；`isFill` 对应 XML 的 `fill`。
- **`SceneManager.backScene()` 只在场景栈长度 > 2 时生效**（源码 `if (scenes.length > 2)`）；两个场景之间来回切请直接 `replaceScene(new X())`。
- **`SoundManager.playEffect(id)` 从 `UIManager.getSound(id)` 取音效**：先 `Assets.loadSound("assets/audio/click.mp3")` 并在完成回调 `UIManager.bindAssets(assets)`（或直接 `playEffectSound(sound)` / `playEffectFromPath(path)`）。
- **`hx.geom` 不是 openfl.geom**：`Rectangle`、`Point`、`Matrix` 等引擎类型在 `hx.geom` 包（`import hx.geom.Rectangle;`）。混用 `openfl.geom.Rectangle` 会类型不匹配。
- **XML 路径**：`UIBuilder.build("assets/ui/main.xml")` 在编译期从当前工作目录向上找 6 层，运行时按同一路径读 pack 后的 `assets/...`。因此构建要在项目根目录执行（`build.sh` 已 `cd` 到项目目录），且 `project.xml` 的 `<assets path="assets" rename="assets" .../>` 要与之一致。
- **XML 里的 `src` 图片**：`<Image src="assets/ui/play.png"/>` 不会自动拼 XML 目录；按文件名（去目录去扩展名）查已加载位图，所以不同目录不要放同名图片。资源必须真实存在，否则运行时报加载失败。
- **`UILoadScene` 的 `onLoaded()` 之前** 控件尚未创建，访问成员会得到 null 报错。推荐在 MainView 里从 `onLoaded()` 调用 `onUiReady` 回调，GameStage 在那里做第一次显示同步（先接回调再 `addChild(view)`）。
- **XML 不解析 `mouseClickEnabled` 与 `wordWrap`**：可点击的自定义卡片（`Box`）在 `onLoaded()` 里补 `mouseClickEnabled = true; mouseChildren = false; addEventListener(MouseEvent.CLICK, ...)`；需要自动换行的 `Label` 在代码里设 `wordWrap = true`。
- **`Stack` 默认不隐藏任何一页**：所有子页都会显示（后添加的盖在上面），且子页没有 `id` 时切换 `currentIndex` 不生效。写 `currentId="pageA"` 并给每页 `id` 与 `width="100%" height="100%"`。
- **`Scroll` 的 XML 属性只有 `scrollXEnable` / `scrollYEnable`**；`backgroundColor` 等要在 Haxe 里设置，或用兄弟 `Quad` 垫底。
- **`Button` 没设 `src` 皮肤时背景透明**：XML 里要配一个 `Quad` 垫底（或代码里 `btn.skin = {up: bitmapData}`），否则只能看到文字。
- **在 `Box` 上用百分比宽高**前，父 `Box` 必须有确定的 `width/height`（Scene/UILoadScene 自带舞台尺寸；普通 `Box` 忘了设宽高时子项的 `100%` 会是 0）。
- **玩家/主角会被后添加的敌人盖住**：显示顺序按添加顺序绘制；把敌人/子弹/经验放进单独的 `entityLayer`，玩家节点加在它之后，粒子再之后，界面最后。别把所有节点都直接 `addChild` 到同一个容器。
- **离散按键不要只依赖轮询**：`KeyboardTools.isKeyDown` 每帧采样一次，短按可能落在两帧之间被漏掉；冲刺/暂停/选卡/重开用 `KeyboardEvent.KEY_DOWN` 事件并做 0.25 秒防重复（按住时的重复 keydown 会反复触发暂停）。事件监听加在 `Hxmaker.topView` 上：键盘事件会先派发给“焦点对象所属舞台”的焦点对象（点过的按钮可能占着焦点），监听全局舞台在任何焦点下都能收到。连续移动仍用 `KeyboardTools` 轮询。

## C. 资源与构建

- **资源名 = 文件名**（去目录、去扩展名）：`assets/hero.png` → `"hero"`。同名文件互相覆盖。大小写敏感平台（微信、Linux）上路径大小写必须与磁盘一致。
- **`new Image("hero")` 之前必须已有资源**：要么 `UIManager.bindAssets(assets)` 绑定加载完成的 `Assets`，要么直接传 `BitmapData`。
- **没有真实素材时不要假装加载**：不要写 `loadBitmapData("assets/xxx.png")` 指向不存在的文件；用 `Quad`/`Graphics`/`Label` 画占位内容。需要图片时真实生成 PNG 放到 `assets/`。
- **构建命令**：用 `bash <skill>/scripts/build.sh <项目目录>`（内部 `haxelib run openfl build project.xml html5`）。`haxelib run hxmaker build openfl html5 <path>` 是带 ASTC 资源准备流程的封装，普通开发直接用前者即可。
- **Apple Silicon 上 `Could not find NekoAPI interface` / `incompatible architecture`**：说明本机 lime 的 `lime.ndll` 只有 x86_64。`build.sh` 会自动用 `arch -x86_64` 重试；手动执行时也可 `arch -x86_64 haxelib run openfl build project.xml html5`。
- **`haxelib create` 自带模板很精简**（只有 Main/GameStage/project.xml，默认 1920×1080）；本技能用 `scaffold.sh` 生成带 XML 界面、`.gitignore` 的完整模板。
- **3D 需要显式开关**：`project.xml` 加 `<haxedef name="hxmaker_3d" />`，window 加 `depth-buffer="true" stencil-buffer="true"`；不开时 3D API 不可用。
- **`#if` 条件编译**：微信等平台相关代码不要随意加；默认 html5 构建只保证 openfl/lime 依赖。

## D. 性能与批处理（做大规模内容时注意）

- `BlendMode.NORMAL` / `ADD` 的普通显示对象（Image、Label、Quad、Graphics、Sprite 等）可自动合批并支持多纹理。
- 以下对象/情况不能合批，各产生独立 DrawCall：`Scroll`、`ListView`、`Tree`、`FinderView`、`BreadcrumbBar`、`ContextMenu`、`CustomDisplayObject`，以及使用了其他混合模式或滤镜的对象。
- 大量重复元素（弹幕、格子、粒子）优先复用 `Quad`/`Image`/`Label`，避免频繁重建节点；`ListView` 上万条数据用虚拟布局（`VirtualVerticalLayout` 等）。
- 每帧逻辑放 `onUpdate(dt)`，用 `dt` 乘速度，不要写死每帧位移；不再需要的 `Timer` 记得 `stop(id)`，离开页面时移除监听/清理节点。

## E. Haxe 写法提醒

- 类型严格：回调参数写明确类型 `(e:MouseEvent) -> {}`、`(_:Event) -> {}`；`for (i in 0...count)` 左闭右开。
- 整数与浮点：`Std.int()`、`Math.round()`、`Std.parseFloat()`、`Std.parseInt()`；`trace()` 的内容会出现在 `verify.sh` 的 `console` 列表里，可用于验证运行流程（如 `trace("OK: loaded")`）。
- 注释用中文、标识符用英文；文件与类名同名且首字母大写（`GameStage.hx` 里 `class GameStage`）。
