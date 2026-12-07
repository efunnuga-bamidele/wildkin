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
