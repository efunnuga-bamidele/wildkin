extends "res://tests/test_case.gd"

const Overworld := preload("res://scripts/overworld/overworld.gd")
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")
const DialogBox := preload("res://scripts/ui/dialog_box.gd")
const DirectionalWalkArt := preload("res://scripts/overworld/directional_walk_art.gd")
const TestCinderpeak := preload("res://tests/test_cinderpeak.gd")

const LETTERS := "ashlows_letters"
const TWINS := {"courier_lio": "lio", "courier_lumi": "lumi"}


func _poly(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size() - 1, 2):
		out.append(Vector2(flat[i], flat[i + 1]))
	return out


func _blocked(m: Dictionary, p: Vector2) -> bool:
	return m["blocked"].any(func(poly): return Geometry2D.is_point_in_polygon(p, _poly(poly)))


## The script of the NPC or sign with this id on the Galewatch map.
func _script(id: String, map_id: String = "galewatch") -> Array:
	var m := Overworld.load_map(map_id)
	for e in m.get("npcs", []) + m.get("signs", []):
		if e.get("id", "") == id:
			return e["script"]
	check(false, "galewatch has no %s" % id)
	return []


func _runner(picks: Array = [], results: Array = []) -> StoryRunner:
	var r := StoryRunner.new(GameState.new_game("Ivy", Rng.new(5)), Rng.new(7))
	r.auto = true
	r.picks = picks
	r.battle_results = results
	r.state.player["map_id"] = "galewatch"
	return r


func test_galewatch_map_loads_with_town_services() -> void:
	var m := Overworld.load_map("galewatch")
	eq(m.get("name", ""), "Galewatch", "town name")
	check(ResourceLoader.exists(m["image"]), "background exists")
	eq(m["image"], "res://assets/areas/galewatch_town.png", "uses the painted Galewatch map")
	check(m.has("shrine"), "has a Hearth Shrine to heal at")
	var ids: Array = (m["npcs"] + m["signs"]).map(func(e): return e.get("id", ""))
	for id in ["courier_lio", "courier_lumi", "post_clerk", "letter_rack", "gale_hall"]:
		check(id in ids, "galewatch has " + id)
	var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
	ow.build("galewatch", "from_cinderpeak")
	eq(ow.npcs.size(), m["npcs"].size(), "npcs built")
	ow.free()


func test_twins_speak_as_themselves_and_use_their_own_walk_art() -> void:
	var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
	ow.build("galewatch", "from_cinderpeak")
	for n in ow.npcs:
		var id: String = n["data"]["id"]
		if not TWINS.has(id):
			continue
		var who: String = TWINS[id]
		eq(n["data"]["portrait"], who, "%s has their own portrait id" % id)
		var said := TestCinderpeak.portraits(n["data"]["script"])
		check(not said.is_empty() and said.all(func(p): return p == who), "%s speaks with the %s portrait" % [id, who])
		eq(n["data"].get("sprite", ""), who + "_runtime", "%s uses their own runtime sheet" % id)
		check(DirectionalWalkArt.supports(who + "_runtime"), "%s runtime sheet is available" % id)
		check(n["sprite"].get_node_or_null("DirectionalWalk") != null, "%s has directional walking art" % id)
	ow.free()


func test_a_portrait_not_painted_yet_is_hidden_not_an_error() -> void:
	var box := DialogBox.new()
	for who in TWINS.values():
		box._set_portrait(who)
		eq(box._portrait.visible, ResourceLoader.exists("res://assets/portraits/%s.png" % who), "%s portrait shown only if painted" % who)
	box.free()


func test_runtime_sheets_have_transparent_paper() -> void:
	for who in ["lio", "lumi"]:
		for kind in ["walk", "turnaround"]:
			var image := Image.new()
			var path := "res://assets/animation/%s_runtime_%s.png" % [who, kind]
			eq(image.load(ProjectSettings.globalize_path(path)), OK, path + " decodes")
			check(image.get_pixel(0, 0).a < 0.05, path + " has no white paper rectangle")
			check(image.get_pixel(image.get_width() - 1, image.get_height() - 1).a < 0.05,
				path + " has transparent outer space")


func test_painted_galewatch_houses_and_cliff_are_solid_but_path_is_open() -> void:
	var m := Overworld.load_map("galewatch")
	for p in [Vector2(250, 500), Vector2(810, 430), Vector2(1140, 270),
			Vector2(1200, 510), Vector2(980, 700), Vector2(1480, 650)]:
		check(_blocked(m, p), "painted obstacle %s is solid" % p)
	for p in [Vector2(735, 950), Vector2(685, 760), Vector2(670, 550), Vector2(940, 500)]:
		check(not _blocked(m, p), "visible path %s is open" % p)


func test_galewatch_people_entries_and_exits_are_outside_blocked() -> void:
	var m := Overworld.load_map("galewatch")
	for n in m["npcs"]:
		check(not _blocked(m, Vector2(n["pos"][0], n["pos"][1])), "npc %s is walkable" % n["id"])
	for key in m["entries"]:
		check(not _blocked(m, Vector2(m["entries"][key][0], m["entries"][key][1])), "entry %s is walkable" % key)
	for e in m["exits"]:
		var r: Array = e["rect"]
		check(not _blocked(m, Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)), "exit %s is walkable" % e["id"])


func test_galewatch_and_cinderpeak_warp_both_ways() -> void:
	var town := Overworld.load_map("galewatch")
	var mine := Overworld.load_map("cinderpeak")
	var out: Array = town["exits"].filter(func(e): return e["to_map"] == "cinderpeak")
	var back: Array = mine["exits"].filter(func(e): return e["to_map"] == "galewatch")
	eq(out.size(), 1, "galewatch exits to Cinderpeak")
	eq(back.size(), 1, "Cinderpeak exits to galewatch")
	check(mine["entries"].has(out[0]["to_entry"]), "cinderpeak has the arrival entry")
	check(town["entries"].has(back[0]["to_entry"]), "galewatch has the arrival entry")
	var r: Array = back[0]["rect"]
	check(r[1] <= 330, "cinderpeak's exit to Galewatch leads north")
	check(not _blocked(mine, Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)), "cinderpeak exit is walkable")
	var e: Array = mine["entries"][out[0]["to_entry"]]
	check(not _blocked(mine, Vector2(e[0], e[1])), "cinderpeak arrival entry is walkable")
	check(not Rect2(r[0], r[1], r[2], r[3]).has_point(Vector2(e[0], e[1])), "arriving does not warp straight back")


func test_ashlows_letters_starts_here_with_its_first_clue() -> void:
	var r := _runner()
	var f: Dictionary = r.state.story["flags"]
	r.run(_script("letter_rack"))
	check(not f.has("clue_ashlow_letter_partner"), "no clue before the clerk opens the case")
	r.run(_script("post_clerk"))
	check(f.get("mystery_%s_started" % LETTERS, false), "the clerk starts the mystery")
	r.run(_script("letter_rack"))
	check(f.get("clue_ashlow_letter_partner", false), "the rack gives the first clue")
	check(not f.has("clue_ashlow_letter_grave") and not f.has("clue_ashlow_letter_last"), "later clues stay in Hollowmoor")
	check(not f.has("mystery_%s_solved" % LETTERS), "not solvable in Galewatch")


func test_gale_hall_runs_the_ilka_battle_and_awards_the_sigil() -> void:
	var nope := _runner([1])
	nope.flags()["gale_relay_watch_won"] = true
	nope.run(_script("gale_hall"))
	eq(nope.battles.size(), 0, "Not yet starts no battle")
	var lost := _runner([0], ["lost"])
	lost.flags()["gale_relay_watch_won"] = true
	lost.run(_script("gale_hall"))
	eq(lost.battles.size(), 1, "one battle")
	check(not lost.beaten_keepers().has("warden_ilka"), "a loss is not recorded")
	check(not lost.state.story["flags"].has("gale_sigil"), "no sigil on a loss")
	eq(lost.state.story["sigils"], [], "no Sigil awarded on a loss")
	var r := _runner([0], ["won"])
	r.flags()["gale_relay_watch_won"] = true
	r.run(_script("gale_hall"))
	eq(r.battles.size(), 1, "one battle")
	eq(r.battles[0]["keeper_name"], "Warden Ilka Moraine", "fights Ilka")
	eq(r.battles[0]["background"], "arena_ilka", "in her arena")
	check(r.beaten_keepers().has("warden_ilka"), "Ilka recorded beaten")
	check(r.state.story["flags"].get("gale_sigil", false), "Gale Sigil flag")
	eq(r.state.story["sigils"], ["gale"], "Gale Sigil awarded")
	r.picks = [0]
	r.run(_script("gale_hall"))
	eq(r.battles.size(), 1, "no rematch once the Sigil is won")


func test_couriers_restore_the_relay_before_ilkas_gale_challenge() -> void:
	var r := _runner()
	r.flags()["ember_sigil"] = true
	r.run(_script("gale_porter"))
	eq(r.battles.size(), 0, "Eleri waits for the recovered letter")
	r.run(_script("post_clerk"))
	r.run(_script("letter_rack"))
	r.run(_script("gale_porter"))
	r.run(_script("courier_ridge_path"))
	eq(r.state.player["map_id"], "galewatch_courier_ridge", "Eleri opens the ridge")
	r.run(_script("relay_mast", "galewatch_courier_ridge"))
	check(not r.flags().get("gale_mast_realigned", false), "the false courier still controls the signal")
	for id in ["gale_lio_run", "gale_lumi_run", "gale_interceptor"]:
		r.run(_script(id, "galewatch_courier_ridge"))
	r.picks = [1, 0]
	r.run(_script("relay_mast", "galewatch_courier_ridge"))
	check(not r.flags().get("gale_mast_realigned", false), "reconnecting the loop does not solve it")
	r.run(_script("relay_mast", "galewatch_courier_ridge"))
	check(r.flags().get("gale_mast_realigned", false), "the live channel is restored")
	for id in ["gale_mast_test", "gale_relay_watch", "ridge_return"]:
		r.run(_script(id, "galewatch_courier_ridge"))
	eq(r.state.player["map_id"], "galewatch", "the ridge path returns to town")
	r.run(_script("gale_hall"))
	eq(r.battles.size(), 7, "seven story bouts")
	eq(r.state.story["sigils"], ["gale"], "Ilka awards the sigil without any practice bouts")


func test_galewatch_practice_hosts_offer_forty_six_distinct_bouts() -> void:
	var r := _runner()
	var boards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/practice_trials.json"))
	var names := {}
	for id in boards:
		if not id.begins_with("gale_"):
			continue
		var town: bool = id in ["gale_market", "gale_south"]
		var script := _script(id, "galewatch" if town else "galewatch_courier_ridge")
		var groups: Array = boards[id]["groups"]
		r.picks = [groups.size()]
		var before := r.battles.size()
		r.run(script)
		eq(r.battles.size(), before, "declining practice is always available")
		for i in groups.size():
			var trainers: Array = groups[i]["trainers"]
			for j in trainers.size():
				var name: String = trainers[j]["name"]
				check(not names.has(name), "unique challenger " + name)
				names[name] = true
				r.picks = [i, j]
				r.run(script)
				eq(r.battles.back()["keeper_name"], "Keeper " + name, "selects the authored team")
	eq(r.battles.size(), 46, "46 optional Galewatch matches")


func test_watch_house_skyline_is_solid_but_ridge_approach_is_open() -> void:
	var m := Overworld.load_map("galewatch")
	check(_blocked(m, Vector2(913, 268)), "the blue skyline next to the Watch House is solid")
	check(not _blocked(m, Vector2(914, 399)), "the return from the ridge lands on the approach")
