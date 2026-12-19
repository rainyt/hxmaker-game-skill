package ui;

import hx.display.UILoadScene;
import hx.events.MouseEvent;

/**
 * 贪吃蛇的 HUD 与菜单浮层。
 * XML 里带 id 的节点会由 UIBuilder 宏生成为同名成员（startLayer、gameOverLayer 等）。
 */
@:build(hx.macro.UIBuilder.build("assets/ui/main.xml"))
class MainView extends UILoadScene {
	/** 点击「开始游戏」时回调（由 GameStage 赋值） */
	public var onStartPressed:Void->Void;
	/** 点击「重新开始」时回调 */
	public var onRestartPressed:Void->Void;
	/** onLoaded 之前由 GameStage 写入，用于在界面构建完成时显示历史最高分 */
	public var initialHighScore:Int = 0;

	public function new() {
		super();
	}

	override function onLoaded():Void {
		super.onLoaded();
		startBtn.addEventListener(MouseEvent.CLICK, (_:MouseEvent) -> {
			if (onStartPressed != null) onStartPressed();
		});
		restartBtn.addEventListener(MouseEvent.CLICK, (_:MouseEvent) -> {
			if (onRestartPressed != null) onRestartPressed();
		});
		highLabel.data = "最高：" + initialHighScore;
	}

	public function setHud(score:Int, high:Int):Void {
		if (!isLoaded) return;
		scoreLabel.data = "得分：" + score;
		highLabel.data = "最高：" + high;
	}

	public function showPlaying():Void {
		if (!isLoaded) return;
		startLayer.visible = false;
		gameOverLayer.visible = false;
		pauseLabel.visible = false;
	}

	public function setPaused(paused:Bool):Void {
		if (!isLoaded) return;
		pauseLabel.visible = paused;
	}

	public function showGameOver(score:Int, high:Int, newRecord:Bool):Void {
		if (!isLoaded) return;
		gameOverSubLabel.data = "得分：" + score + (newRecord ? "  新纪录！" : "  最高：" + high);
		gameOverLayer.visible = true;
		pauseLabel.visible = false;
	}
}
