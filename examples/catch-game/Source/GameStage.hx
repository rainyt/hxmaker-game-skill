package;

import hx.display.Box;
import hx.display.Label;
import hx.display.Quad;
import hx.display.Stage;
import hx.display.TextFormat;
import hx.events.Keyboard;
import hx.events.KeyboardEvent;
import hx.utils.KeyboardTools;

/** 接金币小游戏：仅用 Quad 与 Label，不依赖任何图片素材。 */
class GameStage extends Stage {
	static inline var PLAYER_SPEED = 560.0;

	var player:Box;
	var coins:Array<Quad> = [];
	var score:Int = 0;
	var lives:Int = 3;
	var spawnTimer:Float = 0;
	var spawnInterval:Float = 0.75;
	var running:Bool = true;
	var scoreLabel:Label;
	var livesLabel:Label;
	var gameOverLayer:Box;
	var gameOverLabel:Label;
	var hintLabel:Label;

	override function onStageInit():Void {
		super.onStageInit();
		addChild(new Quad(stageWidth, stageHeight, 0x101820));

		var title = new Label("接金币", new TextFormat(null, 44, 0xffffff));
		title.x = 48;
		title.y = 32;
		addChild(title);

		scoreLabel = new Label("得分：0", new TextFormat(null, 30, 0xffd166));
		scoreLabel.x = 48;
		scoreLabel.y = 100;
		addChild(scoreLabel);

		livesLabel = new Label("生命：3", new TextFormat(null, 30, 0x8be9fd));
		livesLabel.x = stageWidth - 220;
		livesLabel.y = 100;
		addChild(livesLabel);

		hintLabel = new Label("按 A / D 或 ← / → 移动，用篮子接住落下的金币", new TextFormat(null, 22, 0x9fb3c8));
		hintLabel.x = 48;
		hintLabel.y = stageHeight - 56;
		addChild(hintLabel);

		// 玩家篮子
		player = new Box();
		player.width = 140;
		player.height = 36;
		player.background = new Quad(140, 36, 0x2f6fed);
		player.x = stageWidth / 2 - 70;
		player.y = stageHeight - 120;
		addChild(player);

		// 游戏结束浮层（初始隐藏）
		gameOverLayer = new Box();
		gameOverLayer.width = stageWidth;
		gameOverLayer.height = stageHeight;
		gameOverLayer.visible = false;
		var shade = new Quad(stageWidth, stageHeight, 0x000000);
		shade.alpha = 0.65;
		gameOverLayer.addChild(shade);
		gameOverLabel = new Label("", new TextFormat(null, 56, 0xffffff));
		gameOverLabel.x = 380;
		gameOverLabel.y = 260;
		gameOverLayer.addChild(gameOverLabel);
		var restartHint = new Label("按 R 重新开始", new TextFormat(null, 30, 0xffd166));
		restartHint.x = 380;
		restartHint.y = 360;
		gameOverLayer.addChild(restartHint);
		addChild(gameOverLayer);

		addEventListener(KeyboardEvent.KEY_DOWN, (e:KeyboardEvent) -> {
			if (!running && e.keyCode == Keyboard.R) restart();
		});
	}

	function restart():Void {
		for (coin in coins) coin.remove();
		coins = [];
		score = 0;
		lives = 3;
		spawnTimer = 0;
		spawnInterval = 0.75;
		gameOverLayer.visible = false;
		running = true;
		scoreLabel.data = "得分：0";
		livesLabel.data = "生命：3";
	}

	function spawnCoin():Void {
		var coin = new Quad(36, 36, 0xffd166);
		coin.x = 24 + Math.random() * (stageWidth - 48 - 36);
		coin.y = -40;
		coins.push(coin);
		addChild(coin);
	}

	override function onUpdate(dt:Float):Void {
		super.onUpdate(dt);
		if (!running) return;

		// 1. 玩家移动（轮询键盘状态）
		if (KeyboardTools.isKeyDown(Keyboard.A) || KeyboardTools.isKeyDown(Keyboard.LEFT)) player.x -= PLAYER_SPEED * dt;
		if (KeyboardTools.isKeyDown(Keyboard.D) || KeyboardTools.isKeyDown(Keyboard.RIGHT)) player.x += PLAYER_SPEED * dt;
		if (player.x < 0) player.x = 0;
		if (player.x + player.width > stageWidth) player.x = stageWidth - player.width;

		// 2. 生成金币：随得分加快节奏
		spawnTimer += dt;
		if (spawnTimer >= spawnInterval) {
			spawnTimer = 0;
			spawnCoin();
			spawnInterval = Math.max(0.28, 0.75 - score * 0.02);
		}

		// 3. 金币下落、碰撞与漏接判定
		var i = coins.length - 1;
		while (i >= 0) {
			var coin = coins[i];
			coin.y += (220 + Math.min(score * 6, 180)) * dt;
			if (coin.y + coin.height >= player.y && coin.y < player.y + player.height && coin.x + coin.width >= player.x
				&& coin.x <= player.x + player.width) {
				coin.remove();
				coins.splice(i, 1);
				score++;
				scoreLabel.data = "得分：" + score;
				trace("CAUGHT: score=" + score);
			} else if (coin.y > stageHeight) {
				coin.remove();
				coins.splice(i, 1);
				lives--;
				livesLabel.data = "生命：" + lives;
				trace("MISS: lives=" + lives);
				if (lives <= 0) {
					running = false;
					gameOverLayer.visible = true;
					gameOverLabel.data = "游戏结束！得分：" + score;
					trace("GAME_OVER: score=" + score);
				}
			}
			i--;
		}
	}
}
