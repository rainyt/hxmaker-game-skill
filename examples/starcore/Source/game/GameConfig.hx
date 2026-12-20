package game;

import game.GameTypes.UpgradeDef;

/**
 * 所有数值集中在这里，方便调整难度与内容。本文件不引用任何显示对象。
 */
class GameConfig {
	// 场地（设计分辨率 1280x720）
	public static inline var WIDTH:Float = 1280;
	public static inline var HEIGHT:Float = 720;
	public static inline var MARGIN:Float = 26;

	// 玩家
	public static inline var PLAYER_HP:Float = 100;
	public static inline var INVULN_TIME:Float = 0.55;
	public static inline var DASH_TIME:Float = 0.16;
	public static inline var DASH_INVULN:Float = 0.28;
	public static inline var AIM_RANGE:Float = 640;

	// 经验：首次升级需要 5 点，之后每级 +3
	public static inline var XP_FIRST:Int = 5;
	public static inline var XP_PER_LEVEL:Int = 3;

	// 精英出现时间（秒）
	public static inline var ELITE_FIRST:Float = 40;
	public static inline var ELITE_EVERY:Float = 40;

	// 敌人基础属性
	public static inline var GRUNT_HP:Float = 24;
	public static inline var GRUNT_SPEED:Float = 78;
	public static inline var GRUNT_RADIUS:Float = 14;
	public static inline var GRUNT_DAMAGE:Float = 10;
	public static inline var GRUNT_XP:Int = 1;

	public static inline var SWARM_HP:Float = 14;
	public static inline var SWARM_SPEED:Float = 158;
	public static inline var SWARM_RADIUS:Float = 10;
	public static inline var SWARM_DAMAGE:Float = 6;
	public static inline var SWARM_XP:Int = 1;

	public static inline var TANK_HP:Float = 110;
	public static inline var TANK_SPEED:Float = 50;
	public static inline var TANK_RADIUS:Float = 22;
	public static inline var TANK_DAMAGE:Float = 18;
	public static inline var TANK_XP:Int = 3;

	public static inline var ELITE_HP:Float = 360;
	public static inline var ELITE_SPEED:Float = 64;
	public static inline var ELITE_RADIUS:Float = 28;
	public static inline var ELITE_DAMAGE:Float = 22;
	public static inline var ELITE_XP:Int = 8;

	// 颜色（0xRRGGBB）
	public static inline var COLOR_PLAYER:Int = 0x44e6d4;
	public static inline var COLOR_BULLET:Int = 0xfff1a8;
	public static inline var COLOR_GEM:Int = 0x64d8ff;
	public static inline var COLOR_HEART:Int = 0xff6b8a;
	public static inline var COLOR_GRUNT:Int = 0xe07a5f;
	public static inline var COLOR_SWARM:Int = 0xf2cc8f;
	public static inline var COLOR_TANK:Int = 0x8d99ae;
	public static inline var COLOR_ELITE:Int = 0xc77dff;

	/** 随存活时间与已出现的精英数增长的生命倍率 */
	public static function hpScale(time:Float, eliteCount:Int):Float {
		return 1 + time / 70 + eliteCount * 0.12;
	}

	/** 全部可升级项（每次升级从未满级的项里随机抽 3 张） */
	public static function upgrades():Array<UpgradeDef> {
		return [
			{ id: "damage", name: "火力强化", desc: "所有子弹伤害提升 25%。", maxLevel: 5, apply: (p:Player) -> p.damage *= 1.25 },
			{ id: "firerate", name: "连射装置", desc: "自动射击频率提升 22%。", maxLevel: 5, apply: (p:Player) -> p.fireRate *= 1.22 },
			{ id: "multishot", name: "双联炮管", desc: "每次射击额外发射 1 枚弹丸。", maxLevel: 3, apply: (p:Player) -> p.shots += 1 },
			{ id: "pierce", name: "穿甲弹", desc: "子弹可额外穿透 1 名敌人。", maxLevel: 3, apply: (p:Player) -> p.pierce += 1 },
			{ id: "armor", name: "轻量装甲", desc: "最大生命 +25，并回复 25 点生命。", maxLevel: 4, apply: (p:Player) -> {
				p.maxHp += 25;
				p.hp = Math.min(p.maxHp, p.hp + 25);
			} },
			{ id: "speed", name: "疾步引擎", desc: "移动速度提升 12%。", maxLevel: 4, apply: (p:Player) -> p.speed *= 1.12 },
			{ id: "magnet", name: "磁力核心", desc: "经验与回复心的吸取范围 +90。", maxLevel: 3, apply: (p:Player) -> p.pickupRadius += 90 },
			{ id: "dash", name: "弹射冲刺", desc: "冲刺冷却时间减少 25%。", maxLevel: 3, apply: (p:Player) -> p.dashCooldown *= 0.75 },
		];
	}
}
