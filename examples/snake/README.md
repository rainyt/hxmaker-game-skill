# 贪吃蛇（示例游戏）

一个完整的贪吃蛇小游戏，演示「XML 界面层 + Haxe 玩法逻辑」的配合（已编译并用无头 Chrome 验证开始、进行中、游戏结束三个状态）：

- `assets/ui/main.xml`：HUD（标题、得分、最高分、操作提示、暂停提示），开始界面浮层 `startLayer`，游戏结束浮层 `gameOverLayer`（初始 `visible="false"`）。
- `Source/ui/MainView.hx`：`UILoadScene` + `@:build(UIBuilder.build("assets/ui/main.xml"))`。在 `onLoaded()` 里给「开始游戏」「重新开始」按钮绑定回调；对外提供 `setHud(score, high)`、`showPlaying()`、`setPaused(bool)`、`showGameOver(...)`，并用 `isLoaded` 防止加载完成前访问控件。
- `Source/GameStage.hx`：玩法全部在逻辑层。20×12 网格（每格 40px），蛇每 0.14 秒前进一格，吃到金币 +10 分并逐渐加速；方向键 / WASD 转向（禁止 180° 掉头），空格暂停，R 重开；撞墙或撞到自己结束；最高分用 `Storage` 存到本地。游戏节点放在调用 `addChild(view)` 之前（单独的 `playLayer`），这样 HUD 和菜单浮层永远盖在蛇与食物上面。
- 关键节点 `trace` 输出 `SNAKE_START`、`SNAKE_EAT: 分数`、`SNAKE_PAUSED`、`SNAKE_GAME_OVER: 分数`，便于无头验证时在 `console` 里断言。

| 开始界面 | 游戏中（吃到第一个金币，得分 10） | 游戏结束 |
| --- | --- | --- |
| ![menu](preview-menu.png) | ![play](preview-play.png) | ![over](preview-over.png) |

## 构建与无头验证

设计分辨率 1280×720、窗口 1280×720，点击坐标 = 设计坐标。开始按钮中心在 (640, 454)。

```bash
S=~/.claude/skills/hxmaker-game/scripts
bash "$S/build.sh" .

# 开始界面
bash "$S/verify.sh" . --out shot-menu.png --wait 900

# 点击「开始游戏」，等 800ms：蛇向前吃到一个金币，得分 10（console 里有 SNAKE_START、SNAKE_EAT: 10）
bash "$S/verify.sh" . --out shot-play.png --wait 200 --click 640,454 --click-wait 800

# 点击开始后等 2600ms：蛇撞墙，出现游戏结束浮层（console 里有 SNAKE_GAME_OVER: 10）
bash "$S/verify.sh" . --out shot-over.png --wait 200 --click 640,454 --click-wait 2600
```
三个状态的验证输出均为 `ok: true`、`exceptions: []`、`failedRequests: []`。
