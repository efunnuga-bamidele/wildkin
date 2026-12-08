extends "res://tests/test_case.gd"

const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const DialogBox := preload("res://scripts/ui/dialog_box.gd")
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
