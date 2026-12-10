## Autoload `Router`: fade-to-black scene changes, map travel and the battle hook.
extends CanvasLayer

const OVERWORLD := "res://scenes/overworld/overworld.tscn"
const TITLE := "res://scenes/title/title.tscn"
const BATTLE := "res://scenes/battle/battle.tscn"
const DialogBox := preload("res://scripts/ui/dialog_box.gd")
const TouchControls := preload("res://scripts/ui/touch_controls.gd")

## Entry id the next overworld scene places the player at.
var pending_entry := ""
var _fade := ColorRect.new()
var _busy := false


static func map_path(map_id: String) -> String:
	return "res://data/maps/%s.json" % map_id


static func map_exists(map_id: String) -> bool:
	return FileAccess.file_exists(map_path(map_id))


func _ready() -> void:
	layer = 100
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.modulate.a = 0.0
	add_child(_fade)
	# Its own CanvasLayer (layer 30): above the map, below menus and dialogue.
	add_child(TouchControls.new())


func fade(to_alpha: float, seconds: float = 0.25) -> void:
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP if to_alpha > 0.0 else Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", to_alpha, seconds)
	await tw.finished


func change_scene(path: String) -> void:
	if _busy:
		return
	_busy = true
	await fade(1.0)
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await fade(0.0)
	_busy = false


## Moves to a map's entry. Missing maps show a message instead.
func go_to_map(map_id: String, entry_id: String) -> bool:
	if _busy:
		return false
	if not map_exists(map_id):
		await say(["The path ahead is not open yet."])
		return false
	var game := get_node_or_null("/root/Game")
	if game and game.state:
		game.state.lock_reason = "map_transition"
		game.state.player["map_id"] = map_id
		game.state.player.erase("position_map")
	pending_entry = entry_id
	await change_scene(OVERWORLD)
	return true


## Shows dialogue lines in a box and waits for the player to read them.
func say(lines: Array, portrait: String = "") -> void:
	var box: CanvasLayer = DialogBox.new()
	get_tree().root.add_child(box)
	await box.show_lines(lines, portrait)
	box.queue_free()


## Shows a question with options and returns the chosen index. Options are
## labels or {label, kin, about}; kin options get an art preview.
func choose(text: String, options: Array, portrait: String = "") -> int:
	var box: CanvasLayer = DialogBox.new()
	get_tree().root.add_child(box)
	var idx: int = await box.show_choice(text, options, portrait)
	box.queue_free()
	return idx


## Asks for a short text (a nickname); "" means skipped.
func ask_text(prompt: String, portrait: String = "") -> String:
	var box: CanvasLayer = DialogBox.new()
	get_tree().root.add_child(box)
	var out: String = await box.ask_text(prompt, portrait)
	box.queue_free()
	return out


func show_credits() -> void:
	var credits := preload("res://scripts/ui/credits.gd").new()
	get_tree().root.add_child(credits)
	await credits.finished
	credits.queue_free()


func open_arcade() -> void:
	var arcade := preload("res://scripts/ui/arcade_screen.gd").new()
	get_tree().root.add_child(arcade)
	await arcade.finished
	arcade.queue_free()


## Runs a battle overlay and hands its result to on_done.
func start_battle(config: Dictionary, on_done: Callable) -> void:
	var party: Party = config["player_party"]
	if party.all_fainted():
		await say(["Your kin are too worn out to battle. Rest at a Hearth Shrine."])
		on_done.call({"result": "lost"})
		return
	var game := get_node_or_null("/root/Game")
	if game and game.state:
		game.state.lock_reason = "battle"
	var result: Dictionary = {"result": "won"}
	if ResourceLoader.exists(BATTLE):
		await fade(1.0, 0.2)
		get_node("/root/Sfx").set_music_context("keeper" if config.get("kind", "wild") == "keeper" else "battle")
		# Own canvas layer: the overworld camera must not move the battle screen.
		var layer := CanvasLayer.new()
		layer.layer = 20
		get_tree().root.add_child(layer)
		var battle: Node = load(BATTLE).instantiate()
		var battle_config := config.duplicate()
		if game:
			battle.battle_animations = game.settings.get_value("battle_animations")
			battle_config["share_xp"] = game.settings.get_value("shared_xp")
		if game and game.state:
			battle.keeper_kin_seen.connect(game.state.record_seen)
		layer.add_child(battle)
		battle.setup(battle_config)
		await fade(0.0, 0.2)
		result = await battle.finished
		await fade(1.0, 0.2)
		layer.queue_free()
		var won: bool = result.get("result", "") == "won"
		get_node("/root/Sfx").set_music_context("victory" if won else "")
		await fade(0.0, 0.2)
		if won:
			await get_tree().create_timer(1.5).timeout
			get_node("/root/Sfx").set_music_context("")
	else:
		await say(["Battle! A wild %s appeared." % config["enemy_party"][0].display_name()])
	if game and game.state:
		game.state.lock_reason = ""
	on_done.call(result)
