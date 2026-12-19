package ui;

import hx.display.UILoadScene;

/**
 * 主界面：通过 @:build 宏绑定 assets/ui/main.xml 中带 id 的节点。
 * 宏会为每个 id 生成同名成员，可直接访问（如 titleLabel、startBtn）。
 */
@:build(hx.macro.UIBuilder.build("assets/ui/main.xml"))
class MainView extends UILoadScene {
	public function new() {
		super();
	}

	override function onLoaded():Void {
		super.onLoaded();
		// 界面构建完成后再访问控件
		titleLabel.data = "Hxmaker 示例界面";
		scoreLabel.data = "得分：0";
		startBtn.addEventListener(hx.events.MouseEvent.CLICK, (_) -> {
			scoreLabel.data = "得分：1";
		});
	}
}
