extends "res://tests/test_case.gd"

const Atlas := preload("res://scripts/ui/kin_atlas.gd")


func test_atlas_sightings_preserve_first_seen_and_bond() -> void:
	var state := GameState.new_game("Ivy", Rng.new(9))
	eq(Atlas.entry_status(state.atlas.get("sproutle", {})), "Unseen", "unseen before an encounter")
	eq(state.record_seen("sproutle"), 1, "first sighting increments the count")
	eq(Atlas.entry_status(state.atlas["sproutle"]), "Seen", "seen without capturing")
	var first_seen: int = state.atlas["sproutle"]["first_seen"]
	state.atlas["sproutle"]["bonded"] = true
	eq(state.record_seen("sproutle"), 2, "repeat sighting increments the same record")
	eq(state.atlas["sproutle"]["first_seen"], first_seen, "first sighting timestamp is stable")
	eq(Atlas.entry_status(state.atlas["sproutle"]), "Bonded", "sightings preserve a bond")


func test_atlas_detail_hides_unknown_art_and_shows_seen_kin() -> void:
	var state := GameState.new_game("Ivy", Rng.new(9))
	state.record_seen("cindrel")
	var atlas: Control = Atlas.new(state)
	(Engine.get_main_loop() as SceneTree).root.add_child(atlas)
	atlas._select("cindrel")
	eq(atlas._title.text, "#001   Cindrel", "known species is numbered and named")
	check(atlas._art.texture != null, "known species shows artwork")
	atlas._select("sproutle")
	check(atlas._title.text.ends_with("???"), "unseen species name is hidden")
	check(atlas._art.texture == null, "unseen species does not leak artwork")
	atlas.free()


func test_atlas_lists_wild_locations_and_encounter_times() -> void:
	check(Atlas.wild_locations("gloomrat").has("Fernway Path (night)"), "night encounter is labeled")
	check(Atlas.wild_locations("glimmerfin").has("Fernway Path (day & night)"), "both encounter times are shown")
	check(Atlas.wild_locations("cindrel").has("Cinderpeak (Warm ledge)"), "unchosen starters have a field location")


func test_every_ordinary_kin_has_a_field_or_evolution_path() -> void:
	GameData.load_all()
	var attainable := {}
	for id in GameData.species:
		var info: Dictionary = GameData.species[id]
		if info["rarity"] in ["legendary", "mythical"] or info["evolves_from"] != null:
			continue
		check(not Atlas.wild_locations(id).is_empty(), "%s has a repeatable encounter" % id)
		var form: Variant = id
		while form != null and not attainable.has(form):
			attainable[form] = true
			form = GameData.species[form]["evolves_to"]
	eq(attainable.size(), 97, "all ordinary kin have encounter or evolution routes")


func test_party_evolution_preserves_the_kin_and_records_both_forms() -> void:
	var state := GameState.new_game("Ivy", Rng.new(30))
	var kin := Kin.create("cindrel", 15, Rng.new(30))
	state.record_bond(kin, "cinderpeak")
	check(not state.evolve_party_member(0), "the evolution level is required")
	Progression.level_up(kin)
	var moves := kin.moves.duplicate(true)
	kin.hp = kin.max_hp() - 5
	check(state.evolve_party_member(0), "an eligible player can choose evolution")
	eq(kin.species_id, "pyrovane", "the same kin evolves")
	eq(kin.moves, moves, "known moves are preserved")
	eq(kin.max_hp() - kin.hp, 5, "damage is preserved")
	eq(kin.met_location, "cinderpeak", "the original meeting place is preserved")
	check(state.atlas["cindrel"]["bonded"] and state.atlas["pyrovane"]["bonded"], "both forms count for the Atlas")
	eq(state.stats["kin_bonded"], 1, "evolution does not increment captures")
	var loaded := GameState.from_dict(state.to_dict())
	eq(loaded.party.members[0].species_id, "pyrovane", "evolved form survives reload")
	check(loaded.atlas["pyrovane"]["bonded"], "evolved bond survives reload")
