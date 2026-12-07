## One creature record: everything that persists about a kin between battles.
class_name Kin
extends RefCounted

const MAX_MOVES := 4
const GLEAM_ODDS := 1024
const BATTLE_END_STATUSES := ["drowse", "chill"]

var species_id := ""
var nickname := ""
var level := 1
var xp := 0
var hp := 1
var status := ""        ## major status: "", scorch, blight, drowse, chill, jolt
var status_turns := 0   ## remaining turns for drowse/chill
var moves: Array = []   ## [{id, uses}]
var temperament := "plain"
var trait_id := ""
var tp := {"hp": 0, "atk": 0, "def": 0, "foc": 0, "res": 0, "spd": 0}
var friendship := 70
var gleaming := false
var met_location := ""
var met_level := 1
var original_keeper_id := ""  ## "" for wild kin
var held_item := ""

var stats := {}  ## derived, not saved


static func create(p_species_id: String, p_level: int, rng: Rng) -> Kin:
	var k := Kin.new()
	var sp := GameData.species_data(p_species_id)
	k.species_id = p_species_id
	k.level = p_level
	k.met_level = p_level
	k.trait_id = rng.pick(sp["traits"])
	k.temperament = rng.pick(Stats.temperament_names())
	k.gleaming = rng.randi_range(1, GLEAM_ODDS) == 1
	k.xp = Progression.xp_for_level(p_level, sp["growth"])
	var known: Array = []
	for entry in sp["learnset"]:
		if int(entry[0]) <= p_level and not known.has(entry[1]):
			known.append(entry[1])
	for id in known.slice(maxi(0, known.size() - MAX_MOVES)):
		k.add_move(id)
	k.recalc()
	k.hp = k.max_hp()
	return k


func species() -> Dictionary:
	return GameData.species_data(species_id)


func element() -> String:
	return species()["element"]


func display_name() -> String:
	return nickname if nickname != "" else species()["name"]


func recalc() -> void:
	stats = Stats.calc_all(species()["base"], level, temperament, tp)


func max_hp() -> int:
	return stats["hp"]


func stat(key: String) -> int:
	return stats[key]


func is_fainted() -> bool:
	return hp <= 0


func knows(move_id: String) -> bool:
	for m in moves:
		if m["id"] == move_id:
			return true
	return false


func add_move(move_id: String) -> void:
	moves.append({"id": move_id, "uses": int(GameData.move(move_id)["uses"])})


func heal_full() -> void:
	hp = max_hp()
	status = ""
	status_turns = 0
	for m in moves:
		m["uses"] = int(GameData.move(m["id"])["uses"])


## Drowse and chill wear off when a battle ends; scorch/blight/jolt persist.
func clear_battle_statuses() -> void:
	if status in BATTLE_END_STATUSES:
		status = ""
	status_turns = 0


func to_dict() -> Dictionary:
	return {
		"species_id": species_id, "nickname": nickname, "level": level, "xp": xp,
		"hp": hp, "status": status, "status_turns": status_turns,
		"moves": moves.duplicate(true), "temperament": temperament, "trait": trait_id,
		"tp": tp.duplicate(), "friendship": friendship, "gleaming": gleaming,
		"met_location": met_location, "met_level": met_level,
		"original_keeper_id": original_keeper_id, "held_item": held_item,
	}


## Accepts dicts straight from to_dict() or from JSON (numbers as floats).
static func from_dict(d: Dictionary) -> Kin:
	var k := Kin.new()
	k.species_id = d["species_id"]
	k.nickname = d["nickname"]
	k.level = int(d["level"])
	k.xp = int(d["xp"])
	k.hp = int(d["hp"])
	k.status = d["status"]
	k.status_turns = int(d["status_turns"])
	k.moves = []
	for m in d["moves"]:
		k.moves.append({"id": m["id"], "uses": int(m["uses"])})
	k.temperament = d["temperament"]
	k.trait_id = d["trait"]
	k.tp = {}
	for key in Stats.STAT_KEYS:
		k.tp[key] = int(d["tp"].get(key, 0))
	k.friendship = int(d["friendship"])
	k.gleaming = bool(d["gleaming"])
	k.met_location = d["met_location"]
	k.met_level = int(d["met_level"])
	k.original_keeper_id = d["original_keeper_id"]
	k.held_item = d["held_item"]
	k.recalc()
	return k
