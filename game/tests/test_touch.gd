extends "res://tests/test_case.gd"

const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const GameNode := preload("res://scripts/autoload/game.gd")
const OptionsPanel := preload("res://scripts/ui/options_panel.gd")
const DialogBox := preload("res://scripts/ui/dialog_box.gd")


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


func test_drag_without_seen_press_still_grabs_the_stick() -> void:
	GameNode.ensure_input()
	var tc: CanvasLayer = TouchControls.new()
	tc.settings = SettingsStore.new("user://unused_settings.cfg")
	(Engine.get_main_loop() as SceneTree).root.add_child(tc)
	tc.visible = true
	var c: Vector2 = tc.joy_center()
	tc._input(_drag(0, c + Vector2(TouchControls.JOY_RADIUS, 0)))
	near(Input.get_action_strength("move_right"), 1.0, 0.001, "drag grabs the free stick")
	tc._input(_drag(1, tc._a_center()))
	eq(tc._touches.get(1, ""), "", "a drag on A does not grab anything")
	tc._input(_touch(0, c, false))
	check(not Input.is_action_pressed("move_right"), "lifting the finger releases")
	tc.free()


func test_motion_is_interpolated_for_high_refresh_screens() -> void:
	check(bool(ProjectSettings.get_setting("physics/common/physics_interpolation")),
		"60 Hz movement is interpolated on 90/120 Hz phone displays")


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


func test_options_panel_changes_persist() -> void:
	var dir := "user://test_options_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir + "/settings.cfg"
	var panel: VBoxContainer = OptionsPanel.new(SettingsStore.new(path))
	# Sliders only emit value_changed inside the tree.
	(Engine.get_main_loop() as SceneTree).root.add_child(panel)
	var done := [false]
	panel.done.connect(func(): done[0] = true)
	var sliders: Array = panel.get_children().filter(func(c): return c is HSlider)
	var toggles: Array = panel.get_children().filter(func(c): return c is CheckButton)
	var speed: OptionButton = panel.get_children().filter(func(c): return c is OptionButton)[0]
	eq(sliders.size(), 4, "music, sfx, touch size, touch opacity")
	eq(toggles.size(), 4, "battle animations, screen shake, shared xp, force touch")
	speed.item_selected.emit(0)
	sliders[0].value = 0.25
	sliders[3].value = 0.4
	toggles[0].button_pressed = false
	toggles[3].button_pressed = true
	panel.get_children().filter(func(c): return c is Button and c.text == "Done")[0].pressed.emit()
	check(done[0], "Done emits done")
	var again := SettingsStore.new(path)
	eq(again.load(), OK, "saved without an explicit save call")
	eq(again.get_value("text_speed"), "slow", "text speed")
	near(again.get_value("music_volume"), 0.25, 0.001, "music volume")
	near(again.get_value("touch_controls_opacity"), 0.4, 0.001, "touch opacity")
	eq(again.get_value("battle_animations"), false, "battle animations")
	eq(again.get_value("force_touch_controls"), true, "force touch controls")
	panel.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(dir)


func _held_controls() -> CanvasLayer:
	GameNode.ensure_input()
	var tc: CanvasLayer = TouchControls.new()
	tc.settings = SettingsStore.new("user://unused_settings.cfg")
	(Engine.get_main_loop() as SceneTree).root.add_child(tc)
	tc.visible = true
	return tc


func test_multi_finger_steer_and_buttons_track_each_finger() -> void:
	var tc := _held_controls()
	var c: Vector2 = tc.joy_center()
	tc._input(_touch(0, c, true))
	tc._input(_drag(0, c + Vector2(TouchControls.JOY_RADIUS, 0)))
	tc._input(_touch(1, tc._a_center(), true))
	tc._input(_touch(2, tc._b_center(), true))
	eq(tc._touches, {0: "joy", 1: "a", 2: "b"}, "three fingers, three controls")
	tc._input(_drag(1, tc._a_center() + Vector2(4, 0)))
	tc._input(_drag(0, c + Vector2(0, TouchControls.JOY_RADIUS)))
	check(Input.is_action_pressed("move_down") and not Input.is_action_pressed("move_right"),
		"the stick follows its own finger while another rests on A")
	tc._input(_touch(1, tc._a_center(), false))
	check(Input.is_action_pressed("move_down"), "lifting A keeps steering")
	check(Input.is_action_pressed("run"), "lifting A keeps B held")
	tc._input(_touch(0, c, false))
	check(not Input.is_action_pressed("move_down"), "lifting the stick finger stops")
	check(Input.is_action_pressed("run"), "B still held")
	tc._input(_touch(2, tc._b_center(), false))
	check(not Input.is_action_pressed("run"), "B lifted")
	eq(tc._touches, {}, "no fingers left")
	tc.free()


func test_stick_held_by_a_lost_finger_goes_to_the_new_finger() -> void:
	var tc := _held_controls()
	var c: Vector2 = tc.joy_center()
	tc._input(_touch(0, c, true))
	tc._input(_drag(0, c + Vector2(TouchControls.JOY_RADIUS, 0)))
	# Finger 0's lift never arrives (system gesture). A new finger grabs the stick.
	tc._input(_touch(3, c - Vector2(TouchControls.JOY_RADIUS, 0), true))
	check(Input.is_action_pressed("move_left"), "the new finger steers")
	check(not Input.is_action_pressed("move_right"), "the lost finger's push is dropped")
	tc._input(_touch(3, c, false))
	check(not Input.is_action_pressed("move_left"), "lifting the new finger stops")
	eq(tc._touches, {}, "the lost finger is forgotten")
	# The same index pressed again without a lift (reused id) swaps its control.
	tc._input(_touch(0, tc._b_center(), true))
	tc._input(_touch(0, c, true))
	check(not Input.is_action_pressed("run"), "B released when its finger lands on the stick")
	eq(tc._touches, {0: "joy"}, "one control per finger")
	tc._release_all()
	tc.free()


func test_losing_focus_releases_every_control() -> void:
	var tc := _held_controls()
	var c: Vector2 = tc.joy_center()
	tc._input(_touch(0, c, true))
	tc._input(_drag(0, c + Vector2(0, -TouchControls.JOY_RADIUS)))
	tc._input(_touch(1, tc._b_center(), true))
	tc.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not Input.is_action_pressed("move_up"), "stick released when the app loses focus")
	check(not Input.is_action_pressed("run"), "B released when the app loses focus")
	eq(tc._touches, {}, "no stale fingers")
	tc.free()


func test_dialog_takes_one_tap_once() -> void:
	var touch := _touch(0, Vector2(10, 10), true)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	check(ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", true),
		"taps also arrive as mouse clicks")
	check(DialogBox._is_tap(click), "the click advances")
	check(not DialogBox._is_tap(touch), "the same tap's screen touch does not advance again")
