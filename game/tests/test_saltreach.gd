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
func _script(id: String) -> Array:
	var m := Overworld.load_map("saltreach")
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


func test_saltreach_and_fernway_warp_both_ways() -> void:
	var town := Overworld.load_map("saltreach")
	var route := Overworld.load_map("fernway_path_2")
	var out: Array = town["exits"].filter(func(e): return e["to_map"] == "fernway_path_2")
	var back: Array = route["exits"].filter(func(e): return e["to_map"] == "saltreach")
	eq(out.size(), 1, "saltreach exits to Fernway Path")
	eq(back.size(), 1, "Fernway Path exits to saltreach")
	check(route["entries"].has(out[0]["to_entry"]), "fernway has the arrival entry")
	check(town["entries"].has(back[0]["to_entry"]), "saltreach has the arrival entry")
	var r: Array = back[0]["rect"]
	check(not _blocked(route, Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)), "fernway west exit is walkable")
	var e: Array = route["entries"][out[0]["to_entry"]]
	check(not _blocked(route, Vector2(e[0], e[1])), "fernway west entry is walkable")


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
	lost.run(_script("tide_hall"))
	eq(lost.battles.size(), 1, "one battle")
	check(not lost.beaten_keepers().has("warden_marisol"), "a loss is not recorded")
	check(not lost.state.story["flags"].has("tide_sigil"), "no sigil on a loss")
	eq(lost.state.story["sigils"], [], "no Sigil awarded on a loss")
	var r := _runner([0], ["won"])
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
