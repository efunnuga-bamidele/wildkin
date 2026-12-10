extends "res://tests/test_case.gd"

## The required campaign's difficulty curve (tools/curve_sim.gd): no required
## battle sends a kin above the level cap the player is held to, and each
## Warden is stronger than the last.


func test_no_required_battle_exceeds_the_level_cap() -> void:
	var rows := CurveSim.curve()
	eq(rows.size(), 77, "the curve covers every required battle")
	for r in rows:
		check(r["top"] <= r["cap"], "#%d %s: level %d is over the cap %d" % [r["n"], r["who"], r["top"], r["cap"]])


func test_each_warden_is_stronger_than_the_last() -> void:
	var last := 0
	for r in CurveSim.curve():
		if str(r["who"]).begins_with("Warden "):
			check(r["top"] > last, "%s (%d) is stronger than the Warden before (%d)" % [r["who"], r["top"], last])
			last = r["top"]
	check(last >= 49, "the last Warden is at least level 49")
