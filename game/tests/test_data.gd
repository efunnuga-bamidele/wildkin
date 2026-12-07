extends "res://tests/test_case.gd"


func test_counts() -> void:
	GameData.load_all()
	eq(GameData.elements().size(), 10, "elements")
	eq(GameData.moves.size(), 160, "moves")
	eq(GameData.species.size(), 100, "species")
	eq(GameData.traits.size(), 40, "traits")
	eq(GameData.items.size(), 25, "items")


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
