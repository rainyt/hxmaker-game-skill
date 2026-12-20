package game;

import hx.display.Quad;

/** 游戏状态 */
enum abstract GameState(String) {
	var Menu;
	var Playing;
	var LevelUp;
	var Paused;
	var GameOver;
}

/** 敌人类型 */
enum abstract EnemyKind(String) {
	var Grunt;  // 游荡者：均衡的基础敌人
	var Swarm;  // 疾风虫：血少速度快，成群出现
	var Tank;   // 重甲：血厚速度慢
	var Elite;  // 精英：每隔一段时间出现一只，血厚伤害高
}

typedef Enemy = {
	var kind:EnemyKind;
	var x:Float;
	var y:Float;
	var hp:Float;
	var maxHp:Float;
	var speed:Float;
	var radius:Float;
	var damage:Float;
	var xp:Int;
	var color:Int;
	var flash:Float; // 受击闪白剩余时间
	var node:Quad;
	var alive:Bool;
}

typedef Bullet = {
	var x:Float;
	var y:Float;
	var vx:Float;
	var vy:Float;
	var damage:Float;
	var pierceLeft:Int;
	var life:Float;
	var lastHit:Enemy;
	var node:Quad;
	var alive:Bool;
}

typedef Gem = {
	var x:Float;
	var y:Float;
	var vx:Float;
	var vy:Float;
	var value:Int;
	var isHeart:Bool;
	var age:Float;
	var node:Quad;
	var alive:Bool;
}

/** 升级选项卡上展示的数据（由 GameStage 从 UpgradeDef 投影而来） */
typedef UpgradeCard = {
	var id:String;
	var name:String;
	var desc:String;
	var nextLevel:Int;
	var maxLevel:Int;
}

typedef UpgradeDef = {
	var id:String;
	var name:String;
	var desc:String;
	var maxLevel:Int;
	var apply:Player->Void;
}
