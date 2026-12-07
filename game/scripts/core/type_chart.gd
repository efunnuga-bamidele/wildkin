## Element matchups, kinship bonus and weather multipliers from types.json.
class_name TypeChart
extends RefCounted

const NEUTRAL := "Neutral"


## Multiplier for a move of `atk_el` hitting a kin of `def_el`.
static func multiplier(atk_el: String, def_el: String) -> float:
	if atk_el == NEUTRAL:
		return 1.0
	GameData.load_all()
	var row: Dictionary = GameData.types["chart"].get(atk_el, {})
	return float(row.get(def_el, 1.0))


## 1.25 when the move's element matches the user's element (never for Neutral).
static func kinship(move_el: String, user_el: String) -> float:
	if move_el == NEUTRAL or move_el != user_el:
		return 1.0
	return float(GameData.types["kinship"])


## 1.2 if the weather boosts the move's element, 0.8 if it weakens it.
static func weather_mult(move_el: String, weather: String) -> float:
	if weather == "":
		return 1.0
	GameData.load_all()
	if move_el in GameData.types["weather"].get(weather, []):
		return float(GameData.types["weather_boost"])
	if move_el in GameData.types["weather_weakens"].get(weather, []):
		return float(GameData.types["weather_weaken"])
	return 1.0
