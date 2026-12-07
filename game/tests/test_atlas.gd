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
