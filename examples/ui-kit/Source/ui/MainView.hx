package ui;

import hx.display.UILoadScene;

@:build(hx.macro.UIBuilder.build("assets/ui/main.xml"))
class MainView extends UILoadScene {
	public function new() {
		super();
	}

	override function onLoaded():Void {
		super.onLoaded();
		btnA.addEventListener(hx.events.MouseEvent.CLICK, (_) -> panelTitle.data = "按钮 A 被点击");
		btnB.addEventListener(hx.events.MouseEvent.CLICK, (_) -> {
			pages.currentIndex = (pages.currentIndex + 1) % 2;
			panelTitle.data = "Stack 当前页：" + pages.currentIndex;
		});
	}
}
