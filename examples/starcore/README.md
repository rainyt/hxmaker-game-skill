# 星核幸存者（完整示例游戏）

一个「较为完整」的俯视角幸存者类小游戏：有完整的菜单 → 游戏 → 升级三选一 → 暂停 → 结算 → 重开/回菜单流程，4 种敌人、8 种可叠加 3~5 级的强化、存活时间/击杀/等级成长、最高纪录存档、音效与静音开关、粒子/飘字/震屏/受击闪白等反馈。

所有画面都由 `Quad` / `Graphics` / `Label` 与 `assets/audio` 里 5 个程序生成的短音效（Python 标准库生成 WAV）构成，**不依赖任何外部美术素材**，也不依赖第三方库。

| 主菜单 | 游戏中 |
| --- | --- |
| ![menu](preview-menu.png) | ![play](preview-play.png) |
| 升级三选一 | 结算 |
| ![levelup](preview-levelup.png) | ![over](preview-over.png) |

## 玩法

- **操作**：`WASD` / 方向键移动；炮台自动瞄准最近的敌人并开火；`空格` 冲刺（短暂无敌，带冷却，HUD 左下角显示状态）；`Esc` / `P` 暂停/继续；升级时点击卡片或按 `1` `2` `3` 选择；结算时点击按钮或按 `R` 重开。
- **敌人**：游荡者（橙色方块，均衡）、疾风虫（黄色菱形，血少速度快、成群刷新）、重甲（灰色大方块，血厚速慢）、精英（紫色大菱形，每 40 秒一只，出现时屏幕上方提示「精英来袭！」，击杀有额外奖励与回复心）。
- **成长**：击杀掉落经验（蓝色菱形，进入吸取范围后快速飞来，范围外缓慢飘向玩家）；升级时暂停并三选一：火力强化、连射装置、双联炮管、穿甲弹、轻量装甲、疾步引擎、磁力核心、弹射冲刺，各有等级上限；血少时击杀有概率掉落回复心（粉色）。
- **存档**：`Storage`（saveId `hxmaker-starcore`）保存最佳存活时间、最佳击杀数与音效开关；重开浏览器后仍在。
- **状态**：`Menu / Playing / LevelUp / Paused / GameOver`，见 `Source/game/GameTypes.hx`。

## 结构（界面与玩法分离）

```text
examples/starcore/
  project.xml                  窗口 1280x720、资源映射 assets
  assets/ui/main.xml           HUD、主菜单、升级三选一（3 张卡）、暂停、结算
  assets/audio/*.wav           click / shoot / hurt / dash / levelup（程序生成）
  Source/Main.hx               入口，设计分辨率 1280x720
  Source/GameStage.hx          状态机、输入、生成、碰撞、拾取、升级、对象池、音效、存档
  Source/game/GameConfig.hx    全部数值与强化定义（改这里调整难度/内容）
  Source/game/GameTypes.hx     GameState / EnemyKind 枚举与 Enemy/Bullet/Gem/Upgrade 等类型
  Source/game/Player.hx        玩家数值与移动（纯数据，不引用显示对象）
  Source/game/Fx.hx            粒子、飘字、屏幕震动（节点全部池化复用）
  Source/ui/MainView.hx        XML 绑定视图：只负责显示与发出意图回调，含 HUD 文本缓存
  verify-scenario.txt          主流程无头验证步骤
  verify-scenario-gameover.txt 死亡/重开/返回菜单验证步骤
```

几个值得借鉴的做法：

- **图层顺序**：背景 → 网格 → 敌人/子弹/经验 → 玩家 → 粒子 → 飘字 → 界面。玩家放在实体层之上，被敌人包围时也不会被盖住；界面最后添加，永远盖在玩法之上。
- **对象池**：敌人、子弹、经验、粒子、飘字节点全部复用（`acquireQuad/releaseQuad`、`Fx` 内部池），运行中不反复 `new`；HUD 文本/颜色只在变化时才赋值。
- **子步模拟**：`onUpdate` 把一帧按不超过 1/60 秒拆成子步推进，帧率波动与调试倍速下移动/碰撞结果一致；反馈特效按帧更新。
- **调试开关**（仅 HTML5，URL 查询串）：`?speed=3` 模拟倍速（0.25~8）、`?hp=20` 初始生命、`?nolevel=1` 关闭升级暂停（便于测结算/重开流程）。它们只改变初始值/时间倍率，不绕过任何游戏逻辑。
- **可断言的 trace**：`STARCORE_START`、`STARCORE_LEVEL_UP: 等级`、`STARCORE_UPGRADE: 强化 Lv.N`、`STARCORE_PAUSED / RESUMED`、`STARCORE_DASH`、`STARCORE_ELITE_SPAWN: n`、`STARCORE_HEAL`、`STARCORE_GAME_OVER: time= kills= level=`、`STARCORE_MENU`、`STARCORE_SOUND: on/off`。
- **键盘**：移动用 `KeyboardTools.isKeyDown` 轮询；冲刺/暂停/选卡/重开等离散按键监听 `Hxmaker.topView` 的 `KeyboardEvent.KEY_DOWN`（即使焦点在点过的按钮上也能收到），并忽略 0.25 秒内的按键重复。

## 构建与无头验证

```bash
S=../../skills/hxmaker-game/scripts

# 编译（产物在 Export/html5/bin）
bash "$S/build.sh" .

# 主流程场景：开始 → 击杀/拾取 → 升级三选一 → 选卡 → 暂停 → 继续 → 冲刺
# ?speed=3 加速模拟，让升级在十几秒内稳定出现
bash "$S/verify.sh" . --query "?speed=3" --steps-file verify-scenario.txt --out shots/last.png

# 结算流程场景：开始 → 死亡 → 结算 → 重开 → 暂停 → 返回主菜单
bash "$S/verify.sh" . --query "?speed=4&hp=10&nolevel=1" --steps-file verify-scenario-gameover.txt --out shots/last.png
```

两个场景都要求输出的 `ok` 为 `true`、`exceptions` 与 `failedRequests` 为空、`expects` 全部通过，并人工查看 `shots/` 下截图的画面（菜单、游戏中、升级卡片、暂停、结算、重开、返回菜单）。仓库的 `tools/selftest.sh` 已包含这两条场景。

## 可以继续扩展的方向（给 AI 的下一次迭代）

- 新敌人/精英行为（横穿弹幕、分裂、冲锋预警） → 在 `GameConfig` 加数值、`EnemyKind` 加分支、`spawnEnemy/pickEnemyKind` 加选择。
- 新强化（护盾、暴击、回旋镖、燃烧） → 在 `GameConfig.upgrades()` 里加一个 `UpgradeDef` 即可出现在三选一里（必要时在 `Player` 加字段并在射击/受伤逻辑里生效）。
- 新掉落（炸弹、磁铁、减速场）与连击/分数系统。
- 更多音效/背景音乐（放入 `assets/audio` 并在 `setupAudio` 里 `loadSound`）。
