# 接金币（示例小游戏）

只使用 `Quad` 与 `Label`、不依赖任何图片素材的完整小游戏，用来演示本技能推荐的写法：

- `Source/Main.hx`：入口，设计分辨率 1280×720。
- `Source/GameStage.hx`：主舞台。
  - `onStageInit()` 搭建背景、标题、得分/生命 HUD、玩家篮子、说明文字与游戏结束浮层；
  - `onUpdate(dt)` 里轮询键盘（`KeyboardTools.isKeyDown(Keyboard.A/D/LEFT/RIGHT)`）移动篮子，按时间间隔生成金币，用 AABB 做碰撞与漏接判定，得分越高金币越快；
  - 监听 `KeyboardEvent.KEY_DOWN`，游戏结束后按 `R` 重开。
- 运行中 `trace` 输出 `CAUGHT: score=N`、`MISS: lives=N`、`GAME_OVER: score=N`，可在无头验证的 `console` 里看到。

![preview](preview.png)

## 构建与无头验证

```bash
S=~/.claude/skills/hxmaker-game/scripts
bash "$S/build.sh" .                         # 产物在 Export/html5/bin
bash "$S/verify.sh" . --out shot.png --wait 2600 --hold KeyD:800
```
验证结果：编译成功；无头运行时 `ok: true`、`exceptions` 为空、`failedRequests` 为空；截图里能看到下落中的金币、玩家篮子与 HUD。
