## Battle animation helpers: every element has a move effect, the idle loop
## moves the kin, and animations never stall a headless battle.
extends "res://tests/test_case.gd"

const BattleFX := preload("res://scripts/ui/battle_fx.gd")
const KinSprite := preload("res://scripts/ui/kin_sprite.gd")
const BATTLE := preload("res://scenes/battle/battle.tscn")
const Demo := preload("res://scripts/debug/battle_demo.gd")


func test_every_element_has_an_effect() -> void:
	var elements: Array = GameData.types["elements"] + ["Neutral"]
	var styles := {}
	for e in elements:
		check(BattleFX.STYLES.has(e), "%s has an effect style" % e)
		styles[BattleFX.style_for(e)] = true
		var fx: Node2D = BattleFX.make_burst(e)
		eq(fx.color, KinSprite.element_color(e), "%s burst uses its element colour" % e)
		var emitters := fx.get_children().filter(func(c): return c is CPUParticles2D)
		check(emitters.size() >= 1, "%s burst has particles" % e)
		for p in emitters:
			check(p.amount <= BattleFX.MAX_PARTICLES, "%s particle count is phone-friendly" % e)
		fx.free()
	eq(styles.size(), elements.size(), "each element looks different")


func test_projectile_aura_and_send_out_build() -> void:
	for fx in [BattleFX.make_projectile("Volt"), BattleFX.make_aura("Grove"), BattleFX.make_send_out("Ember")]:
		check(fx.get_child_count() >= 1, "%s has an emitter" % fx.style)
		fx.free()


func test_idle_breathes_and_bobs_out_of_sync() -> void:
	var a := KinSprite.new()
	var b := KinSprite.new()
	b.bob_phase = 1.3
	b.idle_speed = 0.87
	for s in [a, b]:
		s._process(0.7)
	check(a.bob.position.y < 0.0, "idle bob lifts the kin")
	check(not is_equal_approx(a.bob.scale.y, 1.0), "idle breath squashes and stretches")
	check(not is_equal_approx(a.bob.position.y, b.bob.position.y), "the two sides are desynced")
	a.bob_enabled = false
	a._process(0.1)
	eq(a.bob.position, Vector2.ZERO, "idle off rests the kin")
	a.free()
	b.free()


func test_animations_on_still_finish_headless() -> void:
	var ui: Control = BATTLE.instantiate()
	ui.battle_animations = true
	(Engine.get_main_loop() as SceneTree).root.add_child(ui)
	var done := [false]
	ui.finished.connect(func(_r): done[0] = true)
	ui.setup(Demo.wild_config(3))
	var steps := 0
	while not done[0] and steps < 4000:
		steps += 1
		match ui.state:
			"message":
				ui.confirm()
			"command":
				ui.open_fight()
				ui.choose_move(0)
			"learn":
				ui.choose_option(-1)
			"forced_kin":
				ui.choose_kin(1)
			_:
				failures.append("stuck in state " + ui.state)
				break
	check(done[0], "battle with animations on finishes headless")
	ui.get_parent().remove_child(ui)
	ui.free()


func test_move_buttons_show_type_colour_and_power() -> void:
	var ui: Control = BATTLE.instantiate()
	ui.battle_animations = false
	(Engine.get_main_loop() as SceneTree).root.add_child(ui)
	ui.setup(Demo.wild_config(3))
	while ui.state == "message":
		ui.confirm()
	ui.open_fight()
	var kin: Kin = ui.engine.battlers[0].kin
	var data := GameData.move(kin.moves[0]["id"])
	var b: Button = ui._move_buttons[0]
	var box: StyleBoxFlat = b.get_theme_stylebox("normal")
	eq(box.border_color, KinSprite.element_color(data["element"]), "button edge is the move's element colour")
	var power: String = b.get_node("V/Bottom/Power").text
	if BattleMath.is_damaging(data):
		eq(power, "Pow %d" % int(data["power"]), "power shown")
	else:
		eq(power, "Status", "status move labelled")
	ui.get_parent().remove_child(ui)
	ui.free()
