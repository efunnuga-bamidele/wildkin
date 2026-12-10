extends "res://tests/test_case.gd"

const Overworld := preload("res://scripts/overworld/overworld.gd")
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")

const MAPS := ["mossgate_town", "mossgate_greenhouse"]


func _poly(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size() - 1, 2):
		out.append(Vector2(flat[i], flat[i + 1]))
	return out


func _blocked(m: Dictionary, p: Vector2) -> bool:
	return m["blocked"].any(func(poly): return Geometry2D.is_point_in_polygon(p, _poly(poly)))


## The script of the NPC with this id on the given map.
func _script(map_id: String, id: String) -> Array:
	for n in Overworld.load_map(map_id).get("npcs", []):
		if n.get("id", "") == id:
			return n["script"]
	check(false, "%s has no %s" % [map_id, id])
	return []


func _runner(picks: Array = [], results: Array = []) -> StoryRunner:
	var r := StoryRunner.new(GameState.new_game("Ivy", Rng.new(5)), Rng.new(7))
	r.auto = true
	r.picks = picks
	r.battle_results = results
	r.state.player["map_id"] = "mossgate_greenhouse"
	return r


func test_mossgate_maps_load_with_their_people() -> void:
	var town := Overworld.load_map("mossgate_town")
	eq(town.get("name", ""), "Mossgate", "town name")
	check(town.has("shrine"), "has a Hearth Shrine to heal at")
	var expected := {"mossgate_town": ["brother_calder", "gardener_wynn"], "mossgate_greenhouse": ["warden_oren"]}
	for id in MAPS:
		var m := Overworld.load_map(id)
		check(ResourceLoader.exists(m["image"]), "%s background exists" % id)
		var ids: Array = m["npcs"].map(func(n): return n["id"])
		for npc in expected[id]:
			check(npc in ids, "%s has %s" % [id, npc])
		var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
		ow.build(id, "start")
		eq(ow.npcs.size(), m["npcs"].size(), "%s npcs built" % id)
		ow.free()
	var calder: Array = town["npcs"].filter(func(n): return n["id"] == "brother_calder")
	eq(calder[0]["portrait"], "calder", "Calder uses his portrait")


func test_wynn_speaks_with_her_portrait_and_keeps_her_walk_art() -> void:
	var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
	ow.build("mossgate_town", "start")
	var wynn: Dictionary = ow.npcs.filter(func(n): return n["data"]["id"] == "gardener_wynn")[0]
	eq(wynn["data"]["portrait"], "wynn", "Wynn has her own portrait")
	check(ResourceLoader.exists("res://assets/portraits/wynn.png"), "wynn portrait exists")
	var said := []
	for c in wynn["data"]["script"][0]["cases"]:
		said += c["steps"].filter(func(s): return s["do"] == "say").map(func(s): return s.get("portrait", ""))
	check(not said.is_empty() and said.all(func(p): return p == "wynn"), "every Wynn line shows her portrait")
	check(wynn["sprite"].get_node_or_null("DirectionalWalk") != null, "Wynn keeps the shopkeeper walk art")
	ow.free()


func test_mossgate_people_entries_and_exits_are_outside_blocked() -> void:
	for id in MAPS:
		var m := Overworld.load_map(id)
		for n in m["npcs"]:
			check(not _blocked(m, Vector2(n["pos"][0], n["pos"][1])), "%s npc %s is walkable" % [id, n["id"]])
		for key in m["entries"]:
			var e: Array = m["entries"][key]
			check(not _blocked(m, Vector2(e[0], e[1])), "%s entry %s is walkable" % [id, key])
		for e in m["exits"]:
			var r: Array = e["rect"]
			check(not _blocked(m, Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)), "%s exit %s is walkable" % [id, e["id"]])


func test_mossgate_exits_lead_both_ways() -> void:
	for pair in [["mossgate_town", "mossgate_greenhouse"], ["mossgate_town", "willowmere_trail_b"]]:
		var a := Overworld.load_map(pair[0])
		var b := Overworld.load_map(pair[1])
		var out: Array = a["exits"].filter(func(e): return e["to_map"] == pair[1])
		var back: Array = b["exits"].filter(func(e): return e["to_map"] == pair[0])
		eq(out.size(), 1, "%s exits to %s" % pair)
		eq(back.size(), 1, "%s exits to %s" % [pair[1], pair[0]])
		check(b["entries"].has(out[0]["to_entry"]), "%s has the arrival entry" % pair[1])
		check(a["entries"].has(back[0]["to_entry"]), "%s has the arrival entry" % pair[0])


func test_iris_practice_can_be_retried_and_rewards_once() -> void:
	var runner := _runner([0], ["lost", "won"])
	var script := _script("mossgate_greenhouse", "apprentice_iris")
	var salves := runner.state.bag.count("salve")
	runner.run(script)
	check(not runner.flags().get("iris_practice_won", false), "a loss leaves the practice open")
	eq(runner.state.bag.count("salve"), salves, "a loss grants no reward")
	runner.picks = [0]
	runner.run(script)
	check(runner.flags().get("iris_practice_won", false), "a win completes the practice")
	eq(runner.state.bag.count("salve"), salves + 1, "practice grants one salve")
	runner.run(script)
	eq(runner.battles.size(), 2, "a return visit after winning offers dialogue")
	var walk_art := preload("res://scripts/overworld/directional_walk_art.gd")
	check(walk_art.supports("iris"), "Iris has original walk and turnaround sheets")


func test_fernway_snare_battle_and_report_connect_to_oren() -> void:
	var runner := _runner([0, 0], ["lost", "won"])
	var sela := _script("fernway_path_2", "acolyte_sela")
	var coins: int = runner.state.player["coins"]
	runner.run(sela)
	check(not runner.flags().get("fernway_snare_freed", false), "a loss leaves the snare quest open")
	eq(runner.state.player["coins"], coins, "the reward needs a win")
	runner.run(sela)
	check(runner.flags().get("fernway_snare_freed", false), "defeating Sela frees the Glimmerfin")
	eq(runner.state.player["coins"], coins + 360, "Sela pays the battle reward once")
	runner.run(sela)
	eq(runner.battles.size(), 2, "talking again after victory does not start a rematch")
	runner.run(_script("mossgate_town", "gardener_wynn"))
	check(runner.flags().get("wynn_heard_fernway_report", false), "Wynn sends the report to Oren")
	runner.picks = [1]
	runner.flags()["grove_fern_won"] = true
	runner.flags()["thornwood_cleared"] = true
	runner.run(_script("mossgate_greenhouse", "warden_oren"))
	check(runner.said.any(func(line): return "Wynn told me" in str(line)), "Oren reacts to the report")


func test_nell_bridge_trial_is_optional_and_pays_once() -> void:
	var runner := _runner([1, 0, 0], ["lost", "won"])
	var script := _script("fernway_path_2", "bridge_keeper_nell")
	var coins: int = runner.state.player["coins"]
	var charms: int = runner.state.bag.count("bond_charm")
	runner.run(script)
	eq(runner.battles.size(), 0, "the player can walk on without battling")
	runner.run(script)
	eq(runner.state.player["coins"], coins, "no reward on a loss")
	runner.run(script)
	check(runner.flags().get("nell_bridge_trial_won", false), "victory completes the trial")
	runner.run(script)
	eq(runner.battles.size(), 2, "completed trial cannot be repeated")
	eq(runner.state.player["coins"], coins + 180, "coins paid once")
	eq(runner.state.bag.count("bond_charm"), charms + 1, "charm paid once")


func test_oren_battle_records_him_beaten_and_awards_the_grove_sigil() -> void:
	var lost := _runner([0], ["lost"])
	lost.flags()["grove_fern_won"] = true
	lost.flags()["thornwood_cleared"] = true
	lost.run(_script("mossgate_greenhouse", "warden_oren"))
	eq(lost.battles.size(), 1, "one battle")
	check(not lost.beaten_keepers().has("warden_oren"), "a loss is not recorded")
	check(not lost.state.story["flags"].has("grove_sigil"), "no sigil flag on a loss")
	eq(lost.state.story["sigils"], [], "no Sigil awarded on a loss")
	var r := _runner([0], ["won"])
	r.flags()["grove_fern_won"] = true
	r.flags()["thornwood_cleared"] = true
	r.run(_script("mossgate_greenhouse", "warden_oren"))
	eq(r.battles.size(), 1, "one battle")
	eq(r.battles[0]["keeper_name"], "Warden Oren Thale", "fights Oren")
	eq(r.battles[0]["background"], "arena_oren", "in his arena")
	check(r.beaten_keepers().has("warden_oren"), "Oren recorded beaten")
	check(r.state.story["flags"].get("grove_sigil", false), "Grove Sigil flag")
	eq(r.state.story["sigils"], ["grove"], "Grove Sigil awarded")
	check(r.flags().get("oren_harbour_seal", false), "Oren gives the Saltreach lead after victory")
	r.picks = [0]
	r.run(_script("mossgate_greenhouse", "warden_oren"))
	eq(r.battles.size(), 1, "no rematch once the Sigil is won")
	r.state.player["map_id"] = "saltreach"
	r.run(_script("saltreach", "rowan_ashby"))
	check(r.flags().get("rowan_examined_seal", false), "Rowan follows up on the Mossgate lead")
	check(r.flags().get("mystery_vanishing_glimmerfin_started", false), "Rowan opens the Saltreach investigation")


func test_opening_story_bouts_unlock_oren_in_order() -> void:
	var runner := _runner([], [])
	runner.flags()["juno_battled"] = true
	var orens_script := _script("mossgate_greenhouse", "warden_oren")
	runner.run(orens_script)
	eq(runner.battles.size(), 0, "Oren waits for the ward preparations")
	runner.run(_script("fernway_path_1", "fernway_nim"))
	runner.run(_script("fernway_path_2", "fernway_perrin"))
	runner.run(_script("mossgate_town", "mossgate_sedge"))
	eq(runner.battles.size(), 2, "Sedge waits for the snare rescue")
	runner.run(_script("fernway_path_2", "acolyte_sela"))
	runner.run(_script("mossgate_town", "mossgate_sedge"))
	runner.run(_script("mossgate_town", "mossgate_toma"))
	runner.run(_script("mossgate_greenhouse", "grove_fern"))
	runner.run(orens_script)
	eq(runner.battles.size(), 6, "Oren waits until the Thornwood sap runs again")
	runner.run(_script("thornwood_heart", "scout_ferris"))
	check(runner.flags().get("thornwood_cleared", false), "beating Ferris reopens the sap channel")
	runner.run(orens_script)
	eq(runner.battles.size(), 8, "eight bouts follow the Juno battle")
	eq(runner.state.story["sigils"], ["grove"], "the opening can finish without taking a practice bout")


func test_opening_trial_boards_offer_thirty_five_distinct_playable_bouts() -> void:
	var boards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/practice_trials.json"))
	var locations := {
		"courtyard": "brookhollow_town", "fernway_pond": "fernway_path_1",
		"fernway_bridge": "fernway_path_2", "mossgate_yard": "mossgate_town",
		"grove_practice": "mossgate_greenhouse",
	}
	var runner := _runner([], [])
	var seen := {}
	for board in locations:
		var script := _script(locations[board], board)
		var groups: Array = boards[board]["groups"]
		var before := runner.battles.size()
		runner.picks = [groups.size()]
		runner.run(script)
		eq(runner.battles.size(), before, "walking away does not fight")
		for group in groups.size():
			var trainers: Array = groups[group]["trainers"]
			for index in trainers.size():
				var trainer: Dictionary = trainers[index]
				check(not seen.has(trainer["id"]), "trainer id %s is unique" % trainer["id"])
				seen[trainer["id"]] = true
				runner.picks = [group, index]
				runner.run(script)
				eq(runner.battles.back()["keeper_name"], "Keeper " + trainer["name"], "the selected bout starts")
				for foe in trainer["party"]:
					check(GameData.species.has(foe[0]), "the match uses an authored species")
				var coins: int = runner.state.player["coins"]
				runner.picks = [group, index]
				runner.run(script)
				eq(runner.state.player["coins"], coins, "the reward is paid only once")
	eq(runner.battles.size(), 35, "every new opening bout can be played once")


func _site(map_id: String, id: String) -> Array:
	var m := Overworld.load_map(map_id)
	for s in m.get("signs", []) + m.get("triggers", []):
		if s.get("id", "") == id:
			return s["script"]
	check(false, "%s has no %s" % [map_id, id])
	return []


func test_thornwood_bloom_gate_opens_only_for_west_and_east_wheels() -> void:
	var runner := _runner()
	runner.state.player["map_id"] = "thornwood_gate"
	var gate := _site("thornwood_gate", "thornwood_bloom_gate")
	runner.run(gate)
	check(not runner.flags().get("thornwood_bloomed", false), "the gate starts shut")
	for wheel in ["thornwood_lever_west", "thornwood_lever_east", "thornwood_lever_north"]:
		runner.run(_site("thornwood_gate", wheel))
	runner.state.player["map_id"] = "thornwood_gate"
	runner.run(gate)
	check(not runner.flags().get("thornwood_bloomed", false), "an open north wheel floods the channel")
	runner.run(_site("thornwood_gate", "thornwood_lever_north"))
	runner.run(_site("thornwood_gate", "thornwood_lever_south"))
	runner.run(gate)
	check(not runner.flags().get("thornwood_bloomed", false), "an open south wheel drains it")
	runner.run(_site("thornwood_gate", "thornwood_lever_south"))
	runner.run(gate)
	check(runner.flags().get("thornwood_bloomed", false), "west and east alone open the gate")
	eq(runner.state.player["map_id"], "thornwood_heart", "the gate leads to the heart of the maze")


func test_losing_to_ferris_sends_the_player_back_to_the_glade() -> void:
	var runner := _runner([], ["lost"])
	runner.state.player["map_id"] = "thornwood_heart"
	runner.run(_script("thornwood_heart", "scout_ferris"))
	check(not runner.flags().get("thornwood_cleared", false), "a loss does not clear the maze")
	eq(runner.state.player["map_id"], "willowmere_trail_b", "the player wakes in the glade")
