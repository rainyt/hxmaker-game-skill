package;

import game.Fx;
import game.GameConfig;
import game.GameTypes.Bullet;
import game.GameTypes.Enemy;
import game.GameTypes.EnemyKind;
import game.GameTypes.GameState;
import game.GameTypes.Gem;
import game.GameTypes.UpgradeCard;
import game.GameTypes.UpgradeDef;
import game.Player;
import haxe.Timer;
import hx.assets.AssetObject;
import hx.assets.Assets;
import hx.core.Hxmaker;
import hx.display.Graphics;
import hx.display.Quad;
import hx.display.Sprite;
import hx.display.Stage;
import hx.events.Keyboard;
import hx.events.KeyboardEvent;
import hx.ui.UIManager;
import hx.utils.KeyboardTools;
import hx.utils.SoundManager;
import hx.utils.Storage;
import ui.MainView;

/**
 * 星核幸存者：俯视角自动开火生存游戏。
 * 职责：状态机（菜单/游戏/升级/暂停/结算）、输入、实体生成与碰撞、渲染同步、音效与存档；
 * 数值与升级定义在 game/GameConfig，界面在 ui/MainView + assets/ui/main.xml，反馈特效在 game/Fx。
 * 调试参数（HTML5，URL 查询串）：?speed=3 模拟倍速（0.25~8），?hp=20 初始生命（便于测试快速结算）。
 */
class GameStage extends Stage {
	// ---------- 节点与图层 ----------
	var view:MainView;
	var worldLayer:Sprite; // 会被屏幕震动带动的世界图层（网格、敌人/子弹/经验、玩家、粒子）
	var entityLayer:Sprite; // 敌人、子弹、经验节点层（在玩家下面）
	var fxLayer:Sprite; // 粒子层（在玩家上面）
	var fxTextLayer:Sprite; // 飘字层（不跟着震动，在世界之上、界面之下）
	var fx:Fx;
	var playerNode:Sprite;

	// ---------- 对象池 ----------
	var enemyPool:Array<Quad> = [];
	var bulletPool:Array<Quad> = [];
	var gemPool:Array<Quad> = [];
	var enemies:Array<Enemy> = [];
	var bullets:Array<Bullet> = [];
	var gems:Array<Gem> = [];

	// ---------- 游戏数据 ----------
	var player:Player = new Player();
	var state:GameState = GameState.Menu;
	var elapsed:Float = 0;
	var kills:Int = 0;
	var level:Int = 1;
	var xp:Int = 0;
	var xpNeed:Int = GameConfig.XP_FIRST;
	var spawnTimer:Float = 0.6;
	var nextEliteAt:Float = GameConfig.ELITE_FIRST;
	var eliteCount:Int = 0;
	var eliteAlive:Bool = false;
	var upgradeDefs:Array<UpgradeDef> = [];
	var upgradeLevels:Map<String, Int> = new Map();
	var currentCards:Array<UpgradeDef> = [];
	var currentCardViews:Array<UpgradeCard> = [];
	var bestTime:Float = 0;
	var bestKills:Int = 0;
	var soundOn:Bool = true;
	var audioReady:Bool = false;
	var storage:Storage;
	var lastDiscreteCode:Int = -1;
	var lastDiscreteAt:Float = -10;

	// 调试参数
	var speedMul:Float = 1;
	var initialHp:Float = GameConfig.PLAYER_HP;
	var noLevelUp:Bool = false; // 调试用：?nolevel=1 关闭升级暂停，便于测试结算/重开流程

	override function onStageInit():Void {
		super.onStageInit();
		#if (js && html5)
		speedMul = Math.max(0.25, Math.min(8, readQueryNumber("speed", 1)));
		var hpParam = readQueryNumber("hp", GameConfig.PLAYER_HP);
		if (hpParam > 0) initialHp = hpParam;
		noLevelUp = readQueryNumber("nolevel", 0) != 0;
		#end

		upgradeDefs = GameConfig.upgrades();

		storage = new Storage();
		storage.setSaveId("hxmaker-starcore");
		bestTime = storage.getKeyValue("bestTime", 0);
		bestKills = storage.getKeyValue("bestKills", 0);
		soundOn = storage.getKeyValue("sound", true) == true;

		// 背景与外层
		addChild(new Quad(stageWidth, stageHeight, 0x0a0e17));
		worldLayer = new Sprite();
		addChild(worldLayer);
		buildGrid();

		// 图层顺序：网格 → 敌人/子弹/经验 → 玩家 → 粒子，保证玩家永远看得见
		entityLayer = new Sprite();
		worldLayer.addChild(entityLayer);
		buildPlayerNode();
		fxLayer = new Sprite();
		worldLayer.addChild(fxLayer);
		worldLayer.visible = false;
		playerNode.visible = false;

		fxTextLayer = new Sprite();
		addChild(fxTextLayer);
		fxTextLayer.visible = false;
		fx = new Fx(worldLayer, fxLayer, fxTextLayer);

		// 界面层（最后添加，永远盖在玩法之上）
		view = new MainView();
		view.onUiReady = () -> syncUiOnReady();
		view.onStartPressed = () -> {
			playSound("click");
			startGame();
		};
		view.onRetryPressed = () -> {
			playSound("click");
			startGame();
		};
		view.onMenuPressed = () -> {
			playSound("click");
			goToMenu();
		};
		view.onResumePressed = () -> {
			playSound("click");
			togglePause();
		};
		view.onSoundTogglePressed = () -> toggleSound();
		view.onUpgradeSelected = (index:Int) -> chooseUpgrade(index);
		addChild(view);

		// 键盘事件发给当前焦点对象（点击过的控件）所属舞台；监听全局舞台，保证焦点在界面按钮上时也能收到离散按键
		Hxmaker.topView.addEventListener(KeyboardEvent.KEY_DOWN, (e:KeyboardEvent) -> onKeyDown(e));

		setupAudio();
	}

	// ======================= 初始化辅助 =======================

	function buildGrid():Void {
		// 场地网格线：用 Graphics 一次画完，之后每帧合批渲染
		var grid = new Graphics();
		grid.beginLineStyle(0x141d2f, 1);
		var step = 80.0;
		var x = 0.0;
		while (x <= GameConfig.WIDTH) {
			grid.moveTo(x, 0);
			grid.lineTo(x, GameConfig.HEIGHT);
			x += step;
		}
		var y = 0.0;
		while (y <= GameConfig.HEIGHT) {
			grid.moveTo(0, y);
			grid.lineTo(GameConfig.WIDTH, y);
			y += step;
		}
		worldLayer.addChild(grid);
	}

	function buildPlayerNode():Void {
		playerNode = new Sprite();
		var body = new Graphics();
		body.beginFill(GameConfig.COLOR_PLAYER);
		body.drawCircle(0, 0, 16);
		playerNode.addChild(body);
		var barrel = new Quad(22, 6, 0xe8fffb);
		barrel.x = 6;
		barrel.y = -3;
		playerNode.addChild(barrel);
		worldLayer.addChild(playerNode);
	}

	function setupAudio():Void {
		var assets = new Assets();
		for (name in ["click", "shoot", "hurt", "dash", "levelup"]) {
			assets.loadSound("assets/audio/" + name + ".wav");
		}
		assets.onComplete((result:AssetObject<Assets>) -> {
			UIManager.bindAssets(assets);
			audioReady = true;
			applySoundSetting();
		});
		assets.onError((err) -> trace("STARCORE_AUDIO_ERROR"));
		assets.start();
	}

	function syncUiOnReady():Void {
		// 界面构建完成后做第一次同步（在此之前控件还不存在）
		view.showMenu(bestTime, bestKills, soundOn);
		if (state == GameState.Playing) view.showPlaying();
		if (state == GameState.Paused) view.showPaused(true);
		if (state == GameState.LevelUp) view.showLevelUp(currentCardViews);
		if (state == GameState.GameOver) view.showGameOver(elapsed, kills, level, false, bestTime, bestKills);
	}

	// ======================= 流程控制 =======================

	function startGame():Void {
		resetWorld();
		player.reset(initialHp);
		elapsed = 0;
		kills = 0;
		level = 1;
		xp = 0;
		xpNeed = noLevelUp ? 999999999 : GameConfig.XP_FIRST;
		spawnTimer = 0.6;
		nextEliteAt = GameConfig.ELITE_FIRST;
		eliteCount = 0;
		eliteAlive = false;
		upgradeLevels = new Map();
		currentCards = [];
		currentCardViews = [];

		state = GameState.Playing;
		worldLayer.visible = true;
		playerNode.visible = true;
		fxTextLayer.visible = true;
		playerNode.x = player.x;
		playerNode.y = player.y;
		playerNode.rotation = 0;
		playerNode.alpha = 1;

		view.hideLevelUp();
		view.showPlaying();
		view.setEliteWarning(false);
		trace("STARCORE_START");
	}

	function goToMenu():Void {
		state = GameState.Menu;
		resetWorld();
		worldLayer.visible = false;
		playerNode.visible = false;
		fxTextLayer.visible = false;
		view.hideLevelUp();
		view.showMenu(bestTime, bestKills, soundOn);
		trace("STARCORE_MENU");
	}

	function togglePause():Void {
		if (state == GameState.Playing) {
			state = GameState.Paused;
			view.showPaused(true);
			trace("STARCORE_PAUSED");
		} else if (state == GameState.Paused) {
			state = GameState.Playing;
			view.showPaused(false);
			trace("STARCORE_RESUMED");
		}
	}

	function gameOver():Void {
		state = GameState.GameOver;
		var newRecord = elapsed > bestTime;
		if (elapsed > bestTime) bestTime = elapsed;
		if (kills > bestKills) bestKills = kills;
		storage.setKeyValue("bestTime", bestTime);
		storage.setKeyValue("bestKills", bestKills);

		fx.addShake(12);
		fx.burst(player.x, player.y, GameConfig.COLOR_PLAYER, 26, 340, 9);
		playSound("hurt");
		playerNode.visible = false;
		view.showGameOver(elapsed, kills, level, newRecord, bestTime, bestKills);
		trace("STARCORE_GAME_OVER: time=" + (Std.int(elapsed * 10) / 10) + " kills=" + kills + " level=" + level);
	}

	function resetWorld():Void {
		for (e in enemies) releaseQuad(enemyPool, e.node);
		enemies = [];
		for (b in bullets) releaseQuad(bulletPool, b.node);
		bullets = [];
		for (g in gems) releaseQuad(gemPool, g.node);
		gems = [];
		if (fx != null) fx.reset();
		eliteAlive = false;
	}

	function toggleSound():Void {
		soundOn = !soundOn;
		storage.setKeyValue("sound", soundOn);
		applySoundSetting();
		view.setSoundLabel(soundOn);
		trace("STARCORE_SOUND: " + (soundOn ? "on" : "off"));
		if (soundOn) playSound("click");
	}

	function applySoundSetting():Void {
		SoundManager.getInstance().setEffectEnable(soundOn);
		SoundManager.getInstance().setMusicEnable(soundOn);
	}

	function playSound(id:String):Void {
		if (!soundOn || !audioReady) return;
		SoundManager.getInstance().playEffect(id);
	}

	// ======================= 每帧更新 =======================

	override function onUpdate(dt:Float):Void {
		super.onUpdate(dt);
		if (state == GameState.Playing) {
			// 把一帧拆成不超过 1/60 秒的子步：不同帧率与调试倍速下，移动/碰撞结果一致
			var total = Math.min(dt, 0.05) * speedMul;
			var steps:Int = Std.int(Math.max(1, Math.ceil(total / (1 / 60))));
			var stepDt = total / steps;
			for (i in 0...steps) {
				if (state != GameState.Playing) break;
				updatePlaying(stepDt);
			}
			if (state == GameState.Playing || state == GameState.GameOver) fx.update(total);
			if (state == GameState.GameOver) {
				// 死亡后世界静止，但让玩家节点按结算界面隐藏
				playerNode.visible = false;
			}
		} else if (state == GameState.GameOver) {
			fx.update(Math.min(dt, 0.05));
		}
		if (state == GameState.Playing || state == GameState.Paused || state == GameState.LevelUp) refreshHud();
	}

	/** 离散按键（冲刺/暂停/重开/选卡）走键盘事件；按住不放产生的重复事件在 0.25 秒内忽略 */
	function onKeyDown(e:KeyboardEvent):Void {
		var code = e.keyCode;
		if (code != Keyboard.SPACE && code != Keyboard.ESCAPE && code != Keyboard.P && code != Keyboard.R && code != Keyboard.NUMBER_1
			&& code != Keyboard.NUMBER_2 && code != Keyboard.NUMBER_3) return;
		var now = Timer.stamp();
		if (code == lastDiscreteCode && now - lastDiscreteAt < 0.25) return;
		lastDiscreteCode = code;
		lastDiscreteAt = now;
		if (code == Keyboard.SPACE) tryDash();
		else if (code == Keyboard.ESCAPE || code == Keyboard.P) togglePause();
		else if (code == Keyboard.R && state == GameState.GameOver) startGame();
		else if (state == GameState.LevelUp) {
			if (code == Keyboard.NUMBER_1) chooseUpgrade(0);
			else if (code == Keyboard.NUMBER_2) chooseUpgrade(1);
			else if (code == Keyboard.NUMBER_3) chooseUpgrade(2);
		}
	}

	function updatePlaying(dt:Float):Void {
		elapsed += dt;

		// 精英计时
		if (elapsed >= nextEliteAt && eliteCount < 30) {
			spawnElite();
		}
		updateSpawner(dt);
		updatePlayer(dt);
		updateAimAndFire(dt);
		updateEnemies(dt);
		if (state != GameState.Playing) return;
		updateBullets(dt);
		if (state != GameState.Playing) return;
		updateGems(dt);
		if (state != GameState.Playing) return;
		if (xp >= xpNeed) tryLevelUp();
	}

	function refreshHud():Void {
		if (view == null) return;
		view.setHud(player.hp, player.maxHp, xp, xpNeed, level, elapsed, kills, player.dashReady, player.dashTimer);
		view.setEliteWarning(state == GameState.Playing && eliteAlive);
	}

	// ======================= 玩家 =======================

	function readMoveX():Float {
		var left = KeyboardTools.isKeyDown(Keyboard.A) || KeyboardTools.isKeyDown(Keyboard.LEFT);
		var right = KeyboardTools.isKeyDown(Keyboard.D) || KeyboardTools.isKeyDown(Keyboard.RIGHT);
		return (right ? 1 : 0) - (left ? 1 : 0);
	}

	function readMoveY():Float {
		var up = KeyboardTools.isKeyDown(Keyboard.W) || KeyboardTools.isKeyDown(Keyboard.UP);
		var down = KeyboardTools.isKeyDown(Keyboard.S) || KeyboardTools.isKeyDown(Keyboard.DOWN);
		return (down ? 1 : 0) - (up ? 1 : 0);
	}

	function tryDash():Void {
		if (state != GameState.Playing || !player.dashReady) return;
		var dx = readMoveX();
		var dy = readMoveY();
		if (dx == 0 && dy == 0) {
			dx = Math.cos(player.aimAngle);
			dy = Math.sin(player.aimAngle);
		}
		var len = Math.sqrt(dx * dx + dy * dy);
		if (len < 0.0001) {
			dx = 1;
			dy = 0;
			len = 1;
		}
		player.dashDirX = dx / len;
		player.dashDirY = dy / len;
		player.dashRemain = GameConfig.DASH_TIME;
		player.dashTimer = player.dashCooldown;
		player.invuln = Math.max(player.invuln, GameConfig.DASH_INVULN);
		fx.burst(player.x, player.y, GameConfig.COLOR_PLAYER, 6, 160, 6);
		playSound("dash");
		trace("STARCORE_DASH");
	}

	function updatePlayer(dt:Float):Void {
		player.dashTimer = Math.max(0, player.dashTimer - dt);
		player.invuln = Math.max(0, player.invuln - dt);
		if (player.dashRemain > 0) {
			player.dashRemain -= dt;
			fx.trail(player.x, player.y, GameConfig.COLOR_PLAYER);
		}
		player.move(readMoveX(), readMoveY(), dt);
		player.x = Math.max(GameConfig.MARGIN, Math.min(GameConfig.WIDTH - GameConfig.MARGIN, player.x));
		player.y = Math.max(GameConfig.MARGIN, Math.min(GameConfig.HEIGHT - GameConfig.MARGIN, player.y));

		playerNode.x = player.x;
		playerNode.y = player.y;
		playerNode.rotation = player.aimAngle;
		var blinking = player.invuln > 0 && player.dashRemain <= 0 && Std.int(elapsed * 22) % 2 == 0;
		playerNode.alpha = blinking ? 0.35 : 1;
	}

	function findNearestEnemy(px:Float, py:Float, range:Float):Enemy {
		var best:Enemy = null;
		var bestDist = range * range;
		for (e in enemies) {
			if (!e.alive) continue;
			var dx = e.x - px;
			var dy = e.y - py;
			var d2 = dx * dx + dy * dy;
			if (d2 < bestDist) {
				bestDist = d2;
				best = e;
			}
		}
		return best;
	}

	function updateAimAndFire(dt:Float):Void {
		var target = findNearestEnemy(player.x, player.y, GameConfig.AIM_RANGE);
		var interval = 1 / player.fireRate;
		if (target == null) {
			player.fireTimer = Math.min(player.fireTimer + dt, interval);
			return;
		}
		player.aimAngle = Math.atan2(target.y - player.y, target.x - player.x);
		player.fireTimer += dt;
		var guard = 0;
		while (player.fireTimer >= interval && guard < 4) {
			player.fireTimer -= interval;
			guard++;
			shootVolley();
		}
	}

	function shootVolley():Void {
		var count = player.shots;
		for (i in 0...count) {
			var spread = (i - (count - 1) * 0.5) * 0.16;
			var angle = player.aimAngle + spread;
			var cos = Math.cos(angle);
			var sin = Math.sin(angle);
			var node = acquireQuad(bulletPool, entityLayer);
			node.width = 10;
			node.height = 10;
			node.rotation = angle;
			node.data = GameConfig.COLOR_BULLET;
			var bx = player.x + cos * 22;
			var by = player.y + sin * 22;
			node.x = bx;
			node.y = by;
			bullets.push({
				x: bx,
				y: by,
				vx: cos * 560,
				vy: sin * 560,
				damage: player.damage,
				pierceLeft: player.pierce,
				life: 1.25,
				lastHit: null,
				node: node,
				alive: true
			});
		}
		playSound("shoot");
	}

	// ======================= 敌人生成与更新 =======================

	function randomEdgePoint():{x:Float, y:Float} {
		var edge = Std.random(4);
		if (edge == 0) return {x: Math.random() * GameConfig.WIDTH, y: -40};
		if (edge == 1) return {x: Math.random() * GameConfig.WIDTH, y: GameConfig.HEIGHT + 40};
		if (edge == 2) return {x: -40, y: Math.random() * GameConfig.HEIGHT};
		return {x: GameConfig.WIDTH + 40, y: Math.random() * GameConfig.HEIGHT};
	}

	function pickEnemyKind():EnemyKind {
		var roll = Math.random();
		if (elapsed < 12) return EnemyKind.Grunt;
		if (elapsed < 30) return roll < 0.7 ? EnemyKind.Grunt : EnemyKind.Swarm;
		if (elapsed < 55) {
			if (roll < 0.5) return EnemyKind.Grunt;
			if (roll < 0.78) return EnemyKind.Swarm;
			return EnemyKind.Tank;
		}
		if (roll < 0.42) return EnemyKind.Grunt;
		if (roll < 0.7) return EnemyKind.Swarm;
		return EnemyKind.Tank;
	}

	function updateSpawner(dt:Float):Void {
		spawnTimer -= dt;
		if (spawnTimer > 0) return;
		var interval = Math.max(0.32, 1.05 - elapsed * 0.013);
		spawnTimer = Math.max(0, spawnTimer + interval);
		if (enemies.length > 150) return;
		var kind = pickEnemyKind();
		if (kind == EnemyKind.Swarm) {
			var count = 2 + Std.int(Math.min(3, elapsed / 45));
			var base = randomEdgePoint();
			for (i in 0...count) {
				var ox = base.x > 0 && base.x < GameConfig.WIDTH ? (Math.random() - 0.5) * 90 : 0;
				var oy = base.y > 0 && base.y < GameConfig.HEIGHT ? (Math.random() - 0.5) * 90 : 0;
				spawnEnemy(EnemyKind.Swarm, base.x + ox, base.y + oy);
			}
		} else {
			spawnEnemy(kind, null, null);
		}
	}

	function spawnElite():Void {
		eliteCount++;
		nextEliteAt += GameConfig.ELITE_EVERY;
		spawnEnemy(EnemyKind.Elite, null, null);
		eliteAlive = true;
		fx.addShake(5);
		if (fxTextLayer.visible) fx.floatText(GameConfig.WIDTH * 0.5 - 76, 150, "精英来袭！", 0xc77dff, 32);
		playSound("hurt");
		trace("STARCORE_ELITE_SPAWN: " + eliteCount);
	}

	function spawnEnemy(kind:EnemyKind, ?px:Null<Float>, ?py:Null<Float>):Void {
		var baseHp:Float;
		var speed:Float;
		var radius:Float;
		var damage:Float;
		var xpValue:Int;
		var color:Int;
		switch (kind) {
			case EnemyKind.Grunt:
				baseHp = GameConfig.GRUNT_HP;
				speed = GameConfig.GRUNT_SPEED;
				radius = GameConfig.GRUNT_RADIUS;
				damage = GameConfig.GRUNT_DAMAGE;
				xpValue = GameConfig.GRUNT_XP;
				color = GameConfig.COLOR_GRUNT;
			case EnemyKind.Swarm:
				baseHp = GameConfig.SWARM_HP;
				speed = GameConfig.SWARM_SPEED;
				radius = GameConfig.SWARM_RADIUS;
				damage = GameConfig.SWARM_DAMAGE;
				xpValue = GameConfig.SWARM_XP;
				color = GameConfig.COLOR_SWARM;
			case EnemyKind.Tank:
				baseHp = GameConfig.TANK_HP;
				speed = GameConfig.TANK_SPEED;
				radius = GameConfig.TANK_RADIUS;
				damage = GameConfig.TANK_DAMAGE;
				xpValue = GameConfig.TANK_XP;
				color = GameConfig.COLOR_TANK;
			default: // Elite
				baseHp = GameConfig.ELITE_HP;
				speed = GameConfig.ELITE_SPEED;
				radius = GameConfig.ELITE_RADIUS;
				damage = GameConfig.ELITE_DAMAGE;
				xpValue = GameConfig.ELITE_XP;
				color = GameConfig.COLOR_ELITE;
		}
		var hpMul = kind == EnemyKind.Elite ? 1 + eliteCount * 0.5 + elapsed / 150 : GameConfig.hpScale(elapsed, eliteCount);
		var hp = baseHp * hpMul;
		var pos = px == null || py == null ? randomEdgePoint() : {x: px, y: py};
		var node = acquireQuad(enemyPool, entityLayer);
		node.width = radius * 2;
		node.height = radius * 2;
		node.rotation = (kind == EnemyKind.Swarm || kind == EnemyKind.Elite) ? Math.PI / 4 : 0;
		node.data = color;
		node.x = pos.x;
		node.y = pos.y;
		enemies.push({
			kind: kind,
			x: pos.x,
			y: pos.y,
			hp: hp,
			maxHp: hp,
			speed: speed * (0.92 + Math.random() * 0.16),
			radius: radius,
			damage: damage,
			xp: xpValue,
			color: color,
			flash: 0,
			node: node,
			alive: true
		});
	}

	function hurtPlayer(damage:Float, fromX:Float, fromY:Float):Void {
		if (state != GameState.Playing || player.invuln > 0) return;
		player.hp -= damage;
		player.invuln = GameConfig.INVULN_TIME;
		fx.addShake(Math.min(13, 5 + damage * 0.35));
		fx.burst(player.x, player.y, 0xff6b8a, 8, 190, 6);
		fx.floatText(player.x - 22, player.y - 40, "-" + Std.int(damage), 0xff6b8a, 24);
		playSound("hurt");
		trace("STARCORE_HURT: hp=" + Std.int(Math.max(0, player.hp)));
		if (player.hp <= 0) {
			player.hp = 0;
			gameOver();
		}
	}

	function updateEnemies(dt:Float):Void {
		eliteAlive = false;
		var i = enemies.length - 1;
		while (i >= 0) {
			var e = enemies[i];
			if (!e.alive) {
				releaseQuad(enemyPool, e.node);
				enemies.splice(i, 1);
				i--;
				continue;
			}
			if (e.kind == EnemyKind.Elite) eliteAlive = true;
			var dx = player.x - e.x;
			var dy = player.y - e.y;
			var dist = Math.sqrt(dx * dx + dy * dy);
			if (dist > 0.001) {
				e.x += dx / dist * e.speed * dt;
				e.y += dy / dist * e.speed * dt;
			}
			if (dist < e.radius + player.radius) {
				hurtPlayer(e.damage, e.x, e.y);
				if (state != GameState.Playing) return;
			}
			e.flash = Math.max(0, e.flash - dt);
			e.node.x = e.x;
			e.node.y = e.y;
			e.node.data = e.flash > 0 ? 0xffffff : e.color;
			i--;
		}
	}

	function killEnemy(e:Enemy, dirX:Float, dirY:Float):Void {
		if (!e.alive) return;
		e.alive = false;
		e.node.visible = false;
		kills++;
		var isElite = e.kind == EnemyKind.Elite;
		var isTank = e.kind == EnemyKind.Tank;
		fx.burst(e.x, e.y, e.color, isElite ? 26 : (isTank ? 12 : 7), isElite ? 340 : 210, isElite ? 10 : 7);
		if (isElite) {
			fx.addShake(9);
			fx.floatText(e.x - 64, e.y - 44, "精英击破！", 0xc77dff, 26);
			playSound("levelup");
			trace("STARCORE_ELITE_KILLED");
		}
		// 掉落经验（每点经验一颗）与回复心
		for (i in 0...e.xp) {
			spawnGem(e.x, e.y, false);
		}
		if (isElite || Math.random() < (player.hp < player.maxHp * 0.5 ? 0.08 : 0.03)) {
			spawnGem(e.x + 6, e.y + 6, true);
		}
	}

	function updateBullets(dt:Float):Void {
		var i = bullets.length - 1;
		while (i >= 0) {
			var b = bullets[i];
			b.life -= dt;
			b.x += b.vx * dt;
			b.y += b.vy * dt;
			var dead = b.life <= 0 || b.x < -30 || b.x > GameConfig.WIDTH + 30 || b.y < -30 || b.y > GameConfig.HEIGHT + 30;
			if (!dead) {
				for (e in enemies) {
					if (!e.alive || e == b.lastHit) continue;
					var dx = e.x - b.x;
					var dy = e.y - b.y;
					var hitRadius = e.radius + 8;
					if (dx * dx + dy * dy <= hitRadius * hitRadius) {
						hitEnemy(e, b.damage, b.vx, b.vy);
						b.lastHit = e;
						b.pierceLeft--;
						if (b.pierceLeft < 0) {
							dead = true;
							break;
						}
					}
				}
			}
			if (dead) {
				releaseQuad(bulletPool, b.node);
				bullets.splice(i, 1);
			} else {
				b.node.x = b.x;
				b.node.y = b.y;
			}
			i--;
		}
	}

	function hitEnemy(e:Enemy, damage:Float, vx:Float, vy:Float):Void {
		if (!e.alive) return;
		e.hp -= damage;
		e.flash = 0.08;
		fx.spawnParticle(e.x, e.y, (Math.random() - 0.5) * 140, (Math.random() - 0.5) * 140, 0.16, 5, 0xfff1a8, 4);
		if (e.hp <= 0) killEnemy(e, vx, vy);
	}

	// ======================= 经验、掉落与拾取 =======================

	function spawnGem(x:Float, y:Float, isHeart:Bool):Void {
		var angle = Math.random() * Math.PI * 2;
		var spd = 40 + Math.random() * 120;
		var node = acquireQuad(gemPool, entityLayer);
		if (isHeart) {
			node.width = 20;
			node.height = 20;
			node.rotation = 0;
			node.data = GameConfig.COLOR_HEART;
		} else {
			node.width = 12;
			node.height = 12;
			node.rotation = Math.PI / 4;
			node.data = GameConfig.COLOR_GEM;
		}
		node.x = x;
		node.y = y;
		gems.push({
			x: x,
			y: y,
			vx: Math.cos(angle) * spd,
			vy: Math.sin(angle) * spd,
			value: 1,
			isHeart: isHeart,
			age: 0,
			node: node,
			alive: true
		});
	}

	function collectGem(g:Gem):Void {
		if (g.isHeart) {
			player.hp = Math.min(player.maxHp, player.hp + 25);
			fx.floatText(player.x - 24, player.y - 42, "+25", 0x7dff9b, 24);
			fx.burst(player.x, player.y, GameConfig.COLOR_HEART, 8, 150, 6);
			playSound("click");
			trace("STARCORE_HEAL: hp=" + Std.int(player.hp));
		} else {
			xp += g.value;
		}
	}

	function updateGems(dt:Float):Void {
		var i = gems.length - 1;
		while (i >= 0) {
			var g = gems[i];
			if (!g.alive) {
				releaseQuad(gemPool, g.node);
				gems.splice(i, 1);
				i--;
				continue;
			}
			g.age += dt;
			var dx = player.x - g.x;
			var dy = player.y - g.y;
			var dist = Math.sqrt(dx * dx + dy * dy);
			var magnetR = g.isHeart ? player.pickupRadius * 1.5 : player.pickupRadius;
			if (dist < magnetR && dist > 0.001) {
				// 进入吸取范围：快速飞向玩家
				var pull = (g.isHeart ? 300 : 360) + (magnetR - dist) * 2.5;
				g.x += dx / dist * pull * dt;
				g.y += dy / dist * pull * dt;
			} else if (dist > 0.001) {
				// 范围外：先按掉落时的散射速度散开，同时缓慢飘向玩家，避免远处击杀后永远捡不到
				g.x += g.vx * dt + dx / dist * 62 * dt;
				g.y += g.vy * dt + dy / dist * 62 * dt;
				var damp = Math.max(0, 1 - 5 * dt);
				g.vx *= damp;
				g.vy *= damp;
			}
			dx = player.x - g.x;
			dy = player.y - g.y;
			dist = Math.sqrt(dx * dx + dy * dy);
			if (dist < player.radius + 12) {
				collectGem(g);
				g.alive = false;
				releaseQuad(gemPool, g.node);
				gems.splice(i, 1);
				i--;
				continue;
			}
			g.node.x = g.x;
			g.node.y = g.y;
			i--;
		}
	}

	// ======================= 升级三选一 =======================

	function fallbackUpgrade():UpgradeDef {
		return {
			id: "heal",
			name: "紧急维修",
			desc: "立即回复 40 点生命。",
			maxLevel: 99,
			apply: (p:Player) -> {
				p.hp = Math.min(p.maxHp, p.hp + 40);
			}
		};
	}

	function pickCards():Array<UpgradeDef> {
		var pool:Array<UpgradeDef> = [];
		for (def in upgradeDefs) {
			var taken = upgradeLevels.exists(def.id) ? upgradeLevels.get(def.id) : 0;
			if (taken < def.maxLevel) pool.push(def);
		}
		// 洗牌后取前 3 个
		for (i in 0...pool.length) {
			var j = i + Std.random(pool.length - i);
			var tmp = pool[i];
			pool[i] = pool[j];
			pool[j] = tmp;
		}
		var chosen:Array<UpgradeDef> = [];
		for (i in 0...3) {
			if (i < pool.length) chosen.push(pool[i]);
			else chosen.push(fallbackUpgrade());
		}
		return chosen;
	}

	function describeCard(def:UpgradeDef):UpgradeCard {
		var taken = upgradeLevels.exists(def.id) ? upgradeLevels.get(def.id) : 0;
		return {id: def.id, name: def.name, desc: def.desc, nextLevel: taken + 1, maxLevel: def.maxLevel};
	}

	function openUpgradeSelection():Void {
		state = GameState.LevelUp;
		currentCards = pickCards();
		currentCardViews = [];
		for (def in currentCards) currentCardViews.push(describeCard(def));
		view.showLevelUp(currentCardViews);
		playSound("levelup");
		trace("STARCORE_LEVEL_UP: " + level);
	}

	function tryLevelUp():Bool {
		if (noLevelUp || xp < xpNeed) return false;
		xp -= xpNeed;
		level++;
		xpNeed = GameConfig.XP_FIRST + (level - 1) * GameConfig.XP_PER_LEVEL;
		openUpgradeSelection();
		return true;
	}

	function chooseUpgrade(index:Int):Void {
		if (state != GameState.LevelUp) return;
		if (index < 0 || index >= currentCards.length) return;
		var def = currentCards[index];
		var taken = upgradeLevels.exists(def.id) ? upgradeLevels.get(def.id) : 0;
		var newLevel = taken + 1;
		if (def.id != "heal") upgradeLevels.set(def.id, newLevel);
		def.apply(player);

		fx.burst(player.x, player.y, 0xffd166, 10, 220, 6);
		fx.floatText(player.x - 40, player.y - 46, def.name, 0xffd166, 24);
		playSound("click");
		trace("STARCORE_UPGRADE: " + def.id + " Lv." + newLevel);

		view.hideLevelUp();
		if (!tryLevelUp()) {
			state = GameState.Playing;
		}
	}

	// ======================= 对象池与工具 =======================

	function acquireQuad(pool:Array<Quad>, layer:Sprite):Quad {
		var node:Quad;
		if (pool.length > 0) {
			node = pool.pop();
		} else {
			node = new Quad(4, 4, 0xffffff);
			node.originX = 0.5;
			node.originY = 0.5;
			layer.addChild(node);
		}
		node.visible = true;
		return node;
	}

	function releaseQuad(pool:Array<Quad>, node:Quad):Void {
		node.visible = false;
		pool.push(node);
	}

	#if (js && html5)
	function readQueryNumber(key:String, fallback:Float):Float {
		try {
			var search = js.Browser.window.location.search;
			if (search == null || search.length < 2) return fallback;
			for (part in search.substr(1).split("&")) {
				var kv = part.split("=");
				if (kv.length >= 2 && kv[0] == key) {
					var value = Std.parseFloat(kv[1]);
					if (Math.isFinite(value)) return value;
				}
			}
		} catch (e:Dynamic) {}
		return fallback;
	}
	#end
}
