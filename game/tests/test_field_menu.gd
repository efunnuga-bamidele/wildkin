extends "res://tests/test_case.gd"

const PauseMenu := preload("res://scripts/ui/pause_menu.gd")


func test_glide_lists_visited_shrines_after_the_gale_sigil() -> void:
	var state := GameState.new_game("Ivy", Rng.new(1))
	state.player["last_shrine"] = "fernway_path_2"
	state.visit_shrine("galewatch")
	state.visit_shrine("galewatch")
	check(state.glide_destinations().is_empty(), "Glide is unavailable before the Gale Sigil")
	state.story["sigils"].append("gale")
	var loaded := GameState.from_dict(state.to_dict())
	eq(loaded.glide_destinations(), ["fernway_path_2", "galewatch"] as Array[String],
		"visited and legacy shrine destinations persist without duplicates")


func test_party_bag_journal_and_options_render_as_pages() -> void:
	var game := (Engine.get_main_loop() as SceneTree).root.get_node("Game")
	var previous: GameState = game.state
	game.state = GameState.new_game("Ivy", Rng.new(3))
	game.state.party.add(Kin.create("cindrel", 5, Rng.new(4)))
	game.state.bag.add("salve", 2)
	var menu: CanvasLayer = PauseMenu.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(menu)
	menu._party()
	check(menu._body.get_child_count() > 0, "party creates visual cards")
	menu._bag()
	check(menu._body.get_child_count() > 1, "bag shows pockets and items")
	menu._journal()
	check(menu._body.get_child_count() > 0, "journal has an empty state")
	menu._options()
	check(menu._body.get_child_count() > 0, "options embeds interactive controls")
	menu.free()
	game.state = previous


func test_care_items_target_a_kin_and_only_consume_when_effective() -> void:
	var bag := Bag.new()
	bag.add("salve", 2)
	bag.add("revive_leaf")
	bag.add("ether_drop")
	var kin := Kin.create("cindrel", 5, Rng.new(3))
	check(not PauseMenu.apply_care_item(bag, "salve", kin), "full HP does not waste a salve")
	eq(bag.count("salve"), 2, "ineffective item remains")
	kin.hp = maxi(1, kin.hp - 10)
	check(PauseMenu.apply_care_item(bag, "salve", kin), "salve heals")
	eq(kin.hp, kin.max_hp(), "healed to maximum")
	eq(bag.count("salve"), 1, "salve consumed once")
	kin.hp = 0
	check(PauseMenu.apply_care_item(bag, "revive_leaf", kin), "revive works on fainted kin")
	check(kin.hp > 0, "kin can rejoin battle")
	var first_move: Dictionary = kin.moves[0]
	first_move["uses"] = 0
	check(not PauseMenu.apply_care_item(bag, "ether_drop", kin), "ether needs a chosen move")
	check(PauseMenu.apply_care_item(bag, "ether_drop", kin, first_move["id"]), "ether restores one move")
	check(first_move["uses"] > 0, "chosen move gained uses")
