## The whole in-memory save (design doc §15.2). SaveSystem writes it to disk.
class_name GameState
extends RefCounted

const GAME_VERSION := "0.1.0"
const START_MAP := "brookhollow_home"
const START_COINS := 3000
const START_ITEMS := {"bond_charm": 5, "salve": 3}

var meta := {}
var player := {}
var party := Party.new()
var bag := Bag.new()
var atlas := {}    ## species_id -> {seen: int, bonded: bool, first_seen: int (unix)}
var story := {}
var world := {}
var stats := {}
var options_snapshot := {}

## Not saved. Non-empty ("battle", "cutscene", "map_transition") blocks saving.
var lock_reason := ""


func _init() -> void:
	meta = {"save_version": 0, "game_version": GAME_VERSION, "slot": -1, "created_at": 0,
		"updated_at": 0, "playtime_seconds": 0, "checksum": ""}
	player = {"name": "", "look": {}, "pronouns": "they", "coins": 0, "map_id": "",
		"tile_x": 0, "tile_y": 0, "facing": "down", "last_shrine": "", "champion": false}
	story = {"flags": {}, "quest_stages": {}, "beaten_keepers": [], "opened_chests": [],
		"removed_obstacles": [], "sigils": [], "trail_skills": []}
	world = {"game_minutes": 0, "weather_seed": 0, "daily_visitor_date": "", "respawn_timers": {}}
	stats = {"battles_won": 0, "kin_bonded": 0, "steps": 0, "longest_streak": 0}


static func new_game(player_name: String, rng: Rng) -> GameState:
	var s := GameState.new()
	var now := int(Time.get_unix_time_from_system())
	s.meta["created_at"] = now
	s.meta["updated_at"] = now
	s.player["name"] = player_name
	s.player["coins"] = START_COINS
	s.player["map_id"] = START_MAP
	s.player["tile_x"] = 4
	s.player["tile_y"] = 4
	s.player["last_shrine"] = "brookhollow"
	for id in START_ITEMS:
		s.bag.add(id, START_ITEMS[id])
	s.world["game_minutes"] = 8 * 60
	s.world["weather_seed"] = rng.randi_range(0, 0x7FFFFFFF)
	return s


func can_save() -> bool:
	return lock_reason == ""


func record_seen(species_id: String) -> int:
	var entry: Dictionary = atlas.get(species_id, {
		"seen": 0, "bonded": false, "first_seen": int(Time.get_unix_time_from_system()),
	})
	entry["seen"] = int(entry.get("seen", 0)) + 1
	atlas[species_id] = entry
	return entry["seen"]


func bonded_count() -> int:
	return atlas.values().filter(func(e): return e["bonded"]).size()


func to_dict() -> Dictionary:
	return {
		"meta": meta.duplicate(true), "player": player.duplicate(true),
		"party": party.to_dict(), "bag": bag.to_dict(), "atlas": atlas.duplicate(true),
		"story": story.duplicate(true), "world": world.duplicate(true),
		"stats": stats.duplicate(true), "options_snapshot": options_snapshot.duplicate(true),
	}


## Accepts dicts from to_dict() or from JSON. JSON turns every number into a
## float, so whole floats are turned back into ints; the save format holds no
## fractional numbers outside options_snapshot, where 1.0 comes back as 1.
static func from_dict(d: Dictionary) -> GameState:
	var s := GameState.new()
	s.meta = ints(d["meta"])
	s.player = ints(d["player"])
	s.party = Party.from_dict(d["party"])
	s.bag = Bag.from_dict(d["bag"])
	s.atlas = ints(d["atlas"])
	s.story = ints(d["story"])
	s.world = ints(d["world"])
	s.stats = ints(d["stats"])
	s.options_snapshot = ints(d["options_snapshot"])
	return s


## Deep copy with whole floats converted to ints.
static func ints(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			return int(v) if v == floorf(v) else v
		TYPE_DICTIONARY:
			var out := {}
			for k in v:
				out[k] = ints(v[k])
			return out
		TYPE_ARRAY:
			return v.map(func(e): return ints(e))
	return v
