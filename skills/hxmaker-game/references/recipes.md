# 玩法骨架（全部经过编译验证）

所有片段都面向 scaffold 生成的项目结构（`Main.hx` 启动 `GameStage`，`assets/` 是资源目录）。把代码放进 `GameStage.onStageInit()` / `MainView` 里即可；命名与注释按项目调整。

## 0. 起点：主舞台里直接搭界面（不用 XML）

```haxe
package;

import hx.display.Box;
import hx.display.Label;
import hx.display.Quad;
import hx.display.Stage;
import hx.display.TextFormat;
import hx.events.MouseEvent;

class GameStage extends Stage {
	var scoreLabel:Label;
	var score:Int = 0;

	override function onStageInit():Void {
		super.onStageInit();
		addChild(new Quad(stageWidth, stageHeight, 0x1b2230)); // 全屏背景

		var title = new Label("我的第一个游戏", new TextFormat(null, 48, 0xffffff));
		title.x = 80;
		title.y = 60;
		addChild(title);

		scoreLabel = new Label("得分：0", new TextFormat(null, 28, 0xffd166));
		scoreLabel.x = 80;
		scoreLabel.y = 140;
		addChild(scoreLabel);

		// 可点击区域：Box + Quad 背景 + mouseClickEnabled + mouseChildren=false
		var btn = new Box();
		btn.x = 80;
		btn.y = 220;
		btn.width = 240;
		btn.height = 80;
		btn.mouseClickEnabled = true;
		btn.mouseChildren = false;
		btn.background = new Quad(240, 80, 0x2f6fed);
		var btnText = new Label("加一分", new TextFormat(null, 28, 0xffffff));
		btn.addChild(btnText);
		btn.addEventListener(MouseEvent.CLICK, (_:MouseEvent) -> {
			score++;
			scoreLabel.data = "得分：" + score;
		});
		addChild(btn);
	}
}
```
说明：`Quad` 本身也能 `addEventListener(MouseEvent.CLICK, ...)`，但想要整块区域可点和便于加子节点时用 `Box`。`stageWidth/stageHeight` 是设计分辨率（默认 1920×1080）。

## 1. XML 界面 + 绑定（推荐做菜单/面板）

`assets/ui/main.xml` 见模板，`Source/ui/MainView.hx`：

```haxe
package ui;

import hx.display.UILoadScene;
import hx.events.MouseEvent;

@:build(hx.macro.UIBuilder.build("assets/ui/main.xml"))
class MainView extends UILoadScene {
	public function new() {
		super();
	}

	override function onLoaded():Void {
		super.onLoaded();
		startBtn.addEventListener(MouseEvent.CLICK, (_:MouseEvent) -> {
			scoreLabel.data = "已开始";
		});
	}
}
```
- `onLoaded()` 之前不要访问控件；`titleLabel`、`startBtn` 等成员由宏按 XML 的 `id` 生成。
- 运行时新增控件：直接 `addChild(new Label("..."))` 并设 `x/y`；需要锚点定位时 `label.layoutData = AnchorLayoutData.bottomCenter(24, 0)`。
- XML 界面层与玩法逻辑分离的完整例子（HUD、开始/结束浮层、按钮回调、`visible` 切换、进度条式更新）见仓库 `examples/snake/`：`MainView` 只负责显示与回调，规则全部在 `GameStage` 里。

## 2. 键盘控制角色移动（轮询）

```haxe
import hx.display.Quad;
import hx.display.Stage;
import hx.events.Keyboard;
import hx.utils.KeyboardTools;

class GameStage extends Stage {
	var player:Quad;

	override function onStageInit():Void {
		super.onStageInit();
		addChild(new Quad(stageWidth, stageHeight, 0x101820));
		player = new Quad(64, 64, 0x44e6d4);
		player.x = 200;
		player.y = 200;
		addChild(player);
	}

	override function onUpdate(dt:Float):Void {
		super.onUpdate(dt);
		var speed = 360.0;
		if (KeyboardTools.isKeyDown(Keyboard.A) || KeyboardTools.isKeyDown(Keyboard.LEFT)) player.x -= speed * dt;
		if (KeyboardTools.isKeyDown(Keyboard.D) || KeyboardTools.isKeyDown(Keyboard.RIGHT)) player.x += speed * dt;
		if (KeyboardTools.isKeyDown(Keyboard.W) || KeyboardTools.isKeyDown(Keyboard.UP)) player.y -= speed * dt;
		if (KeyboardTools.isKeyDown(Keyboard.S) || KeyboardTools.isKeyDown(Keyboard.DOWN)) player.y += speed * dt;
		if (player.x < 0) player.x = 0;
		if (player.y < 0) player.y = 0;
		if (player.x + player.width > stageWidth) player.x = stageWidth - player.width;
		if (player.y + player.height > stageHeight) player.y = stageHeight - player.height;
	}
}
```
- `KeyboardTools.isKeyDown` 是持续按下；`isKeyClick(key)` 是松开一次。按键常量在 `hx.events.Keyboard`。
- 如果同时监听了文本输入（`InputLabel`），焦点在输入框时按键事件会发给输入框，不影响轮询式用法。

## 3. 场景切换（SceneManager）

```haxe
import hx.display.Label;
import hx.display.Quad;
import hx.display.Scene;
import hx.display.Stage;
import hx.display.TextFormat;
import hx.events.MouseEvent;
import hx.utils.SceneManager;

class GameStage extends Stage {
	override function onStageInit():Void {
		super.onStageInit();
		SceneManager.getInstance().replaceScene(new MenuScene());
	}
}

class MenuScene extends Scene {
	override function onStageInit():Void {
		super.onStageInit();
		sceneBackground.data = 0x1b2230;
		sceneBackground.alpha = 1.0;

		var title = new Label("主菜单", new TextFormat(null, 48, 0xffffff));
		title.x = 200;
		title.y = 160;
		addChild(title);

		var start = new hx.display.Box();
		start.x = 200;
		start.y = 280;
		start.width = 240;
		start.height = 72;
		start.mouseClickEnabled = true;
		start.mouseChildren = false;
		start.background = new Quad(240, 72, 0x2f6fed);
		start.addChild(new Label("开始游戏", new TextFormat(null, 28, 0xffffff)));
		start.addEventListener(MouseEvent.CLICK, (_:MouseEvent) -> {
			SceneManager.getInstance().replaceScene(new PlayScene(), true); // true = 释放旧场景
		});
		addChild(start);
	}
}

class PlayScene extends Scene {
	override function onStageInit():Void {
		super.onStageInit();
		sceneBackground.data = 0x0f2a1f;
		sceneBackground.alpha = 1.0;
		var label = new Label("游戏中（按 Esc 返回）", new TextFormat(null, 36, 0xffffff));
		label.x = 200;
		label.y = 160;
		addChild(label);
	}
}
```
- 简单页面也可以用 `Stack`/`Box` 显隐切换，不必每次换 Scene；大场景才用 `SceneManager`。
- `replaceScene(new X(), true)` 会释放旧场景（`dispose`），不要让旧场景的计时器再引用已释放的控件。

## 4. 加载图片/音频/JSON 资源（Assets）

```haxe
import hx.assets.AssetObject;
import hx.assets.Assets;
import hx.display.Image;
import hx.display.Label;
import hx.display.Stage;
import hx.display.TextFormat;
import hx.ui.UIManager;

class GameStage extends Stage {
	var status:Label;

	override function onStageInit():Void {
		super.onStageInit();
		status = new Label("加载中...", new TextFormat(null, 28, 0xffffff));
		status.x = 40;
		status.y = 40;
		addChild(status);

		var assets = new Assets();
		assets.loadBitmapData("assets/hero.png");          // 项目里必须真实存在该文件
		assets.loadJson("assets/config/level1.json");
		assets.loadSound("assets/audio/click.mp3");
		assets.onProgress((p:Float) -> status.data = "加载中 " + Math.round(p * 100) + "%");
		assets.onComplete((result:AssetObject<Assets>) -> {
			UIManager.bindAssets(assets);                  // 注册到全局，new Image("hero") 才能按名取到
			var hero = new Image("hero");
			hero.x = 40;
			hero.y = 100;
			addChild(hero);
			status.data = "加载完成";
		});
		assets.onError((err) -> status.data = "加载失败，请检查 assets 路径");
		assets.start();
	}
}
```
- 资源名称 = 文件名去掉目录和扩展名（`assets/hero.png` → `"hero"`）；同名文件会冲突。
- 图片也可以直接 `new Image(UIManager.getBitmapData("hero"))`；没加载前 `UIManager.getBitmapData` 返回 null。
- 没有真实素材文件时不要走 `Assets`，用 `Quad`/`Graphics`/`Label` 画占位内容即可（模板就是这么做的）。

## 5. 列表（ListView / ArrayCollection）

```haxe
import hx.display.ArrayCollection;
import hx.display.Label;
import hx.display.ListView;
import hx.display.Stage;
import hx.events.Event;

class GameStage extends Stage {
	var list:ListView;

	override function onStageInit():Void {
		super.onStageInit();
		list = new ListView();
		list.x = 100;
		list.y = 100;
		list.width = 480;
		list.height = 520;
		list.backgroundColor = 0xe8edf4; // 默认项渲染器文字是黑色，配浅色背景
		list.backgroundAlpha = 1;
		list.data = new ArrayCollection(["选项一", "选项二", "选项三"]);
		list.addEventListener(Event.CHANGE, (_:Event) -> trace("选中索引", list.selectedIndex, "数据", list.selectedItem));
		addChild(list);
	}
}
```
- 默认 `ItemRenderer` 用黑色 `Label` 显示文本；深色列表请换自定义项渲染器（`ItemRenderer` 子类，设 `label.color`），或把列表背景设为浅色。
- 自定义项渲染器（`ItemRenderer` 子类）和虚拟布局（`VirtualVerticalLayout(itemHeight)` 等）见 `$ENGINE/doc/scroll-and-list.md` 与 `ListView.hx`；数据变了要 `list.updateAllData()`。

## 6. 定时器、存档、音效

```haxe
import hx.display.Label;
import hx.display.Stage;
import hx.display.TextFormat;
import hx.utils.SoundManager;
import hx.utils.Storage;
import hx.utils.Timer;

class GameStage extends Stage {
	var label:Label;
	var timerId:Int;

	override function onStageInit():Void {
		super.onStageInit();
		label = new Label("0", new TextFormat(null, 36, 0xffffff));
		label.x = 80;
		label.y = 80;
		addChild(label);

		// 存档（openfl 平台基于 SharedObject，键值可为数字/字符串/布尔等）
		var storage = new Storage();
		storage.setSaveId("mygame");
		var best:Int = storage.getKeyValue("best", 0);
		storage.setKeyValue("best", best + 1);

		// 定时器（由引擎每帧推进，不需要手动 update）
		Timer.getInstance().setTimeout(() -> label.data = "1 秒到", 1.0);
		var count = 0;
		timerId = Timer.getInstance().setInterval(() -> label.data = Std.string(++count), 0.5);

	}

	override function onRemoveToStage():Void {
		super.onRemoveToStage();
		Timer.getInstance().stop(timerId); // 页面销毁/移除时记得取消定时器
	}
}
```

### 音效（已验证）

`SoundManager.playEffect(id)` 按名称从 `UIManager.getSound(id)` 取音效，所以要先 `Assets.loadSound(path)` 加载并在完成回调里 `UIManager.bindAssets(assets)`：

```haxe
import hx.assets.AssetObject;
import hx.assets.Assets;
import hx.display.Stage;
import hx.ui.UIManager;
import hx.utils.SoundManager;

class AudioStage extends Stage {
	override function onStageInit():Void {
		super.onStageInit();
		var assets = new Assets();
		assets.loadSound("assets/audio/click.wav"); // 名称自动取 "click"；mp3/ogg/wav 均可
		assets.onComplete((result:AssetObject<Assets>) -> {
			UIManager.bindAssets(assets);
			SoundManager.getInstance().playEffect("click");                    // 播放已加载音效
			// SoundManager.getInstance().playEffectFromPath("assets/audio/click.wav"); // 也可以直接按路径播放
			// SoundManager.getInstance().playBGMSound("bgm");                  // 背景音乐，同样需先加载绑定
			trace("SOUND_PLAYED");
		});
		assets.onError((err) -> trace("SOUND_ERROR"));
		assets.start();
	}
}
```
- 上面这段在无头 Chrome（静音模式）里实测 `onComplete` 正常触发、`playEffect` 与 `playEffectFromPath` 不抛异常；真正的声音效果需要在自己机器上听。
- 也可以不用 `Assets` 直接 `SoundManager.getInstance().playEffectFromPath("assets/audio/click.mp3")`（内部按路径加载播放）。

## 7. 关键帧动画（TimelineAnimate）

XML 方式（放在界面任意容器里即可，协议详见 `$ENGINE/doc/timeline-animate-design.md`）：

```xml
<Box width="100%" height="100%">
	<Quad id="card" left="80" top="80" width="240" height="160" color="0x2f6fed"/>
	<timeline id="intro" version="1" fps="30" endFrame="30" auto="true" playTimes="1">
		<track target="card" property="x">
			<key frame="0" value="-240" tween="linear" ease="Quad.easeOut"/>
			<key frame="30" value="80"/>
		</track>
	</timeline>
</Box>
```

代码方式：

```haxe
import hx.display.Box;
import hx.display.Stage;
import hx.timeline.TimelineAnimate;
import hx.timeline.TimelineData;

class GameStage extends Stage {
	override function onStageInit():Void {
		super.onStageInit();
		var card = new Box();
		card.width = 240;
		card.height = 160;
		card.background = new hx.display.Quad(240, 160, 0x2f6fed);
		addChild(card);

		var data:TimelineData = {
			id: "pulse",
			fps: 30,
			endFrame: 15,
			playTimes: 3,
			yoyo: true,
			tracks: [{
				target: "this",
				property: "alpha",
				keys: [{frame: 0, value: 1.0, tween: "linear"}, {frame: 15, value: 0.3}]
			}]
		};
		var pulse = new TimelineAnimate(data, card); // 第二个参数为宿主容器，target "this" 指它
		pulse.play();
	}
}
```
- 可动画属性：`x y width height scaleX scaleY rotation alpha left right top bottom centerX centerY`。`ease` 白名单：`Linear.easeNone` 及 Quad/Cubic/Quart/Quint/Expo/Back/Bounce/Elastic/Sine 的 `easeIn/easeOut/easeInOut`。

## 8. 代码矢量绘图（Graphics）

```haxe
import hx.display.Graphics;
import hx.display.Stage;
import hx.geom.Point;

class GameStage extends Stage {
	override function onStageInit():Void {
		super.onStageInit();
		var g = new Graphics();
		g.beginFill(0x44e6d4);
		g.drawRect(0, 0, 120, 80);
		g.drawCircle(60, 130, 24);
		g.beginLineStyle(0xffcc00, 4);
		g.moveTo(10, 190);
		g.lineTo(110, 240);
		g.lineTo(200, 190);
		g.drawLines([new Point(10, 260), new Point(60, 300), new Point(110, 260)]);
		g.x = 100;
		g.y = 100;
		addChild(g);
	}
}
```
- 图形每帧按命令重新渲染；`Quad` 只画纯色矩形，`Graphics` 适合画圆、线、多边形、三角形（`drawTriangles(vertices, indices, uvs, alpha)`）。

## 9. 响应式：窗口缩放时重新布局

引擎会把设计分辨率按窗口等比缩放，一般不需要处理 `RESIZE`。如果确实要根据舞台实际尺寸做特殊布局，可监听 `Event.RESIZE`（在 `Stage` 上）：

```haxe
import hx.events.Event;

// 在 onStageInit 中：
addEventListener(Event.RESIZE, (_:Event) -> {
	// 用 stageWidth / stageHeight 重新计算位置
});
```
- 优先用锚点（XML 的 `left/right/centerX` 与 `AnchorLayoutData`）或 `width="100%"`/`height="100%"`，少写手算坐标。

## 10. 没有图片素材时：用 Python 生成 PNG 并引用（已验证）

`Quad`/`Graphics` 足够画方块、圆、线、多边形；想要带透明边缘的圆形/像素小人/渐变背景时，可以用 Python 标准库直接写 PNG（不需要 Pillow）：

```python
# 保存为 tools/make_assets.py 后运行：python3 tools/make_assets.py
import os, struct, zlib

def write_png(path, w, h, pixel):
    """pixel(x, y) -> (r, g, b, a)，a 为 0~255 透明度。"""
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            r, g, b, a = pixel(x, y)
            raw += bytes((r, g, b, a))
    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)
    png = (b"\x89PNG\r\n\x1a\n"
           + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
           + chunk(b"IEND", b""))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "wb").write(png)

# 64x64 圆形金币：外圈深金、内圈浅金，边缘 1 像素平滑透明
def coin(x, y):
    d = ((x - 31.5) ** 2 + (y - 31.5) ** 2) ** 0.5
    a = max(0.0, min(1.0, 28.0 - d + 0.5))
    color = (255, 209, 102) if d > 28.0 * 0.72 else (255, 236, 160)
    return color[0], color[1], color[2], int(255 * a)

write_png("assets/coin.png", 64, 64, coin)
```
生成后在 Haxe 或 XML 里引用（两种方式都实测可显示）：

```xml
<!-- XML：放在 UILoadScene 的布局里即可，UIAssets 会按 src 路径自动加载图片 -->
<Image id="coinIcon" left="340" top="190" width="72" height="72" src="assets/coin.png"/>
```
```haxe
// Haxe：先加载再绑定到 UIManager，再按名称创建
var assets = new Assets();
assets.loadBitmapData("assets/coin.png");
assets.onComplete((result) -> {
	UIManager.bindAssets(assets);
	var coin = new Image("coin");
	addChild(coin);
});
assets.start();
```
注意：
- 生成的文件必须在 `assets/` 目录下真实存在，路径与代码/XML 一致；修改后重新 `build.sh` 才会打进 `Export/html5/bin/assets`。
- 图片尺寸为像素；`width/height` 在 XML 或代码里可任意缩放显示。像素风图片可设 `smoothing="false"`（XML）或 `image.smoothing = false`。
- 透明边缘用 alpha 做 1 像素渐变即可得到平滑轮廓，无需额外库。
