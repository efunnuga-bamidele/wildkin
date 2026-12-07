extends "res://tests/test_case.gd"


func test_chance_formula() -> void:
	near(Bonding.chance(100, 100, 0.45, 1.0, "", 0), 0.15, 0.0001, "full hp")
	near(Bonding.chance(100, 25, 0.45, 1.0, "", 0), 0.375, 0.0001, "quarter hp")
	near(Bonding.chance(100, 25, 0.45, 1.0, "drowse", 0), 0.75, 0.0001, "drowse x2")
	near(Bonding.chance(100, 25, 0.45, 1.0, "chill", 10), 0.825, 0.0001, "chill x2, seen 10 x1.1")
	near(Bonding.chance(100, 25, 0.45, 1.0, "scorch", 9), 0.5625, 0.0001, "other major x1.5")
	eq(Bonding.chance(100, 1, 0.6, 2.5, "drowse", 10), 1.0, "clamped to 1")


func test_charm_contexts() -> void:
	var day := {"is_night": false, "in_cave": false, "turn": 2}
	eq(Bonding.charm_mult("bond_charm", "Ember", day), 1.0, "bond")
	eq(Bonding.charm_mult("great_charm", "Ember", day), 1.5, "great")
	eq(Bonding.charm_mult("dusk_charm", "Ember", day), 1.0, "dusk by day")
	eq(Bonding.charm_mult("dusk_charm", "Ember", {"is_night": true}), 2.0, "dusk at night")
	eq(Bonding.charm_mult("dusk_charm", "Ember", {"in_cave": true}), 2.0, "dusk in cave")
	eq(Bonding.charm_mult("tide_charm", "Tide", day), 2.0, "tide on Tide")
	eq(Bonding.charm_mult("tide_charm", "Frost", day), 2.0, "tide on Frost")
	eq(Bonding.charm_mult("tide_charm", "Ember", day), 1.0, "tide on Ember")
	eq(Bonding.charm_mult("swift_charm", "Ember", {"turn": 1}), 3.0, "swift turn 1")
	eq(Bonding.charm_mult("swift_charm", "Ember", day), 1.0, "swift turn 2")


func test_heart_charm_always_succeeds() -> void:
	var wild := Kin.create("elderbramble", 60, Rng.new(3))  # rare, bond_rate 0.052, full HP
	var rng := Rng.new()
	rng.force([0.9999])
	var res := Bonding.attempt(wild, "heart_charm", {}, rng)
	eq(res["success"], true, "heart charm")
	eq(res["shakes"], 3, "success shakes 3")


func test_single_roll_and_shakes() -> void:
	var wild := Kin.create("sproutle", 10, Rng.new(3))
	var p := Bonding.chance(wild.max_hp(), wild.hp, 0.15, 1.0, "", 0)
	var rng := Rng.new()
	rng.force([p - 0.001, p + 0.001, 0.99])
	var hit := Bonding.attempt(wild, "bond_charm", {}, rng)
	eq(hit["success"], true, "roll under chance succeeds")
	near(hit["chance"], p, 0.0001, "chance reported")
	var close := Bonding.attempt(wild, "bond_charm", {}, rng)
	eq(close["success"], false, "roll over chance fails")
	eq(close["shakes"], 2, "close miss shakes twice")
	eq(Bonding.attempt(wild, "bond_charm", {}, rng)["shakes"], 0, "far miss shakes none")


func test_keeper_owned_refused() -> void:
	var owned := Kin.create("sproutle", 10, Rng.new(3))
	owned.original_keeper_id = "keeper_7"
	var res := Bonding.attempt(owned, "heart_charm", {}, Rng.new(1))
	eq(res["refused"], true, "refused")
	eq(res["success"], false, "not bonded")
