## On-screen controls for phones: a virtual joystick bottom-left, A (confirm)
## and B (back; hold to run) bottom-right, and a menu button top-right.
## Drives the game through the same input actions as the keyboard, so the
## overworld needs no touch code. Owned by the Router; shown only on the
## overworld while nothing (dialogue, menu, battle) has the player locked.
extends CanvasLayer

const DialogBox := preload("res://scripts/ui/dialog_box.gd")
const OVERWORLD := "res://scenes/overworld/overworld.tscn"
const MARGIN := 40.0
const JOY_RADIUS := 90.0
const KNOB_RADIUS := 40.0
const A_RADIUS := 56.0
const B_RADIUS := 46.0
const MENU_RADIUS := 34.0
## Touches this far from the stick's centre (in stick radii) still grab it.
const JOY_GRAB := 1.6
## Mouse stands in for a finger on machines with no touchscreen.
const MOUSE_INDEX := -1

## Uses the Game's settings when null.
var settings: SettingsStore
## finger index -> "joy" | "a" | "b" | "menu"
var _touches := {}
var _knob := Vector2.ZERO  ## knob offset from the stick centre, in pixels
var _pad := Control.new()


## True when the controls should exist at all on this device.
static func enabled(st: SettingsStore, touchscreen: bool) -> bool:
	return touchscreen or bool(st.get_value("force_touch_controls"))


func _ready() -> void:
	layer = 30
	if settings == null:
		var game := get_node_or_null("/root/Game")
		settings = game.settings if game else SettingsStore.new()
	_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.draw.connect(_draw_pad)
	add_child(_pad)
	visible = false


func _process(_delta: float) -> void:
	var show := enabled(settings, DisplayServer.is_touchscreen_available()) and _context_allows()
	if show != visible:
		visible = show
		if not show:
			_release_all()
	if visible:
		_pad.modulate.a = float(settings.get_value("touch_controls_opacity"))
		_pad.queue_redraw()


## On the overworld with the player free to move.
func _context_allows() -> bool:
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path != OVERWORLD:
		return false
	var game := get_node_or_null("/root/Game")
	if game and game.state and game.state.lock_reason != "":
		return false
	for c in get_tree().root.get_children():
		if c.get_script() == DialogBox:
			return false
	return true


func _scale() -> float:
	return float(settings.get_value("touch_controls_size"))


func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


func joy_center() -> Vector2:
	var s := _scale()
	return Vector2(MARGIN + JOY_RADIUS * s, _screen().y - MARGIN - JOY_RADIUS * s)


func _a_center() -> Vector2:
	var s := _scale()
	return Vector2(_screen().x - MARGIN - A_RADIUS * s, _screen().y - MARGIN - (B_RADIUS * 2.0 + 10.0) * s)


func _b_center() -> Vector2:
	var s := _scale()
	return Vector2(_screen().x - MARGIN - (A_RADIUS * 2.0 + B_RADIUS + 16.0) * s, _screen().y - MARGIN - B_RADIUS * s)


func _menu_center() -> Vector2:
	var s := _scale()
	return Vector2(_screen().x - 24.0 - MENU_RADIUS * s, 24.0 + MENU_RADIUS * s)


## Which control a new touch at `pos` lands on, or "".
func _hit(pos: Vector2) -> String:
	var s := _scale()
	if pos.distance_to(_a_center()) <= A_RADIUS * s * 1.15:
		return "a"
	if pos.distance_to(_b_center()) <= B_RADIUS * s * 1.15:
		return "b"
	if pos.distance_to(_menu_center()) <= MENU_RADIUS * s * 1.3:
		return "menu"
	if pos.distance_to(joy_center()) <= JOY_RADIUS * s * JOY_GRAB:
		return "joy"
	return ""


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var index: int
	var pos: Vector2
	var pressed: bool
	var drag := false
	if event is InputEventScreenTouch:
		index = event.index
		pos = event.position
		pressed = event.pressed
	elif event is InputEventScreenDrag:
		index = event.index
		pos = event.position
		drag = true
	elif DisplayServer.is_touchscreen_available():
		return  # mouse events here are emulated from touches already handled
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		index = MOUSE_INDEX
		pos = event.position
		pressed = event.pressed
	elif event is InputEventMouseMotion and _touches.has(MOUSE_INDEX):
		index = MOUSE_INDEX
		pos = event.position
		drag = true
	else:
		return
	if drag:
		# A finger that lands while the pad is hidden (or whose press is lost)
		# still grabs a free stick once it drags inside the grab zone.
		if not _touches.has(index) and not _touches.values().has("joy") and _hit(pos) == "joy":
			_touches[index] = "joy"
		if _touches.get(index, "") == "joy":
			_move_knob(pos)
			get_viewport().set_input_as_handled()
	elif pressed:
		var what := _hit(pos)
		if what == "":
			return
		# A finger is only one control. A control still held by another finger
		# whose lift we never saw (released while hidden, lost on a system
		# gesture) goes to the new finger instead of locking the control up.
		for old in _touches.keys():
			if old == index or _touches[old] == what:
				_press(_touches[old], false, pos)
				_touches.erase(old)
		_touches[index] = what
		_press(what, true, pos)
		get_viewport().set_input_as_handled()
	elif _touches.has(index):
		_press(_touches[index], false, pos)
		_touches.erase(index)
		get_viewport().set_input_as_handled()


## Leaving the app (notification shade, home gesture, a call) can swallow the
## finger's lift, which left the player walking and the stick unusable.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all()


func _press(what: String, down: bool, pos: Vector2) -> void:
	match what:
		"joy":
			if down:
				_move_knob(pos)
			else:
				_knob = Vector2.ZERO
				_apply_stick(Vector2.ZERO)
		"a":
			_send("confirm", down)
		"b":
			_send("ui_cancel", down)
			if down:
				Input.action_press("run")
			else:
				Input.action_release("run")
		"menu":
			_send("menu", down)


func _move_knob(pos: Vector2) -> void:
	var r := JOY_RADIUS * _scale()
	_knob = (pos - joy_center()).limit_length(r)
	_apply_stick(_knob / r)


## Sets the four move actions' strengths from a stick vector (length <= 1).
func _apply_stick(v: Vector2) -> void:
	for pair in [["move_right", v.x], ["move_left", -v.x], ["move_down", v.y], ["move_up", -v.y]]:
		if pair[1] > 0.0:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


## Sends an action as an input event, so `_unhandled_input` handlers see it.
func _send(action: String, down: bool) -> void:
	if not InputMap.has_action(action):
		return
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = down
	ev.strength = 1.0 if down else 0.0
	Input.parse_input_event(ev)


func _release_all() -> void:
	for index in _touches.keys():
		_press(_touches[index], false, Vector2.ZERO)
	_touches.clear()


func _draw_pad() -> void:
	var s := _scale()
	var fill := Color(0.1, 0.08, 0.06, 0.55)
	var rim := Color(1.0, 0.94, 0.8, 0.9)
	var c := joy_center()
	_pad.draw_circle(c, JOY_RADIUS * s, fill)
	_pad.draw_arc(c, JOY_RADIUS * s, 0.0, TAU, 48, rim, 3.0, true)
	_pad.draw_circle(c + _knob, KNOB_RADIUS * s, Color(1.0, 0.94, 0.8, 0.85))
	var held: Array = _touches.values()
	_button(_a_center(), A_RADIUS * s, "A", Color(0.35, 0.65, 0.3, 0.8), held.has("a"))
	_button(_b_center(), B_RADIUS * s, "B", Color(0.7, 0.3, 0.25, 0.8), held.has("b"))
	_button(_menu_center(), MENU_RADIUS * s, "≡", Color(0.2, 0.2, 0.25, 0.75), held.has("menu"))


func _button(center: Vector2, radius: float, text: String, color: Color, down: bool) -> void:
	_pad.draw_circle(center, radius, color.lightened(0.25) if down else color)
	_pad.draw_arc(center, radius, 0.0, TAU, 40, Color(1.0, 0.94, 0.8, 0.9), 3.0, true)
	var font := ThemeDB.fallback_font
	var size := int(radius * 0.9)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_pad.draw_string(font, center + Vector2(-w * 0.5, size * 0.35), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)
