## Session autoload `Game`: the GameState being played, the save slots and
## the shared settings. (Named Game because `GameState` is the save class.)
extends Node

const LOOKS := ["player_a", "player_b", "player_c", "player_avatar"]
## Soft level cap by sigil count (design doc §11.4).
const LEVEL_CAPS := [14, 20, 26, 32, 37, 42, 47, 52, 58, 70, 100]

var state: GameState
var saves := SaveSystem.new()
var settings := SettingsStore.new()
var rng := Rng.new(Time.get_ticks_usec())
## True while the overworld is running; the clock only runs then.
var clock_running := false
var _second := 0.0


func _ready() -> void:
	settings.load()
	ensure_input()


func new_game(player_name: String, look: String) -> void:
	state = GameState.new_game(player_name, rng)
	state.player["look"] = {"portrait": look}


func load_slot(slot: int) -> bool:
	var r := saves.load(slot)
	if r["ok"]:
		state = r["state"]
	return r["ok"]


func save_slot(slot: int) -> Error:
	if state == null:
		return ERR_UNCONFIGURED
	return saves.save(slot, state)


func autosave() -> Error:
	if state == null or not state.can_save():
		return ERR_BUSY
	return saves.autosave(state)


func portrait() -> String:
	return str(state.player["look"].get("portrait", "player_a")) if state else "player_a"


func level_cap() -> int:
	return LEVEL_CAPS[mini(state.story["sigils"].size(), LEVEL_CAPS.size() - 1)]


func _process(delta: float) -> void:
	if state == null or not clock_running:
		return
	_second += delta
	while _second >= 1.0:
		_second -= 1.0
		state.meta["playtime_seconds"] += 1
		if state.lock_reason == "":
			state.world["game_minutes"] += 1


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		autosave()


## Registers the game's input actions (keyboard + gamepad) if missing.
static func ensure_input() -> void:
	var keys := {
		"move_left": [KEY_LEFT, KEY_A], "move_right": [KEY_RIGHT, KEY_D],
		"move_up": [KEY_UP, KEY_W], "move_down": [KEY_DOWN, KEY_S],
		"confirm": [KEY_Z, KEY_ENTER, KEY_SPACE], "run": [KEY_X, KEY_SHIFT],
		"menu": [KEY_ESCAPE, KEY_M],
	}
	var pads := {"confirm": JOY_BUTTON_A, "run": JOY_BUTTON_B, "menu": JOY_BUTTON_START,
		"move_left": JOY_BUTTON_DPAD_LEFT, "move_right": JOY_BUTTON_DPAD_RIGHT,
		"move_up": JOY_BUTTON_DPAD_UP, "move_down": JOY_BUTTON_DPAD_DOWN}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
		var jb := InputEventJoypadButton.new()
		jb.button_index = pads[action]
		InputMap.action_add_event(action, jb)
