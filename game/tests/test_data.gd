extends "res://tests/test_case.gd"


func test_counts() -> void:
	GameData.load_all()
	eq(GameData.elements().size(), 10, "elements")
	eq(GameData.moves.size(), 160, "moves")
	eq(GameData.species.size(), 100, "species")
	eq(GameData.traits.size(), 40, "traits")
	eq(GameData.items.size(), 28, "items")


func test_all_species_create_at_50_with_valid_refs() -> void:
	var rng := Rng.new(7)
	for id in GameData.species:
		var sp := GameData.species_data(id)
		for entry in sp["learnset"]:
			check(GameData.moves.has(entry[1]), "%s learnset move %s exists" % [id, entry[1]])
		for t in sp["traits"]:
			check(GameData.traits.has(t), "%s trait %s exists" % [id, t])
		if sp["evolves_to"] != null:
			check(GameData.species.has(sp["evolves_to"]), "%s evolves_to exists" % id)
		var k := Kin.create(id, 50, rng)
		eq(k.level, 50, id + " level")
		check(k.hp == k.max_hp() and k.hp > 0, id + " full hp")
		check(k.moves.size() >= 1 and k.moves.size() <= 4, id + " has 1-4 moves")
		check(k.trait_id in sp["traits"], id + " trait from species")
		check(Stats.TEMPERAMENTS.has(k.temperament), id + " temperament valid")


func test_keepers_use_real_species_and_items() -> void:
	GameData.load_all()
	for id in GameData.keepers:
		var k := GameData.keeper(id)
		eq(k["id"], id, id + " id matches its key")
		for f in ["name", "class", "portrait", "intro", "defeat"]:
			check(str(k.get(f, "")) != "", "%s has %s" % [id, f])
		check(int(k["ai_tier"]) >= 1 and int(k["ai_tier"]) <= 4, id + " ai tier 1-4")
		check(not k["party"].is_empty() and k["party"].size() <= 6, id + " party of 1-6")
		for row in k["party"]:
			check(GameData.species.has(row[0]), "%s species %s exists" % [id, row[0]])
			check(int(row[1]) >= 1 and int(row[1]) <= 100, "%s level %s in range" % [id, row[1]])
		for item in k["prize"]["items"]:
			check(GameData.items.has(item), "%s prize item %s exists" % [id, item])
		if k.has("org"):
			check(GameData.orgs.has(k["org"]), "%s org %s exists" % [id, k["org"]])
	for id in ["tavi", "warden_oren", "warden_marisol", "warden_brann", "warden_ilka", "warden_dex",
			"warden_sigrun", "warden_kael", "warden_nyra", "corwin", "isolde", "pell", "rhea_goldmantle", "maren"]:
		check(GameData.keepers.has(id), id + " exists")
	var tavi := GameData.keeper("tavi")
	eq([tavi["party"].map(func(r): return [r[0], int(r[1])]), int(tavi["ai_tier"]),
		int(tavi["prize"]["coins"]), int(tavi["prize"]["items"]["bond_charm"])],
		[[["puddlop", 5], ["pebbun", 6]], 1, 240, 3], "tavi")


func test_each_org_has_a_boss_admins_and_two_grunts() -> void:
	GameData.load_all()
	eq(GameData.orgs.size(), 4, "four organisations")
	for o in GameData.orgs:
		var org := GameData.org(o)
		eq(GameData.keeper(org["boss"]).get("org", ""), o, o + " boss belongs to it")
		var members: Array = GameData.keepers.values().filter(func(k): return k.get("org", "") == o)
		eq(members.filter(func(k): return k["class"] in org["grunt_classes"]).size(), 2, o + " two grunts")
		# The Order's three captains (GAME_DESIGN.md) are all fought; the other orgs field one admin.
		var admin_names := {}
		for k in members.filter(func(k): return k["name"] in org["admins"]):
			admin_names[k["name"]] = true
		eq(admin_names.size(), 3 if o == "quiet_order" else 1, o + " admins fought")
