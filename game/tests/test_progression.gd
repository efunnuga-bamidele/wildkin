extends "res://tests/test_case.gd"


func test_xp_curves() -> void:
	eq(Progression.xp_for_level(1, "medium"), 0, "level 1")
	eq(Progression.xp_for_level(10, "fast"), 800, "fast")
	eq(Progression.xp_for_level(10, "medium"), 1000, "medium")
	eq(Progression.xp_for_level(10, "slow"), 1250, "slow")
	eq(Progression.xp_for_level(7, "fast"), 274, "fast floor(0.8*343)")
	eq(Progression.xp_for_level(100, "medium"), 1000000, "max")


func test_xp_gain() -> void:
	eq(Progression.xp_gain(62, 10, false), 103, "wild floor(620/6)")
	eq(Progression.xp_gain(62, 10, true), 154, "keeper x1.5")
	eq(Progression.xp_gain(62, 10, true, 1.2), 185, "keeper + learning charm")


func test_share_and_cap() -> void:
	var a := Kin.create("cindrel", 10, Rng.new(1))
	var b := Kin.create("cindrel", 10, Rng.new(2))
	var c := Kin.create("cindrel", 20, Rng.new(3))
	var enemy := Kin.create("sproutle", 12, Rng.new(4))
	var xa := a.xp
	var xb := b.xp
	var xc := c.xp
	var full := Progression.xp_for_defeat(a, enemy, false)
	Progression.award_defeat([a, b, c], [a], enemy, false, true, 20)
	eq(a.xp - xa, full, "fighter full")
	eq(b.xp - xb, int(floor(full * 0.5)), "bench half")
	eq(c.xp - xc, 0, "at cap gains nothing")
	var xb2 := b.xp
	Progression.award_defeat([a, b], [a], enemy, false, false, 20)
	eq(b.xp - xb2, 0, "share off")


func test_level_up_keeps_damage() -> void:
	var k := Kin.create("cindrel", 10, Rng.new(1))
	k.hp -= 5
	var old_max := k.max_hp()
	var events := Progression.add_xp(k, Progression.xp_for_level(11, "medium") - k.xp)
	eq(k.level, 11, "levelled")
	check(k.max_hp() > old_max, "max hp grew")
	eq(k.hp, k.max_hp() - 5, "damage kept")
	check(events.any(func(e): return e["type"] == "level_up" and e["level"] == 11), "level_up event")


func test_auto_learn_and_pending_forget() -> void:
	var k := Kin.create("cindrel", 6, Rng.new(1))
	eq(k.moves.size(), 3, "bump, spark_flick, rally")
	var ev := Progression.add_xp(k, Progression.xp_for_level(7, "medium") - k.xp)
	check(k.knows("stoke"), "learned stoke automatically")
	check(ev.any(func(e): return e["type"] == "learn" and e["move"] == "stoke"), "learn event")
	ev = Progression.add_xp(k, Progression.xp_for_level(10, "medium") - k.xp)
	eq(k.moves.size(), 4, "still 4 moves")
	check(not k.knows("cinder_claw"), "not auto-learned when full")
	check(ev.any(func(e): return e["type"] == "learn_pending" and e["move"] == "cinder_claw"), "pending event")
	Progression.replace_move(k, 0, "cinder_claw")
	check(k.knows("cinder_claw") and not k.knows("bump"), "replaced")


func test_evolution_flag() -> void:
	var k := Kin.create("cindrel", 15, Rng.new(1))
	var ev := Progression.add_xp(k, Progression.xp_for_level(16, "medium") - k.xp)
	check(ev.any(func(e): return e["type"] == "evolve_ready" and e["into"] == "pyrovane"), "evolve_ready")
	eq(k.species_id, "cindrel", "engine only reports")
	k.hp -= 3
	Progression.evolve(k)
	eq(k.species_id, "pyrovane", "evolved")
	eq(k.hp, k.max_hp() - 3, "evolution keeps damage")


func test_level_cap_blocks_xp() -> void:
	var k := Kin.create("cindrel", 10, Rng.new(1))
	var before := k.xp
	var ev := Progression.add_xp(k, 5000, 10)
	eq(k.xp, before, "no xp at cap")
	eq(ev[0]["capped"], true, "capped event")


func test_xp_stops_at_soft_cap() -> void:
	var k := Kin.create("cindrel", 10, Rng.new(1))
	Progression.add_xp(k, 1000000, 12)
	eq(k.level, 12, "ends at the cap level")
	eq(k.xp, Progression.xp_for_level(12, k.species()["growth"]), "xp at the cap threshold")
