## In-battle state of the active kin on one side: stat stages and minor
## statuses. Reset when the kin leaves the field.
class_name Battler
extends RefCounted

const DAZE_TURNS := 3
const SCORCH_ATK := 0.75
const JOLT_SPD := 0.5

var kin: Kin
var stages := {}
var daze_turns := 0
var guarded := false
var rooted := false
var root_heal := 0.0  ## fraction of max HP healed each turn end (0 = none)


func _init(p_kin: Kin) -> void:
	kin = p_kin
	reset()


func reset() -> void:
	for key in Stats.STAGE_KEYS:
		stages[key] = 0
	daze_turns = 0
	guarded = false
	rooted = false
	root_heal = 0.0


## Changes a stage, clamped to -6..+6. Returns the actual change.
func change_stage(key: String, amount: int) -> int:
	var before: int = stages[key]
	stages[key] = clampi(before + amount, -6, 6)
	return stages[key] - before


## Stat after stages, scorch (ATK) and jolt (SPD).
func eff_stat(key: String) -> int:
	var value := kin.stat(key) * Stats.stage_mult(stages[key])
	if key == "atk" and kin.status == "scorch":
		value *= SCORCH_ATK
	if key == "spd" and kin.status == "jolt":
		value *= JOLT_SPD
	return maxi(1, int(floor(value)))


## Speed used for turn order: daze halves it.
func order_speed() -> float:
	var spd := float(eff_stat("spd"))
	return spd * 0.5 if daze_turns > 0 else spd
