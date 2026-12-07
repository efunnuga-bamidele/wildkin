## Title screen: Continue, New Game, Load, Options (and a debug start).
extends Control

var _menu := VBoxContainer.new()
var _col := VBoxContainer.new()
var _logo := Label.new()
var _name_edit := LineEdit.new()
var _look := "player_a"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	var custom := "res://assets/ui/title_background.png"
	bg.texture = load(custom if ResourceLoader.exists(custom) else "res://assets/battle_bg/bg_grass_day.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.62, 0.62, 0.68)
	add_child(bg)
	var col := _col
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 28)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(col)
	var logo := _logo
	logo.text = "Wildkin"
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_font_size_override("font_size", 112)
	logo.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
	logo.add_theme_color_override("font_outline_color", Color(0.25, 0.14, 0.06))
	logo.add_theme_constant_override("outline_size", 18)
	col.add_child(logo)
	_menu.custom_minimum_size = Vector2(380, 0)
	_menu.add_theme_constant_override("separation", 10)
	col.add_child(_menu)
	_main()


func _game() -> Node:
	return get_node("/root/Game")


func _clear() -> void:
	for c in _menu.get_children():
		_menu.remove_child(c)
		c.queue_free()


func _add(c: Control) -> Control:
	_menu.add_child(c)
	return c


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 56)
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(cb)
	return _add(b)


func _label(text: String, size: int = 24) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return _add(l)


## Centres the menu under the logo, or (for typing a name) drops the logo
## and pins the menu to the top so a phone keyboard does not cover it.
func _place(top: bool) -> void:
	_logo.visible = not top
	_col.size = Vector2.ZERO  # shrink to the new contents
	_col.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP if top else Control.PRESET_CENTER,
		Control.PRESET_MODE_MINSIZE, 32)
	_col.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BOTH


func _main() -> void:
	_clear()
	_place.call_deferred(false)
	var recent: int = _game().saves.most_recent()
	if recent >= 0:
		_button("Continue", func(): _start_slot(recent)).grab_focus.call_deferred()
	var ng := _button("New Game", _new_game)
	if recent < 0:
		ng.grab_focus.call_deferred()
	_button("Load", _load)
	_button("Options", _options)
	if OS.is_debug_build():
		_button("Debug: start with Cindrel lv 5", func():
			_game().new_game("Debug", "player_a")
			_game().state.party.add(Kin.create("cindrel", 5, _game().rng))
			_go())


func _go() -> void:
	get_node("/root/Router").go_to_map(_game().state.player["map_id"], "start")


func _start_slot(slot: int) -> void:
	if _game().load_slot(slot):
		var router := get_node("/root/Router")
		router.pending_entry = ""
		router.change_scene(router.OVERWORLD)


func _new_game() -> void:
	_clear()
	_place.call_deferred(true)
	_label("What is your name?")
	_name_edit.max_length = 12
	_name_edit.placeholder_text = "Name"
	_name_edit.virtual_keyboard_enabled = true
	_name_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	_name_edit.custom_minimum_size = Vector2(0, 56)
	_name_edit.add_theme_font_size_override("font_size", 28)
	_add(_name_edit)
	_label("Choose your look")
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var group := ButtonGroup.new()
	for look in Game.LOOKS:
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = look == _look
		b.icon = load("res://assets/portraits/%s.png" % look)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(120, 120)
		b.toggled.connect(func(on): if on: _look = look)
		row.add_child(b)
	_add(row)
	_button("Start", func():
		var n := _name_edit.text.strip_edges()
		_game().new_game(n if n != "" else "Rowan", _look)
		_go())
	_button("Back", _main)
	_name_edit.grab_focus.call_deferred()


func _load() -> void:
	_clear()
	_place.call_deferred(false)
	for s in _game().saves.list_slots():
		var name: String = "Autosave" if s["slot"] == SaveSystem.AUTOSAVE else "Slot %d" % s["slot"]
		if not s["ok"]:
			var b := _button("%s: %s" % [name, "Damaged" if s["exists"] else "Empty"], func(): pass)
			b.disabled = true
			continue
		var t: int = s["playtime_seconds"]
		var slot: int = s["slot"]
		_button("%s: %s  %d:%02d  %s  Sigils %d" % [name, s["player_name"], t / 3600, (t / 60) % 60,
			str(s["map_id"]).capitalize(), s["sigils"]], func(): _start_slot(slot))
	_button("Back", _main)


func _options() -> void:
	_clear()
	var st: SettingsStore = _game().settings
	var speed := OptionButton.new()
	for s in ["slow", "normal", "fast", "instant"]:
		speed.add_item("Text speed: " + s)
		if s == st.get_value("text_speed"):
			speed.select(speed.item_count - 1)
	speed.item_selected.connect(func(i): st.set_value("text_speed", ["slow", "normal", "fast", "instant"][i]))
	speed.custom_minimum_size = Vector2(0, 52)
	_add(speed)
	for key in ["music_volume", "sfx_volume", "touch_controls_size"]:
		_label(key.capitalize(), 20)
		var sl := HSlider.new()
		sl.min_value = 0.5 if key == "touch_controls_size" else 0.0
		sl.max_value = 1.5 if key == "touch_controls_size" else 1.0
		sl.step = 0.05
		sl.value = st.get_value(key)
		sl.value_changed.connect(func(v): st.set_value(key, v))
		_add(sl)
	var anims := CheckButton.new()
	anims.text = "Battle animations"
	anims.button_pressed = st.get_value("battle_animations")
	anims.toggled.connect(func(on): st.set_value("battle_animations", on))
	_add(anims)
	_button("Done", func(): st.save(); _main())
