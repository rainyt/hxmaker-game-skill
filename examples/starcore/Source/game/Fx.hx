package game;

import hx.display.Label;
import hx.display.Quad;
import hx.display.Sprite;
import hx.display.TextFormat;

typedef FxParticle = {
	var x:Float;
	var y:Float;
	var vx:Float;
	var vy:Float;
	var life:Float;
	var maxLife:Float;
	var size:Float;
	var drag:Float;
	var node:Quad;
}

typedef FxText = {
	var x:Float;
	var y:Float;
	var life:Float;
	var maxLife:Float;
	var vy:Float;
	var node:Label;
}

/**
 * 反馈层：粒子、飘字、屏幕震动。所有节点都从池里复用，不每帧 new。
 * world 是会被震动的世界图层；particleLayer 在 world 内，textLayer 在舞台层（不跟着震动）。
 */
class Fx {
	public var shake:Float = 0; // 当前震动强度（像素）
	var particles:Array<FxParticle> = [];
	var texts:Array<FxText> = [];
	var particlePool:Array<Quad> = [];
	var textPool:Array<Label> = [];
	var particleLayer:Sprite;
	var textLayer:Sprite;
	var world:Sprite;

	public function new(world:Sprite, particleLayer:Sprite, textLayer:Sprite) {
		this.world = world;
		this.particleLayer = particleLayer;
		this.textLayer = textLayer;
	}

	/** 向四周迸发一圈粒子 */
	public function burst(x:Float, y:Float, color:Int, count:Int, power:Float, size:Float = 8, drag:Float = 3.5):Void {
		for (i in 0...count) {
			var angle = Math.random() * Math.PI * 2;
			var spd = power * (0.4 + Math.random() * 0.8);
			spawnParticle(x, y, Math.cos(angle) * spd, Math.sin(angle) * spd, 0.35 + Math.random() * 0.25, size, color, drag);
		}
	}

	/** 冲刺残影 */
	public function trail(x:Float, y:Float, color:Int):Void {
		spawnParticle(x, y, (Math.random() - 0.5) * 30, (Math.random() - 0.5) * 30, 0.25, 28, color, 1.5);
	}

	public function spawnParticle(x:Float, y:Float, vx:Float, vy:Float, life:Float, size:Float, color:Int, drag:Float):Void {
		var node = particlePool.length > 0 ? particlePool.pop() : null;
		if (node == null) {
			node = new Quad(size, size, color);
			particleLayer.addChild(node);
		}
		node.visible = true;
		node.data = color;
		node.alpha = 1;
		node.width = size;
		node.height = size;
		node.x = x - size * 0.5;
		node.y = y - size * 0.5;
		particles.push({ x: x, y: y, vx: vx, vy: vy, life: life, maxLife: life, size: size, drag: drag, node: node });
	}

	/** 飘字：从 (x, y) 向上飘并淡出 */
	public function floatText(x:Float, y:Float, text:String, color:Int, fontSize:Int = 22):Void {
		var node = textPool.length > 0 ? textPool.pop() : null;
		if (node == null) {
			node = new Label("", new TextFormat(null, fontSize, color));
			textLayer.addChild(node);
		}
		node.visible = true;
		node.data = text;
		node.color = color;
		node.fontSize = fontSize;
		node.alpha = 1;
		node.x = x;
		node.y = y;
		texts.push({ x: x, y: y, life: 0.8, maxLife: 0.8, vy: -46, node: node });
	}

	/** 屏幕震动强度（叠加并封顶） */
	public function addShake(amount:Float):Void {
		shake = Math.min(18, Math.max(shake, amount));
	}

	public function update(dt:Float):Void {
		// 粒子
		var i = particles.length - 1;
		while (i >= 0) {
			var p = particles[i];
			p.life -= dt;
			if (p.life <= 0) {
				p.node.visible = false;
				particlePool.push(p.node);
				particles.splice(i, 1);
			} else {
				var damp = Math.max(0, 1 - p.drag * dt);
				p.vx *= damp;
				p.vy *= damp;
				p.x += p.vx * dt;
				p.y += p.vy * dt;
				var k = p.life / p.maxLife;
				var s = p.size * (0.35 + 0.65 * k);
				p.node.x = p.x - s * 0.5;
				p.node.y = p.y - s * 0.5;
				p.node.alpha = k;
				p.node.width = s;
				p.node.height = s;
			}
			i--;
		}
		// 飘字
		i = texts.length - 1;
		while (i >= 0) {
			var t = texts[i];
			t.life -= dt;
			if (t.life <= 0) {
				t.node.visible = false;
				textPool.push(t.node);
				texts.splice(i, 1);
			} else {
				t.y += t.vy * dt;
				t.node.y = t.y;
				t.node.alpha = Math.min(1, t.life / (t.maxLife * 0.5));
			}
			i--;
		}
		// 屏幕震动：强度指数衰减，最后归零
		if (shake > 0.05) {
			shake = Math.max(0, shake - dt * 55);
			world.x = (Math.random() * 2 - 1) * shake;
			world.y = (Math.random() * 2 - 1) * shake;
		} else if (shake != 0) {
			shake = 0;
			world.x = 0;
			world.y = 0;
		}
	}

	/** 清空所有效果（重开 / 回菜单） */
	public function reset():Void {
		for (p in particles) {
			p.node.visible = false;
			particlePool.push(p.node);
		}
		particles = [];
		for (t in texts) {
			t.node.visible = false;
			textPool.push(t.node);
		}
		texts = [];
		shake = 0;
		world.x = 0;
		world.y = 0;
	}
}
