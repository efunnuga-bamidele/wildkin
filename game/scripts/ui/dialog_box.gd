## Bottom-of-screen dialogue box: portrait on the left, typewriter text,
## advance on confirm or tap. `await show_lines(lines, portrait)`.
extends CanvasLayer

signal advanced
signal chosen(index: int)
signal typed(text: String)

const KinSprite := preload("res://scripts/ui/kin_sprite.gd")
const SPEEDS :={"slow": 25.0, "normal": 45.0, "fast": 90.0, "instant": 0.0}

var _panel := PanelContainer.new()
var _label := Label.new()
var _portrait := TextureRect.new()
var _options := PanelContainer.new()
var _option_list := VBoxContainer.new()
var _typing := false
var _choosing := false
# Kin choices: a preview panel on the left, above the box.
var _preview := PanelContainer.new()
var _preview_art := TextureRect.new()
var _preview_name := Label.new()
var _preview_type := Label.new()
var _preview_about := Label.new()
var _confirm: Button = null
var _picked := -1


func _init() -> void:
	layer = 50
	var panel := _panel
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_top = -200
	panel.offset_bottom = -20
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.10, 0.08, 0.92)
	sb.border_color = Color(0.93, 0.78, 0.45)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", sb)
	panel.gui_input.connect(_on_gui_input)
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)
	_portrait.custom_minimum_size = Vector2(148, 148)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_portrait)
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_color", Color(1, 0.96, 0.88))
	row.add_child(_label)
	# Choice / text-entry panel: sits on the right, just above the box.
	_options.anchor_left = 1.0
	_options.anchor_right = 1.0
	_options.anchor_top = 1.0
	_options.anchor_bottom = 1.0
	_options.offset_right = -24
	_options.offset_bottom = -212
	_options.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_options.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_options.add_theme_stylebox_override("panel", sb)
	_options.visible = false
	add_child(_options)
	_option_list.add_theme_constant_override("separation", 8)
	_options.add_child(_option_list)
	_build_preview(sb)


func _build_preview(sb: StyleBox) -> void:
	_preview.anchor_left = 0.0
	_preview.anchor_right = 0.0
	_preview.anchor_top = 1.0
	_preview.anchor_bottom = 1.0
	_preview.offset_left = 24
	_preview.offset_bottom = -212
	_preview.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_preview.add_theme_stylebox_override("panel", sb)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.visible = false
	add_child(_preview)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	_preview.add_child(col)
	_preview_art.custom_minimum_size = Vector2(320, 200)
	_preview_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	col.add_child(_preview_art)
	for l: Label in [_preview_name, _preview_type, _preview_about]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 24)
		l.add_theme_color_override("font_color", Color(1, 0.96, 0.88))
		col.add_child(l)
	_preview_name.add_theme_font_size_override("font_size", 30)
	_preview_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_about.custom_minimum_size = Vector2(320, 0)


func show_lines(lines: Array, portrait: String = "") -> void:
	_set_portrait(portrait)
	for line in lines:
		await _type(str(line))
		await advanced


## Shows `text` with a list of options; returns the chosen index. An option
## is a label or {label, kin, about}. Kin options show a preview (art, name,
## type, about) of the focused one, or the hovered one; pressing a kin option
## (a tap on a phone) only picks it, and a Choose button takes the pick.
func show_choice(text: String, options: Array, portrait: String = "") -> int:
	_set_portrait(portrait)
	await _type(text)
	var buttons: Array = []
	for i in options.size():
		var opt: Variant = options[i]
		var b := _option_button(str(opt["label"]) if opt is Dictionary else str(opt))
		if _kin_of(opt) != "":
			b.focus_entered.connect(_pick.bind(opt, i))
			b.mouse_entered.connect(_show_preview.bind(opt))
			b.mouse_exited.connect(func(): if _picked >= 0: _show_preview(options[_picked]))
			b.pressed.connect(func():
				_pick(opt, i)
				_confirm.grab_focus())
			if _picked < 0:
				_confirm = _option_button("")
				_confirm.pressed.connect(func(): chosen.emit(_picked))
				_pick(opt, i)
		else:
			b.pressed.connect(func(): chosen.emit(i))
		buttons.append(b)
	if _confirm:
		_option_list.move_child(_confirm, -1)
	_options.visible = true
	_choosing = true
	buttons[0].grab_focus()
	var idx: int = await chosen
	_choosing = false
	_options.visible = false
	_preview.visible = false
	return idx


static func _kin_of(opt: Variant) -> String:
	return str(opt.get("kin", "")) if opt is Dictionary else ""


## Makes kin option `i` the one the Choose button takes, and previews it.
func _pick(opt: Dictionary, i: int) -> void:
	_picked = i
	_confirm.text = "Choose %s" % GameData.species_data(_kin_of(opt))["name"]
	_show_preview(opt)


func _show_preview(opt: Dictionary) -> void:
	var sp := GameData.species_data(_kin_of(opt))
	var art := KinSprite.species_art_path(_kin_of(opt), false)
	_preview_art.texture = load(art) if ResourceLoader.exists(art) else null
	_preview_name.text = str(sp["name"])
	_preview_type.text = str(sp["element"])
	_preview_type.add_theme_color_override("font_color", KinSprite.element_color(str(sp["element"])))
	_preview_about.text = str(opt.get("about", ""))
	_preview_about.visible = _preview_about.text != ""
	_preview.visible = true


## Asks for a short text; returns what was typed ("" to skip). The box and
## field move to the top of the screen: a phone keyboard covers the bottom.
func ask_text(prompt: String, portrait: String = "") -> String:
	_set_portrait(portrait)
	var edit := LineEdit.new()
	edit.max_length = 12
	edit.placeholder_text = "Name"
	edit.custom_minimum_size = Vector2(280, 56)
	edit.add_theme_font_size_override("font_size", 26)
	edit.virtual_keyboard_enabled = true
	edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	_option_list.add_child(edit)
	var done := _option_button("OK")
	var skip := _option_button("Skip")
	edit.text_submitted.connect(func(t): typed.emit(t))
	done.pressed.connect(func(): typed.emit(edit.text))
	skip.pressed.connect(func(): typed.emit(""))
	_dock_top()
	await _type(prompt)
	_options.visible = true
	_choosing = true
	edit.grab_focus()
	var out: String = await typed
	_choosing = false
	_options.visible = false
	return out


## Pins the dialogue to the top-left and the options beside it, top-right.
func _dock_top() -> void:
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 0.0
	_panel.offset_top = 16
	_panel.offset_bottom = 16
	_panel.offset_right = -(24 + 16 + _options.get_combined_minimum_size().x)
	_options.anchor_top = 0.0
	_options.anchor_bottom = 0.0
	_options.offset_top = 16
	_options.offset_bottom = 16
	_options.grow_vertical = Control.GROW_DIRECTION_END


func _option_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func(): get_node("/root/Sfx").play("menu"))
	b.custom_minimum_size = Vector2(240, 52)
	b.add_theme_font_size_override("font_size", 24)
	_option_list.add_child(b)
	return b


func _set_portrait(portrait: String) -> void:
	var tex_path := "res://assets/portraits/%s.png" % portrait
	_portrait.visible = portrait != "" and ResourceLoader.exists(tex_path)
	if _portrait.visible:
		_portrait.texture = load(tex_path)


func _type(text: String) -> void:
	var game := get_node_or_null("/root/Game")
	var cps: float = SPEEDS.get(str(game.settings.get_value("text_speed")) if game else "fast", 90.0)
	_label.text = text
	_label.visible_ratio = 0.0 if cps > 0.0 else 1.0
	_typing = cps > 0.0
	while _typing and _label.visible_ratio < 1.0:
		await get_tree().process_frame
		_label.visible_characters = mini(_label.get_total_character_count(),
			_label.visible_characters + maxi(1, roundi(cps * get_process_delta_time())))
		if _label.visible_characters >= _label.get_total_character_count():
			_label.visible_ratio = 1.0
	_typing = false


func _unhandled_input(event: InputEvent) -> void:
	if _choosing:
		# Z (confirm without ui_accept) presses the focused option.
		if event.is_action_pressed("confirm"):
			var f := get_viewport().gui_get_focus_owner()
			if f is Button and _option_list.is_ancestor_of(f):
				get_viewport().set_input_as_handled()
				f.pressed.emit()
		return
	if event.is_action_pressed("confirm") or _is_tap(event):
		get_viewport().set_input_as_handled()
		_next()


## A tap off the panel. With mouse emulation on, each first-finger tap arrives
## as a mouse click and a screen touch; taking both advanced two lines at once
## (one through the panel's gui_input, one here).
static func _is_tap(event: InputEvent) -> bool:
	if ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", true):
		return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	return event is InputEventScreenTouch and event.pressed


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not _choosing:
		_next()


func _next() -> void:
	get_node("/root/Sfx").play("menu", 0.86)
	if _typing:
		_typing = false
		_label.visible_ratio = 1.0
	else:
		advanced.emit()
