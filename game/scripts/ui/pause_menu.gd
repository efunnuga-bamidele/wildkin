## Field guide menu: Wildkin's own painted take on a compact handheld RPG menu.
extends CanvasLayer

const OptionsPanel := preload("res://scripts/ui/options_panel.gd")
const KinAtlas := preload("res://scripts/ui/kin_atlas.gd")
const KinSprite := preload("res://scripts/ui/kin_sprite.gd")

signal closed

const INK := Color("#203a34")
const PAPER := Color("#fff7df")
const GOLD := Color("#c69b54")

var _shell: PanelContainer
var _rail: VBoxContainer
var _content: VBoxContainer
var _body: VBoxContainer
var _atlas: Control
var _switch_from := -1
var _notice_text := ""


func _ready() -> void:
	layer = 40
	var veil := ColorRect.new()
	veil.color = Color(0.035, 0.085, 0.075, 0.76)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 35)
	margin.add_theme_constant_override("margin_right", 35)
	margin.add_theme_constant_override("margin_top", 25)
	margin.add_theme_constant_override("margin_bottom", 25)
	add_child(margin)
	_shell = PanelContainer.new()
	_shell.add_theme_stylebox_override("panel", _style(PAPER, GOLD, 20, 4))
	margin.add_child(_shell)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 0)
	_shell.add_child(layout)
	var sidebar := PanelContainer.new()
	sidebar.custom_minimum_size.x = 235
	sidebar.add_theme_stylebox_override("panel", _style(Color("#284d42"), Color("#284d42"), 12, 0))
	layout.add_child(sidebar)
	_rail = VBoxContainer.new()
	_rail.add_theme_constant_override("separation", 6)
	sidebar.add_child(_rail)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 10)
	layout.add_child(_content)
	_build_nav()
	_home()
	_shell.modulate.a = 0.0
	create_tween().tween_property(_shell, "modulate:a", 1.0, 0.18)


func _style(fill: Color, border: Color, radius: int = 14, width: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(14)
	return sb


func _label(value: String, size: int = 23, color: Color = INK) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(value: String, callback: Callable, parent: Node, primary: bool = false) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 49
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", PAPER if primary else INK)
	button.add_theme_color_override("font_focus_color", PAPER if primary else INK)
	button.add_theme_color_override("font_hover_color", PAPER if primary else INK)
	button.add_theme_color_override("font_pressed_color", PAPER if primary else INK)
	button.add_theme_stylebox_override("normal", _style(Color("#315e4d") if primary else Color("#f2e5c7"), GOLD))
	button.add_theme_stylebox_override("hover", _style(Color("#427d61") if primary else Color("#ffe8a8"), GOLD))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, Color("#f2b650"), 14, 3))
	button.pressed.connect(func(): get_node("/root/Sfx").play("menu"))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _build_nav() -> void:
	_rail.add_child(_label("WILDKIN", 30, PAPER))
	_rail.add_child(_label("FIELD GUIDE", 16, Color("#d4bf8a")))
	for entry in [["Overview", _home], ["Party", _party], ["Bag", _bag], ["Journal", _journal],
			["Save", _save], ["Options", _options]]:
		_button(entry[0], entry[1], _rail)
	if get_node("/root/Game").state.story["flags"].get("got_atlas", false):
		_button("Kin Atlas", _open_atlas, _rail)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rail.add_child(spacer)
	_button("Return to game", _close, _rail, true).grab_focus.call_deferred()
	_button("Title screen", func(): _close(); get_node("/root/Router").change_scene(get_node("/root/Router").TITLE), _rail)


func _page(title: String, subtitle: String) -> void:
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", _style(Color("#e7d9ad"), GOLD, 10, 0))
	_content.add_child(top)
	var heading := VBoxContainer.new()
	top.add_child(heading)
	heading.add_child(_label(title, 31))
	heading.add_child(_label(subtitle, 17, Color("#61756a")))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_content.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_body)
	if _notice_text != "":
		var notice := _label(_notice_text, 19, Color("#346b52"))
		_body.add_child(notice)
		_notice_text = ""


func _card(parent: Node) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(Color("#fffdf3"), Color("#d8be86")))
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)
	return column


func _home() -> void:
	_page("Adventure", "Your journey at a glance")
	var game := get_node("/root/Game")
	var st: GameState = game.state
	var card := _card(_body)
	card.add_child(_label(str(st.player["name"]), 29))
	card.add_child(_label("%s   •   %d sigils   •   %d kin bonded" % [
		str(st.player["map_id"]).replace("_", " ").capitalize(), st.story["sigils"].size(), st.bonded_count()], 21))
	var time: int = st.meta["playtime_seconds"]
	card.add_child(_label("Play time  %d:%02d" % [time / 3600, (time / 60) % 60], 19))
	var map_file := "res://data/maps/%s.json" % st.player["map_id"]
	if FileAccess.file_exists(map_file):
		var map_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(map_file))
		var path: String = map_data.get("image", "")
		if ResourceLoader.exists(path):
			var location := _card(_body)
			location.add_child(_label("Current location", 26))
			var painting := TextureRect.new()
			painting.texture = load(path)
			painting.custom_minimum_size.y = 240
			painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			painting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			location.add_child(painting)
	var next := _card(_body)
	next.add_child(_label("Where to next?", 26))
	next.add_child(_label("Explore, meet kin, follow clues, and challenge the Wardens.", 21))


func _party() -> void:
	_page("Party", "Choose a kin for its summary, or move it to another slot")
	var members: Array = get_node("/root/Game").state.party.members
	if members.is_empty():
		_body.add_child(_label("No kin have joined you yet."))
		return
	for i in members.size():
		var k: Kin = members[i]
		var card := _card(_body)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		var art := TextureRect.new()
		art.custom_minimum_size = Vector2(100, 100)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var path := KinSprite.species_art_path(k.species_id, false)
		if ResourceLoader.exists(path):
			art.texture = load(path)
		row.add_child(art)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(_label("%d  %s   Lv %d" % [i + 1, k.display_name(), k.level], 24))
		info.add_child(_label("%s  •  %s" % [k.element(), "Healthy" if k.status == "" else k.status.capitalize()], 18))
		var hp := ProgressBar.new()
		hp.custom_minimum_size.y = 17
		hp.show_percentage = false
		hp.max_value = k.max_hp()
		hp.value = k.hp
		hp.add_theme_stylebox_override("background", _style(Color("#d8dac8"), Color.TRANSPARENT, 8, 0))
		hp.add_theme_stylebox_override("fill", _style(Color("#5dbb6a") if k.hp > k.max_hp() / 2 else Color("#d4a642"), Color.TRANSPARENT, 8, 0))
		info.add_child(hp)
		info.add_child(_label("HP  %d / %d" % [k.hp, k.max_hp()], 18))
		var actions := HBoxContainer.new()
		card.add_child(actions)
		_button("Summary", _party_detail.bind(i), actions)
		_button("Place here" if _switch_from >= 0 else "Move", _party_move.bind(i), actions)
	if _switch_from >= 0:
		_body.add_child(_label("Select a destination for %s." % members[_switch_from].display_name(), 19))


func _party_move(index: int) -> void:
	if _switch_from < 0:
		_switch_from = index
	else:
		get_node("/root/Game").state.party.swap(_switch_from, index)
		_switch_from = -1
	_party()


func _party_detail(index: int) -> void:
	var k: Kin = get_node("/root/Game").state.party.members[index]
	_page(k.display_name(), "Kin summary")
	var card := _card(_body)
	var art := TextureRect.new()
	art.custom_minimum_size.y = 230
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var path := KinSprite.species_art_path(k.species_id, false)
	if ResourceLoader.exists(path):
		art.texture = load(path)
	card.add_child(art)
	card.add_child(_label("%s  •  Level %d  •  HP %d/%d" % [k.element(), k.level, k.hp, k.max_hp()], 21))
	card.add_child(_label("Met at %s" % str(k.met_location).replace("_", " ").capitalize(), 18))
	for move in k.moves:
		card.add_child(_label("%s  •  %d uses" % [GameData.move(move["id"])["name"], move["uses"]], 19))
	_button("Back to Party", _party, _body, true)


func _bag(pocket: String = "care", selected: String = "") -> void:
	_page("Bag", "Choose a pocket, inspect an item, then use it where possible")
	var bag: Bag = get_node("/root/Game").state.bag
	var tabs := HBoxContainer.new()
	_body.add_child(tabs)
	var pockets := ["care", "charm", "battle", "field", "held", "key", "evolve", "treasure"]
	for tab in pockets:
		if bag.items_in(tab).is_empty() and tab != pocket:
			continue
		_button(tab.capitalize(), _bag.bind(tab, ""), tabs, tab == pocket)
	var ids := bag.items_in(pocket)
	if ids.is_empty():
		_body.add_child(_label("This pocket is empty."))
		return
	if selected == "" or not ids.has(selected):
		selected = ids[0]
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	_body.add_child(columns)
	var list := _card(columns)
	list.custom_minimum_size.x = 320
	for id in ids:
		_button("%s  ×%d" % [GameData.item(id)["name"], bag.count(id)], _bag.bind(pocket, id), list, id == selected)
	var detail := _card(columns)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var icon_path := "res://assets/items/%s.png" % selected
	if ResourceLoader.exists(icon_path):
		var icon := TextureRect.new()
		icon.texture = load(icon_path)
		icon.custom_minimum_size.y = 170
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		detail.add_child(icon)
	detail.add_child(_label(GameData.item(selected)["name"], 25))
	detail.add_child(_label(GameData.item(selected)["desc"], 19))
	if pocket == "care":
		_button("Use on a kin", _item_targets.bind(selected, pocket), detail, true)
	else:
		detail.add_child(_label("Use this item during the appropriate adventure event.", 17))


func _item_targets(id: String, pocket: String) -> void:
	_page("Use %s" % GameData.item(id)["name"], "Choose a kin to receive this item")
	for k in get_node("/root/Game").state.party.members:
		_button("%s   HP %d/%d   %s" % [k.display_name(), k.hp, k.max_hp(), k.status],
			_apply_item_to_kin.bind(id, pocket, k), _body)
	_button("Back to Bag", _bag.bind(pocket, id), _body)


func _apply_item_to_kin(id: String, pocket: String, kin: Kin) -> void:
	if GameData.item(id)["data"].has("restore_uses"):
		_move_targets(id, pocket, kin)
		return
	_apply_item_to_move(id, pocket, kin, "")


func _move_targets(id: String, pocket: String, kin: Kin) -> void:
	_page("Use %s" % GameData.item(id)["name"], "Choose a move for %s" % kin.display_name())
	for move in kin.moves:
		var move_id: String = move["id"]
		var maximum: int = GameData.move(move_id)["uses"]
		_button("%s   %d/%d uses" % [GameData.move(move_id)["name"], move["uses"], maximum],
			_apply_item_to_move.bind(id, pocket, kin, move_id), _body)
	_button("Back to Bag", _bag.bind(pocket, id), _body)


func _apply_item_to_move(id: String, pocket: String, kin: Kin, move_id: String) -> void:
	if apply_care_item(get_node("/root/Game").state.bag, id, kin, move_id):
		get_node("/root/Sfx").play("heal")
		_notice_text = "%s used on %s." % [GameData.item(id)["name"], kin.display_name()]
	else:
		_notice_text = "It would have no effect."
	_bag(pocket)


static func apply_care_item(bag: Bag, id: String, kin: Kin, move_id: String = "") -> bool:
	if bag.count(id) == 0 or GameData.item(id)["pocket"] != "care":
		return false
	var data: Dictionary = GameData.item(id)["data"]
	var changed := false
	if data.has("revive") and kin.hp <= 0:
		kin.hp = maxi(1, roundi(kin.max_hp() * float(data["revive"])))
		changed = true
	elif data.has("heal") and kin.hp > 0 and kin.hp < kin.max_hp():
		kin.hp = mini(kin.max_hp(), kin.hp + int(data["heal"]))
		changed = true
	if data.has("cure") and kin.status != "" and (data["cure"] == "all" or data["cure"] == kin.status):
		kin.status = ""
		kin.status_turns = 0
		changed = true
	if data.has("restore_uses") and move_id != "":
		for move in kin.moves:
			if move["id"] != move_id:
				continue
			var maximum: int = GameData.move(move["id"])["uses"]
			if move["uses"] < maximum:
				move["uses"] = mini(maximum, move["uses"] + int(data["restore_uses"]))
				changed = true
	if changed:
		bag.remove(id)
	return changed


func _journal() -> void:
	_page("Journal", "Mysteries and clues you have found")
	for page in journal_lines(get_node("/root/Game").state.story["flags"]):
		var card := _card(_body)
		for line in str(page).split("\n"):
			card.add_child(_label(line, 21 if not line.begins_with("-") else 18))


static func journal_lines(flags: Dictionary) -> Array:
	GameData.load_all()
	var pages: Array = []
	for id in GameData.mysteries:
		if not flags.get("mystery_%s_started" % id, false):
			continue
		var m := GameData.mystery(id)
		var solved: bool = flags.get("mystery_%s_solved" % id, false)
		var lines := ["%s (%s)" % [m["title"], "Solved" if solved else "Unsolved"]]
		for c in m["clues"]:
			if flags.get("clue_" + str(c["id"]), false):
				lines.append("- " + str(c["text"]))
		if lines.size() == 1:
			lines.append(str(m["hook"]))
			lines.append("No clues yet.")
		pages.append("\n".join(lines))
	return pages if not pages.is_empty() else ["Your Journal is empty. Keep an eye out for mysteries."]


func _save() -> void:
	_page("Save", "Record your journey in one of three slots")
	var game := get_node("/root/Game")
	for summary in game.saves.list_slots():
		if summary["slot"] == SaveSystem.AUTOSAVE:
			continue
		var slot: int = summary["slot"]
		var card := _card(_body)
		card.add_child(_label("Slot %d  •  %s" % [slot, summary.get("player_name", "Empty") if summary["ok"] else "Empty"], 25))
		if summary["ok"]:
			var duration: int = summary["playtime_seconds"]
			card.add_child(_label("%s   •   %d sigils   •   %d:%02d played" % [
				str(summary["map_id"]).replace("_", " ").capitalize(), summary["sigils"],
				duration / 3600, (duration / 60) % 60], 18))
		_button("Save here", _save_to.bind(slot, summary["exists"]), card, true)


func _save_to(slot: int, exists: bool) -> void:
	if exists and not await _confirm("Replace the save in slot %d?" % slot):
		return
	var game := get_node("/root/Game")
	var reason: String = game.state.lock_reason
	game.state.lock_reason = ""
	var err: Error = game.save_slot(slot)
	game.state.lock_reason = reason
	_notice_text = "Saved to slot %d." % slot if err == OK else "Could not save: %s" % error_string(err)
	_save()


func _confirm(question: String) -> bool:
	var dlg := ConfirmationDialog.new()
	dlg.dialog_text = question
	add_child(dlg)
	dlg.popup_centered()
	var accepted := [false]
	dlg.confirmed.connect(func(): accepted[0] = true)
	await dlg.visibility_changed
	dlg.queue_free()
	return accepted[0]


func _options() -> void:
	_page("Options", "Adjust sound, text, animation and touch controls")
	var panel := OptionsPanel.new(get_node("/root/Game").settings)
	panel.done.connect(_home)
	_body.add_child(panel)


func _open_atlas() -> void:
	_shell.hide()
	_atlas = KinAtlas.new(get_node("/root/Game").state)
	_atlas.closed.connect(_close_atlas)
	add_child(_atlas)


func _close_atlas() -> void:
	_atlas.queue_free()
	_atlas = null
	_shell.show()
	_home()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_atlas):
			_close_atlas()
		else:
			_close()


func _close() -> void:
	closed.emit()
