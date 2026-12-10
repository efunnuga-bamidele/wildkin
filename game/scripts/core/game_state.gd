## The whole in-memory save (design doc §15.2). SaveSystem writes it to disk.
class_name GameState
extends RefCounted

const GAME_VERSION := "0.1.0"
const START_MAP := "brookhollow_home"
const START_COINS := 3000
const START_ITEMS := {"bond_charm": 5, "salve": 3}
## Soft cap by sigil count, with level 100 available after the credits.
const LEVEL_CAPS := [14, 20, 26, 32, 37, 42, 47, 52, 58]
const COUNCIL_LEVEL_CAP := 70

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


## Remembers every map the player has stood on (for The Mapmaker).
func visit_map(map_id: String) -> void:
	var seen: Array = world.get_or_add("visited_maps", [])
	if not seen.has(map_id):
		seen.append(map_id)


func has_visited(maps: Array) -> bool:
	var seen: Array = world.get("visited_maps", [])
	return maps.all(func(m): return seen.has(m))


func visit_shrine(map_id: String) -> void:
	var visited: Array = world.get_or_add("visited_shrines", [])
	var previous := str(player.get("last_shrine", ""))
	if not previous.is_empty() and previous != "brookhollow" and not visited.has(previous):
		visited.append(previous)
	if not visited.has(map_id):
		visited.append(map_id)
	player["last_shrine"] = map_id


func glide_destinations() -> Array[String]:
	var destinations: Array[String] = []
	if not story["sigils"].has("gale"):
		return destinations
	var visited: Array = world.get("visited_shrines", []).duplicate()
	visited.append(player.get("last_shrine", ""))
	for map_id in visited:
		if map_id == "" or destinations.has(map_id):
			continue
		var path := "res://data/maps/%s.json" % map_id
		if FileAccess.file_exists(path):
			var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
			if data.has("shrine") and data["entries"].has("shrine"):
				destinations.append(map_id)
	return destinations


func can_use_lumen() -> bool:
	return story["sigils"].has("volt") and party.members.any(func(kin): return kin.element() == "Volt")


func can_use_frostbridge() -> bool:
	return story["sigils"].has("frost") and party.members.any(func(kin): return kin.element() == "Frost")


func can_use_nightsight() -> bool:
	return story["sigils"].has("shade") and Encounters.is_night(int(world["game_minutes"])) \
		and party.members.any(func(kin): return kin.element() == "Shade")


func tidewalk_partner() -> Kin:
	if story["sigils"].has("tide"):
		for kin in party.members:
			if kin.element() in ["Tide", "Frost"]:
				return kin
	return null


func level_cap() -> int:
	if player.get("champion", false):
		return Progression.MAX_LEVEL
	if story["sigils"].size() >= LEVEL_CAPS.size() - 1 and story["flags"].get("stillheart_restored", false):
		return COUNCIL_LEVEL_CAP
	return LEVEL_CAPS[mini(story["sigils"].size(), LEVEL_CAPS.size() - 1)]


func practice_progress() -> Vector2i:
	GameData.load_all()
	var flags: Dictionary = story["flags"]
	var progress := Vector2i.ZERO
	for flag in ["beat_tavi", "nell_bridge_trial_won", "iris_practice_won", "rimefall_rook_bout",
			"willowmere_tobin_won", "willowmere_ines_won", "brinecoast_pim_won", "brinecoast_hale_won",
			"brinecoast_wells_won"]:
		progress += Vector2i(int(bool(flags.get(flag, false))), 1)
	for board in GameData.practice_trials:
		for group in GameData.practice_trials[board]["groups"]:
			for trainer in group["trainers"]:
				progress.x += int(bool(flags.get(GameData.practice_win_flag(board, trainer["id"]), false)))
				progress.y += 1
	return progress


func record_seen(species_id: String) -> int:
	var entry: Dictionary = atlas.get(species_id, {
		"seen": 0, "bonded": false, "first_seen": int(Time.get_unix_time_from_system()),
	})
	entry["seen"] = int(entry.get("seen", 0)) + 1
	atlas[species_id] = entry
	return entry["seen"]


func record_bond(kin: Kin, location: String) -> String:
	kin.original_keeper_id = str(player.get("name", ""))
	kin.met_location = location
	var where := party.add(kin)
	var entry: Dictionary = atlas.get(kin.species_id, {"seen": 1,
		"first_seen": int(Time.get_unix_time_from_system())})
	entry["bonded"] = true
	atlas[kin.species_id] = entry
	stats["kin_bonded"] = int(stats.get("kin_bonded", 0)) + 1
	return where


## Evolves an eligible party member and records both forms without creating a new kin.
func evolution_item(kin: Kin) -> String:
	for item in bag.items_in("evolve"):
		if GameData.item(item)["data"].get("evolves_species", "") == kin.species_id:
			return item
	return ""


func evolve_party_member(index: int, item: String = "") -> bool:
	if index < 0 or index >= party.members.size():
		return false
	var kin: Kin = party.members[index]
	if item.is_empty():
		if not Progression.can_evolve(kin):
			return false
	elif item != evolution_item(kin) or kin.species()["evolves_to"] == null or not bag.remove(item):
		return false
	var original := kin.species_id
	Progression.evolve(kin)
	for form in [original, kin.species_id]:
		if not atlas.get(form, {}).get("bonded", false):
			record_seen(form)
			atlas[form]["bonded"] = true
	return true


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
