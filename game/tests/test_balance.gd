extends "res://tests/test_case.gd"

## Opening-chapter balance gate (tools/opening_sim.gd). A casual player who
## leads with a sensible matchup and fights two wild battles before each bout
## should usually reach the Grove Sigil with any starter, and Juno's first
## battle, which sends you home on a loss, should be winnable but not a gimme.


func test_every_starter_can_earn_the_grove_sigil() -> void:
	var sim := OpeningSim.new()
	sim.wild_per_route = 2
	sim.smart_lead = true
	sim.run(40)
	for starter in OpeningSim.STARTERS:
		var juno := sim.win_rate(starter, "Juno")
		check(juno >= 0.25 and juno <= 0.8, "%s beats Juno %d%% of the time" % [starter, roundi(juno * 100)])
		var oren := sim.win_rate(starter, "Warden Oren")
		check(oren >= 0.5, "%s beats Oren %d%% of the time" % [starter, roundi(oren * 100)])
		var reached: int = sim.reached_oren[starter]
		check(reached >= 20, "%s reaches the Grove Sigil in %d/40 runs" % [starter, reached])
