extends "res://tests/test_case.gd"

const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const DialogBox := preload("res://scripts/ui/dialog_box.gd")
const KinSprite := preload("res://scripts/ui/kin_sprite.gd")
const GameNode := preload("res://scripts/autoload/game.gd")
const OVERWORLD := "res://scenes/overworld/overworld.tscn"

var _tree: SceneTree
var _game: Node
var _prev_state: GameState
var _prev_saves: SaveSystem
var _prev_scene: Node
var _dir := ""


## Arrives on `map_id` the way Router.go_to_map does: a fresh overworld
## scene built from the game state in _ready.
func _arrive(map_id: String, entry: String, state: GameState) -> Node2D:
	GameNode.ensure_input()
	_tree = Engine.get_main_loop() as SceneTree
	_game = _tree.root.get_node("Game")
	_prev_state = _game.state
	_prev_saves = _game.saves
	_prev_scene = _tree.current_scene
	_dir = "user://test_saves/ui_flow_%d" % Time.get_ticks_usec()
	_game.saves = SaveSystem.new(_dir)
	state.player["map_id"] = map_id
	_game.state = state
	_tree.root.get_node("Router").pending_entry = entry
	var ow: Node2D = load(OVERWORLD).instantiate()
	_tree.root.add_child(ow)
	_tree.current_scene = ow
	return ow


func _end(ow: Node2D) -> void:
	_tree.current_scene = _prev_scene
	ow.free()
	_game.saves.delete(SaveSystem.AUTOSAVE)
	DirAccess.remove_absolute(_dir)
	_game.saves = _prev_saves
	_game.state = _prev_state


## Touch controls forced on, as on a phone.
func _controls() -> CanvasLayer:
	var tc: CanvasLayer = TouchControls.new()
	tc.settings = SettingsStore.new("user://unused_settings.cfg")
	tc.settings.set_value("force_touch_controls", true)
	_tree.root.add_child(tc)
	return tc


func _assert_free_to_move(ow: Node2D, tc: CanvasLayer, what: String) -> void:
	eq(_game.state.lock_reason, "", what + ": input unlocked")
	check(not ow._busy, what + ": overworld not busy")
	check(TouchControls.enabled(tc.settings, false) and tc._context_allows(), what + ": controls shown")


func test_second_map_request_cannot_replace_an_in_flight_destination() -> void:
	var state := GameState.new_game("Ivy", Rng.new(1))
	var ow := _arrive("fernway_path_2", "south", state)
	var router := _tree.root.get_node("Router")
	router._busy = true
	router.pending_entry = "south"
	state.lock_reason = "map_transition"
	var before := state.player.duplicate(true)
	var accepted: bool = await router.go_to_map("brookhollow_home", "start")
	eq(accepted, false, "the second request is rejected")
	eq(state.player, before, "the second request cannot change the map or save position")
	eq(router.pending_entry, "south", "the original destination entry remains pending")
	eq(_game.autosave(), ERR_BUSY, "a lifecycle save during travel waits for the destination")
	router._busy = false
	router.pending_entry = ""
	_end(ow)


func test_arriving_home_after_a_lost_battle_releases_the_stale_lock() -> void:
	var s := GameState.new_game("Ivy", Rng.new(1))
	# What a script that warped home mid-cutscene (Juno's lost branch) left behind.
	s.lock_reason = "cutscene"
	var ow := _arrive("brookhollow_home", "door", s)
	var tc := _controls()
	_assert_free_to_move(ow, tc, "home after a loss")
	eq(_game.autosave(), OK, "autosave allowed again")
	tc.free()
	_end(ow)


func test_wild_battle_endings_that_stay_on_the_map_leave_controls_on() -> void:
	var s := GameState.new_game("Ivy", Rng.new(1))
	s.party.add(Kin.create("cindrel", 5, Rng.new(1)))
	var ow := _arrive("fernway_path_1", "", s)
	var tc := _controls()
	var bonded := Kin.create("pipwind", 3, Rng.new(2))
	for out in [{"result": "won"}, {"result": "fled"}, {"result": "bonded", "bonded": bonded}]:
		eq(ow._after_wild_battle(out), false, "%s stays on the map" % out["result"])
		_assert_free_to_move(ow, tc, out["result"])
	tc.free()
	_end(ow)


func test_lumen_needs_the_volt_sigil_and_a_volt_kin_in_the_party() -> void:
	var state := GameState.new_game("Ivy", Rng.new(1))
	state.party.add(Kin.create("zaplet", 20, Rng.new(2)))
	var ow := _arrive("cinderpeak_lower_mine", "start", state)
	check(is_instance_valid(ow._lumen) and not ow._lumen.enabled, "the mine stays dim before the Volt Sigil")
	state.story["sigils"].append("volt")
	ow._refresh_lumen()
	check(ow._lumen.enabled, "the Sigil activates a light carried by the player")
	state.party.members.clear()
	ow._refresh_lumen()
	check(not ow._lumen.enabled, "removing the Volt partner extinguishes the light")
	_end(ow)


func test_text_entry_sits_above_a_phone_keyboard() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var box: CanvasLayer = DialogBox.new()
	tree.root.add_child(box)
	box.ask_text("Give Cindrel a nickname?")
	var top := box.get_viewport().get_visible_rect().size.y * 0.35
	var panel: Rect2 = box._panel.get_global_rect()
	var opts: Rect2 = box._options.get_global_rect()
	check(panel.end.y <= top, "dialogue in the top 35%%: %s" % panel)
	check(opts.end.y <= top, "field and buttons in the top 35%%: %s" % opts)
	check(opts.position.x >= panel.end.x, "side by side: %s %s" % [panel, opts])
	var edit: Node = box._option_list.get_child(0)
	check(edit is LineEdit and edit.virtual_keyboard_enabled, "field opens the phone keyboard")
	box.free()


## Runs `body` with text typed instantly, so show_choice builds its options
## before the (un-awaited) call returns.
func _instant_text(body: Callable) -> void:
	var settings: SettingsStore = (Engine.get_main_loop() as SceneTree).root.get_node("Game").settings
	var speed: Variant = settings.get_value("text_speed")
	settings.set_value("text_speed", "instant")
	body.call()
	settings.set_value("text_speed", speed)


func test_kin_choice_previews_the_focused_kin_and_a_tap_only_picks() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var box: CanvasLayer = DialogBox.new()
	tree.root.add_child(box)
	var got: Array = []
	box.chosen.connect(func(i): got.append(i))
	_instant_text(func(): box.show_choice("Which kin?", [
		{"label": "Cindrel (Ember)", "kin": "cindrel", "about": "A fox kit."},
		{"label": "Drizzlet (Tide)", "kin": "drizzlet", "about": "An otter pup."},
		"Let me think"]))
	var buttons: Array = box._option_list.get_children()
	eq(buttons.size(), 4, "three options and a Choose button")
	var confirm: Button = buttons[3]
	check(box._preview.visible, "preview shown on first show")
	eq(box._preview_name.text, "Cindrel", "first kin previewed")
	eq(box._preview_type.text, "Ember", "its type")
	eq(box._preview_type.get_theme_color("font_color"), KinSprite.element_color("Ember"), "type coloured")
	eq(box._preview_about.text, "A fox kit.", "its about line")
	check(box._preview_art.texture != null, "its art")
	eq(confirm.text, "Choose Cindrel", "Choose takes the first kin")
	buttons[1].grab_focus()
	eq(box._preview_name.text, "Drizzlet", "focus moves the preview")
	eq(box._preview_type.text, "Tide", "and the type")
	eq(confirm.text, "Choose Drizzlet", "focus picks")
	buttons[0].mouse_entered.emit()
	eq(box._preview_name.text, "Cindrel", "hover previews")
	buttons[0].mouse_exited.emit()
	eq(box._preview_name.text, "Drizzlet", "leaving shows the pick again")
	buttons[1].pressed.emit()
	eq(got, [], "a tap on a kin only picks it")
	check(confirm.has_focus(), "and moves focus to Choose")
	confirm.pressed.emit()
	eq(got, [1], "Choose takes the picked kin")
	check(not box._preview.visible, "preview hidden after choosing")
	box.free()


func test_plain_choice_has_no_preview_and_chooses_at_once() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var box: CanvasLayer = DialogBox.new()
	tree.root.add_child(box)
	var got: Array = []
	box.chosen.connect(func(i): got.append(i))
	_instant_text(func(): box.show_choice("Battle?", ["Yes", "No"]))
	var buttons: Array = box._option_list.get_children()
	eq(buttons.size(), 2, "no Choose button")
	check(not box._preview.visible, "no preview")
	buttons[1].pressed.emit()
	eq(got, [1], "pressing chooses")
	box.free()


func test_title_new_game_back_new_game_builds_a_live_name_field() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var title: Control = load("res://scenes/title/title.tscn").instantiate()
	tree.root.add_child(title)
	# No frame passes here: free each screen's old controls at once, as the
	# frame end would, so their deferred grab_focus calls do not fire off-tree.
	var old: Array = title._menu.get_children()
	title._new_game()
	old.map(func(n): n.free())
	var first: LineEdit = title._name_edit
	old = title._menu.get_children()
	title._main()
	check(first.is_queued_for_deletion(), "Back frees the old field")
	old.map(func(n): n.free())
	old = title._menu.get_children()
	title._new_game()
	old.map(func(n): n.free())
	var field: LineEdit = title._name_edit
	check(not field.is_queued_for_deletion(), "the second New Game has a live field")
	check(field.get_parent() == title._menu, "and it is in the menu")
	field.text = "Ivy"
	field.text_submitted.emit("Ivy")
	check(not field.has_focus(), "Enter still closes the keyboard")
	title.free()


func test_manual_overwrite_has_an_explicit_replace_button_and_keeps_backup() -> void:
	var old := GameState.new_game("Previous", Rng.new(1))
	var ow := _arrive("brookhollow_home", "door", old)
	eq(_game.save_slot(1), OK, "previous journey in slot 1")
	var path: String = _game.saves.path_for(1)
	var previous := FileAccess.get_file_as_string(path)
	_game.state.player["name"] = "Current"
	ow.player.position += Vector2(12, 0)
	ow._remember_position(_game.state.player)
	var saved_position: Vector2 = ow.player.position
	_game.state.lock_reason = "menu"
	var menu := preload("res://scripts/ui/pause_menu.gd").new()
	ow.add_child(menu)
	menu._save()
	var slot_card: VBoxContainer = menu._body.get_child(0).get_child(0)
	slot_card.get_child(slot_card.get_child_count() - 1).pressed.emit()
	var confirmation: VBoxContainer = menu._body.get_child(0).get_child(0)
	confirmation.get_child(0).pressed.emit()
	eq(FileAccess.get_file_as_string(path), previous, "cancel preserves the existing save")
	slot_card = menu._body.get_child(0).get_child(0)
	slot_card.get_child(slot_card.get_child_count() - 1).pressed.emit()
	confirmation = menu._body.get_child(0).get_child(0)
	confirmation.get_child(1).pressed.emit()
	var loaded: Dictionary = _game.saves.load(1)
	eq(loaded["state"].player["name"], "Current", "explicit replacement writes the current journey")
	eq(FileAccess.get_file_as_string(path + ".bak"), previous, "the prior file remains recoverable")
	eq(_game.state.lock_reason, "menu", "the pause menu stays active")
	ow.player.position = Vector2.ZERO
	ow._restore_position(loaded["state"].player)
	check(ow.player.position.distance_to(saved_position) <= ow.scale_f, "the replaced save restores the field position")
	_game.saves.delete(1)
	_end(ow)
