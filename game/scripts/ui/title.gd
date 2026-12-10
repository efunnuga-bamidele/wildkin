## Title screen: Continue, New Game, Load, Options (and a debug start).
extends Control

const OptionsPanel := preload("res://scripts/ui/options_panel.gd")

var _menu := VBoxContainer.new()
var _menu_frame := PanelContainer.new()
var _col := VBoxContainer.new()
var _logo := TextureRect.new()
var _name_edit: LineEdit  ## made fresh by each New Game: Back frees it with the menu
var _look := "player_a"
## Looks whose portrait is a full figure, with the head-and-shoulders region.
const FULL_BODY_LOOKS := {"player_avatar": Rect2(116, 8, 280, 280)}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	var custom := "res://assets/ui/title_background.png"
	bg.texture = load(custom if ResourceLoader.exists(custom) else "res://assets/battle_bg/painted/bg_grass_day.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.modulate = Color(0.88, 0.88, 0.90)
	add_child(bg)
	clip_contents = true
	resized.connect(_fit_background.bind(bg))
	_fit_background(bg)
	var col := _col
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 28)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(col)
	var logo := _logo
	logo.texture = preload("res://assets/ui/title_logo.png")
	logo.custom_minimum_size = Vector2(460, 154)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(logo)
	_menu.custom_minimum_size = Vector2(470, 0)
	_menu.add_theme_constant_override("separation", 10)
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color("#fff7dfec")
	frame_style.border_color = Color("#c69b54")
	frame_style.set_border_width_all(4)
	frame_style.set_corner_radius_all(18)
	frame_style.set_content_margin_all(15)
	_menu_frame.add_theme_stylebox_override("panel", frame_style)
	_menu_frame.add_child(_menu)
	col.add_child(_menu_frame)
	_main()



## Fill wide displays without cropping the foreground kin out of the painting.
func _fit_background(background: TextureRect) -> void:
	var source := background.texture.get_size()
	var factor := maxf(size.x / source.x, size.y / source.y)
	background.size = source * factor
	background.position = Vector2((size.x - background.size.x) * 0.5, size.y - background.size.y)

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
	b.add_theme_color_override("font_color", Color("#203a34"))
	b.add_theme_color_override("font_focus_color", Color("#203a34"))
	b.add_theme_color_override("font_hover_color", Color("#203a34"))
	b.add_theme_color_override("font_pressed_color", Color("#203a34"))
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#f4e9c9") if state == "normal" else Color("#ffe4a6")
		style.border_color = Color("#c69b54")
		style.set_border_width_all(2)
		style.set_corner_radius_all(10)
		b.add_theme_stylebox_override(state, style)
	b.pressed.connect(func(): get_node("/root/Sfx").play("menu"))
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
	# The menu sits left of the hero in the title art so it never hides them.
	_col.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT if top else Control.PRESET_CENTER_LEFT,
		Control.PRESET_MODE_MINSIZE, 32)
	_col.grow_vertical = Control.GROW_DIRECTION_END if top else Control.GROW_DIRECTION_BOTH


func _main() -> void:
	_clear()
	_place.call_deferred(false)
	var recent: int = _game().saves.most_recent()
	if recent >= 0:
		var saved: Dictionary = _game().saves.list_slots().filter(func(s): return s["slot"] == recent)[0]
		var time: int = saved["playtime_seconds"]
		_button("Continue  •  %s" % saved["player_name"], func(): _start_slot(recent)).grab_focus.call_deferred()
		_label("%d:%02d played   •   %d sigils   •   %d kin" % [time / 3600,
			(time / 60) % 60, saved["sigils"], saved["bonded"]], 17)
	var ng := _button("New Game", _new_game)
	if recent < 0:
		ng.grab_focus.call_deferred()
	_button("Load", _load)
	_button("Options", _options)
	if OS.is_debug_build():
		_button("3D avatar preview", func(): get_node("/root/Router").change_scene("res://scenes/debug/avatar_3d.tscn"))
		_button("Debug: start with Cindrel lv 5", func():
			_game().new_game("Debug", "player_a")
			_game().state.party.add(Kin.create("cindrel", 5, _game().rng))
			# Skip the prologue: story flags as if Maren's intro is done.
			for f in ["parent_intro", "got_salves", "maren_intro", "got_atlas"]:
				_game().state.story["flags"][f] = true
			_game().state.story["flags"]["starter"] = "cindrel"
			_game().state.story["flags"]["juno_starter"] = "drizzlet"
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
	_name_edit = LineEdit.new()
	_name_edit.max_length = 12
	_name_edit.placeholder_text = "Name"
	_name_edit.virtual_keyboard_enabled = true
	_name_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	# Enter closes the keyboard so the look choice and Start show again.
	_name_edit.text_submitted.connect(_on_name_submitted)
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
		b.icon = look_icon(look)
		b.expand_icon = true
		_style_look_button(b)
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


## The look's portrait, cropped to head and shoulders when the art is full-body.
static func look_icon(look: String) -> Texture2D:
	var tex: Texture2D = load("res://assets/portraits/%s.png" % look)
	if look not in FULL_BODY_LOOKS:
		return tex
	var bust := AtlasTexture.new()
	bust.atlas = tex
	bust.region = FULL_BODY_LOOKS[look]
	return bust


## A gold frame marks the chosen look; the others stay plain.
static func _style_look_button(b: Button) -> void:
	var plain := StyleBoxFlat.new()
	plain.bg_color = Color(0.1, 0.12, 0.1, 0.55)
	plain.set_corner_radius_all(12)
	plain.set_border_width_all(3)
	plain.border_color = Color(1, 1, 1, 0.25)
	var chosen := plain.duplicate() as StyleBoxFlat
	chosen.bg_color = Color(0.98, 0.83, 0.35, 0.35)
	chosen.set_border_width_all(7)
	chosen.border_color = Color(1.0, 0.82, 0.2)
	for state in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(state, plain)
	for state in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, chosen)


func _on_name_submitted(_text: String) -> void:
	_name_edit.release_focus()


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
	_place.call_deferred(true)
	var panel := OptionsPanel.new(_game().settings)
	panel.done.connect(_main)
	_add(panel)
