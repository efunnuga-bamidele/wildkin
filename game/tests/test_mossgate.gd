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
	for pair in [["mossgate_town", "mossgate_greenhouse"], ["mossgate_town", "fernway_path_2"]]:
		var a := Overworld.load_map(pair[0])
		var b := Overworld.load_map(pair[1])
		var out: Array = a["exits"].filter(func(e): return e["to_map"] == pair[1])
		var back: Array = b["exits"].filter(func(e): return e["to_map"] == pair[0])
		eq(out.size(), 1, "%s exits to %s" % pair)
		eq(back.size(), 1, "%s exits to %s" % [pair[1], pair[0]])
		check(b["entries"].has(out[0]["to_entry"]), "%s has the arrival entry" % pair[1])
		check(a["entries"].has(back[0]["to_entry"]), "%s has the arrival entry" % pair[0])


func test_oren_battle_records_him_beaten_and_awards_the_grove_sigil() -> void:
	var lost := _runner([0], ["lost"])
	lost.run(_script("mossgate_greenhouse", "warden_oren"))
	eq(lost.battles.size(), 1, "one battle")
	check(not lost.beaten_keepers().has("warden_oren"), "a loss is not recorded")
	check(not lost.state.story["flags"].has("grove_sigil"), "no sigil flag on a loss")
	eq(lost.state.story["sigils"], [], "no Sigil awarded on a loss")
	var r := _runner([0], ["won"])
	r.run(_script("mossgate_greenhouse", "warden_oren"))
	eq(r.battles.size(), 1, "one battle")
	eq(r.battles[0]["keeper_name"], "Warden Oren Thale", "fights Oren")
	eq(r.battles[0]["background"], "arena_oren", "in his arena")
	check(r.beaten_keepers().has("warden_oren"), "Oren recorded beaten")
	check(r.state.story["flags"].get("grove_sigil", false), "Grove Sigil flag")
	eq(r.state.story["sigils"], ["grove"], "Grove Sigil awarded")
	r.picks = [0]
	r.run(_script("mossgate_greenhouse", "warden_oren"))
	eq(r.battles.size(), 1, "no rematch once the Sigil is won")
