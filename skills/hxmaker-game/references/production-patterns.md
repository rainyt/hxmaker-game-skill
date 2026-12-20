# 完整游戏常用系统写法（均来自可运行示例的实测写法）

下面的骨架都取自仓库 `examples/starcore/`（星核幸存者）与 `examples/snake/`，已通过编译与无头场景验证。做完整游戏时直接按这些结构改写，能少踩很多坑。

## 1. 状态机与主循环（`examples/starcore/Source/GameStage.hx`）

```haxe
enum abstract GameState(String) { var Menu; var Playing; var LevelUp; var Paused; var GameOver; }

override function onUpdate(dt:Float):Void {
	super.onUpdate(dt);
	if (state == GameState.Playing) {
		// 子步模拟：一帧拆成 ≤1/60 秒的步，帧率波动/调试倍速下碰撞结果一致
		var total = Math.min(dt, 0.05) * speedMul;
		var steps:Int = Std.int(Math.max(1, Math.ceil(total / (1 / 60))));
		var stepDt = total / steps;
		for (i in 0...steps) {
			if (state != GameState.Playing) break;
			updatePlaying(stepDt); // 玩家 → 瞄准开火 → 敌人 → 子弹 → 经验 → 升级判定
		}
		fx.update(total);
	} else if (state == GameState.GameOver) {
		fx.update(Math.min(dt, 0.05));
	}
	if (state == GameState.Playing || state == GameState.Paused || state == GameState.LevelUp) refreshHud();
}
```
- 暂停/升级/结算时**不推进**任何游戏逻辑与粒子，世界自然冻结。
- `updatePlaying` 里每一步之后检查 `if (state != GameState.Playing) return;`（玩家死亡后立刻停）。

## 2. XML 浮层界面 + 回调（`examples/starcore/Source/ui/MainView.hx`）

- 根 `<Box width="100%" height="100%">` 下放五个全屏层：`hudLayer`、`menuLayer`、`levelUpLayer`（默认 `visible="false"`）、`pauseLayer`、`overLayer`；最后添加的层在最上面。
- `UILoadScene` 异步加载：**先接回调再 `addChild(view)`**；界面就绪后由 MainView 调 `onUiReady`，GameStage 在这个回调里做第一次状态同步（此时控件才存在）。
- MainView 只暴露方法（`setHud`、`showPlaying`、`showPaused`、`showLevelUp`、`showGameOver`、`showMenu`）+ 回调（`onStartPressed`、`onUpgradeSelected(index)` 等），不写规则。
- XML 解析器**不支持** `mouseClickEnabled`、`wordWrap`、`onClick` 等属性：可点击的卡片是 `<Box id="card0">`，在 `onLoaded()` 里补 `card.mouseClickEnabled = true; card.mouseChildren = false; card.addEventListener(MouseEvent.CLICK, ...)`；需要换行的 `Label` 在代码里设 `wordWrap = true`。
- 状态显示用整层 `visible` 切换，不需要移出舞台。

## 3. HUD 缓存与进度条（避免每帧重建文本）

```haxe
var hpText = "生命 " + Math.ceil(Math.max(0, hp)) + " / " + Math.round(maxHp);
if (hpText != lastHpText) { lastHpText = hpText; hpLabel.data = hpText; } // 文本没变就不赋值
hpFill.width = Math.max(0.01, 256 * Math.max(0, Math.min(1, hp / maxHp))); // 进度条就是改 Quad 宽度
```
- 只缓存变化的 Label（文本/颜色），颜色变化也一样先比较再设。
- HUD 用 `x/y` 绝对坐标摆放在屏幕边缘，中间留给玩法；血条/经验条用“底槽 Quad + 填充 Quad 改 `width`”。

## 4. 对象池（敌人、子弹、经验、粒子）

```haxe
function acquireQuad(pool:Array<Quad>, layer:Sprite):Quad {
	var node:Quad;
	if (pool.length > 0) node = pool.pop();
	else {
		node = new Quad(4, 4, 0xffffff);
		node.originX = 0.5; node.originY = 0.5; // 锚点居中，便于按中心定位与旋转 45°
		layer.addChild(node);
	}
	node.visible = true;
	return node;
}
function releaseQuad(pool:Array<Quad>, node:Quad):Void { node.visible = false; pool.push(node); }
```
- 节点创建后常驻图层，用 `visible` 开关；释放时回池。删除数据用倒序 `while (i >= 0) { ... splice; i--; }` 或标记 `alive=false` 后统一回收。
- 子弹穿透时用 `lastHit` 记录上一次命中的敌人，避免同一颗子弹在重叠帧重复伤害同一目标。

## 5. 图层顺序（玩家不被盖住）

`worldLayer`（跟着屏幕震动）内顺序：网格 Graphics → `entityLayer`（敌人/子弹/经验池）→ `playerNode` → `fxLayer`（粒子）；`fxTextLayer`（飘字）在世界之上不震动；`view`（界面）最后添加。玩家冲刺残影/受击粒子放在 `fxLayer`，血条在界面层，互不遮挡。

## 6. 反馈层（Juice）：`examples/starcore/Source/game/Fx.hx`

- `burst(x, y, color, count, power, size)` 死亡/受伤迸发粒子；`trail(x, y, color)` 冲刺残影；`floatText(x, y, text, color, fontSize)` 飘字（向上飘并淡出）；`addShake(amount)` 屏幕震动（在 `Fx.update` 里衰减并写 `worldLayer.x/y`，归零对齐）。
- 受击闪白：敌人结构体带 `flash:Float`，命中置 `0.08`，每帧衰减，同步节点 `node.data = flash > 0 ? 0xffffff : color`。
- 无敌闪烁：`playerNode.alpha = (invuln > 0 && dashRemain <= 0 && Std.int(elapsed * 22) % 2 == 0) ? 0.35 : 1`。
- 粒子/飘字节点全部池化；`Fx.reset()` 在重开/回菜单时回收并归零震动。

## 7. 数据驱动的敌人、强化与拾取（`GameConfig.hx` + `GameTypes.hx`）

- `GameConfig.upgrades()` 返回 `Array<UpgradeDef>`：`{ id, name, desc, maxLevel, apply: (p:Player) -> ... }`；升级只改 `Player` 的数值，HUD/射击自动生效。
- `pickCards()`：过滤未满级 → Fisher-Yates 洗牌 → 取前 3；不足 3 张用兜底强化（如“紧急维修”）补足；升级选中后 `upgradeLevels.set(id, taken + 1)`，若经验仍够下一级则立刻再次弹出三选一。
- 敌人定义用 `switch (kind)` 给基础属性，再统一乘 `hpScale(time, eliteCount)` 与随机速度扰动；群组敌人共用边缘刷新点再散开。
- 经验/心：掉落散射 → 范围内快速飞向玩家、范围外缓慢飘向玩家（避免远处击杀永远捡不到）；拾取用距离判定。
- 第一个掉落或第一只敌人可以刻意放在易得位置做新手引导。

## 8. 离散按键与连续移动

```haxe
// 连续移动：每帧轮询（WASD/方向键）
var dx = (KeyboardTools.isKeyDown(Keyboard.D) || KeyboardTools.isKeyDown(Keyboard.RIGHT) ? 1 : 0)
	- (KeyboardTools.isKeyDown(Keyboard.A) || KeyboardTools.isKeyDown(Keyboard.LEFT) ? 1 : 0);

// 离散动作（冲刺、暂停、选卡、重开）：监听全局舞台的 KEY_DOWN，并做 0.25 秒去重防按住连发
Hxmaker.topView.addEventListener(KeyboardEvent.KEY_DOWN, (e:KeyboardEvent) -> onKeyDown(e));
function onKeyDown(e:KeyboardEvent):Void {
	var now = Timer.stamp();
	if (e.keyCode == lastDiscreteCode && now - lastDiscreteAt < 0.25) return;
	lastDiscreteCode = e.keyCode; lastDiscreteAt = now;
	if (e.keyCode == Keyboard.SPACE) tryDash();
	else if (e.keyCode == Keyboard.ESCAPE || e.keyCode == Keyboard.P) togglePause();
	else if (e.keyCode == Keyboard.R && state == GameState.GameOver) startGame();
}
```
- 原因：键盘事件派发给“焦点对象所属舞台”的焦点对象（点过的按钮可能持有焦点）；监听 `Hxmaker.topView` 在焦点属于本舞台的任意控件时都能收到事件。
- 冲刺方向：优先取当前移动输入，没按方向键时沿瞄准方向。

## 9. 音效加载与静音开关（实测写法）

```haxe
var assets = new Assets();
for (name in ["click", "shoot", "hurt", "dash", "levelup"]) assets.loadSound("assets/audio/" + name + ".wav");
assets.onComplete((result:AssetObject<Assets>) -> {
	UIManager.bindAssets(assets);
	audioReady = true;
	applySoundSetting(); // SoundManager.getInstance().setEffectEnable(soundOn) / setMusicEnable(soundOn)
});
assets.onError((err) -> trace("XXX_AUDIO_ERROR"));
assets.start();

function playSound(id:String):Void {
	if (!soundOn || !audioReady) return; // 资源没加载完就静默跳过，不能阻止开局
	SoundManager.getInstance().playEffect(id);
}
```
- 音效文件可以用 Python 标准库 `wave` 现场生成（短正弦/扫频 + 指数衰减包络，振幅 3000 左右即可，见 `examples/starcore` 的生成脚本思路）。
- 静音开关持久化到 `Storage`，并同步按钮文字（`音效：开/关`）。

## 10. 存档与设置（Storage）

```haxe
storage = new Storage();
storage.setSaveId("my-awesome-game"); // 每个游戏独立的 saveId
bestTime = storage.getKeyValue("bestTime", 0); // 第二个参数是缺省值
soundOn = storage.getKeyValue("sound", true) == true;
// 结算时写回：
storage.setKeyValue("bestTime", bestTime);
```
- 存档字段改变时更新菜单/结算上显示的历史最佳；不要用 `null` 当缺省值。

## 11. 调试开关与场景测试钩子

```haxe
#if (js && html5)
function readQueryNumber(key:String, fallback:Float):Float {
	try {
		var search = js.Browser.window.location.search;
		if (search == null || search.length < 2) return fallback;
		for (part in search.substr(1).split("&")) {
			var kv = part.split("=");
			if (kv.length >= 2 && kv[0] == key) {
				var v = Std.parseFloat(kv[1]);
				if (Math.isFinite(v)) return v;
			}
		}
	} catch (e:Dynamic) {}
	return fallback;
}
#end
// onStageInit: speedMul = clamp(readQueryNumber("speed", 1)); initialHp = readQueryNumber("hp", 100); noLevelUp = readQueryNumber("nolevel", 0) != 0;
```
- 只在 `#if (js && html5)` 里读浏览器地址，非 HTML5 目标自动用默认值。
- 配合 `verify.sh --query "?speed=3" --steps-file verify-scenario.txt`：倍速加速模拟、低血量快速到结算、`nolevel` 跳过升级暂停，让完整流程的自动化验证稳定可在十几秒内跑完。

## 12. 场景脚本写法（`verify-scenario.txt`）

```text
# 每行一步；# 开头是注释；完整示例见 examples/starcore/verify-scenario.txt
wait:500            # 等界面加载完成
click:640,512       # 设计坐标 = 窗口 1280x720 时的 CSS 像素（缩放比不同要乘比例）
wait:600
expect:STARCORE_START   # 断言 console 里已出现该 trace
wait:1500
shot:shots/play.png     # 截图（目录不存在会自动创建）
waitFor:STARCORE_LEVEL_UP:12000  # 最多等 12 秒直到出现该 trace
wait:300
shot:shots/levelup.png
click:640,386
wait:800
expect:STARCORE_UPGRADE
hold:Escape:80     # 按住 80ms 再松开，触发一次离散按键
wait:400
expect:STARCORE_PAUSED
```
- 先 `wait` 一小段时间再 `expect`，给 console 事件到达留时间；异步事件用 `waitFor`。
- 主流程与结算流程分开两份脚本；同时把场景写进示例 README，并在仓库 `tools/selftest.sh` 中执行。
