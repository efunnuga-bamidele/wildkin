## Upgrades save dicts one version at a time. STEPS[i] turns version i+1 into
## version i+2, so CURRENT_VERSION is always STEPS.size() + 1. Never edit a
## shipped step; add a new one and a fixture test for it.
class_name Migrations
extends RefCounted

const CURRENT_VERSION := 2
const STEPS := ["_v1_to_v2"]


## Returns the migrated dict, or {} when the version is unknown or newer than
## this build understands.
static func migrate(d: Dictionary) -> Dictionary:
	var out := d.duplicate(true)
	var version := int(out.get("meta", {}).get("save_version", 0))
	if version < 1 or version > CURRENT_VERSION:
		return {}
	while version < CURRENT_VERSION:
		out = Callable(Migrations, STEPS[version - 1]).call(out)
		version += 1
		out["meta"]["save_version"] = version
	return out


## v1 called coins "money" and had no stats section.
static func _v1_to_v2(d: Dictionary) -> Dictionary:
	d["player"]["coins"] = d["player"]["money"]
	d["player"].erase("money")
	d["stats"] = {"battles_won": 0, "kin_bonded": 0, "steps": 0, "longest_streak": 0}
	return d
