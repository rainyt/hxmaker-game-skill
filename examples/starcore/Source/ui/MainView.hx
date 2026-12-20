package ui;

import game.GameTypes.UpgradeCard;
import hx.display.Box;
import hx.display.Label;
import hx.display.Quad;
import hx.display.UILoadScene;
import hx.events.MouseEvent;

/**
 * 星核幸存者的界面层：HUD、主菜单、升级三选一、暂停、结算。
 * 只负责显示与发出意图（回调），不包含任何玩法规则；规则都在 GameStage / game 包中。
 */
@:build(hx.macro.UIBuilder.build("assets/ui/main.xml"))
class MainView extends UILoadScene {
	/** 界面构建完成（onLoaded）后回调，GameStage 在这里做第一次同步 */
	public var onUiReady:Void->Void;
	public var onStartPressed:Void->Void;
	public var onRetryPressed:Void->Void;
	public var onMenuPressed:Void->Void;
	public var onResumePressed:Void->Void;
	public var onSoundTogglePressed:Void->Void;
	/** 选择第 index 张升级卡（0/1/2） */
	public var onUpgradeSelected:Int->Void;

	var cards:Array<Box> = [];
	var cardBgs:Array<Quad> = [];
	var cardNames:Array<Label> = [];
	var cardLevels:Array<Label> = [];
	var cardDescs:Array<Label> = [];

	// HUD 缓存：文本/颜色没变就不重新赋值，避免每帧重建文本纹理
	var lastHpText:String = "";
	var lastLevelText:String = "";
	var lastTimeText:String = "";
	var lastKillText:String = "";
	var lastDashText:String = "";
	var lastDashReady:Null<Bool> = null;

	public function new() {
		super();
	}

	override function onLoaded():Void {
		super.onLoaded();
		cards = [card0, card1, card2];
		cardBgs = [card0Bg, card1Bg, card2Bg];
		cardNames = [card0Name, card1Name, card2Name];
		cardLevels = [card0Level, card1Level, card2Level];
		cardDescs = [card0Desc, card1Desc, card2Desc];

		// XML 解析器不支持 mouseClickEnabled / wordWrap，这两个属性在代码里补上
		for (i in 0...3) {
			var idx = i;
			var card = cards[i];
			card.mouseClickEnabled = true;
			card.mouseChildren = false;
			card.addEventListener(MouseEvent.CLICK, (_:MouseEvent) -> selectUpgrade(idx));
			card.addEventListener(MouseEvent.MOUSE_OVER, (_:MouseEvent) -> cardBgs[idx].data = 0x24405f);
			card.addEventListener(MouseEvent.MOUSE_OUT, (_:MouseEvent) -> cardBgs[idx].data = 0x18263a);
			cardDescs[i].wordWrap = true;
		}

		startBtn.addEventListener(MouseEvent.CLICK, (_:MouseEvent) -> if (onStartPressed != null) onStartPressed());
		retryBtn.addEventListener(MouseEvent.CLICK, (_:MouseEvent) -> if (onRetryPressed != null) onRetryPressed());
		menuBtn.addEventListener(MouseEvent.CLICK, (_:MouseEvent) -> if (onMenuPressed != null) onMenuPressed());
		resumeBtn.addEventListener(MouseEvent.CLICK, (_:MouseEvent) -> if (onResumePressed != null) onResumePressed());
		pauseMenuBtn.addEventListener(MouseEvent.CLICK, (_:MouseEvent) -> if (onMenuPressed != null) onMenuPressed());
		soundBtn.addEventListener(MouseEvent.CLICK, (_:MouseEvent) -> if (onSoundTogglePressed != null) onSoundTogglePressed());

		if (onUiReady != null) onUiReady();
	}

	function selectUpgrade(index:Int):Void {
		if (!levelUpLayer.visible) return;
		if (onUpgradeSelected != null) onUpgradeSelected(index);
	}

	// ---------- 状态切换 ----------

	public function showMenu(bestTime:Float, bestKills:Int, soundOn:Bool):Void {
		if (!isLoaded) return;
		hudLayer.visible = false;
		menuLayer.visible = true;
		levelUpLayer.visible = false;
		pauseLayer.visible = false;
		overLayer.visible = false;
		menuBestLabel.data = bestTime > 0 ? "最佳纪录：" + formatTime(bestTime) + " · 击杀 " + bestKills : "最佳纪录：尚未开始";
		soundBtn.text = soundOn ? "音效：开" : "音效：关";
	}

	public function showPlaying():Void {
		if (!isLoaded) return;
		hudLayer.visible = true;
		menuLayer.visible = false;
		levelUpLayer.visible = false;
		pauseLayer.visible = false;
		overLayer.visible = false;
	}

	public function showPaused(paused:Bool):Void {
		if (!isLoaded) return;
		pauseLayer.visible = paused;
	}

	public function showLevelUp(options:Array<UpgradeCard>):Void {
		if (!isLoaded) return;
		levelUpLayer.visible = true;
		for (i in 0...3) {
			var card = cards[i];
			if (i < options.length) {
				var data = options[i];
				card.visible = true;
				cardBgs[i].data = 0x18263a;
				cardNames[i].data = data.name;
				cardLevels[i].data = "Lv." + (data.nextLevel - 1) + " → Lv." + data.nextLevel;
				cardDescs[i].data = data.desc;
			} else {
				card.visible = false;
			}
		}
	}

	public function hideLevelUp():Void {
		if (!isLoaded) return;
		levelUpLayer.visible = false;
	}

	public function showGameOver(timeSec:Float, kills:Int, level:Int, newRecord:Bool, bestTime:Float, bestKills:Int):Void {
		if (!isLoaded) return;
		hudLayer.visible = false;
		levelUpLayer.visible = false;
		pauseLayer.visible = false;
		menuLayer.visible = false;
		overLayer.visible = true;
		overStatsLabel.data = "存活 " + formatTime(timeSec) + " · 击杀 " + kills + " · 等级 " + level;
		overRecordLabel.data = newRecord ? "新纪录！历史最佳：" + formatTime(bestTime) + " · 击杀 " + bestKills
			: "历史最佳：" + formatTime(bestTime) + " · 击杀 " + bestKills;
	}

	// ---------- HUD ----------

	public function setHud(hp:Float, maxHp:Float, xp:Int, xpNeed:Int, level:Int, timeSec:Float, kills:Int, dashReady:Bool, dashLeft:Float):Void {
		if (!isLoaded) return;
		var hpRatio = maxHp > 0 ? Math.max(0, Math.min(1, hp / maxHp)) : 0;
		hpFill.width = Math.max(0.01, 256 * hpRatio);
		var xpRatio = xpNeed > 0 ? Math.max(0, Math.min(1, xp / xpNeed)) : 0;
		xpFill.width = Math.max(1, 256 * xpRatio);

		var hpText = "生命 " + Math.ceil(Math.max(0, hp)) + " / " + Math.round(maxHp);
		if (hpText != lastHpText) { lastHpText = hpText; hpLabel.data = hpText; }
		var levelText = "等级 " + level + "  ·  经验 " + xp + " / " + xpNeed;
		if (levelText != lastLevelText) { lastLevelText = levelText; levelLabel.data = levelText; }
		var timeText = formatTime(timeSec);
		if (timeText != lastTimeText) { lastTimeText = timeText; timeLabel.data = timeText; }
		var killText = "击杀 " + kills;
		if (killText != lastKillText) { lastKillText = killText; killLabel.data = killText; }

		var dashText = dashReady ? "冲刺 就绪（空格）" : "冲刺 冷却 " + StringToolsHelper.fixed1(dashLeft) + "s";
		if (dashText != lastDashText) { lastDashText = dashText; dashLabel.data = dashText; }
		if (lastDashReady == null || lastDashReady != dashReady) {
			lastDashReady = dashReady;
			dashLabel.color = dashReady ? 0x44e6d4 : 0x65758a;
		}
	}

	public function setEliteWarning(visible:Bool):Void {
		if (!isLoaded) return;
		if (eliteLabel.visible != visible) eliteLabel.visible = visible;
	}

	public function setSoundLabel(soundOn:Bool):Void {
		if (!isLoaded) return;
		soundBtn.text = soundOn ? "音效：开" : "音效：关";
	}

	public static function formatTime(sec:Float):String {
		var total = Std.int(sec);
		var m = Std.int(total / 60);
		var s = total % 60;
		return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s;
	}
}

/** 保留一位小数的简单格式化（Haxe 标准库没有内置） */
private class StringToolsHelper {
	public static function fixed1(value:Float):String {
		var v = Math.max(0, value);
		var tenths = Math.ceil(v * 10);
		var whole = Std.int(tenths / 10);
		var frac = tenths % 10;
		return whole + "." + frac;
	}
}
