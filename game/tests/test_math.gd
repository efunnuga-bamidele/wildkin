extends "res://tests/test_case.gd"


func test_rng_pick_uses_the_seeded_stream() -> void:
	var rng := Rng.new(7)
	rng.force([0.0, 0.99])
	eq(rng.pick(["first", "last"]), "first", "a low roll picks the first entry")
	eq(rng.pick(["first", "last"]), "last", "a high roll picks the last entry")


func test_type_chart_cells() -> void:
	eq(TypeChart.multiplier("Shade", "Spirit"), 2.0, "Shade->Spirit")
	eq(TypeChart.multiplier("Ember", "Tide"), 0.5, "Ember->Tide")
	eq(TypeChart.multiplier("Ember", "Grove"), 2.0, "Ember->Grove")
	eq(TypeChart.multiplier("Tide", "Ember"), 2.0, "Tide->Ember")
	eq(TypeChart.multiplier("Grove", "Metal"), 0.5, "Grove->Metal")
	eq(TypeChart.multiplier("Volt", "Metal"), 2.0, "Volt->Metal")
	eq(TypeChart.multiplier("Spirit", "Spirit"), 0.5, "Spirit->Spirit")
	eq(TypeChart.multiplier("Ember", "Volt"), 1.0, "Ember->Volt unlisted")
	eq(TypeChart.multiplier("Neutral", "Spirit"), 1.0, "Neutral")
	eq(TypeChart.multiplier("Neutral", "Stone"), 1.0, "Neutral 2")


func test_kinship_and_weather() -> void:
	eq(TypeChart.kinship("Ember", "Ember"), 1.25, "same element")
	eq(TypeChart.kinship("Tide", "Ember"), 1.0, "other element")
	eq(TypeChart.kinship("Neutral", "Neutral"), 1.0, "neutral never kinship")
	near(TypeChart.weather_mult("Ember", "sun"), 1.2, 0.0001, "sun boosts Ember")
	near(TypeChart.weather_mult("Ember", "rain"), 0.8, 0.0001, "rain weakens Ember")
	near(TypeChart.weather_mult("Shade", "fog"), 1.2, 0.0001, "fog boosts Shade")
	eq(TypeChart.weather_mult("Tide", ""), 1.0, "no weather")


func test_stat_formula_hand_computed() -> void:
	# HP: floor(43*2*50/100)=43, +50+10 = 103. ATK fierce: (55+5)*1.1 = 66.
	eq(Stats.calc_hp(43, 50), 103, "hp")
	eq(Stats.calc_stat(55, 50, 0, Stats.temperament_mod("fierce", "atk")), 66, "atk up")
	eq(Stats.calc_stat(40, 50, 0, Stats.temperament_mod("fierce", "def")), 40, "def down 45*0.9")
	eq(Stats.calc_stat(80, 50, 0, 1.0), 85, "neutral")
	# 128 TP at L50: floor(64 * 0.5) = +32, before the temperament multiplier.
	eq(Stats.calc_hp(43, 50, 128), 135, "hp with tp")
	eq(Stats.calc_stat(55, 50, 128, 1.1), 101, "atk with tp: (60+32)*1.1")


func test_temperament_table() -> void:
	eq(Stats.TEMPERAMENTS.size(), 16, "16 temperaments")
	var neutral := 0
	for t in Stats.TEMPERAMENTS:
		var d: Dictionary = Stats.TEMPERAMENTS[t]
		if d.is_empty():
			neutral += 1
		else:
			check(d["up"] != d["down"] and d["up"] != "hp" and d["down"] != "hp", t)
	eq(neutral, 4, "neutral count")


func test_stage_multipliers() -> void:
	var expect := {-6: 0.25, -2: 0.5, -1: 2.0 / 3.0, 0: 1.0, 1: 1.5, 2: 2.0, 4: 3.0, 6: 4.0}
	for s in expect:
		near(Stats.stage_mult(s), expect[s], 0.0001, "stage %d" % s)
	near(Stats.acc_stage_mult(1), 4.0 / 3.0, 0.0001, "acc +1")
	near(Stats.acc_stage_mult(-1), 0.75, 0.0001, "acc -1")
	near(Stats.acc_stage_mult(6), 3.0, 0.0001, "acc +6")
	near(Stats.acc_stage_mult(-6), 1.0 / 3.0, 0.0001, "acc -6")


func test_damage_formula_hand_computed() -> void:
	# (2*50/5+2)=22; 22*40*66/50 = 1161.6 -> 1161; /50 -> 23; +2 = 25
	eq(BattleMath.base_damage(50, 40, 66, 50), 25, "base")
	# 25 * 1.25 * 2 = 62.5 -> 62
	eq(BattleMath.final_damage(25, 1.25, 2.0, 1.0, 1.0, 1.0, 1.0), 62, "max roll")
	# 25 * 1.25 * 2 * 0.85 = 53.125 -> 53
	eq(BattleMath.final_damage(25, 1.25, 2.0, 1.0, 1.0, 0.85, 1.0), 53, "min roll")
	eq(BattleMath.final_damage(25, 1.25, 2.0, 1.0, 1.5, 0.85, 0.5), 39, "crit + guard: 39.84")
	eq(BattleMath.final_damage(2, 1.0, 0.5, 0.8, 1.0, 0.85, 0.5), 1, "minimum 1")


func _battler(species: String, level: int, temperament: String) -> Battler:
	var k := Kin.create(species, level, Rng.new(1))
	k.temperament = temperament
	k.recalc()
	k.hp = k.max_hp()
	return Battler.new(k)


func test_compute_damage_with_forced_rng() -> void:
	var user := _battler("cindrel", 50, "calm")      # Ember, atk 60
	var target := _battler("sproutle", 50, "calm")   # Grove
	var move := GameData.move("spark_flick")         # Ember strike 40
	var base := BattleMath.base_damage(50, 40, user.eff_stat("atk"), target.eff_stat("def"))
	var rng := Rng.new()
	rng.force([0.5, 0.0])  # no crit, roll 0.85
	var res := BattleMath.compute_damage(user, target, move, "", rng)
	eq(res["damage"], BattleMath.final_damage(base, 1.25, 2.0, 1.0, 1.0, 0.85, 1.0), "normal hit")
	eq(res["crit"], false, "no crit")
	eq(res["effectiveness"], 2.0, "super effective")
	rng.force([0.0, 0.0])  # crit, roll 0.85, in sun
	res = BattleMath.compute_damage(user, target, move, "sun", rng)
	eq(res["damage"], BattleMath.final_damage(base, 1.25, 2.0, 1.2, 1.5, 0.85, 1.0), "crit in sun")
	target.guarded = true
	rng.force([0.5, 0.0])
	res = BattleMath.compute_damage(user, target, move, "", rng)
	eq(res["damage"], BattleMath.final_damage(base, 1.25, 2.0, 1.0, 1.0, 0.85, 0.5), "guarded halves")
	eq(BattleMath.compute_damage(user, target, GameData.move("stoke"), "", rng)["damage"], 0, "status move no damage")


func test_accuracy() -> void:
	near(BattleMath.hit_chance(0.9, 0, 0), 0.9, 0.0001, "plain")
	near(BattleMath.hit_chance(0.9, 1, 1), 0.9, 0.0001, "acc and eva cancel")
	near(BattleMath.hit_chance(0.9, 0, 1), 0.675, 0.0001, "evasion +1")
	var rng := Rng.new()
	rng.force([0.89, 0.9])
	eq(BattleMath.rolls_hit(rng, 0.9, 0, 0), true, "0.89 < 0.9 hits")
	eq(BattleMath.rolls_hit(rng, 0.9, 0, 0), false, "0.9 misses")
	eq(BattleMath.rolls_hit(rng, null, 0, 6), true, "null always hits")


func test_crit_rate_over_seeded_loop() -> void:
	var user := _battler("cindrel", 30, "calm")
	var target := _battler("sproutle", 30, "calm")
	var rng := Rng.new(12345)
	var normal := 0
	var high := 0
	var n := 8000
	for i in n:
		if BattleMath.compute_damage(user, target, GameData.move("spark_flick"), "", rng)["crit"]:
			normal += 1
		if BattleMath.compute_damage(user, target, GameData.move("wing_clip"), "", rng)["crit"]:
			high += 1
	var pn := float(normal) / n
	var ph := float(high) / n
	check(pn > 0.05 and pn < 0.075, "normal crit rate ~1/16, got %f" % pn)
	check(ph > 0.11 and ph < 0.14, "high crit rate ~1/8, got %f" % ph)


func test_flee_formula() -> void:
	eq(BattleMath.flee_chance(50, 40, 0), 1.0, "faster always flees")
	eq(BattleMath.flee_chance(40, 40, 0), 1.0, "equal speed flees")
	near(BattleMath.flee_chance(30, 60, 0), 16.0 / 256.0, 0.0001, "slower")
	near(BattleMath.flee_chance(30, 60, 2), 76.0 / 256.0, 0.0001, "after two attempts")
	eq(BattleMath.flee_chance(1, 100, 20), 1.0, "clamped")
