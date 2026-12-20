package game;

/** 玩家的全部数值与状态：纯数据 + 少量移动逻辑，不引用任何显示对象。 */
class Player {
	public var x:Float = 640;
	public var y:Float = 360;
	public var radius:Float = 16;
	public var hp:Float = 100;
	public var maxHp:Float = 100;
	public var speed:Float = 230;
	public var damage:Float = 12;
	public var fireRate:Float = 2.6; // 每秒射击次数
	public var shots:Int = 1; // 每次射击的弹丸数
	public var pierce:Int = 0; // 每发子弹可额外穿透的敌人数量
	public var pickupRadius:Float = 150;
	public var dashCooldown:Float = 1.3;
	public var dashTimer:Float = 0; // 冲刺剩余冷却
	public var dashReady(get, never):Bool; // 冷却结束、可以冲刺
	public var dashRemain:Float = 0; // 冲刺剩余时间
	public var dashDirX:Float = 0;
	public var dashDirY:Float = 0;
	public var invuln:Float = 0; // 无敌剩余时间
	public var fireTimer:Float = 0;
	public var aimAngle:Float = 0; // 朝向（弧度）

	public function new() {}

	public function reset(initialHp:Float):Void {
		x = 640;
		y = 360;
		hp = initialHp;
		maxHp = initialHp;
		speed = 230;
		damage = 12;
		fireRate = 2.6;
		shots = 1;
		pierce = 0;
		pickupRadius = 150;
		dashCooldown = 1.3;
		dashTimer = 0;
		dashRemain = 0;
		dashDirX = 0;
		dashDirY = 0;
		invuln = 0;
		fireTimer = 0;
		aimAngle = 0;
	}

	private function get_dashReady():Bool {
		return dashTimer <= 0;
	}

	/**
	 * 按输入方向移动。冲刺中沿冲刺方向高速位移；无敌帧由 GameStage 统一处理。
	 * @param dx -1/0/1 水平输入
	 * @param dy -1/0/1 垂直输入
	 */
	public function move(dx:Float, dy:Float, dt:Float):Void {
		if (dashRemain > 0) {
			x += dashDirX * 1000 * dt;
			y += dashDirY * 1000 * dt;
			return;
		}
		var len = Math.sqrt(dx * dx + dy * dy);
		if (len > 0) {
			x += dx / len * speed * dt;
			y += dy / len * speed * dt;
		}
	}
}
