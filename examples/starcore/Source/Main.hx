package;

import hx.core.HxmakerApplication;
import hx.display.TextFormat;

/** 应用入口：初始化引擎并挂载游戏主舞台。 */
class Main extends HxmakerApplication {
	public function new() {
		super();
		TextFormat.defaultFont = "sans-serif";
		this.init(GameStage, 1280, 720);
	}
}
