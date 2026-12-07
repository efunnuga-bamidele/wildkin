## Bottom-of-screen dialogue box: portrait on the left, typewriter text,
## advance on confirm or tap. `await show_lines(lines, portrait)`.
extends CanvasLayer

signal advanced

const SPEEDS := {"slow": 25.0, "normal": 45.0, "fast": 90.0, "instant": 0.0}

var _label := Label.new()
var _portrait := TextureRect.new()
var _typing := false


func _init() -> void:
	layer = 50
	var panel := PanelContainer.new()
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


func show_lines(lines: Array, portrait: String = "") -> void:
	var tex_path := "res://assets/portraits/%s.png" % portrait
	_portrait.visible = portrait != "" and ResourceLoader.exists(tex_path)
	if _portrait.visible:
		_portrait.texture = load(tex_path)
	var game := get_node_or_null("/root/Game")
	var cps: float = SPEEDS.get(str(game.settings.get_value("text_speed")) if game else "fast", 90.0)
	for line in lines:
		_label.text = str(line)
		_label.visible_ratio = 0.0 if cps > 0.0 else 1.0
		_typing = cps > 0.0
		while _typing and _label.visible_ratio < 1.0:
			await get_tree().process_frame
			_label.visible_characters = mini(_label.get_total_character_count(),
				_label.visible_characters + maxi(1, roundi(cps * get_process_delta_time())))
			if _label.visible_characters >= _label.get_total_character_count():
				_label.visible_ratio = 1.0
		_typing = false
		await advanced


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("confirm") or (event is InputEventScreenTouch and event.pressed):
		get_viewport().set_input_as_handled()
		_next()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_next()


func _next() -> void:
	if _typing:
		_typing = false
		_label.visible_ratio = 1.0
	else:
		advanced.emit()
