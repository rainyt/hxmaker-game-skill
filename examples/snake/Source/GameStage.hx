package;

import hx.display.Quad;
import hx.display.Sprite;
import hx.display.Stage;
import hx.events.Keyboard;
import hx.events.KeyboardEvent;
import hx.utils.KeyboardTools;
import hx.utils.Storage;
import ui.MainView;

/** 贪吃蛇状态 */
enum abstract SnakeState(String) {
	var Menu;
	var Playing;
	var Paused;
	var GameOver;
}

/**
 * 贪吃蛇：整局在 20×12 的网格上按固定节拍前进，方向键 / WASD 转向，空格暂停，R 重开。
 * 界面（HUD、开始/结束浮层）由 assets/ui/main.xml 提供，逻辑都在本类里。
 */
class GameStage extends Stage {
	static inline var COLS:Int = 20;
	static inline var ROWS:Int = 12;
	static inline var CELL:Int = 40;
	static inline var BOARD_X:Float = 240;
	static inline var BOARD_Y:Float = 140;
	static inline var START_X:Int = 6;
	static inline var START_Y:Int = 6;

	var view:MainView;
	var playLayer:Sprite;
	var segmentNodes:Array<Quad> = [];
	var foodNode:Quad;
	var storage:Storage;

	var state:SnakeState = Menu;
	/** 蛇身格子坐标，索引 0 是蛇头 */
	var snake:Array<{x:Int, y:Int}> = [];
	var dirX:Int = 1;
	var dirY:Int = 0;
	var nextDirX:Int = 1;
	var nextDirY:Int = 0;
	var foodX:Int = 0;
	var foodY:Int = 0;
	var score:Int = 0;
	var highScore:Int = 0;
	var stepInterval:Float = 0.14;
	var stepAcc:Float = 0;

	override function onStageInit():Void {
		super.onStageInit();
		addChild(new Quad(stageWidth, stageHeight, 0x101820));

		// 棋盘底色与边框（网格外面留 4 像素）
		var boardBg = new Quad(COLS * CELL + 8, ROWS * CELL + 8, 0x1b2230);
		boardBg.x = BOARD_X - 4;
		boardBg.y = BOARD_Y - 4;
		addChild(boardBg);

		// 游戏层放在界面层下面，避免蛇和食物盖住菜单浮层
		playLayer = new Sprite();
		addChild(playLayer);
		foodNode = new Quad(CELL - 6, CELL - 6, 0xffd166);
		foodNode.visible = false;
		playLayer.addChild(foodNode);

		storage = new Storage();
		storage.setSaveId("hxmaker-snake");
		highScore = storage.getKeyValue("best", 0);

		view = new MainView();
		view.initialHighScore = highScore;
		view.onStartPressed = () -> startGame();
		view.onRestartPressed = () -> startGame();
		addChild(view);

		addEventListener(KeyboardEvent.KEY_DOWN, (e:KeyboardEvent) -> {
			if (e.keyCode == Keyboard.SPACE) {
				togglePause();
			} else if (e.keyCode == Keyboard.R && state != Menu) {
				startGame();
			}
		});
	}

	function startGame():Void {
		for (node in segmentNodes) node.remove();
		segmentNodes = [];
		snake = [{x: START_X, y: START_Y}, {x: START_X - 1, y: START_Y}, {x: START_X - 2, y: START_Y}];
		dirX = 1;
		dirY = 0;
		nextDirX = 1;
		nextDirY = 0;
		score = 0;
		stepInterval = 0.14;
		stepAcc = 0;
		foodX = START_X + 4; // 第一个金币放在正前方，便于上手
		foodY = START_Y;
		state = Playing;
		view.showPlaying();
		view.setHud(score, highScore);
		syncNodes();
		trace("SNAKE_START");
	}

	function togglePause():Void {
		if (state == Playing) {
			state = Paused;
			view.setPaused(true);
			trace("SNAKE_PAUSED");
		} else if (state == Paused) {
			state = Playing;
			view.setPaused(false);
			trace("SNAKE_RESUMED");
		}
	}

	function isSnakeAt(x:Int, y:Int, limit:Int):Bool {
		for (i in 0...limit) {
			if (snake[i].x == x && snake[i].y == y) return true;
		}
		return false;
	}

	function spawnFood():Void {
		var tries = 0;
		do {
			foodX = Std.int(Math.random() * COLS);
			foodY = Std.int(Math.random() * ROWS);
			tries++;
		} while (isSnakeAt(foodX, foodY, snake.length) && tries < 200);
	}

	function updateDirectionInput():Void {
		var left = KeyboardTools.isKeyDown(Keyboard.LEFT) || KeyboardTools.isKeyDown(Keyboard.A);
		var right = KeyboardTools.isKeyDown(Keyboard.RIGHT) || KeyboardTools.isKeyDown(Keyboard.D);
		var up = KeyboardTools.isKeyDown(Keyboard.UP) || KeyboardTools.isKeyDown(Keyboard.W);
		var down = KeyboardTools.isKeyDown(Keyboard.DOWN) || KeyboardTools.isKeyDown(Keyboard.S);
		// 不允许直接掉头：只接受与当前方向不相反的新方向
		if (left && dirX != 1) {
			nextDirX = -1;
			nextDirY = 0;
		} else if (right && dirX != -1) {
			nextDirX = 1;
			nextDirY = 0;
		} else if (up && dirY != 1) {
			nextDirX = 0;
			nextDirY = -1;
		} else if (down && dirY != -1) {
			nextDirX = 0;
			nextDirY = 1;
		}
	}

	function step():Void {
		dirX = nextDirX;
		dirY = nextDirY;
		var head = snake[0];
		var nx = head.x + dirX;
		var ny = head.y + dirY;
		if (nx < 0 || ny < 0 || nx >= COLS || ny >= ROWS) {
			gameOver();
			return;
		}
		var ate = (nx == foodX && ny == foodY);
		// 不吃食物时尾巴这一拍会让出来，所以不计入碰撞
		if (isSnakeAt(nx, ny, snake.length - (ate ? 0 : 1))) {
			gameOver();
			return;
		}
		snake.unshift({x: nx, y: ny});
		if (!ate) snake.pop();
		syncNodes();
		if (ate) {
			score += 10;
			stepInterval = Math.max(0.06, 0.14 - score * 0.002);
			trace("SNAKE_EAT: " + score);
			if (state == Playing) spawnFood();
			view.setHud(score, highScore);
		}
	}

	function syncNodes():Void {
		while (segmentNodes.length < snake.length) {
			var node = new Quad(CELL - 4, CELL - 4, 0x44e6d4);
			playLayer.addChild(node);
			segmentNodes.push(node);
		}
		for (i in 0...segmentNodes.length) {
			var node = segmentNodes[i];
			if (i < snake.length) {
				node.visible = true;
				node.data = i == 0 ? 0x8be9fd : 0x44e6d4; // 蛇头亮色
				node.x = BOARD_X + snake[i].x * CELL + 2;
				node.y = BOARD_Y + snake[i].y * CELL + 2;
			} else {
				node.visible = false;
			}
		}
		foodNode.visible = state == Playing || state == Paused;
		foodNode.x = BOARD_X + foodX * CELL + 3;
		foodNode.y = BOARD_Y + foodY * CELL + 3;
	}

	function gameOver():Void {
		state = GameOver;
		var newRecord = score > highScore;
		if (newRecord) {
			highScore = score;
			storage.setKeyValue("best", highScore);
		}
		view.showGameOver(score, highScore, newRecord);
		view.setHud(score, highScore);
		trace("SNAKE_GAME_OVER: " + score);
	}

	override function onUpdate(dt:Float):Void {
		super.onUpdate(dt);
		if (state != Playing) return;
		updateDirectionInput();
		stepAcc += dt;
		// 掉帧或切后台回来时不追太多步，避免瞬间撞墙
		if (stepAcc > stepInterval * 4) stepAcc = stepInterval * 4;
		while (stepAcc >= stepInterval && state == Playing) {
			stepAcc -= stepInterval;
			step();
		}
	}
}
