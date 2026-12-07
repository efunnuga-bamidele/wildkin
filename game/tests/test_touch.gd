extends "res://tests/test_case.gd"

const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const GameNode := preload("res://scripts/autoload/game.gd")


func test_touch_controls_shown_iff_forced_or_touchscreen() -> void:
	var st := SettingsStore.new("user://unused_settings.cfg")
	eq(st.get_value("force_touch_controls"), false, "off by default")
	check(not TouchControls.enabled(st, false), "hidden on desktop by default")
	check(TouchControls.enabled(st, true), "shown on a touchscreen")
	st.set_value("force_touch_controls", true)
	check(TouchControls.enabled(st, false), "shown on desktop when forced")
	check(TouchControls.enabled(st, true), "shown on a touchscreen when forced")


func _touch(index: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = pressed
	return ev


func _drag(index: int, pos: Vector2) -> InputEventScreenDrag:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = pos
	return ev


func test_joystick_right_sets_then_clears_move_right() -> void:
	GameNode.ensure_input()
	var tc: CanvasLayer = TouchControls.new()
	tc.settings = SettingsStore.new("user://unused_settings.cfg")
	(Engine.get_main_loop() as SceneTree).root.add_child(tc)
	tc.visible = true
	var c: Vector2 = tc.joy_center()
	tc._input(_touch(0, c, true))
	tc._input(_drag(0, c + Vector2(TouchControls.JOY_RADIUS, 0)))
	near(Input.get_action_strength("move_right"), 1.0, 0.001, "full right")
	eq(Input.get_action_strength("move_left"), 0.0, "not left")
	check(Input.get_vector("move_left", "move_right", "move_up", "move_down").x > 0.9, "vector points right")
	# A second finger on A while the stick is held.
	tc._input(_drag(0, c + Vector2(TouchControls.JOY_RADIUS * 0.5, 0)))
	near(Input.get_action_strength("move_right"), 0.5, 0.001, "half right is analog")
	tc._input(_touch(0, c + Vector2(TouchControls.JOY_RADIUS * 0.5, 0), false))
	eq(Input.get_action_strength("move_right"), 0.0, "released")
	check(not Input.is_action_pressed("move_right"), "move_right cleared")
	tc.free()


func test_b_held_runs_while_stick_moves() -> void:
	GameNode.ensure_input()
	var tc: CanvasLayer = TouchControls.new()
	tc.settings = SettingsStore.new("user://unused_settings.cfg")
	(Engine.get_main_loop() as SceneTree).root.add_child(tc)
	tc.visible = true
	var c: Vector2 = tc.joy_center()
	tc._input(_touch(0, c, true))
	tc._input(_drag(0, c + Vector2(0, -TouchControls.JOY_RADIUS)))
	tc._input(_touch(1, tc._b_center(), true))
	check(Input.is_action_pressed("run"), "B held runs")
	check(Input.is_action_pressed("move_up"), "stick still held")
	tc._input(_touch(1, tc._b_center(), false))
	check(not Input.is_action_pressed("run"), "B released stops running")
	check(Input.is_action_pressed("move_up"), "stick unaffected by B")
	tc._release_all()
	check(not Input.is_action_pressed("move_up"), "hiding releases the stick")
	tc.free()
