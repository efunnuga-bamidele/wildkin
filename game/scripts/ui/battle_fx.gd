## Move visuals for the battle screen, one look per element: an impact burst
## at the target, a projectile flying from the caster and an aura for moves
## a kin uses on itself. Everything is procedural: a few low-count
## CPUParticles2D (phones) plus shapes drawn by the Fx node itself. Colours
## come from KinSprite's element colours. Each node frees itself when done.
extends RefCounted

const KinSprite := preload("res://scripts/ui/kin_sprite.gd")

## Element -> impact style. Every element in types.json must have one.
const STYLES := {
	"Ember": "flame", "Tide": "splash", "Grove": "leaves", "Gale": "wind",
	"Stone": "shards", "Shade": "smoke", "Frost": "crystals", "Volt": "bolt",
	"Metal": "slash", "Spirit": "ring", "Neutral": "impact",
}
const MAX_PARTICLES := 24   ## per emitter; keeps phones smooth
const DRAW_TIME := 0.45     ## drawn shapes play out in this long

static var _dot: Texture2D


static func style_for(element: String) -> String:
	return STYLES.get(element, "impact")


## Burst at the point where a move lands. `bolt_from` (local to the burst)
## is where a Volt bolt starts; the caster's position is a good choice.
static func make_burst(element: String, scale_f: float = 1.0, bolt_from: Vector2 = Vector2.ZERO) -> Fx:
	var style := style_for(element)
	var fx := _fx(style, KinSprite.element_color(element), scale_f)
	fx.bolt_from = bolt_from if bolt_from != Vector2.ZERO else Vector2(-160, 90) * scale_f
	_add_particles(fx, style)
	return fx


## Glowing orb with a trail; tween its position, then call stop().
static func make_projectile(element: String) -> Fx:
	var fx := _fx("orb", KinSprite.element_color(element), 1.0)
	fx.life = INF
	var p := _emitter(fx.color, 18, 0.32)
	p.one_shot = false
	p.explosiveness = 0.0
	p.local_coords = false
	p.spread = 180.0
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 40.0
	p.scale_amount_min = 0.35
	p.scale_amount_max = 0.6
	p.scale_amount_curve = _curve(1.0, 0.0)
	fx.add_child(p)
	return fx


## Rising motes and a ring at the feet, for moves a kin uses on itself.
static func make_aura(element: String, scale_f: float = 1.0) -> Fx:
	var fx := _fx("aura", KinSprite.element_color(element), scale_f)
	fx.life = 1.1
	var p := _emitter(fx.color, 18, 0.8)
	p.explosiveness = 0.3
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(70, 8) * scale_f
	p.direction = Vector2.UP
	p.spread = 15.0
	p.gravity = Vector2(0, -120)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 90.0
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.5
	fx.add_child(p)
	return fx


## Charm opening as a kin is sent out: flash, gold ring, motes in its colour.
static func make_send_out(element: String, scale_f: float = 1.0) -> Fx:
	var fx := _fx("send_out", Color("#F2C230"), scale_f)
	var p := _emitter(KinSprite.element_color(element), 16, 0.6)
	p.spread = 180.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 220.0
	p.damping_min = 160.0
	p.damping_max = 220.0
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.45
	fx.add_child(p)
	return fx


static func _fx(style: String, color: Color, scale_f: float) -> Fx:
	var fx := Fx.new()
	fx.style = style
	fx.color = color
	fx.radius = 60.0 * scale_f
	return fx


static func _add_particles(fx: Fx, style: String) -> void:
	var c := fx.color
	var p: CPUParticles2D
	match style:
		"flame":
			p = _emitter(c, 22, 0.6, [Color("#FFF3B0"), c, c.darkened(0.5)])
			p.direction = Vector2.UP
			p.spread = 50.0
			p.gravity = Vector2(0, -260)
			p.initial_velocity_min = 80.0
			p.initial_velocity_max = 200.0
			p.scale_amount_min = 0.4
			p.scale_amount_max = 0.75
		"splash":
			p = _emitter(c, 24, 0.7, [Color.WHITE, c, c])
			p.direction = Vector2.UP
			p.spread = 70.0
			p.gravity = Vector2(0, 900)
			p.initial_velocity_min = 220.0
			p.initial_velocity_max = 380.0
			p.scale_amount_min = 0.25
			p.scale_amount_max = 0.45
		"leaves":
			p = _emitter(c, 16, 0.9, [c.lightened(0.3), c, c.darkened(0.3)])
			p.texture = null    # little square "leaves" that tumble
			p.spread = 180.0
			p.gravity = Vector2(0, 60)
			p.initial_velocity_min = 60.0
			p.initial_velocity_max = 140.0
			p.orbit_velocity_min = 0.6
			p.orbit_velocity_max = 1.0
			p.angle_min = 0.0
			p.angle_max = 360.0
			p.angular_velocity_min = 180.0
			p.angular_velocity_max = 420.0
			p.scale_amount_min = 7.0
			p.scale_amount_max = 12.0
		"wind":
			p = _emitter(c, 14, 0.5, [Color.WHITE, c, c])
			p.direction = Vector2.RIGHT
			p.spread = 30.0
			p.initial_velocity_min = 260.0
			p.initial_velocity_max = 420.0
			p.tangential_accel_min = 200.0
			p.tangential_accel_max = 320.0
			p.scale_amount_min = 0.2
			p.scale_amount_max = 0.35
		"shards":
			p = _emitter(c, 14, 0.8, [c.lightened(0.2), c, c.darkened(0.4)])
			p.texture = null
			p.direction = Vector2.UP
			p.spread = 80.0
			p.gravity = Vector2(0, 1100)
			p.initial_velocity_min = 200.0
			p.initial_velocity_max = 340.0
			p.angle_min = 0.0
			p.angle_max = 360.0
			p.angular_velocity_min = 200.0
			p.angular_velocity_max = 500.0
			p.scale_amount_min = 8.0
			p.scale_amount_max = 15.0
		"smoke":
			p = _emitter(c, 14, 0.9, [c.lightened(0.2), c.darkened(0.3), c.darkened(0.6)])
			p.spread = 180.0
			p.gravity = Vector2(0, -40)
			p.initial_velocity_min = 30.0
			p.initial_velocity_max = 90.0
			p.damping_min = 20.0
			p.damping_max = 40.0
			p.scale_amount_min = 0.9
			p.scale_amount_max = 1.5
			p.scale_amount_curve = _curve(0.5, 1.0)
		"crystals":
			p = _emitter(c, 18, 0.7, [Color.WHITE, c, c])
			p.spread = 180.0
			p.initial_velocity_min = 120.0
			p.initial_velocity_max = 260.0
			p.damping_min = 180.0
			p.damping_max = 240.0
			p.scale_amount_min = 0.2
			p.scale_amount_max = 0.35
		"bolt":
			p = _emitter(c, 18, 0.35, [Color.WHITE, c, c])
			p.spread = 180.0
			p.initial_velocity_min = 200.0
			p.initial_velocity_max = 420.0
			p.scale_amount_min = 0.12
			p.scale_amount_max = 0.22
		"slash":
			p = _emitter(c, 12, 0.4, [Color.WHITE, c.lightened(0.3), c])
			p.spread = 180.0
			p.initial_velocity_min = 180.0
			p.initial_velocity_max = 320.0
			p.gravity = Vector2(0, 500)
			p.scale_amount_min = 0.12
			p.scale_amount_max = 0.2
		"ring":
			p = _emitter(c, 16, 0.9, [Color.WHITE, c, c])
			p.spread = 180.0
			p.gravity = Vector2(0, -80)
			p.initial_velocity_min = 40.0
			p.initial_velocity_max = 100.0
			p.scale_amount_min = 0.25
			p.scale_amount_max = 0.4
		_:
			p = _emitter(c, 12, 0.4, [Color.WHITE, c, c])
			p.spread = 180.0
			p.initial_velocity_min = 150.0
			p.initial_velocity_max = 300.0
			p.damping_min = 200.0
			p.damping_max = 300.0
			p.scale_amount_min = 0.25
			p.scale_amount_max = 0.4
	p.emission_sphere_radius = fx.radius * 0.3
	p.initial_velocity_min *= fx.radius / 60.0
	p.initial_velocity_max *= fx.radius / 60.0
	fx.add_child(p)


## A one-shot burst emitter; `ramp` colours run from birth to death and the
## last one fades out.
static func _emitter(color: Color, amount: int, lifetime: float, ramp: Array = []) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = mini(amount, MAX_PARTICLES)
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.9
	p.randomness = 0.4
	p.texture = _soft_dot()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 14.0
	p.gravity = Vector2.ZERO
	p.scale_amount_curve = _curve(1.0, 0.2)
	if ramp.is_empty():
		ramp = [color.lightened(0.5), color, color]
	var g := Gradient.new()
	g.set_color(0, ramp[0])
	g.set_color(1, Color(ramp[2], 0.0))
	g.add_point(0.4, ramp[1])
	p.color_ramp = g
	p.emitting = true
	return p


static func _curve(from: float, to: float) -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, from))
	c.add_point(Vector2(1, to))
	return c


## 32px white dot with a soft edge, shared by every emitter.
static func _soft_dot() -> Texture2D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.5, Color(1, 1, 1, 0.8))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 32
		t.height = 32
		_dot = t
	return _dot


## The node every effect is: draws its style's shapes and owns its emitters.
class Fx extends Node2D:
	var style := "impact"
	var color := Color.WHITE
	var radius := 60.0
	var life := 1.0          ## seconds until it frees itself
	var bolt_from := Vector2.ZERO
	var _t := 0.0
	var _core := true        ## projectile orb still drawn
	var _jitter_at := -1.0
	var _bolt := PackedVector2Array()

	func _ready() -> void:
		z_index = 1

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t >= life:
			queue_free()

	## Projectile reached its target: stop the trail, hide the orb, then free.
	func stop() -> void:
		_core = false
		for c in get_children():
			if c is CPUParticles2D:
				c.emitting = false
		life = _t + 0.45

	func _draw() -> void:
		var p := clampf(_t / DRAW_TIME, 0.0, 1.0)
		var fade := 1.0 - p
		var r := radius
		if style == "orb":
			if _core:
				var pulse := 1.0 + 0.12 * sin(_t * 30.0)
				draw_circle(Vector2.ZERO, 26.0 * pulse, Color(color, 0.3))
				draw_circle(Vector2.ZERO, 15.0 * pulse, color.lightened(0.35))
				draw_circle(Vector2.ZERO, 7.0, Color.WHITE)
			return
		if style == "aura":
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
			draw_arc(Vector2.ZERO, r * (0.6 + 0.8 * p), 0.0, TAU, 40, Color(color, fade), 6.0 * fade + 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		if p < 0.4:   # the punch every impact shares: a quick bright disc
			var f := p / 0.4
			draw_circle(Vector2.ZERO, r * (0.35 + 0.6 * f), Color(color.lightened(0.6), 0.75 * (1.0 - f)))
		match style:
			"wind":
				for i in 3:
					var a0 := p * 4.0 + i * TAU / 3.0
					draw_arc(Vector2.ZERO, r * (0.55 + 0.3 * i) + p * 30.0, a0, a0 + 1.7, 20,
						Color(color.lightened(0.4), fade), 7.0 * fade + 1.0)
			"slash":
				var grow := minf(1.0, p * 3.0)
				for d in [Vector2(1, 1), Vector2(1, -1)]:
					var a: Vector2 = -d * r * 1.1
					draw_line(a, a + d * r * 2.2 * grow, Color(Color.WHITE, fade), 7.0 * fade + 1.0)
					draw_line(a, a + d * r * 2.2 * grow, Color(color, fade * 0.8), 14.0 * fade + 1.0)
			"ring", "send_out":
				draw_arc(Vector2.ZERO, r * (0.3 + 1.3 * p), 0.0, TAU, 40, Color(color, fade), 9.0 * fade + 1.0)
				if style == "send_out":
					draw_arc(Vector2.ZERO, r * (0.15 + 0.8 * p), 0.0, TAU, 32, Color(Color.WHITE, fade), 5.0 * fade + 1.0)
			"crystals":
				for i in 6:
					var dir := Vector2.from_angle(i * TAU / 6.0 + 0.3)
					var tip := dir * r * (0.5 + 0.9 * minf(1.0, p * 2.5))
					var side := dir.orthogonal() * r * 0.12
					var base := dir * r * 0.25
					draw_colored_polygon(PackedVector2Array([base - side, (base + tip) / 2.0 - side * 0.2, tip,
						(base + tip) / 2.0 + side * 0.2, base + side]).slice(0, 5),
						Color(color.lightened(0.4), fade))
			"bolt":
				if _t >= _jitter_at:
					_jitter_at = _t + 0.05
					_bolt = _zigzag(bolt_from, Vector2.ZERO, 8, r * 0.35)
				draw_polyline(_bolt, Color(color, fade), 12.0 * fade + 1.0)
				draw_polyline(_bolt, Color(Color.WHITE, fade), 4.0 * fade + 1.0)
			"impact", "shards":
				for i in 8:
					var dir := Vector2.from_angle(i * TAU / 8.0)
					draw_line(dir * r * (0.3 + 0.5 * p), dir * r * (0.6 + 0.9 * p), Color(Color.WHITE, fade), 5.0 * fade + 1.0)
			"splash":
				draw_set_transform(Vector2(0, r * 0.4), 0.0, Vector2(1.0, 0.35))
				draw_arc(Vector2.ZERO, r * (0.4 + 1.1 * p), 0.0, TAU, 32, Color(color.lightened(0.4), fade), 7.0 * fade + 1.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	static func _zigzag(a: Vector2, b: Vector2, segments: int, wobble: float) -> PackedVector2Array:
		var pts := PackedVector2Array([a])
		var normal := (b - a).orthogonal().normalized()
		for i in range(1, segments):
			pts.append(a.lerp(b, float(i) / segments) + normal * randf_range(-wobble, wobble))
		pts.append(b)
		return pts
