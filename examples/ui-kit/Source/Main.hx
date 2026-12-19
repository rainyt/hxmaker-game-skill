package;

import hx.core.HxmakerApplication;
import hx.display.TextFormat;

/** 应用入口：初始化引擎并挂载游戏主舞台。 */
class Main extends HxmakerApplication {
	public function new() {
		super();
		// 默认字体：系统无该字体时会自动回退，可按需要替换为项目字体
		TextFormat.defaultFont = "sans-serif";
		// 参数：主舞台类、设计宽度、设计高度
		this.init(GameStage, 1920, 1080);
	}
}
