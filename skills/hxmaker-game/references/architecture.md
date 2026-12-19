# 游戏架构建议（从模板到可玩）

目标：先做出能跑、能截图验证的最小可玩版本，再按规模演进；不要一开始过度设计。

## 按规模选结构

- **很小（一个玩法，< 500 行代码）**：全部写在 `GameStage` 里即可——`onStageInit()` 搭界面与节点，`onUpdate(dt)` 处理输入/逻辑/同步，参考 `recipes.md` 第 0、2 节和仓库 `examples/catch-game/Source/GameStage.hx`。
- **界面与规则分离的最小范例**：仓库 `examples/snake/`（`MainView` 管 XML 的 HUD 与开始/结束浮层，`GameStage` 管状态机与玩法逻辑，`Storage` 存最高分，点击/等待后可用 `trace` 断言状态流转）。
- **中小型（多个界面/回合/关卡）**：`GameStage` 只做壳，负责启动和切换；每个界面是一个 `UILoadScene`（XML 绑定）或 `Scene`；把规则、数值、生成器拆成不继承显示对象的普通 `game/*.hx` 类。
- **需要流程管理**：用 `hx.procedure.ProcedureManager`（`ProcedureBase` + `switchProcedure`）管理 启动→菜单→游戏中→结算 这类状态；它不依赖显示对象，引擎每帧自动 `update(dt)`。

推荐的中型目录：

```text
Source/
  Main.hx            入口：init(GameStage, 宽, 高)
  GameStage.hx       壳：页面/场景切换、总状态
  game/              纯逻辑：规则、数值、生成器（不 import 显示对象）
  ui/                XML 绑定的视图（UILoadScene + @:build(UIBuilder.build(...))）
  view/              可复用的显示封装（如 PlayerView extends Box）
assets/ui/*.xml      界面布局
assets/config/*.json 数值/关卡配置（可选）
```

## 状态机（最实用的一种写法）

```haxe
enum abstract GameState(String) {
	var Menu;
	var Playing;
	var GameOver;
}

// GameStage 中
var state:GameState = Menu;

override function onUpdate(dt:Float):Void {
	super.onUpdate(dt);
	switch (state) {
		case Menu: updateMenu(dt);
		case Playing: updatePlaying(dt);
		case GameOver: updateGameOver(dt);
	}
}

function setState(next:GameState):Void {
	state = next;
	menuLayer.visible = next == Menu;
	gameOverLayer.visible = next == GameOver;
	// 进入状态时初始化数据、重置计时器；离开时 stop 定时器等
}
```
- 菜单、暂停、结算面板可以各是一个 `UILoadScene` 子视图，按状态设置 `visible`；也可以直接写在同一个 XML 里靠 `visible` 切换（见 `ui-xml.md` 的 Stack 示例：需要多页切换时记得设 `currentId`）。
- 需要「备份原场景再返回」时才用 `SceneManager`；两三个界面用状态 + `visible` 更简单。

## 每帧更新顺序（固定下来，少踩坑）

1. **输入**：轮询 `KeyboardTools.isKeyDown(...)`，或事件里记录意图（`MouseEvent.CLICK` 设置布尔/回调）。
2. **逻辑**：用 `dt`（秒）推进时间、生成对象、计算位置、做碰撞、判断胜负。
3. **同步显示**：把数据写回 `x/y/visible`、`label.data`、`quad.data` 等。

约定：
- 位移 = `速度 * dt`；不要写“每帧移动固定像素”。
- 生成节奏用累加器：`spawnTimer += dt; if (spawnTimer >= interval) { spawnTimer = 0; ... }`（参考 catch-game）。
- 遍历并删除用倒序 `while (i-- > 0)` 或先收集再删，避免下标错乱。
- 碰撞先用 AABB：`ax + aw >= bx && ax <= bx + bw && ay + ah >= by && ay <= by + bh`。
- 数值集中成 `static inline var` 或 `assets/config/*.json`，不要散落在逻辑里；随机用 `Math.random()`（0~1）。

## 数据、存档与音效

- 存档：`var storage = new Storage(); storage.setSaveId("mygame");`，`getKeyValue(key, 默认值)` 永不为 null（缺失时返回默认值），`setKeyValue` 后立即写入。
- 音效：`Assets.loadSound("assets/audio/click.mp3")` 完成后 `UIManager.bindAssets(assets)`，再 `SoundManager.getInstance().playEffect("click")`（见 `api-quickref.md` 第 6、10 节与 pitfalls）。
- 没有美术素材时：用 `Quad`（纯色块）、`Graphics`（圆、线、多边形）、`Label`（文字）搭出可辨认的玩法；需要贴图时真实生成 PNG 放进 `assets/` 并用 `Image` 引用。

## 视图与逻辑解耦（中小型项目）

- 视图（XML 的 `MainView` 或 `view/*.hx`）只负责显示与发出意图：例如 `MainView` 在 `onLoaded()` 里给按钮绑定回调并调用传入的函数；不要把核心规则写进控件事件里。
- 逻辑层不引用 `Image/Label`，只维护数字与状态；`GameStage` 负责把逻辑结果同步到视图。
- 逻辑类可单独 `new` 并用 `update(dt)` 驱动，方便复用到不同场景/重新开始。

## 清理与常见泄漏

- 离开页面/重新开始时：`Timer.getInstance().stop(id)`；移除不再需要的 `Event` 监听；清空并 `remove()` 自己管理的节点数组。
- `SceneManager.replaceScene(new Scene(), true)` 会释放旧场景（`dispose`），之后不要再访问旧场景里的控件。
- 循环里不要反复 `new Label`/`new Quad`（如每帧更新分数只改 `label.data`，不要重建标签）。

## 让无头验证可断言

- 在关键节点 `trace(...)` 输出状态，例如 `trace("CAUGHT: score=" + score)`、`trace("GAME_OVER: score=" + score)`；`verify.sh` 输出的 `console` 数组里能直接检查。
- 用 `--wait` 等到资源加载/动画结束；`--click X,Y` 验证按钮；`--hold KeyD:600` 验证键盘控制。
- 最终仍要 **Read 查看截图**：文字是否清晰、有没有重叠/被裁剪、目标位置是否正确。
