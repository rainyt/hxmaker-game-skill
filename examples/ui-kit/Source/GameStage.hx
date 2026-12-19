package;

import hx.display.Stage;
import ui.MainView;

/** 游戏主舞台：所有游戏逻辑从这里开始。 */
class GameStage extends Stage {
	var view:MainView;

	override function onStageInit():Void {
		super.onStageInit();
		view = new MainView();
		addChild(view);
	}

	override function onUpdate(dt:Float):Void {
		super.onUpdate(dt);
		// 每帧逻辑写在这里，dt 单位为秒
	}
}
