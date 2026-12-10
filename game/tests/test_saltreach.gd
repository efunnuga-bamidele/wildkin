extends "res://tests/test_case.gd"

const Overworld := preload("res://scripts/overworld/overworld.gd")
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")

const GLIM := "vanishing_glimmerfin"
const CLUE_SOURCES := ["net_mender", "pier_watch", "pier_steps"]


func _poly(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size() - 1, 2):
		out.append(Vector2(flat[i], flat[i + 1]))
	return out


func _blocked(m: Dictionary, p: Vector2) -> bool:
	return m["blocked"].any(func(poly): return Geometry2D.is_point_in_polygon(p, _poly(poly)))


## The script of the NPC or sign with this id on the Saltreach map.
func _script(id: String, map_id: String = "saltreach") -> Array:
	var m := Overworld.load_map(map_id)
	for e in m.get("npcs", []) + m.get("signs", []):
		if e.get("id", "") == id:
			return e["script"]
	check(false, "saltreach has no %s" % id)
	return []


func _runner(picks: Array = [], results: Array = []) -> StoryRunner:
	var r := StoryRunner.new(GameState.new_game("Ivy", Rng.new(5)), Rng.new(7))
	r.auto = true
	r.picks = picks
	r.battle_results = results
	r.state.player["map_id"] = "saltreach"
	return r


func test_saltreach_map_loads_with_town_services() -> void:
	var m := Overworld.load_map("saltreach")
	eq(m.get("name", ""), "Saltreach", "town name")
	check(ResourceLoader.exists(m["image"]), "background exists")
	check(m.has("shrine"), "has a Hearth Shrine to heal at")
	var ids: Array = (m["npcs"] + m["signs"]).map(func(e): return e.get("id", ""))
	for id in ["rowan_ashby", "market_keeper", "tide_hall"] + CLUE_SOURCES:
		check(id in ids, "saltreach has " + id)
	var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
	ow.build("saltreach", "from_fernway")
	eq(ow.npcs.size(), m["npcs"].size(), "npcs built")
	ow.free()


func test_saltreach_people_entries_and_exits_are_outside_blocked() -> void:
	var m := Overworld.load_map("saltreach")
	for n in m["npcs"]:
		check(not _blocked(m, Vector2(n["pos"][0], n["pos"][1])), "npc %s is walkable" % n["id"])
	for key in m["entries"]:
		check(not _blocked(m, Vector2(m["entries"][key][0], m["entries"][key][1])), "entry %s is walkable" % key)
	for e in m["exits"]:
		var r: Array = e["rect"]
		check(not _blocked(m, Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)), "exit %s is walkable" % e["id"])


func test_rowan_has_his_own_portrait_and_walk_art() -> void:
	var m := Overworld.load_map("saltreach")
	var rowan: Array = m["npcs"].filter(func(n): return n["id"] == "rowan_ashby")
	eq(rowan[0]["portrait"], "rowan", "Rowan uses his own portrait")
	check(ResourceLoader.exists("res://assets/portraits/rowan.png"), "Rowan's portrait exists")
	check(preload("res://scripts/overworld/directional_walk_art.gd").supports("rowan"), "Rowan has directional walk art")


func test_saltreach_exits_sit_on_the_painted_roads() -> void:
	var m := Overworld.load_map("saltreach")
	var size: Vector2 = load(m["image"]).get_size()
	for e in m["exits"]:
		var r: Array = e["rect"]
		if e["to_map"] == "fernway_path_2":
			eq(int(r[0]), 0, "the Fernway road leaves by the west edge")
		if e["id"] == "cinder_road":
			check(r[0] > size.x * 0.66 and r[1] + r[3] >= size.y, "the Cinder road leaves at the bottom right")


func test_saltreach_and_brinecoast_road_warp_both_ways() -> void:
	var town := Overworld.load_map("saltreach")
	var route := Overworld.load_map("brinecoast_road")
	var out: Array = town["exits"].filter(func(e): return e["to_map"] == "brinecoast_road")
	var back: Array = route["exits"].filter(func(e): return e["to_map"] == "saltreach")
	eq(out.size(), 1, "saltreach exits to Brinecoast Road")
	eq(back.size(), 1, "Brinecoast Road exits to saltreach")
	check(route["entries"].has(out[0]["to_entry"]), "the road has the arrival entry")
	check(town["entries"].has(back[0]["to_entry"]), "saltreach has the arrival entry")
	var r: Array = back[0]["rect"]
	check(not _blocked(route, Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)), "the road east exit is walkable")
	var e: Array = route["entries"][out[0]["to_entry"]]
	check(not _blocked(route, Vector2(e[0], e[1])), "the road east entry is walkable")


func test_glimmerfin_mystery_is_solvable_in_saltreach() -> void:
	var m := GameData.mystery(GLIM)
	var r := _runner()
	var f: Dictionary = r.state.story["flags"]
	r.run(_script("net_mender"))
	check(not f.has("clue_glimmerfin_torn_net"), "no clue before Rowan opens the case")
	r.run(_script("rowan_ashby"))
	check(f.get("mystery_%s_started" % GLIM, false), "Rowan starts the mystery")
	r.picks = [0]
	r.run(_script("rowan_ashby"))
	check(not f.has("mystery_%s_solved" % GLIM), "no deduction without the clues")
	r.picks = []
	for id in CLUE_SOURCES:
		r.run(_script(id))
	for c in m["clues"]:
		check(f.get("clue_" + c["id"], false), "found clue " + c["id"])
	var coins: int = r.state.player["coins"]
	r.picks = [m["options"].find(m["answer"])]
	r.run(_script("rowan_ashby"))
	check(f.get("mystery_%s_solved" % GLIM, false), "solved with Rowan")
	eq(r.state.player["coins"], coins + int(m["reward"]["coins"]), "reward paid")


func test_tide_hall_runs_the_marisol_battle_and_awards_the_sigil() -> void:
	var lost := _runner([0], ["lost"])
	lost.flags()["salt_signal_test_won"] = true
	lost.run(_script("tide_hall"))
	eq(lost.battles.size(), 1, "one battle")
	check(not lost.beaten_keepers().has("warden_marisol"), "a loss is not recorded")
	check(not lost.state.story["flags"].has("tide_sigil"), "no sigil on a loss")
	eq(lost.state.story["sigils"], [], "no Sigil awarded on a loss")
	var r := _runner([0], ["won"])
	r.flags()["salt_signal_test_won"] = true
	r.run(_script("tide_hall"))
	eq(r.battles.size(), 1, "one battle")
	eq(r.battles[0]["keeper_name"], "Warden Marisol Vey", "fights Marisol")
	eq(r.battles[0]["background"], "arena_marisol", "in her arena")
	check(r.beaten_keepers().has("warden_marisol"), "Marisol recorded beaten")
	check(r.state.story["flags"].get("tide_sigil", false), "Tide Sigil flag")
	eq(r.state.story["sigils"], ["tide"], "Tide Sigil awarded, raising the level cap")
	r.picks = [0]
	r.run(_script("tide_hall"))
	eq(r.battles.size(), 1, "no rematch once the Sigil is won")


func test_bram_manifest_connects_saltreach_to_cinderpeak() -> void:
	var runner := _runner([0, 0], ["lost", "won"])
	runner.flags()["starter"] = "cindrel"
	var salt := Overworld.load_map("saltreach")
	var bram: Dictionary = salt["npcs"].filter(func(n): return n["id"] == "acolyte_bram")[0]
	check(not StoryRunner.passes(runner.flags(), bram), "Bram waits until the Glimmerfin mystery is solved")
	runner.flags()["mystery_vanishing_glimmerfin_solved"] = true
	check(StoryRunner.passes(runner.flags(), bram), "solving the mystery reveals Bram")
	runner.run(bram["script"])
	check(not runner.flags().get("bram_manifest_recovered", false), "a loss leaves the manifest with Bram")
	runner.run(bram["script"])
	runner.run(bram["script"])
	eq(runner.battles.size(), 2, "win ends the fight permanently")
	check(runner.flags().get("bram_manifest_recovered", false), "victory recovers the manifest")
	var mine := Overworld.load_map("cinderpeak")
	var tamsin: Dictionary = mine["npcs"].filter(func(n): return n["id"] == "foreman_tamsin")[0]
	runner.state.player["map_id"] = "cinderpeak"
	runner.run(tamsin["script"])
	check(runner.flags().get("tamsin_read_manifest", false), "Tamsin recognises the manifest")
	check(runner.flags().get("mystery_silent_mine_started", false), "Tamsin still starts the mine mystery")


func test_saltreach_story_restores_the_lighthouse_signal_before_marisol() -> void:
	var r := _runner()
	r.flags()["mystery_vanishing_glimmerfin_solved"] = true
	r.run(_script("tide_hall"))
	r.run(_script("headland_watch"))
	eq(r.battles.size(), 0, "Marisol waits for the watch report")
	eq(r.state.player["map_id"], "saltreach", "the service path remains closed")
	r.run(_script("acolyte_bram"))
	r.run(_script("salt_dock_check"))
	r.run(_script("headland_watch"))
	eq(r.state.player["map_id"], "saltreach_headland", "Iona opens the service path")
	r.run(_script("salt_wren", "saltreach_headland"))
	eq(r.battles.size(), 2, "Wren waits for the false-light investigation")
	for id in ["salt_rope_landing", "salt_false_lights", "salt_wren", "salt_signal_test"]:
		r.run(_script(id, "saltreach_headland"))
	r.run(_script("harbour_return", "saltreach_headland"))
	eq(r.state.player["map_id"], "saltreach", "return path leads back to town")
	r.run(_script("tide_hall"))
	eq(r.battles.size(), 7, "seven story bouts")
	eq(r.state.story["sigils"], ["tide"], "the tide challenge can be completed without practice")


func test_saltreach_practice_hosts_offer_forty_four_distinct_bouts() -> void:
	var r := _runner()
	var boards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/practice_trials.json"))
	var names := {}
	for id in boards:
		if not id.begins_with("salt_"):
			continue
		var map_id := "saltreach_headland" if id.begins_with("salt_headland_") else "saltreach"
		var script := _script(id, map_id)
		var groups: Array = boards[id]["groups"]
		for i in groups.size():
			var trainers: Array = groups[i]["trainers"]
			for j in trainers.size():
				var name: String = trainers[j]["name"]
				check(not names.has(name), "unique challenger " + name)
				names[name] = true
				r.picks = [i, j]
				r.run(script)
				eq(r.battles.back()["keeper_name"], "Keeper " + name, "selects the authored team")
	eq(r.battles.size(), 44, "44 optional Saltreach matches")


func test_tidewalk_needs_the_sigil_and_has_reversible_landings() -> void:
	var runner := _runner()
	var crossing := _script("tidewalk_pier")
	runner.state.party.members.clear()
	runner.state.party.add(Kin.create("glimmerfin", 15, Rng.new(7)))
	runner.run(crossing)
	check(not runner.autosave_requested, "a Tide kin alone cannot cross")
	runner.state.story["sigils"].append("tide")
	runner.picks = [1]
	runner.run(crossing)
	check(not runner.autosave_requested, "declining leaves the player on shore")
	runner.run(crossing)
	check(runner.autosave_requested, "completing the ride requests a save")
	var route: Array = crossing[0]["route"].duplicate()
	route.reverse()
	eq(_script("tidewalk_beach")[0]["route"], route, "the same water route can be ridden back")
	var map := Overworld.load_map("saltreach")
	var reach := preload("res://tests/reachability.gd").new(map)
	for to in [route[0], route.back()]:
		check(reach.standable(Vector2(to[0], to[1])), "the landing has room for the player's feet")


func test_juno_road_battle_uses_her_starter_and_can_be_retried() -> void:
	var trigger: Dictionary = Overworld.load_map("brinecoast_road")["triggers"].filter(
		func(t): return t["id"] == "juno_road_battle")[0]
	var r := preload("res://scripts/overworld/story_runner.gd").new(GameState.new_game("Ivy", Rng.new(3)), Rng.new(4))
	r.auto = true
	r.battle_results = ["lost", "won"]
	r.state.player["map_id"] = "brinecoast_road"
	r.state.story["flags"]["starter"] = "cindrel"
	r.state.story["flags"]["juno_starter"] = "drizzlet"
	r.run(trigger["script"])
	check(not r.state.story["flags"].get("juno_road_won", false), "a loss leaves Juno waiting")
	eq(r.battles[0]["enemy_party"].members.back().species_id, "drizzlet", "Juno leads with her own starter's line")
	r.run(trigger["script"])
	check(r.state.story["flags"].get("juno_road_won", false), "beating Juno clears the road")
	eq(r.battles.size(), 2, "the retry is a second battle")
