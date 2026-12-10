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
	if st.story["sigils"].has("gale"):
		_button("Glide to a Hearth Shrine", _glide, card, true)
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
	next.add_child(_label(next_destination(st.story["flags"]), 21))


func _glide() -> void:
	_page("Glide", "Return to a Hearth Shrine where you have rested.")
	var state: GameState = get_node("/root/Game").state
	var destinations := state.glide_destinations()
	if destinations.is_empty():
		_body.add_child(_label("Rest at a Hearth Shrine to add it as a destination."))
	for map_id in destinations:
		var path := "res://data/maps/%s.json" % map_id
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var name := "Fernway Path 2" if map_id == "fernway_path_2" else str(data["name"])
		_button(name, _glide_to.bind(map_id), _body, true)
	_button("Back to Adventure", _home, _body).grab_focus()


func _glide_to(map_id: String) -> void:
	var state: GameState = get_node("/root/Game").state
	if not state.glide_destinations().has(map_id):
		return
	get_node("/root/Router").go_to_map(map_id, "shrine")
	_close()


static func next_destination(flags: Dictionary) -> String:
	if not flags.get("starter", false):
		return "Meet Elder Maren at the observatory in Brookhollow to choose your first kin."
	if not flags.get("juno_battled", false):
		return "Head out on Fernway Path and meet Juno."
	if not flags.get("grove_sigil", false):
		if not flags.get("fernway_nim_won", false):
			return "Speak to Trailkeeper Nim beside the west fork on the first Fernway path."
		if not flags.get("fernway_perrin_won", false):
			return "Take Nim’s beacon to Perrin near the bridge on the second Fernway path."
		if not flags.get("fernway_snare_freed", false):
			return "Find Sela by the shrine on the second Fernway path and free the trapped Glimmerfin."
		if not flags.get("mossgate_sedge_won", false):
			return "Meet Gardener Sedge in the Mossgate square."
		if not flags.get("mossgate_toma_won", false):
			return "Bring Sedge’s report to Toma beside the Mossgate market."
		if not flags.get("grove_fern_won", false):
			return "Help Fern prepare Oren’s greenhouse for the Warden challenge."
		return "Speak to Oren at the north end of the greenhouse."
	if not flags.get("mystery_vanishing_glimmerfin_solved", false):
		return "Take Fernway's west road to Saltreach and help Detective Rowan investigate the missing Glimmerfin."
	if not flags.get("tide_sigil", false):
		if not flags.get("bram_manifest_recovered", false):
			return "Speak to Bram near Rowan to recover the harbour manifest."
		if not flags.get("salt_dock_check_won", false):
			return "Show the manifest to Iona, west of the harbour well."
		if not flags.get("salt_rope_landing_won", false):
			return "Take the north service path to the headland and help Leda."
		if not flags.get("salt_false_lights_won", false):
			return "Speak to Elian by the signal hut at Saltreach Headland."
		if not flags.get("salt_wren_won", false):
			return "Confront Captain Wren by the lighthouse steps."
		if not flags.get("salt_signal_test_won", false):
			return "Help Dara test a safe lighthouse signal."
		return "Return to Saltreach and challenge Marisol at the Tide Hall."
	if not flags.get("ember_sigil", false):
		if not flags.get("mystery_silent_mine_solved", false):
			return "Bring Bram’s manifest to Tamsin in Cinderpeak and investigate the silent mine."
		if not flags.get("cinder_olen_won", false):
			return "Speak to Lamp Lead Olen by Cinderpeak’s central hearth."
		if not flags.get("cinder_shift_team_won", false):
			return "Enter the lower mine beneath the old tunnel mouth and meet Ada."
		if not flags.get("cinder_cart_keeper_won", false):
			return "Find cart keeper Ellis on the west side of the lower mine."
		if not flags.get("cinder_relay_watch_won", false):
			return "Recover the shipment log from the relay watch."
		if not flags.get("cinder_hoist_guard_won", false):
			return "Ask Dea to disconnect the hoist interlock."
		if not flags.get("cinder_bell_rerouted", false):
			return "Reroute the safety bell on the east wall."
		if not flags.get("cinder_grate_trial_won", false):
			return "Help Sil lift the grate after the safety bell rings."
		if not flags.get("cinder_signal_crew_won", false):
			return "Report to Rescue Chief Lark in the lower mine."
		return "Bring the shipment log back to Brann at the Forge Hall."
	if not flags.get("gale_sigil", false):
		if not flags.get("clue_ashlow_letter_partner", false):
			return "Ask the Galewatch post clerk about the wrecked courier basket, then read the letter rack."
		if not flags.get("gale_porter_won", false):
			return "Speak to Post Runner Eleri by the market path."
		if not flags.get("gale_lio_run_won", false):
			return "Take the trail beside the Watch House to meet Lio on the courier ridge."
		if not flags.get("gale_lumi_run_won", false):
			return "Compare Lio’s dispatch with Lumi’s copy across the ridge."
		if not flags.get("gale_interceptor_won", false):
			return "Intercept the false courier at the west signal post."
		if not flags.get("gale_mast_realigned", false):
			return "Disconnect the false dispatch and realign the relay mast."
		if not flags.get("gale_mast_test_won", false):
			return "Ask Sorrel to test the repaired relay."
		if not flags.get("gale_relay_watch_won", false):
			return "Report to the ridge watch."
		return "Bring the forged dispatch back to Ilka at the Watch House."
	if not flags.get("voltara_relay_live", false) and not flags.get("volt_sigil", false):
		return "Take the tram from Galewatch to Voltara and restore power at the depot relay."
	if not flags.get("volt_sigil", false):
		return "Challenge Dex in Voltara's Volt Hall."
	if not flags.get("voltara_auction_lead", false):
		return "Find Pip east of Voltara's square to ask about the Night Auction."
	if not flags.get("night_auction_closed", false):
		if not flags.get("voltara_clearance_won", false) and not flags.get("auction_broker_beaten", false):
			return "Take Pip’s ticket to the freight yard west of Volt Hall and get the dispatch stamp."
		return "Use Pip’s stamped ticket at the east service door to enter the Night Auction."
	if not flags.get("rowan_has_auction_records", false):
		return "Bring the Night Auction records to Rowan in Voltara's square."
	if not flags.get("rimefall_shelters_safe", false):
		return "Take the northbound tram from Voltara and check the west shelter in Rimefall."
	if not flags.get("frost_sigil", false):
		return "Challenge Sigrun at Rimefall's Frost Hall."
	if not flags.get("mystery_frozen_choir_solved", false) and not flags.get("rimefall_herd_evidence", false):
		return "Search Rimefall’s east hut for the Frozen Choir case, or follow the rescue trail beside Frost Hall."
	if not flags.get("rimefall_herd_evidence", false):
		return "Follow the high pass east of Frost Hall. Look for tracks beyond the rescue camp."
	if not flags.get("rimefall_mira_escort", false):
		return "Bring the recording to Mira at the rescue camp."
	if not flags.get("rimefall_vanguard_truce", false):
		return "Speak to Thorne at the rescue camp to start the evacuation."
	if not flags.get("ironhold_bell_diagnosed", false):
		if not flags.get("winter_supplies_won", false):
			return "Take the east path from the high pass to bring supplies to the shelter basin."
		if not flags.get("winter_ice_team_won", false):
			return "Meet Aline on the east side of the basin and guide the cart around the ice."
		if not flags.get("winter_cold_run_won", false):
			return "Ask Jorah to place the last shelter marker."
		if not flags.get("winter_signal_watch_won", false):
			return "Speak to Rell by the pond to confirm the route signal."
		return "Take the ore road north of the rescue camp. Inspect the bell at Ironhold’s west workshop."
	if not flags.get("iron_sigil", false):
		return "Bring the test results to Kael at Ironhold’s Iron Hall."
	if not flags.get("ironhold_arlo_cleared", false):
		return "Enter the east depot and check the foundry’s west forge station."
	if not flags.get("ironhold_quill_cleared", false):
		return "Reach the east shutter and stop the Assembly patrol."
	if not flags.get("ironhold_kin_rescued", false):
		if not flags.get("ironhold_unit_cleared", false):
			if not flags.get("ironhold_floor_escort_won", false):
				return "Meet Floor Lead Bren in the west aisle of the foundry."
			if not flags.get("ironhold_pressure_check_won", false):
				return "Help Vela test the pressure cutoff in the east aisle."
			if not flags.get("ironhold_signal_check_won", false):
				return "Ask Kellan to open a live channel for the recorder."
		return "Reach the central recorder and free the kin held there."
	if not flags.get("hollowmoor_relay_live", false):
		return "Follow Carillon’s signal through Ironhold’s north road and tune the relay at Hollowmoor."
	if not flags.get("shade_sigil", false):
		if not flags.get("moor_lamp_check", false):
			return "Help Tess test the causeway lamps in Hollowmoor."
		if not flags.get("moor_bank_check", false):
			return "Take the relay readings to Reed on the east bank."
		if not flags.get("moor_portable_check", false):
			return "Help Lark position the portable relay."
		if not flags.get("moor_watch_check", false):
			return "Report to Harl, the Wardstone watch keeper."
		return "Speak to Nyra in front of Hollowmoor’s hall."
	if not flags.get("stillheart_wren_cleared", false):
		return "Cross the eastern causeway to Stillheart Citadel and open the west vent gate."
	if not flags.get("stillheart_evacuated", false):
		if not flags.get("citadel_headcount", false):
			return "Get the evacuation headcount from Orin."
		if not flags.get("citadel_stairs_clear", false):
			return "Help Tevi clear the stairs."
		if not flags.get("citadel_west_ready", false):
			return "Check the west group with Lee."
		if not flags.get("citadel_door_ready", false):
			return "Ask Merrit to check the outer doors."
		if not flags.get("citadel_route_ready", false):
			return "Send the evacuation route to Juno through Alen."
		return "Tell Juno the vent gate is open so she can evacuate the Citadel."
	if not flags.get("stillheart_restored", false):
		return "Reach the Citadel dais and restore control to the local Wardstones."
	if not flags.get("lantern_council_complete", false):
		return "Climb the summit path west of Nyra’s hall. Challenge the Council seats in order."
	if not flags.get("brookhollow_homecoming", false):
		return "Return home from the Sanctum and speak to your parent in Brookhollow."
	if not flags.get("wildkin_credits_seen", false):
		return "Speak to your parent in Brookhollow to see the closing credits."
	if not flags.get("postgame_nyxhal_bonded", false):
		return "Return to the Stillheart Wardstone. Nyxhal is waiting."
	if not flags.get("postgame_lumora_bonded", false):
		return "Descend from Stillheart Citadel to the Heartspring to meet Lumora."
	if not flags.get("postgame_aeonhart_bonded", false):
		return "Complete the Kin Atlas to open the Vault of Origins east of the Heartspring."
	return "Revisit the Council for weekly rematches or open the Journal for unfinished investigations."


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
	var state: GameState = get_node("/root/Game").state
	var k: Kin = state.party.members[index]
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
	if Progression.can_evolve(k):
		var target := str(GameData.species_data(k.species()["evolves_to"])["name"])
		_button("Evolve into " + target, _confirm_evolution.bind(index, target), _body)
	else:
		var item := state.evolution_item(k)
		if not item.is_empty():
			var target := str(GameData.species_data(k.species()["evolves_to"])["name"])
			_button("Use " + str(GameData.item(item)["name"]), _confirm_evolution.bind(index, target, item), _body)
	_button("Back to Party", _party, _body, true)


func _confirm_evolution(index: int, target: String, item: String = "") -> void:
	var state: GameState = get_node("/root/Game").state
	var kin: Kin = state.party.members[index]
	var detail := "Evolution changes its form and stats while keeping its moves."
	if not item.is_empty():
		detail += " Uses one %s." % GameData.item(item)["name"]
	_page("Evolve %s?" % kin.display_name(), detail)
	_button("Evolve into " + target, func():
		if state.evolve_party_member(index, item):
			_notice_text = "%s joined the Kin Atlas." % target
		_party_detail(index), _body, true)
	_button("Keep current form", _party_detail.bind(index), _body)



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
	var item: Dictionary = GameData.item(selected)
	var icon_path := "res://assets/items/%s.png" % ("rod" if item["data"].has("rod") else selected)
	if ResourceLoader.exists(icon_path):
		var icon := TextureRect.new()
		icon.texture = load(icon_path)
		icon.custom_minimum_size.y = 170
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		detail.add_child(icon)
	detail.add_child(_label(item["name"], 25))
	detail.add_child(_label(item["desc"], 19))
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
	_page("Journal", "Investigations and practice matches")
	var state: GameState = get_node("/root/Game").state
	var progress := state.practice_progress()
	var record := _card(_body)
	record.add_child(_label("Optional matches", 24))
	var bar := ProgressBar.new()
	bar.max_value = progress.y
	bar.value = progress.x
	bar.show_percentage = false
	bar.custom_minimum_size.y = 10
	record.add_child(bar)
	record.add_child(_label("%d of %d won" % [progress.x, progress.y], 19))
	var quests := quest_lines(state.story["flags"])
	var quest_card := _card(_body)
	quest_card.add_child(_label("Side quests", 24))
	quest_card.add_child(_label(quests[0], 19))
	for page in quests.slice(1):
		var card := _card(_body)
		for line in str(page).split("\n"):
			card.add_child(_label(line, 21 if not line.begins_with("-") else 18))
	for page in journal_lines(state.story["flags"]):
		var card := _card(_body)
		for line in str(page).split("\n"):
			card.add_child(_label(line, 21 if not line.begins_with("-") else 18))


## A summary line, one page per side quest in progress with its next step,
## then one page listing the finished quests.
static func quest_lines(flags: Dictionary) -> Array:
	GameData.load_all()
	var pages: Array = []
	var done_titles: Array = []
	for id in GameData.quests:
		var q: Dictionary = GameData.quests[id]
		if flags.get("quest_%s_done" % id, false):
			done_titles.append(str(q["title"]))
			continue
		if not flags.get("quest_%s_started" % id, false):
			continue
		var next := ""
		for step in q["steps"]:
			if not flags.get(step["flag"], false):
				next = str(step["text"])
				break
		pages.append("%s (%s, In progress)\n- %s" % [q["title"], q["region"], next])
	var summary := "%d of %d done" % [done_titles.size(), GameData.quests.size()]
	if pages.is_empty() and done_titles.is_empty():
		summary += ". Talk to people in town to find side quests."
	if not done_titles.is_empty():
		pages.append("Done (%d)\n- %s" % [done_titles.size(), ", ".join(done_titles)])
	return [summary] + pages


static func journal_lines(flags: Dictionary) -> Array:
	GameData.load_all()
	var pages: Array = []
	if flags.get("voltara_auction_lead", false):
		var ticket_note := "Take the ticket to the freight office for a clearance stamp."
		if flags.get("voltara_clearance_won", false):
			ticket_note = "Yara stamped the ticket. The east service door is open."
		if flags.get("auction_broker_beaten", false) or flags.get("night_auction_closed", false):
			ticket_note = "The ticket still opens the east service door."
		pages.append("The Brass Ticket\n- Pip gave you a ticket to the Night Auction.\n- " + ticket_note)
	if flags.get("read_brookhollow_notebook", false):
		pages.append("The Quiet Brook\n- Glimmerfin call to one another at dusk. If the calls stop, look upstream along Fernway.")
	if flags.get("bram_manifest_recovered", false):
		var manifest_note := "Show Foreman Tamsin the details in Cinderpeak."
		if flags.get("tamsin_read_manifest", false):
			manifest_note = "Tamsin confirmed the shipment came from the lower mine."
		pages.append("The Harbour Manifest\n- Bram's copy records an ore shipment from Cinderpeak.\n- " + manifest_note)
	if flags.get("fernway_snare_freed", false):
		var fernway_note := "Wynn in Mossgate can explain why the Glimmerfin's call returned."
		if flags.get("wynn_heard_fernway_report", false):
			fernway_note = "Wynn asked you to tell Oren at the greenhouse."
		if flags.get("grove_sigil", false):
			fernway_note = "The snare carried a Saltreach tag. Rowan can investigate it."
		pages.append("The Fernway Snare\n- You and Sela freed a trapped Glimmerfin.\n- " + fernway_note)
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
	return pages if not pages.is_empty() else ["No investigations recorded yet."]


func _save() -> void:
	_page("Save", "Record your journey in one of three slots")
	var game := get_node("/root/Game")
	for summary in game.saves.list_slots():
		if summary["slot"] == SaveSystem.AUTOSAVE:
			continue
		var slot: int = summary["slot"]
		var card := _card(_body)
		card.add_child(_label("Slot %d  •  %s" % [slot, summary.get("player_name", "Empty") if summary["ok"] else ("Unreadable" if summary["exists"] else "Empty")], 25))
		if summary["ok"]:
			var duration: int = summary["playtime_seconds"]
			card.add_child(_label("%s   •   %d sigils   •   %d:%02d played" % [
				str(summary["map_id"]).replace("_", " ").capitalize(), summary["sigils"],
				duration / 3600, (duration / 60) % 60], 18))
		if summary["exists"]:
			_button("Overwrite slot %d" % slot, _ask_overwrite.bind(slot, summary["ok"]), card, true)
		else:
			_button("Save here", _save_to.bind(slot), card, true)


func _ask_overwrite(slot: int, readable: bool) -> void:
	var detail := "This replaces the journey in slot %d." if readable else "Slot %d contains an unreadable save."
	_page("Overwrite save", detail % slot)
	var card := _card(_body)
	_button("Keep existing save", _save, card).grab_focus()
	_button("Replace slot %d" % slot, _save_to.bind(slot), card, true)


func _save_to(slot: int) -> void:
	var game := get_node("/root/Game")
	var reason: String = game.state.lock_reason
	if reason == "menu":
		game.state.lock_reason = ""
	var err: Error = game.save_slot(slot)
	game.state.lock_reason = reason
	_notice_text = "Saved to slot %d." % slot if err == OK else "Could not save: %s" % error_string(err)
	_save()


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
