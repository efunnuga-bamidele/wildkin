extends "res://tests/test_case.gd"

const Overworld := preload("res://scripts/overworld/overworld.gd")
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")


func test_wild_kin_are_fifteen_levels_higher_after_the_credits() -> void:
	eq(Encounters.postgame_level(20, {}), 20, "no boost before the credits")
	eq(Encounters.postgame_level(20, {"wildkin_credits_seen": true}), 35, "+15 after the credits")
	eq(Encounters.postgame_level(95, {"wildkin_credits_seen": true}), 100, "never past 100")


func test_the_gleaming_lens_triples_the_gleam_chance() -> void:
	var bag := Bag.new()
	var rng := Rng.new(11)
	var plain := 0
	var lensed := 0
	var trials := 60000
	for i in trials:
		if rng.randi_range(1, Kin.GLEAM_ODDS) == 1:
			plain += 1
	bag.add("gleaming_lens", 1)
	for i in trials:
		var k := Kin.new()
		k.gleaming = rng.randi_range(1, Kin.GLEAM_ODDS) == 1
		Encounters.apply_lens(k, bag, rng)
		if k.gleaming:
			lensed += 1
	check(lensed > plain * 2, "the lens gives far more gleaming kin (%d vs %d)" % [lensed, plain])
	var without := 0
	for i in trials:
		var k := Kin.new()
		Encounters.apply_lens(k, Bag.new(), rng)
		if k.gleaming:
			without += 1
	eq(without, 0, "without the lens there is no extra roll")


func test_orla_gives_the_lens_once_after_the_credits() -> void:
	var m := Overworld.load_map("voltara")
	var orla: Dictionary = m["npcs"].filter(func(n): return n["id"] == "lens_maker_orla")[0]
	var r := StoryRunner.new(GameState.new_game("Ivy", Rng.new(5)), Rng.new(7))
	r.auto = true
	check(not StoryRunner.passes(r.state.story["flags"], orla), "Orla appears only after the credits")
	r.state.story["flags"]["wildkin_credits_seen"] = true
	await r.run(orla["script"])
	await r.run(orla["script"])
	eq(r.state.bag.count("gleaming_lens"), 1, "one lens")
