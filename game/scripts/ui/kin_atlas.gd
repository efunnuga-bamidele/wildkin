## Read-only field guide, unlocked by Maren after the rival battle.
extends Control

const KinSprite := preload("res://scripts/ui/kin_sprite.gd")

signal closed

var _state: GameState
var _art := TextureRect.new()
var _title := Label.new()
var _detail := Label.new()
var _flip := Button.new()
var _species_id := ""
var _back := false


func _init(state: GameState) -> void:
	_state = state


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop := ColorRect.new()
	backdrop.color = Color("#16221e")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 42)
	add_child(margin)
	var panel := PanelContainer.new()
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#243830")
	surface.set_corner_radius_all(18)
	surface.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", surface)
	margin.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var heading := _label("Kin Atlas", 36)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	GameData.load_all()
	var seen := 0
	for id in GameData.species:
		if entry_status(_state.atlas.get(id, {})) != "Unseen":
			seen += 1
	header.add_child(_label("%d seen   ·   %d bonded    " % [seen, _state.bonded_count()], 22))
	var close := Button.new()
	close.text = "Back"
	close.custom_minimum_size = Vector2(110, 48)
	close.pressed.connect(func(): closed.emit())
	close.pressed.connect(func(): get_node("/root/Sfx").play("menu"))
	header.add_child(close)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(columns)
	var index := ScrollContainer.new()
	index.custom_minimum_size.x = 285
	index.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	index.follow_focus = true
	columns.add_child(index)
	var entries := VBoxContainer.new()
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	index.add_child(entries)
	var group := ButtonGroup.new()
	var ids := GameData.species.keys()
	ids.sort_custom(func(a, b): return int(GameData.species[a]["no"]) < int(GameData.species[b]["no"]))
	var selected: Button
	for id in ids:
		var info: Dictionary = GameData.species[id]
		var status := entry_status(_state.atlas.get(id, {}))
		var row := Button.new()
		row.text = "#%03d   %s" % [int(info["no"]), "???" if status == "Unseen" else info["name"]]
		row.tooltip_text = status
		row.custom_minimum_size.y = 48
		row.toggle_mode = true
		row.button_group = group
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_theme_font_size_override("font_size", 21)
		row.pressed.connect(_select.bind(id))
		row.pressed.connect(func(): get_node("/root/Sfx").play("menu"))
		entries.add_child(row)
		if selected == null or (_species_id.is_empty() and status != "Unseen"):
			selected = row
			if status != "Unseen":
				_species_id = id
	var info_panel := VBoxContainer.new()
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(info_panel)
	_title.add_theme_font_size_override("font_size", 30)
	info_panel.add_child(_title)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.custom_minimum_size.y = 170
	_art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_panel.add_child(_art)
	_flip.custom_minimum_size.y = 46
	_flip.pressed.connect(func(): _back = not _back; _update_entry())
	_flip.pressed.connect(func(): get_node("/root/Sfx").play("menu"))
	info_panel.add_child(_flip)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_theme_font_size_override("font_size", 22)
	info_panel.add_child(_detail)
	if _species_id.is_empty():
		_species_id = ids[0]
	selected.button_pressed = true
	selected.grab_focus.call_deferred()
	_update_entry()


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label


static func entry_status(record: Dictionary) -> String:
	if record.get("bonded", false):
		return "Bonded"
	return "Seen" if int(record.get("seen", 0)) > 0 else "Unseen"


func _select(id: String) -> void:
	_species_id = id
	_back = false
	_update_entry()


func _update_entry() -> void:
	var info := GameData.species_data(_species_id)
	var status := entry_status(_state.atlas.get(_species_id, {}))
	_art.texture = null
	_flip.hide()
	_title.text = "#%03d   %s" % [int(info["no"]), "???" if status == "Unseen" else info["name"]]
	var locations := wild_locations(_species_id)
	var encounter_hint := "\nWild encounters: " + " · ".join(locations) if not locations.is_empty() else ""
	if status == "Unseen":
		_detail.text = "Unseen" + encounter_hint
		return
	var front := KinSprite.species_art_path(_species_id, false)
	var back := KinSprite.species_art_path(_species_id, true)
	_flip.visible = ResourceLoader.exists(front) and ResourceLoader.exists(back)
	_flip.text = "Show front" if _back else "Show back"
	var path := back if _back or not ResourceLoader.exists(front) else front
	if ResourceLoader.exists(path):
		_art.texture = load(path)
	_detail.text = "%s   ·   %s\nHabitat: %s\n%s" % [status, info["element"], info["habitat"], info["description"]]
	_detail.text += encounter_hint


## Use the same encounter tables as the overworld so the guide stays accurate.
static func wild_locations(species_id: String) -> PackedStringArray:
	var periods_by_location := {}
	var field_locations := PackedStringArray()
	for file in DirAccess.get_files_at("res://data/maps"):
		if not file.ends_with(".json"):
			continue
		var map: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/" + file))
		if not map is Dictionary:
			continue
		var encounters: Dictionary = map.get("encounters", {})
		var name: String = map.get("name", file.get_basename())
		for sign in map.get("signs", []):
			if str(sign.get("id", "")).begins_with("field_tracks_") and _has_wild_species(sign["script"], species_id):
				field_locations.append("%s (%s)" % [name, sign["prompt"]])
		for period in ["day", "night"]:
			for encounter in encounters.get(period, []):
				if encounter[0] == species_id and float(encounter[3]) > 0:
					var periods: Dictionary = periods_by_location.get_or_add(name, {})
					periods[period] = true
					break
	var locations := PackedStringArray()
	for name in periods_by_location:
		var periods: Dictionary = periods_by_location[name]
		var timing := "day & night" if periods.size() == 2 else str(periods.keys()[0])
		locations.append("%s (%s)" % [name, timing])
	locations.append_array(field_locations)
	return locations


static func _has_wild_species(steps: Array, species_id: String) -> bool:
	for step in steps:
		if step.get("do") == "wild_battle" and step.get("species") == species_id:
			return true
		for branch in step.get("cases", []) + step.get("options", []):
			if _has_wild_species(branch.get("steps", []), species_id):
				return true
	return false
