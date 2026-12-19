# Hxmaker API 速查（按本机源码核实）

> 路径约定：`$ENGINE` = `haxelib libpath hxmaker`。下面每条结论都在 2026-12 的引擎源码里核对过；如果与 `doc/` 里的示例冲突，以本文和源码为准（冲突清单见 `pitfalls.md`）。用之前仍可用 `grep -n "public var\|public function" "$ENGINE/src/hx/<路径>"` 再确认。

## 1. 入口与生命周期

```haxe
// Source/Main.hx（源码: hxmaker-openfl/src/hx/core/HxmakerApplication.hx）
package;
import hx.core.HxmakerApplication;
class Main extends HxmakerApplication {
	public function new() {
		super();
		this.init(GameStage, 1920, 1080); // 主舞台类, 设计宽, 设计高
	}
}
```
```haxe
// Source/GameStage.hx（源码: hx/display/Stage.hx、DisplayObject.hx、DisplayObjectContainer.hx）
class GameStage extends Stage {
	override function onStageInit():Void {
		super.onStageInit(); // 首次加入舞台时调用，在这里创建节点
	}
	override function onUpdate(dt:Float):Void {
		super.onUpdate(dt);  // 每帧调用，dt 单位为秒
	}
}
```
- 生命周期：`new()` 构造 → `onInit()` → `onAddToStage()` → `onStageInit()` → 每帧 `onUpdate(dt)` → 移除时 `onRemoveToStage()` → `dispose()`（`new` 期间也会调用 `onInit()` 与内部的 `onBuildUI()`）。
- 引擎（`hxmaker-openfl/src/hx/core/Engine.hx`）每帧自动调用 `hx.utils.Timer.run(dt)`、`ProcedureManager.instance.update(dt)` 与 `stage.onUpdate(dt)`，**不需要**手动驱动 Timer/Procedure。
- 容器（`Box`、`Sprite`、`Stage` 等）默认 `updateEnabled = true`，子容器的 `onUpdate` 会被递归调用；叶子显示对象（`Label`、`Image` 等）默认 `updateEnabled = false`。
- 舞台尺寸：`Stage.stageWidth` / `stageHeight`（只读，等于 `Hxmaker.init` 的设计尺寸）。窗口缩放由后端处理，逻辑代码只管设计坐标。
- 舞台 `Stage extends Box extends DisplayObjectContainer`，可 `addChild/removeChild`；顶层舞台是 `Hxmaker.topView`。

## 2. 显示对象通用属性（DisplayObject）

源码：`src/hx/display/DisplayObject.hx`

| 成员 | 说明 |
| --- | --- |
| `x`, `y` | 相对父容器坐标 |
| `width`, `height` | 宽高（可赋值） |
| `scaleX`, `scaleY`, `scale`(只写) | 缩放 |
| `rotation` | 旋转，**弧度**（XML 里同样是数值） |
| `alpha` | 0~1 |
| `visible`, `hide` | 显示与隐藏 |
| `originX`, `originY` | 锚点（0~1，0.5 为中心） |
| `name` | 名称；XML 的 `id` 会写到 `name` |
| `mouseEnabled` | 默认 true；false 则不被鼠标命中 |
| `blendMode` | `hx.display.BlendMode`：`NORMAL`、`ADD`、`MULTIPLY`、`SCREEN` 等 |
| `layoutData` | 布局数据（`AnchorLayoutData` / `LayoutData` 等） |
| `background` | 给本对象挂一个背景显示对象（如 `box.background = new Quad(w, h, 0x223344)`） |
| `filters` | 滤镜数组，整体赋值 |
| `contextMenu` | 右键菜单 `ContextMenu` |
| `left/right/top/bottom/centerX/centerY` | 锚点定位属性（父容器有相应布局时生效） |
| `localToGlobal(point)`, `globalToLocal(point)` | 坐标转换 |
| `remove()` | 从父容器移除自己 |
| `dispose()` | 销毁 |
| `resize(?w, ?h)`, `getBounds(target?)`, `hitTestWorldPoint(x, y)` | 其他常用方法 |

## 3. 容器

源码：`src/hx/display/DisplayObjectContainer.hx`、`Box.hx`、`HBox.hx`、`VBox.hx`、`FlowBox.hx`、`Stack.hx`、`Sprite.hx`

| 方法 / 属性 | 说明 |
| --- | --- |
| `addChild(child)`, `addChildAt(child, index)` | 添加子对象（index=0 在最底层） |
| `removeChild(child)`, `removeChildAt(index)`, `removeChildren(start=0, end=-1)` | 移除 |
| `getChildAt(index)`, `getChildByName(name)`, `swapChildren(a, b)` | 查找与调序 |
| `numChildren`(只读), `children`(只读数组) | 子对象数量/数组 |
| `mouseClickEnabled` | 容器自身空白区域是否可被点击命中（默认 false） |
| `mouseChildren` | 默认 true；设为 false 后点击落在容器自身而非子对象 |
| `layout` | 布局对象；`invalidateLayout()` / `updateLayout()` 手动刷新 |
| `getTimeline(id)` | 查找直接挂载的 `TimelineAnimate` |

- `Box`：宽高独立于子对象，子对象按绝对坐标摆放（最常用容器）。
- `HBox`：`gap`、`verticalAlign`、`fill`；`VBox`：`gap`、`horizontalAlign`、`fill`。
- `FlowBox`：`gapX`、`gapY`、`gap`（同时设置两者）；宽度满后自动换行。
- `Stack`：`currentIndex`、`currentId`（同一时间只显示一个子对象）。
- `Sprite`：轻量分组容器，尺寸由子对象决定。
- `SplitterBox` / `Splitter`：分栏与分割条（XML 里子项用 `size` / `percentSize`）。

### 锚点布局（AnchorLayoutData）

源码：`src/hx/layout/AnchorLayoutData.hx`

```haxe
import hx.layout.AnchorLayoutData;
var box = new Box();
box.width = 500; box.height = 400;
box.layout = new AnchorLayout(); // 或直接使用 AnchorLayoutData 预设
rect.layoutData = AnchorLayoutData.center();        // 居中（可传 x, y 偏移）
rect.layoutData = AnchorLayoutData.fill(16);        // 撑满并留 16 边距
rect.layoutData = AnchorLayoutData.topRight(10, 20);// top, right
var d = new AnchorLayoutData();
d.left = 20; d.right = 20; d.top = 10; d.percentWidth = 50; d.percentHeight = 30;
```
- 预设：`center(x=0, y=0)`、`fill(padding=0)`、`fillHorizontal(padding)`、`fillVertical(padding)`、`topLeft/topCenter/topRight`、`middleLeft/middleRight`、`bottomLeft/bottomCenter/bottomRight`。
- 锚点字段用 `horizontalCenter` / `verticalCenter`（注意不是 `centerX/centerY`），`isFill` 对应 XML 的 `fill`。
- 同一轴只写表达意图所需的约束：`left` + `right` 会拉伸宽度；`left` + `horizontalCenter` 也会拉伸。

## 4. 基础组件

### Quad —— 纯色矩形（源码：`Quad.hx`）
```haxe
var q = new Quad(220, 64, 0x2f6fed); // width, height, color(0xRRGGBB)
q.x = 48; q.y = 168;
q.data = 0xff5555; // 改颜色：Quad 的颜色属性叫 data，不是 color
```
注意：`Quad` 不是容器，没有 `mouseClickEnabled`、`addChild`。它可以直接监听 `MouseEvent.CLICK`。

### Label —— 文本（源码：`Label.hx`、`TextFormat.hx`）
```haxe
var title = new Label("你好", new TextFormat(null, 40, 0xFFFFFF)); // 可省第二个参数
title.x = 48; title.y = 40;
title.data = "新文本";           // 内容属性是 data（构造参数 text 只是初值）
title.color = 0xFFD166;
title.fontSize = 24;
title.wordWrap = true;
title.width = 400;
title.horizontalAlign = CENTER;  // import hx.display.HorizontalAlign; 值: LEFT / CENTER / RIGHT
title.verticalAlign = MIDDLE;    // import hx.display.VerticalAlign; 值: TOP / MIDDLE / BOTTOM
title.stroke(0x000000, 3);       // 描边：stroke(颜色, 粗细)，注意参数顺序
```
- `TextFormat(font=null, size=26, color=0x0, outline=0, outlineColor=0x0)`；字段：`font`、`size`、`color`、`outline`、`outlineColor`（没有 bold/italic）。
- 富文本范围：`label.setRangeTextFormat(format, startIndex=0, length=-1)`、`clearRangeTextFormats()`、`setRegexRangeTextFormat(regex, format)`。
- 测量：`getTextWidth()`、`getTextHeight()`。
- 默认字体：`TextFormat.defaultFont = "sans-serif"`（在 `Main` 构造函数里设置即可；系统缺少该字体时会回退）。

### Image —— 图片（源码：`Image.hx`）
```haxe
var img = new Image(UIManager.getBitmapData("hero")); // 传 BitmapData
var img2 = new Image("hero");                          // 传名称：经 UIManager 按名称查
img.width = 400; img.height = 300;
img.scale9Grid = new Rectangle(20, 20, 10, 10);        // import hx.geom.Rectangle;
img.repeat = false; img.smoothing = true;
```
- 资源没加载 / 没注册到 `UIManager` 时 `new Image("hero")` 得到空图；先加载（见第 6 节）或直接传 `BitmapData`。

### Button —— 按钮（源码：`Button.hx`、`ButtonSkin.hx`）
```haxe
var btn = new Button("开始游戏");
btn.x = 48; btn.y = 168; btn.width = 220; btn.height = 64;
btn.fontSize = 24; btn.color = 0xFFFFFF;
btn.skin = {up: UIManager.getBitmapData("btn_blue")}; // 可选皮肤；没有皮肤时只显示文字
btn.scale9Grid = new Rectangle(16, 16, 8, 8);
btn.addEventListener(MouseEvent.CLICK, (e:MouseEvent) -> { /* ... */ });
btn.clickEvent = () -> { /* 简单回调，等价于点击 */ };
```
- 构造：`new Button(?text:String, ?skin:ButtonSkin, ?textFormat:TextFormat)`；`labelOffsetPoint` 设置文字偏移（`hx.geom.Point`）。
- 没有皮肤时按钮背景透明，可以在 XML 里用一个 `Quad` 垫底（模板 `assets/ui/main.xml` 就是这么做的）。

### Graphics —— 代码矢量绘图（源码：`Graphics.hx`、`GraphicsPath.hx`）
```haxe
var g = new Graphics();
g.beginFill(0x44e6d4);                 // beginFill(color) 只有一个参数
g.drawRect(0, 0, 120, 80, 1);          // x, y, w, h, alpha=1
g.drawCircle(60, 40, 20);              // x, y, radius, smooth=10, alpha=1
g.beginLineStyle(0xffcc00, 3);         // color, lineWidth
g.moveTo(10, 10); g.lineTo(100, 60);
g.drawLine(0, 0, 100, 0, 1);           // x1, y1, x2, y2, alpha=1
g.drawLines([new Point(0, 0), new Point(50, 50)]); // Point 数组
g.clear();
```
- 更复杂的路径可用 `fillPath(path, color, alpha, tolerance)` / `strokePath(path, color, width, alpha, ...)`（`hx.display.graphics.GraphicsPath`）。
- XML 里还有声明式矢量：`<Graphics viewBox="0 0 24 24"><Circle .../><Path d="..."/></Graphics>`，详见 `$ENGINE/doc/ui-system.md`。

### 其他组件（需要时读 `$ENGINE/doc/` 与源码）
- `InputLabel`（输入框）：`.data`、`.placeholder`、`.fontSize`、`.color`、`Event.CHANGE`。
- `BitmapLabel`（位图字体）：`.data`、`.fontName`、`.space`。
- `Scroll`（滚动容器）：`.scrollX/.scrollY`（可读写）、`.backgroundColor/.backgroundAlpha`、`.isOverScrollEnbaled`（源码拼写如此）、`.scrollTo(x, y, duration=0.2)`、`scrollXEnable/scrollYEnable`、`vScrollBar/hScrollBar`。用 `new Scroll(isOverScrollEnbaled = true)`。
- `ListView`：`.data = new ArrayCollection([...])`、`.selectedIndex`、`.selectedItem`、`.itemRendererRecycler = new DisplayObjectRecycler(MyItemRenderer)`、`.updateAllData()`、`.scrollToIndex(index, duration=0.2)`、`Event.CHANGE`；大数据量把 `.layout = new VirtualVerticalLayout(80)`（或 `VirtualHorizontalLayout(w)`、`VirtualFlowLayout(w, h)`，`import hx.layout.*`）。
- `Tree`、`FinderView`、`BreadcrumbBar`、`ContextMenu`、`SplitterBox`：看到对应 `doc/`（`tree.md`、`finder-view.md`、`docs/面包屑导航栏.md`、`docs/通用右键菜单.md`）。
- `MovieClip`（帧动画）：`new MovieClip(?bitmapDatas, fps=12)`、`setBitmapDatas(frames, fps)`、`play()/pause()/stopAt(index)`、`loop`。
- `Particle`：`Particle.fromJson(json, texture)` 或 `new Particle(?json, ?texture)`，`start()/stop()`；XML 用 `<Particle src="particle.png" json="config.json"/>`。
- `Spine`（需安装 spine-haxe）：`new Spine(skeletonData)`、`play(name, index=0, isLoop=true)`、`stop()`、`setSkinByName(name)`、`renderFps`。源码里还有 `spine-hx` 兼容分支，以项目已装运行时为准。

## 5. 事件与输入

源码：`src/hx/display/EventDispatcher.hx`、`src/hx/events/*.hx`

```haxe
import hx.events.Event;
import hx.events.MouseEvent;
import hx.events.KeyboardEvent;
import hx.events.Keyboard;

obj.addEventListener(MouseEvent.CLICK, (e:MouseEvent) -> trace(e.stageX, e.stageY));
obj.removeEventListener(MouseEvent.CLICK, handler); // 同一函数引用
```
- 监听签名：`addEventListener<T>(type:String, listener:T->Void)`，回调参数类型写具体事件类（如 `(e:MouseEvent) -> {}`）。没有冒泡阶段，事件只派发给命中的目标链上的对象；`e.bubbling`、`e.preventDefault()` 存在。
- 命中规则：最上层命中 `mouseEnabled && visible` 的对象成为目标；容器需要 `mouseClickEnabled = true` 才能在空白区域命中，配合 `mouseChildren = false` 让整个容器只触发一次点击。
- `MouseEvent` 常量：`CLICK`、`DOUBLE_CLICK`、`RIGHT_CLICK`、`MOUSE_DOWN`、`MOUSE_UP`、`MOUSE_MOVE`、`MOUSE_WHEEL`、`MOUSE_OVER`、`MOUSE_OUT`、`MOUSE_LONG_CLICK`；字段：`stageX`、`stageY`、`delta`（滚轮）、`target`。
- `KeyboardEvent`：`KEY_DOWN`、`KEY_UP`；字段 `keyCode`、`shiftKey`、`ctrlKey`、`altKey`、`metaKey`。没有焦点对象时事件派发给 `Stage`，所以一般在 `GameStage`（或 `topView`）上监听。
- `TouchEvent`：`TOUCH_BEGIN`、`TOUCH_MOVE`、`TOUCH_END`；字段 `touchX`、`touchY`、`touchPointID`。
- `Event` 常量：`UPDATE`、`RESIZE`、`ADDED_TO_STAGE`、`REMOVED_FROM_STAGE`、`COMPLETE`、`CHANGE`、`FOCUS_OVER`、`FOCUS_OUT`、`SELECT` 等；字段 `type`、`target`、`data`、`bubbling`。
- 轮询键盘（游戏最常用，源码：`hx/utils/KeyboardTools.hx`）：
```haxe
import hx.utils.KeyboardTools;
import hx.events.Keyboard;
override function onUpdate(dt:Float):Void {
	super.onUpdate(dt);
	var speed = 300.0;
	if (KeyboardTools.isKeyDown(Keyboard.A) || KeyboardTools.isKeyDown(Keyboard.LEFT)) player.x -= speed * dt;
	if (KeyboardTools.isKeyDown(Keyboard.D) || KeyboardTools.isKeyDown(Keyboard.RIGHT)) player.x += speed * dt;
	if (KeyboardTools.isKeyDown(Keyboard.W) || KeyboardTools.isKeyDown(Keyboard.UP)) player.y -= speed * dt;
	if (KeyboardTools.isKeyDown(Keyboard.S) || KeyboardTools.isKeyDown(Keyboard.DOWN)) player.y += speed * dt;
}
```
  `Keyboard` 常量：字母 `Keyboard.A`…`Keyboard.Z`、数字 `NUMBER_0`…、`SPACE`、`ENTER`、`ESCAPE`、`SHIFT`、`CONTROL`、`ALTERNATE`（Alt）、`UP/DOWN/LEFT/RIGHT`、`F1`… 等；`KeyboardTools.isKeyClick(key)` 为松开一次触发。

## 6. 资源加载 Assets（源码：`hx/assets/Assets.hx`、`Future.hx`、`hx/ui/UIManager.hx`）

```haxe
import hx.assets.Assets;
import hx.assets.AssetObject;

var assets = new Assets();
assets.loadBitmapData("assets/hero.png");
assets.loadJson("assets/config/level1.json");
assets.loadSound("assets/audio/bgm.mp3", true); // 第二参数 isMusic
assets.onProgress((p:Float) -> trace("进度", p));
assets.onComplete((result:AssetObject<Assets>) -> {
	var loaded:Assets = result.data;
	var hero = loaded.getBitmapData("hero");        // 名称 = 去目录去扩展名的文件名
	UIManager.bindAssets(loaded);                    // 绑定后 new Image("hero") / new Image(hero) 都能用
});
assets.onError((err) -> trace("加载失败", err));
assets.start();
```
- **重要**：当前源码里 `load*` 方法只接受路径（没有 `id` 参数，与旧文档不同）；资源名称由 `Assets.formatName(path)` 自动取文件名（去目录、去扩展名）。
- 加载方法：`loadBitmapData(path)`、`loadJson(path)`、`loadString(path)`、`loadXml(path)`、`loadSound(path, isMusic=false)`、`loadAtlas(png, xml)`、`loadFnt(png, xml)`、`loadUIAssets(path)`、`loadStyle(path)`、`loadSpineAtlas(png, atlas)`、`loadAssetsBundle(path)`、`loadZip(path)`、`loadModel(path)`。
- 回调来自 `Future`：`onProgress(Float->Void)`、`onComplete(AssetObject<T>->Void)`、`onError(FutureErrorEvent->Void)`、`onDone(Void->Void)`；单资源也可用 `new BitmapDataFuture("assets/hero.png").onComplete(...).start()`。
- 加载完成后在 `result.data`（`Assets`）上取：`getBitmapData(name)`、`getSound(name)`、`getAtlas(name)`、`getString(name)`、`getObject(name)`（JSON）、`getUIAssets(name)`、`getSkeletonData(name)`。
- `UIManager` 静态查询：`UIManager.getBitmapData("hero")`、`UIManager.getSound("click")`、`UIManager.getObject("level1")`、`UIManager.getString("...")`、`UIManager.getAtlas(...)`；用 `UIManager.bindAssets(assets)` 把资源注册进去（`UILoadScene` 构造 XML 界面时会自动绑定它自己的 `UIAssets`）。
- `Assets` 队列是串行的，每个资源最多重试 6 次；不依赖图片素材的游戏可以完全不创建 `Assets`。
- 资源路径：`project.xml` 里 `<assets path="assets" rename="assets" embed="false" />`，引用 `"assets/hero.png"`（磁盘上是项目根下的 `assets/hero.png`）。大小写要一致（linux/微信等区分大小写）。

## 7. 场景 Scene / SceneManager（源码：`hx/display/Scene.hx`、`hx/utils/SceneManager.hx`）

```haxe
import hx.display.Scene;
import hx.utils.SceneManager;

class MenuScene extends Scene {
	override function onStageInit():Void {
		super.onStageInit();
		this.sceneBackground.data = 0x1b2230;
		this.sceneBackground.alpha = 1.0;
		// this.addChild(...)
	}
}
SceneManager.getInstance().replaceScene(new MenuScene()); // 进入场景
SceneManager.getInstance().replaceScene(new GameScene(), true); // 替换并释放旧场景
SceneManager.getInstance().backScene(true); // 返回上一个场景
```
- `Scene extends Box`，宽高自动取引擎舞台尺寸；自带全屏 `sceneBackground`（Quad）。场景内部也可 `replaceScene(new X())`、`releaseScene()`。
- `showScene(scene)` 保留旧场景在栈中；`replaceScene(scene, releaseOldScene=false)` 默认不释放旧场景，常驻大对象时传 `true`；`backScene(releaseOldScene=false)` 返回栈中上一个场景。
- 简单游戏可以只用 `GameStage` + 一堆 `Box` 页面切换，不一定用 Scene。

## 8. XML UI：UILoadScene / UIBuilder / UIAssets / UIManager

详见 `ui-xml.md`。核心三行：
```haxe
@:build(hx.macro.UIBuilder.build("assets/ui/main.xml"))
class MainView extends hx.display.UILoadScene {
	override function onLoaded():Void {
		super.onLoaded();
		titleLabel.data = "标题";        // 宏为每个带 id 的节点生成同名字段
		startBtn.addEventListener(hx.events.MouseEvent.CLICK, (_) -> {});
	}
}
```
- `UILoadScene` 在构造时异步加载 XML 及其引用的资源，绑定后 `build(this)`，完成后调用 `onLoaded()`；`onLoaded` 之前不要访问控件。
- 宏在编译期按工作目录向上最多 6 层查找 `assets/ui/main.xml`，运行时按同一路径读取（`project.xml` 的 `assets` 映射必须对得上）。`id` 必须是合法 Haxe 字段名且不重复。
- 非 `UILoadScene` 的 `Box` 也可用 `@:build(...)`，但需要自己用 `new UIAssets("assets/ui/x.xml")` 加载并 `ui.build(this)`（见 `$ENGINE/doc/ui-system.md`）。
- `UIManager.getInstance().buildUi("id", host)` 用于全局注册过的界面；`UIManager.addAttributesParse(MyComp, fn)` 可给自定义组件扩展 XML 属性解析。

## 9. 流程 Procedure（源码：`hx/procedure/*.hx`）

```haxe
import hx.procedure.ProcedureBase;
import hx.procedure.ProcedureManager;

class GameProc extends ProcedureBase {
	override function onEnter():Void {}
	override function onUpdate(dt:Float):Void {}
	override function onLeave():Void {}
}
ProcedureManager.instance.registerProcedure(new GameProc());
ProcedureManager.instance.switchProcedure(GameProc); // 按类切换
ProcedureManager.instance.getProcedure(GameProc);
```
- 每帧由引擎自动调用 `ProcedureManager.instance.update(dt)`，不用手动驱动。
- 生命周期：`onInit()`（注册时一次）→ `onEnter()` → 每帧 `onUpdate(dt)` → `onLeave()` → `onDestroy()`。`registerProcedure` 传入已创建的实例，`switchProcedure` 按类切换到该实例。

## 10. 常用工具

- **Timer**（`hx/utils/Timer.hx`）：`Timer.getInstance()` 返回默认定时器（按秒计时，由引擎每帧推进）。
```haxe
import hx.utils.Timer;
Timer.getInstance().setTimeout(() -> trace("1 秒后"), 1.0);   // 延迟
var id = Timer.getInstance().setInterval(() -> trace("每 0.5 秒"), 0.5);
Timer.getInstance().stop(id);                                 // 取消
Timer.getInstance().nextFrame(() -> trace("下一帧"));          // 下一帧
```
  （没有 `Timer.delay` 静态方法，旧文档里的写法不存在。）
- **SoundManager**（`hx/utils/SoundManager.hx`）：`SoundManager.getInstance().playEffect("click")`（按名称从 `UIManager.getSound(id)` 取，所以音效要先经 `Assets` 加载并 `UIManager.bindAssets`）、`playBGMSound("bgm")`、`stopBGMSound()`、`playEffectFromPath("assets/audio/click.mp3")`、`setEffectEnable(Bool)`、`setMusicEnable(Bool)`。
- **Storage**（`hx/utils/Storage.hx` → openfl 平台为 `hx.core.OpenFLStorage`）：`new Storage()`；`setSaveId("user")`、`setKeyValue(key, value)`、`getKeyValue(key, defaultValue)`、`removeKey(key)`。
- **DisplayTools**（`hx/utils/DisplayTools.hx`）：`map(container, cb)`、`filter(container, cb)`、`contains(display, target)`。
- **FPS 调试**：`var fps = new hx.display.FPS(); addChild(fps);`。
- **日志**：`trace(...)` 输出到浏览器 console，`verify.sh` 会收集到 `console` 数组里。
- **数学/工具**：`hx.utils.MathUtils`（含 `using` 扩展）、`hx.utils.ColorUtils`、`hx.utils.StringTools`、`hx.geom.Point`、`hx.geom.Rectangle`。注意 `Rectangle` 来自 `hx.geom`，不是 openfl。

## 11. 关键帧动画 TimelineAnimate（源码：`hx/timeline/TimelineAnimate.hx`）

XML 里写在布局容器内的 `<timeline id="..." version="1" fps="30" endFrame="45" auto="true" playTimes="1" direction="forward" yoyo="false">` + `<track target="id" property="x">` + `<key frame="0" value="0" tween="linear" ease="Quad.easeOut"/>`；使用 `UIBuilder` 宏的类构建后可直接访问同名字段（`intro.play()`）。完整协议与白名单见 `$ENGINE/doc/timeline-animate-design.md`。

```haxe
import hx.timeline.TimelineAnimate;
import hx.timeline.TimelineData;
var data:TimelineData = {
	id: "pulse", fps: 30, endFrame: 15, yoyo: true, playTimes: 2,
	tracks: [{ target: "this", property: "alpha",
		keys: [{frame: 0, value: 1.0, tween: "linear"}, {frame: 15, value: 0.3}] }]
};
var pulse = new TimelineAnimate(data, host); // host: 显示容器
pulse.play(); // pause()/resume()/stop()/replay()/gotoAndStop(frame)/sample(frame)
```
- 可动画属性：`x y width height scaleX scaleY rotation alpha left right top bottom centerX centerY`。由引擎每帧自动推进（`Timer.run`）。

## 12. 语音/音频、粒子、Spine 更细的说明

- 音频详见 `$ENGINE/doc/` 与 `SoundManager` 源码；简单音效只需 `assets.loadSound("assets/audio/click.mp3")` 后 `SoundManager.getInstance().playEffect("click")`。
- 粒子 XML：`<Particle src="assets/effect.png" json="assets/effect.json"/>`（`Particle` 的 `createInstance` 从 `UIManager` 取配置与贴图）。
- Spine：需要 XML 中 `<Spine src="..." action="idle" loop="true" skin="..." timeScale="1"/>` 或代码创建；确认项目已安装 `spine-haxe`。

## 13. 3D 主场景（可选）

默认模板不启用 3D。需要时读 `references/3d.md`（由 `$ENGINE/doc/3d-direct.md`、`3d-model.md`、`3d-lighting.md` 汇总）。
