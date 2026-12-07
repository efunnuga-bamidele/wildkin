## Stat formulas, temperaments, training points and stage multipliers.
class_name Stats
extends RefCounted

const STAT_KEYS := ["hp", "atk", "def", "foc", "res", "spd"]
const STAGE_KEYS := ["atk", "def", "foc", "res", "spd", "acc", "eva"]
const TP_MAX_STAT := 128
const TP_MAX_TOTAL := 256

## 16 temperaments: 12 raise one non-HP stat by 10% and lower another by 10%,
## 4 are neutral. Order is fixed (rolled by index); saves store the name.
const TEMPERAMENTS := {
	"fierce": {"up": "atk", "down": "def"},
	"reckless": {"up": "atk", "down": "res"},
	"brash": {"up": "atk", "down": "foc"},
	"steady": {"up": "def", "down": "atk"},
	"stubborn": {"up": "def", "down": "spd"},
	"dreamy": {"up": "foc", "down": "atk"},
	"curious": {"up": "foc", "down": "def"},
	"wistful": {"up": "foc", "down": "spd"},
	"gentle": {"up": "res", "down": "atk"},
	"patient": {"up": "res", "down": "spd"},
	"eager": {"up": "spd", "down": "def"},
	"restless": {"up": "spd", "down": "res"},
	"calm": {},
	"plain": {},
	"mellow": {},
	"even": {},
}


static func temperament_names() -> Array:
	return TEMPERAMENTS.keys()


static func temperament_mod(temperament: String, stat: String) -> float:
	var t: Dictionary = TEMPERAMENTS.get(temperament, {})
	if t.get("up", "") == stat:
		return 1.1
	if t.get("down", "") == stat:
		return 0.9
	return 1.0


## Bonus from training points: each 2 points = +1 at level 100.
static func tp_bonus(tp: int, level: int) -> int:
	return int(floor(tp / 2.0 * level / 100.0))


static func calc_hp(base: int, level: int, tp: int = 0) -> int:
	return int(floor(base * 2.0 * level / 100.0)) + level + 10 + tp_bonus(tp, level)


static func calc_stat(base: int, level: int, tp: int, mod: float) -> int:
	var raw := int(floor(base * 2.0 * level / 100.0)) + 5 + tp_bonus(tp, level)
	return int(floor(raw * mod))


## All six stats for a species base dict at a level.
static func calc_all(base: Dictionary, level: int, temperament: String, tp: Dictionary) -> Dictionary:
	var out := {"hp": calc_hp(int(base["hp"]), level, int(tp.get("hp", 0)))}
	for s in ["atk", "def", "foc", "res", "spd"]:
		out[s] = calc_stat(int(base[s]), level, int(tp.get(s, 0)), temperament_mod(temperament, s))
	return out


## Multiplier for ATK/DEF/FOC/RES/SPD stages (-6..+6).
static func stage_mult(stage: int) -> float:
	stage = clampi(stage, -6, 6)
	return (2.0 + stage) / 2.0 if stage >= 0 else 2.0 / (2.0 - stage)


## Multiplier for accuracy/evasion stages (-6..+6).
static func acc_stage_mult(stage: int) -> float:
	stage = clampi(stage, -6, 6)
	return (3.0 + stage) / 3.0 if stage >= 0 else 3.0 / (3.0 - stage)

