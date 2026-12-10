## Static access to the generated game data in res://data/*.json.
## Registered as the `Data` autoload, but every accessor is static so pure
## logic (and headless tests run with `-s`) can call GameData directly.
class_name GameData
extends Node

const DATA_DIR := "res://data/"

static var types: Dictionary = {}
static var moves: Dictionary = {}
static var species: Dictionary = {}
static var traits: Dictionary = {}
static var items: Dictionary = {}
static var keepers: Dictionary = {}
static var orgs: Dictionary = {}
static var mysteries: Dictionary = {}
static var quests: Dictionary = {}
static var practice_trials: Dictionary = {}
static var _loaded := false


func _ready() -> void:
	load_all()


static func load_all() -> void:
	if _loaded:
		return
	types = _read("types.json")
	moves = _read("moves.json")
	species = _read("species.json")
	traits = _read("traits.json")
	items = _read("items.json")
	keepers = _read("keepers.json")
	orgs = _read("orgs.json")
	mysteries = _read("mysteries.json")
	quests = _read("quests.json")
	practice_trials = _read("practice_trials.json")
	_loaded = true


static func _read(file_name: String) -> Dictionary:
	var path := DATA_DIR + file_name
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	assert(parsed is Dictionary, "GameData: could not parse " + path)
	return parsed


static func practice_win_flag(board: String, trainer_id: String) -> String:
	return "trial_%s_%s_won" % [board, trainer_id]


static func move(id: String) -> Dictionary:
	load_all()
	return moves[id]


static func species_data(id: String) -> Dictionary:
	load_all()
	return species[id]


static func item(id: String) -> Dictionary:
	load_all()
	return items[id]


static func trait_data(id: String) -> Dictionary:
	load_all()
	return traits[id]


static func keeper(id: String) -> Dictionary:
	load_all()
	return keepers[id]


static func org(id: String) -> Dictionary:
	load_all()
	return orgs[id]


static func quest(id: String) -> Dictionary:
	load_all()
	return quests[id]


static func mystery(id: String) -> Dictionary:
	load_all()
	return mysteries[id]


static func elements() -> Array:
	load_all()
	return types["elements"]
