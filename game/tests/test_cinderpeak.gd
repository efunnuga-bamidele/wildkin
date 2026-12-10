extends "res://tests/test_case.gd"

const Overworld := preload("res://scripts/overworld/overworld.gd")
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")

const MINE := "silent_mine"
const CLUE_SOURCES := ["miner_odo", "smith_lad", "mine_tunnel"]
const PEOPLE := {"foreman_tamsin": "tamsin", "miner_odo": "odo", "smith_lad": "smith_lad"}


## The portrait of every line these steps say, ask or deduce, nested steps included.
static func portraits(steps: Array) -> Array:
	var out := []
	for s in steps:
		if s.get("do", "") in ["say", "choice", "deduce"]:
			out.append(s.get("portrait", ""))
		for c in s.get("cases", []) + s.get("options", []):
			out += portraits(c.get("steps", []))
	return out


func _poly(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size() - 1, 2):
		out.append(Vector2(flat[i], flat[i + 1]))
	return out


func _blocked(m: Dictionary, p: Vector2) -> bool:
	return m["blocked"].any(func(poly): return Geometry2D.is_point_in_polygon(p, _poly(poly)))


## The script of the NPC or sign with this id on the Cinderpeak map.
func _script(id: String, map_id: String = "cinderpeak") -> Array:
	var m := Overworld.load_map(map_id)
	for e in m.get("npcs", []) + m.get("signs", []):
		if e.get("id", "") == id:
			return e["script"]
	check(false, "cinderpeak has no %s" % id)
	return []


func _runner(picks: Array = [], results: Array = []) -> StoryRunner:
	var r := StoryRunner.new(GameState.new_game("Ivy", Rng.new(5)), Rng.new(7))
	r.auto = true
	r.picks = picks
	r.battle_results = results
	r.state.player["map_id"] = "cinderpeak"
	return r


func test_cinderpeak_map_loads_with_town_services() -> void:
	var m := Overworld.load_map("cinderpeak")
	eq(m.get("name", ""), "Cinderpeak", "town name")
	check(ResourceLoader.exists(m["image"]), "background exists")
	check(m.has("shrine"), "has a Hearth Shrine to heal at")
	var ids: Array = (m["npcs"] + m["signs"]).map(func(e): return e.get("id", ""))
	for id in ["foreman_tamsin", "forge_hall"] + CLUE_SOURCES:
		check(id in ids, "cinderpeak has " + id)
	var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
	ow.build("cinderpeak", "from_saltreach")
	eq(ow.npcs.size(), m["npcs"].size(), "npcs built")
	ow.free()


func test_cinderpeak_people_speak_with_their_portraits_and_keep_their_walk_art() -> void:
	var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
	ow.build("cinderpeak", "from_saltreach")
	var named_crew: Array = ow.npcs.filter(func(n): return PEOPLE.has(n["data"]["id"]))
	eq(named_crew.size(), PEOPLE.size(), "the original named crew is present")
	for n in named_crew:
		var id: String = n["data"]["id"]
		var who: String = PEOPLE[id]
		eq(n["data"]["portrait"], who, "%s has their own portrait" % id)
		check(ResourceLoader.exists("res://assets/portraits/%s.png" % who), "%s portrait exists" % who)
		var said := portraits(n["data"]["script"])
		check(not said.is_empty() and said.all(func(p): return p == who), "%s speaks with the %s portrait" % [id, who])
		check(n["sprite"].get_node_or_null("DirectionalWalk") != null, "%s keeps the shopkeeper walk art" % id)
	ow.free()


func test_cinderpeak_people_entries_and_exits_are_outside_blocked() -> void:
	var m := Overworld.load_map("cinderpeak")
	for n in m["npcs"]:
		check(not _blocked(m, Vector2(n["pos"][0], n["pos"][1])), "npc %s is walkable" % n["id"])
	for key in m["entries"]:
		check(not _blocked(m, Vector2(m["entries"][key][0], m["entries"][key][1])), "entry %s is walkable" % key)
	for e in m["exits"]:
		var r: Array = e["rect"]
		check(not _blocked(m, Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)), "exit %s is walkable" % e["id"])


func test_cinderpeak_and_saltreach_warp_both_ways() -> void:
	var town := Overworld.load_map("cinderpeak")
	var harbour := Overworld.load_map("saltreach")
	var out: Array = town["exits"].filter(func(e): return e["to_map"] == "saltreach")
	var back: Array = harbour["exits"].filter(func(e): return e["to_map"] == "cinderpeak")
	eq(out.size(), 1, "cinderpeak exits to Saltreach")
	eq(back.size(), 1, "Saltreach exits to cinderpeak")
	check(harbour["entries"].has(out[0]["to_entry"]), "saltreach has the arrival entry")
	check(town["entries"].has(back[0]["to_entry"]), "cinderpeak has the arrival entry")
	var r: Array = back[0]["rect"]
	check(r[0] >= 1100 and r[1] >= 830, "saltreach's exit sits on its bottom-right edge")
	check(not _blocked(harbour, Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)), "saltreach exit is walkable")
	var e: Array = harbour["entries"][out[0]["to_entry"]]
	check(not _blocked(harbour, Vector2(e[0], e[1])), "saltreach arrival entry is walkable")


func test_silent_mine_mystery_is_solvable_in_cinderpeak() -> void:
	var m := GameData.mystery(MINE)
	var r := _runner()
	var f: Dictionary = r.state.story["flags"]
	r.run(_script("miner_odo"))
	check(not f.has("clue_silent_mine_quiet_zone"), "no clue before Tamsin opens the case")
	r.run(_script("foreman_tamsin"))
	check(f.get("mystery_%s_started" % MINE, false), "Tamsin starts the mystery")
	r.picks = [0]
	r.run(_script("foreman_tamsin"))
	check(not f.has("mystery_%s_solved" % MINE), "no deduction without the clues")
	r.picks = []
	for id in CLUE_SOURCES:
		r.run(_script(id))
	for c in m["clues"]:
		check(f.get("clue_" + c["id"], false), "found clue " + c["id"])
	var coins: int = r.state.player["coins"]
	r.picks = [m["options"].find(m["answer"])]
	r.run(_script("foreman_tamsin"))
	check(f.get("mystery_%s_solved" % MINE, false), "solved with Tamsin")
	eq(r.state.player["coins"], coins + int(m["reward"]["coins"]), "reward paid")


func test_forge_hall_runs_the_brann_battle_and_awards_the_sigil() -> void:
	var lost := _runner([0], ["lost"])
	lost.flags()["rusk_mine_won"] = true
	lost.run(_script("forge_hall"))
	eq(lost.battles.size(), 1, "one battle")
	check(not lost.beaten_keepers().has("warden_brann"), "a loss is not recorded")
	check(not lost.state.story["flags"].has("ember_sigil"), "no sigil on a loss")
	eq(lost.state.story["sigils"], [], "no Sigil awarded on a loss")
	var r := _runner([0], ["won"])
	r.flags()["rusk_mine_won"] = true
	r.run(_script("forge_hall"))
	eq(r.battles.size(), 1, "one battle")
	eq(r.battles[0]["keeper_name"], "Warden Brann Kettering", "fights Brann")
	eq(r.battles[0]["background"], "arena_brann", "in his arena")
	check(r.beaten_keepers().has("warden_brann"), "Brann recorded beaten")
	check(r.state.story["flags"].get("ember_sigil", false), "Ember Sigil flag")
	eq(r.state.story["sigils"], ["ember"], "Ember Sigil awarded, raising the level cap")
	r.picks = [0]
	r.run(_script("forge_hall"))
	eq(r.battles.size(), 1, "no rematch once the Sigil is won")


func test_cinderpeak_rescue_requires_the_relay_and_unlocks_brann() -> void:
	var r := _runner()
	r.flags()["mystery_silent_mine_solved"] = true
	r.run(_script("cinder_olen"))
	eq(r.battles.size(), 0, "the mine rescue requires the Tide Sigil")
	r.flags()["tide_sigil"] = true
	r.run(_script("cinder_olen"))
	r.run(_script("lower_mine_hatch"))
	eq(r.state.player["map_id"], "cinderpeak_lower_mine", "Olen opens the mine")
	r.run(_script("safety_bell", "cinderpeak_lower_mine"))
	check(not r.flags().get("cinder_bell_rerouted", false), "the bell needs the hoist interlock released")
	for id in ["cinder_shift_team", "cinder_cart_keeper", "cinder_relay_watch", "cinder_hoist_guard"]:
		r.run(_script(id, "cinderpeak_lower_mine"))
	r.picks = [1, 0]
	r.run(_script("safety_bell", "cinderpeak_lower_mine"))
	check(not r.flags().get("cinder_bell_rerouted", false), "amplifying the box still masks the bell")
	r.run(_script("safety_bell", "cinderpeak_lower_mine"))
	check(r.flags().get("cinder_bell_rerouted", false), "the copper bypass restores the bell")
	for id in ["cinder_grate_trial", "cinder_signal_crew", "captain_rusk", "mine_exit"]:
		r.run(_script(id, "cinderpeak_lower_mine"))
	eq(r.state.player["map_id"], "cinderpeak", "mine return leads back to town")
	r.run(_script("forge_hall"))
	eq(r.battles.size(), 9, "nine required bouts, Captain Rusk included, and no practice fights")
	eq(r.state.story["sigils"], ["ember"], "the rescue opens Brann's Warden challenge")


func test_cinderpeak_practice_hosts_offer_forty_four_distinct_bouts() -> void:
	var r := _runner()
	var boards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/practice_trials.json"))
	var names := {}
	for id in boards:
		if not id.begins_with("cinder_"):
			continue
		var mine: bool = id in ["cinder_lamps", "cinder_carts", "cinder_rescue"]
		var script := _script(id, "cinderpeak_lower_mine" if mine else "cinderpeak")
		var groups: Array = boards[id]["groups"]
		for i in groups.size():
			var trainers: Array = groups[i]["trainers"]
			for j in trainers.size():
				var name: String = trainers[j]["name"]
				check(not names.has(name), "unique challenger " + name)
				names[name] = true
				r.picks = [i, j]
				r.run(script)
				eq(r.battles.back()["keeper_name"], "Keeper " + name, "selects the authored mining bout")
	eq(r.battles.size(), 44, "44 optional Cinderpeak matches")
