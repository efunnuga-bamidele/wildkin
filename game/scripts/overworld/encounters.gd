## Wild encounter rules for tall grass.
class_name Encounters
extends RefCounted

const STEP_PX := 32.0     ## source-image pixels of travel per roll
const CHANCE := 0.1


## Night runs 20:00 to 05:59.
static func is_night(game_minutes: int) -> bool:
	var hour := (game_minutes / 60) % 24
	return hour >= 20 or hour < 6


## Picks [species_id, level] from a map's encounters table, or [] when the
## table for this time of day is empty. Rows: [species, min_lv, max_lv, weight].
static func pick(table: Dictionary, night: bool, rng: Rng) -> Array:
	var rows: Array = table.get("night" if night else "day", [])
	if rows.is_empty():
		return []
	var row: Array = rows[rng.weighted_index(rows.map(func(r): return float(r[3])))]
	return [str(row[0]), rng.randi_range(int(row[1]), int(row[2]))]


const POSTGAME_BOOST := 15
const MAX_LEVEL := 100


## After the credits every wild kin is POSTGAME_BOOST levels stronger.
static func postgame_level(level: int, flags: Dictionary) -> int:
	if flags.get("wildkin_credits_seen", false):
		return mini(MAX_LEVEL, level + POSTGAME_BOOST)
	return level


## The Gleaming Lens rolls the gleaming chance again (three rolls in all).
static func apply_lens(wild: Kin, bag: Bag, rng: Rng) -> void:
	if wild.gleaming or bag.count("gleaming_lens") <= 0:
		return
	var rolls := int(GameData.items["gleaming_lens"]["data"].get("gleam_rolls", 3))
	for i in rolls - 1:
		if rng.randi_range(1, Kin.GLEAM_ODDS) == 1:
			wild.gleaming = true
			return
