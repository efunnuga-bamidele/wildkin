## Damage, accuracy, critical hits and fleeing. Pure functions.
class_name BattleMath
extends RefCounted

const CRIT_MULT := 1.5
const CRIT_CHANCE := 1.0 / 16.0
const HIGH_CRIT_CHANCE := 1.0 / 8.0
const ROLL_MIN := 0.85
const ROLL_MAX := 1.0
const EXPECTED_ROLL := (ROLL_MIN + ROLL_MAX) / 2.0
const GUARD_MULT := 0.5


static func base_damage(level: int, power: int, a: int, d: int) -> int:
	return int(floor(floor((2.0 * level / 5.0 + 2.0) * power * a / d) / 50.0)) + 2


static func final_damage(base: int, kinship: float, element: float, weather: float,
		crit: float, roll: float, other: float) -> int:
	return maxi(1, int(floor(base * kinship * element * weather * crit * roll * other)))


static func crit_chance(high_crit: bool) -> float:
	return HIGH_CRIT_CHANCE if high_crit else CRIT_CHANCE


## Chance to hit; null accuracy means the move always hits.
static func hit_chance(accuracy: Variant, acc_stage: int, eva_stage: int) -> float:
	if accuracy == null:
		return INF
	return float(accuracy) * Stats.acc_stage_mult(acc_stage) / Stats.acc_stage_mult(eva_stage)


static func rolls_hit(rng: Rng, accuracy: Variant, acc_stage: int, eva_stage: int) -> bool:
	if accuracy == null:
		return true
	return rng.randf() < hit_chance(accuracy, acc_stage, eva_stage)


static func is_damaging(move: Dictionary) -> bool:
	return move["category"] != "status" and int(move["power"]) > 0


## Damage of `move` from `user` to `target`. With an rng it rolls crit then
## the damage roll; without one it returns the expected (no crit, mid roll)
## value for AI scoring. Returns {damage, crit, effectiveness}.
static func compute_damage(user: Battler, target: Battler, move: Dictionary, weather: String,
		rng: Rng = null) -> Dictionary:
	if not is_damaging(move):
		return {"damage": 0, "crit": false, "effectiveness": 1.0}
	var strike: bool = move["category"] == "strike"
	var a := user.eff_stat("atk" if strike else "foc")
	var d := target.eff_stat("def" if strike else "res")
	var base := base_damage(user.kin.level, int(move["power"]), a, d)
	var el: String = move["element"]
	var effectiveness := TypeChart.multiplier(el, target.kin.element())
	var crit := false
	var roll := EXPECTED_ROLL
	if rng != null:
		crit = rng.chance(crit_chance(move["effect"].get("kind", "") == "high_crit"))
		roll = rng.randf_range(ROLL_MIN, ROLL_MAX)
	var other := GUARD_MULT if target.guarded else 1.0
	var dmg := final_damage(base, TypeChart.kinship(el, user.kin.element()), effectiveness,
		TypeChart.weather_mult(el, weather), CRIT_MULT if crit else 1.0, roll, other)
	return {"damage": dmg, "crit": crit, "effectiveness": effectiveness}


## Wild battles only. Always escapes when at least as fast.
static func flee_chance(player_spd: int, wild_spd: int, attempts: int) -> float:
	if player_spd >= wild_spd:
		return 1.0
	return clampf((player_spd * 32.0 / wild_spd + 30.0 * attempts) / 256.0, 0.0, 1.0)
