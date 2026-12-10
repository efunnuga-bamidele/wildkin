extends "res://tests/test_case.gd"

const StoryRunner := preload("res://scripts/overworld/story_runner.gd")
const GameNode := preload("res://scripts/autoload/game.gd")


func _runner(picks: Array = []) -> StoryRunner:
	var r := StoryRunner.new(GameState.new_game("Ivy", Rng.new(5)), Rng.new(7))
	r.auto = true
	r.picks = picks
	return r


func _lines(r: StoryRunner) -> Array:
	return r.said.map(func(e): return e[1])


func test_conditions_check_flags_and_values() -> void:
	var flags := {"starter": "drizzlet", "met": true}
	check(StoryRunner.passes(flags, {}), "no conditions")
	check(StoryRunner.passes(flags, {"requires": ["met", "starter=drizzlet"]}), "requires hold")
	check(not StoryRunner.passes(flags, {"requires": ["starter=cindrel"]}), "wrong value")
	check(not StoryRunner.passes(flags, {"requires": ["missing"]}), "missing flag")
	check(not StoryRunner.passes(flags, {"unless": ["met"]}), "unless blocks")
	check(StoryRunner.passes(flags, {"unless": ["missing", "starter=sproutle"]}), "unless passes")
	check(StoryRunner.passes(flags, {"requires": ["starter"]}), "string flag counts as set")
	check(not StoryRunner.passes(flags, {"unless": ["starter"]}), "string flag blocks unless")


func test_choice_sets_flag_runs_branch_and_reads_flags() -> void:
	var r := _runner([1])
	r.run([
		{"do": "choice", "text": "Pick", "options": [
			{"label": "A", "flag": "pick", "value": "a", "steps": [{"do": "say", "text": "chose a"}]},
			{"label": "B", "flag": "pick", "value": "b", "steps": [{"do": "say", "text": "chose b"}]}]},
		{"do": "set_flag", "flag": "copy", "value": "$pick"},
		{"do": "say", "requires": ["copy=b"], "text": "copied"},
		{"do": "say", "unless": ["copy=b"], "text": "not copied"}])
	eq(r.state.story["flags"]["pick"], "b", "choice flag")
	eq(r.state.story["flags"]["copy"], "b", "$flag value")
	eq(_lines(r), ["Pick", "chose b", "copied"], "lines")


func test_cases_run_only_the_first_match() -> void:
	var r := _runner()
	r.state.story["flags"]["b"] = true
	r.run([{"do": "cases", "cases": [
		{"requires": ["a"], "steps": [{"do": "say", "text": "a"}]},
		{"requires": ["b"], "steps": [{"do": "say", "text": "b"}, {"do": "set_flag", "flag": "a"}]},
		{"steps": [{"do": "say", "text": "fallback"}]}]}])
	eq(_lines(r), ["b"], "only case b ran")
	eq(r.state.story["flags"]["a"], true, "case set a flag")


func test_give_steps_change_the_save() -> void:
	var r := _runner()
	r.nickname = "  Splash  "
	var coins: int = r.state.player["coins"]
	var salves := r.state.bag.count("salve")
	r.run([{"do": "give_item", "item": "salve", "amount": 5},
		{"do": "give_coins", "amount": 200},
		{"do": "give_kin", "species": "drizzlet", "level": 5, "nickname": true}])
	eq(r.state.bag.count("salve"), salves + 5, "salves")
	eq(r.state.player["coins"], coins + 200, "coins")
	eq(r.state.party.members.size(), 1, "kin joined")
	var k: Kin = r.state.party.members[0]
	eq([k.species_id, k.level, k.nickname, k.original_keeper_id], ["drizzlet", 5, "Splash", "Ivy"], "kin")
	eq(r.state.atlas["drizzlet"]["bonded"], true, "atlas bonded")
	k.hp = 1
	r.run([{"do": "heal_party"}])
	eq(k.hp, k.max_hp(), "healed")


func test_battle_step_builds_a_keeper_config_and_branches_on_result() -> void:
	var steps := [{"do": "set_flag", "flag": "rival", "value": "sproutle"},
		{"do": "battle", "keeper_name": "Juno", "portrait": "juno", "party": [["$rival", 5]],
		"ai_tier": 1, "background": "bg_grass_day",
		"won": [{"do": "set_flag", "flag": "won"}], "lost": [{"do": "set_flag", "flag": "lost"}]},
		{"do": "set_flag", "flag": "after"}]
	var r := _runner()
	r.state.party.add(Kin.create("drizzlet", 5, Rng.new(1)))
	r.run(steps)
	eq(r.battles.size(), 1, "one battle")
	var cfg: Dictionary = r.battles[0]
	eq([cfg["kind"], cfg["ai_tier"], cfg["keeper_name"], cfg["keeper_portrait"], cfg["background"]],
		["keeper", 1, "Juno", "juno", "bg_grass_day"], "config")
	eq(cfg["enemy_party"].members.map(func(k): return [k.species_id, k.level]), [["sproutle", 5]], "foe party")
	check(cfg["player_party"].members[0] == r.state.party.members[0], "player party is the real party")
	check(r.state.story["flags"].has("won") and not r.state.story["flags"].has("lost"), "won branch")
	check(r.state.story["flags"].has("after"), "script continues")
	var r2 := _runner()
	r2.battle_result = "lost"
	r2.run(steps)
	check(r2.state.story["flags"].has("lost") and not r2.state.story["flags"].has("won"), "lost branch")


func test_keeper_battle_uses_keeper_data_pays_once_and_never_repeats() -> void:
	var r := _runner()
	r.state.party.add(Kin.create("drizzlet", 5, Rng.new(1)))
	var coins: int = r.state.player["coins"]
	var charms := r.state.bag.count("bond_charm")
	var steps := [{"do": "keeper_battle", "id": "tavi", "won": [{"do": "set_flag", "flag": "won"}]}]
	r.run(steps)
	eq(r.battles.size(), 1, "one battle")
	var cfg: Dictionary = r.battles[0]
	eq([cfg["kind"], cfg["ai_tier"], cfg["keeper_name"], cfg["keeper_portrait"], cfg["background"]],
		["keeper", 1, "Bridgekeeper Tavi", "tavi", "bg_grass_day"], "config")
	eq(cfg["enemy_party"].members.map(func(k): return [k.species_id, k.level]), [["puddlop", 5], ["pebbun", 6]], "team")
	check(cfg["player_party"].members[0] == r.state.party.members[0], "player party is the real party")
	eq([r.state.player["coins"], r.state.bag.count("bond_charm")], [coins + 240, charms + 3], "prize paid")
	eq(r.state.story["beaten_keepers"], ["tavi"], "recorded as beaten")
	check(r.state.story["flags"].has("won"), "won branch")
	check(_lines(r).has(GameData.keeper("tavi")["defeat"]), "defeat line said")
	r.state.story["flags"].erase("won")
	r.run(steps)
	eq(r.battles.size(), 1, "no rematch once beaten")
	eq(r.state.player["coins"], coins + 240, "no second prize")
	check(not r.state.story["flags"].has("won"), "no branch once beaten")
	var lost := _runner()
	lost.battle_result = "lost"
	lost.run(steps)
	eq(lost.battles.size(), 1, "lost battle fought")
	eq(lost.state.story["beaten_keepers"], [], "a loss is not recorded")
	eq(lost.state.player["coins"], coins, "no prize for a loss")
	lost.run(steps)
	eq(lost.battles.size(), 2, "can retry after a loss")


const COUNCIL := ["corwin", "isolde", "pell", "rhea_goldmantle", "maren"]
const COUNCIL_RUN := [{"do": "council_run", "ids": COUNCIL,
	"won": [{"do": "set_flag", "flag": "champion"}], "lost": [{"do": "set_flag", "flag": "fell"}]}]


func test_council_run_stops_at_the_first_loss() -> void:
	var steps := COUNCIL_RUN
	var r := _runner()
	r.state.party.add(Kin.create("drizzlet", 70, Rng.new(1)))
	r.battle_results = ["won", "lost", "won"]
	r.run(steps)
	eq(r.battles.map(func(c): return c["keeper_name"]),
		["Councillor Corwin Ashgrave", "Councillor Isolde Wren-Marr"], "stopped after the loss")
	eq(r.state.story["beaten_keepers"], ["corwin"], "only the first win recorded")
	check(r.state.story["flags"].has("fell") and not r.state.story["flags"].has("champion"), "lost branch")
	eq(r.battle_results, ["won"], "unused results stay queued")


func test_council_run_completes_when_every_battle_is_won() -> void:
	var council := COUNCIL
	var steps := COUNCIL_RUN
	var w := _runner()
	w.state.party.add(Kin.create("drizzlet", 70, Rng.new(1)))
	var coins: int = w.state.player["coins"]
	w.run(steps)
	eq(w.battles.size(), 5, "all five fought")
	eq(w.battles[4]["ai_tier"], 4, "the Lantern Keeper plays at champion tier")
	eq(w.state.story["beaten_keepers"], council, "all recorded")
	check(w.state.story["flags"].has("champion") and not w.state.story["flags"].has("fell"), "won branch")
	var paid := 0
	for id in council:
		paid += int(GameData.keeper(id)["prize"]["coins"])
	eq(w.state.player["coins"], coins + paid, "every prize paid")
	w.run(steps)
	eq(w.battles.size(), 10, "the council is fought again in full on a rerun")


func test_award_sigil_adds_it_once_and_raises_the_level_cap() -> void:
	var r := _runner()
	var g: Node = GameNode.new()
	g.state = r.state
	eq(g.level_cap(), GameNode.LEVEL_CAPS[0], "cap with no sigils")
	r.run([{"do": "award_sigil", "id": "tide"}])
	eq(r.state.story["sigils"], ["tide"], "sigil recorded")
	eq(g.level_cap(), GameNode.LEVEL_CAPS[1], "one sigil raises the cap")
	r.run([{"do": "award_sigil", "id": "tide"}])
	eq(r.state.story["sigils"], ["tide"], "no duplicate sigil")
	eq(g.level_cap(), GameNode.LEVEL_CAPS[1], "a repeat does not raise the cap")
	g.free()


func test_story_battle_xp_respects_the_current_sigil_cap() -> void:
	var runner := _runner()
	var kin := Kin.create("solarvane", 14, Rng.new(5))
	runner.state.party.add(kin)
	var keeper := {"do": "battle", "party": [["sproutle", 1]]}
	var wild := {"do": "wild_battle", "species": "sproutle", "level": 1}
	runner.run([keeper, wild, {"do": "award_sigil", "id": "grove"}, keeper, wild])
	eq(runner.battles.map(func(config): return config["level_cap"]), [14, 14, 20, 20],
		"both scripted battle types inherit the effective cap")
	var xp := kin.xp
	for index in [0, 2]:
		var config: Dictionary = runner.battles[index]
		var engine := BattleEngine.new()
		engine.start(config["player_party"].members, config["enemy_party"].members, Rng.new(10), config)
		var moves := AI.usable_moves(kin)
		var move := AI.best_move(engine.battlers[0], engine.battlers[1], moves, "")
		engine.submit_action({"type": "move", "index": move})
		eq(engine.result, "won", "the real battle engine resolves the matchup")
		if index == 0:
			eq(kin.xp, xp, "victories above the current cap award no experience")
		else:
			check(kin.xp > xp, "the same matchup awards experience after the sigil")


func test_warp_ends_the_script() -> void:
	var r := _runner()
	r.run([{"do": "warp", "map": "brookhollow_home", "entry": "door"}, {"do": "set_flag", "flag": "x"}])
	eq(r.state.player["map_id"], "brookhollow_home", "warped")
	check(not r.state.story["flags"].has("x"), "nothing after warp")


var _prev_state: GameState


## Builds a map with `state` as the game state; restore with _end().
func _overworld(map_id: String, entry: String, state: GameState) -> Node2D:
	GameNode.ensure_input()
	var game: Node = (Engine.get_main_loop() as SceneTree).root.get_node("Game")
	_prev_state = game.state
	game.state = state
	var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
	ow.build(map_id, entry)
	var r := StoryRunner.new(state, Rng.new(3))
	r.auto = true
	ow.test_runner = r
	(Engine.get_main_loop() as SceneTree).root.add_child(ow)
	return ow


func _end(ow: Node2D) -> void:
	var game: Node = (Engine.get_main_loop() as SceneTree).root.get_node("Game")
	game.state = _prev_state
	ow.free()


func _step_once(ow: Node2D) -> void:
	ow._physics_process(1.0 / Engine.physics_ticks_per_second)


func test_trigger_fires_when_entered_until_its_flag_is_set() -> void:
	var s := GameState.new_game("Ivy", Rng.new(1))
	var ow := _overworld("brookhollow_town", "start", s)
	ow.map["triggers"] = [{"id": "t", "rect": [700, 480, 140, 60], "unless": ["seen"],
		"script": [{"do": "say", "text": "hello"}, {"do": "set_flag", "flag": "seen"}]}]
	ow.player.position = Vector2(300, 300) * ow.scale_f
	_step_once(ow)
	eq(ow.test_runner.said.size(), 0, "outside: nothing")
	ow.player.position = Vector2(770, 500) * ow.scale_f
	_step_once(ow)
	eq(_lines(ow.test_runner), ["hello"], "fired")
	_step_once(ow)
	_step_once(ow)
	eq(ow.test_runner.said.size(), 1, "flag stops it firing again")
	eq(s.lock_reason, "", "lock released")
	_end(ow)


func test_npc_scripts_and_flags_show_move_and_hide_npcs() -> void:
	var s := GameState.new_game("Ivy", Rng.new(1))
	var ow := _overworld("brookhollow_town", "start", s)
	var shop: Dictionary = ow.npcs.filter(func(n): return n["data"]["id"] == "shopkeeper")[0]
	shop["data"]["requires"] = ["open"]
	ow.refresh_npcs()
	check(not shop["node"].visible, "hidden until its flag")
	s.story["flags"]["open"] = true
	ow.refresh_npcs()
	check(shop["node"].visible, "shown once the flag is set")
	shop["data"]["script"] = [{"do": "say", "text": "hi"}, {"do": "move_npc", "npc": "shopkeeper", "to": [900, 500]},
		{"do": "push_player", "by": [10, 0]}, {"do": "hide_npc", "npc": "shopkeeper"}]
	ow.player.position = shop["node"].position + Vector2(0, 40)
	ow.facing = Vector2.UP
	var before: Vector2 = ow.player.position
	ow.interact()
	eq(_lines(ow.test_runner), ["hi"], "npc script ran")
	eq(shop["node"].position, Vector2(900, 500) * ow.scale_f, "moved")
	eq(ow.player.position, before + Vector2(10, 0) * ow.scale_f, "pushed along a clear path")
	# After a script, flags decide who is shown; hide_npc only lasts within it.
	check(shop["node"].visible, "flags decide visibility after the script")
	ow.hide_npc("shopkeeper")
	check(not shop["node"].visible, "hide_npc hides")
	_end(ow)


func test_prologue_awards_starter_and_runs_rival_and_scout_triggers() -> void:
	var state := GameState.new_game("Ivy", Rng.new(1))
	var salves_before := state.bag.count("salve")
	var charms_before := state.bag.count("bond_charm")
	var coins_before: int = state.player["coins"]
	var home := _overworld("brookhollow_home", "start", state)
	var parent_pos: Vector2 = home.npcs[0]["node"].position
	home.player.position = parent_pos + Vector2(0, 44)
	home.facing = Vector2.UP
	home.interact()
	check(state.story["flags"].get("parent_intro", false), "parent introduction completed")
	home.player.position = Vector2(770, 600) * home.scale_f
	_step_once(home)
	eq(state.bag.count("salve"), salves_before + 5, "parent gave five salves at the door")
	_end(home)

	var town := _overworld("brookhollow_town", "start", state)
	town.player.position = Vector2(350, 975) * town.scale_f
	_step_once(town)
	eq(town.player.position.y, 930.0 * town.scale_f, "Maren stops the player at the south path before they get a starter")
	town.test_runner.picks = [1, 0]
	var maren_pos: Vector2 = town.npcs[0]["node"].position
	town.player.position = maren_pos + Vector2(0, 44)
	town.facing = Vector2.UP
	town.interact()
	eq(state.party.members.map(func(k): return k.species_id), ["drizzlet"], "Drizzlet joined the party")
	eq(state.story["flags"].get("juno_starter", ""), "sproutle", "Juno took the counter-starter")
	_end(town)

	var route := _overworld("fernway_path_1", "north", state)
	route.player.position = Vector2(730, 150) * route.scale_f
	_step_once(route)
	var battles: Array = route.test_runner.battles
	eq(battles.size(), 1, "the first Fernway trigger started one battle")
	if not battles.is_empty():
		eq(battles[0]["enemy_party"].members.map(func(k): return k.species_id), ["sproutle"], "Juno used Sproutle")
	check(state.story["flags"].get("juno_won", false), "rival win recorded")
	eq(state.player["coins"], coins_before + 200, "Juno paid the battle reward")
	_step_once(route)
	check(state.story["flags"].get("scout_seen", false), "the scout scene followed the battle")
	_end(route)

	town = _overworld("brookhollow_town", "start", state)
	town.player.position = maren_pos + Vector2(0, 44)
	town.facing = Vector2.UP
	town.interact()
	check(state.story["flags"].get("got_atlas", false), "Maren gave the Kin Atlas after the battle")
	eq(state.bag.count("bond_charm"), charms_before + 5, "Maren gave five Bond Charms")
	_end(town)


func _talk_to(ow: Node2D, id: String) -> void:
	var n: Dictionary = ow.npcs.filter(func(e): return e["data"]["id"] == id)[0]
	ow.player.position = n["node"].position + Vector2(0, 44)
	ow.facing = Vector2.UP
	ow.interact()


func test_rhea_and_tavi_stand_clear_of_blocked_ground() -> void:
	var m: Dictionary = load("res://scripts/overworld/overworld.gd").load_map("brookhollow_town")
	var clearance := (16.0 + 6.0) / float(m["scale"])
	for n in m["npcs"].filter(func(e): return e["id"] in ["rhea", "tavi"]):
		var p := Vector2(n["pos"][0], n["pos"][1])
		for spot in [p, p + Vector2(0, 30)]:
			for flat in m["blocked"]:
				var poly := PackedVector2Array()
				for i in range(0, flat.size() - 1, 2):
					poly.append(Vector2(flat[i], flat[i + 1]))
				check(not Geometry2D.is_point_in_polygon(spot, poly), "%s spot %s is blocked" % [n["id"], spot])
				for i in poly.size():
					var c := Geometry2D.get_closest_point_to_segment(spot, poly[i], poly[(i + 1) % poly.size()])
					check(spot.distance_to(c) >= clearance, "%s spot %s too close to a wall" % [n["id"], spot])
	eq(m["npcs"].filter(func(e): return e["id"] in ["rhea", "tavi"]).size(), 2, "both placed")
	# Tavi must not plug the bridge's east end.
	var town := _overworld("brookhollow_town", "start", GameState.new_game("Ivy", Rng.new(1)))
	town.player.position = Vector2(748, 663) * town.scale_f
	check(town.player.move_and_collide(Vector2(800, 672) * town.scale_f - town.player.position) == null,
		"walking off the bridge's east end is clear")
	_end(town)


func test_rhea_gives_the_hush_garden_clue() -> void:
	var s := GameState.new_game("Ivy", Rng.new(1))
	var town := _overworld("brookhollow_town", "start", s)
	_talk_to(town, "rhea")
	check(s.story["flags"].get("clue_hush_garden", false), "clue flag set")
	check(_lines(town.test_runner).any(func(l): return "quiet" in l), "Rhea mentions the quiet kin")
	_end(town)


func test_tavi_offers_a_battle_once_you_have_a_starter() -> void:
	var s := GameState.new_game("Ivy", Rng.new(1))
	var town := _overworld("brookhollow_town", "start", s)
	_talk_to(town, "tavi")
	eq(town.test_runner.battles.size(), 0, "no battle without a starter")
	s.story["flags"]["starter"] = "drizzlet"
	s.party.add(Kin.create("drizzlet", 5, Rng.new(2)))
	var coins: int = s.player["coins"]
	var charms := s.bag.count("bond_charm")
	town.test_runner.picks = [0]
	_talk_to(town, "tavi")
	eq(town.test_runner.battles.size(), 1, "battle started")
	var cfg: Dictionary = town.test_runner.battles[0]
	eq(cfg["enemy_party"].members.map(func(k): return [k.species_id, k.level]), [["puddlop", 5], ["pebbun", 6]], "team")
	eq(cfg["ai_tier"], 1, "ai tier")
	check(s.story["flags"].get("beat_tavi", false), "beat_tavi set")
	eq([s.player["coins"] > coins, s.bag.count("bond_charm")], [true, charms + 3], "prize paid")
	_talk_to(town, "tavi")
	eq(town.test_runner.battles.size(), 1, "no rematch")
	_end(town)


func test_notice_board_sign_runs_its_script_and_starts_the_glimmerfin_mystery() -> void:
	var s := GameState.new_game("Ivy", Rng.new(1))
	var town := _overworld("brookhollow_town", "start", s)
	var board: Dictionary = town.map["signs"].filter(func(e): return e.get("id", "") == "notice_board")[0]
	var r: Rect2 = town._rect(board["rect"])
	# Stand below the board, on open ground, facing it.
	town.player.position = Vector2(r.get_center().x, r.end.y + 25) * town.scale_f
	check(town.player.move_and_collide(Vector2(0, -4), true) == null, "the reading spot is open ground")
	town.facing = Vector2.UP
	town.interact()
	check(_lines(town.test_runner).any(func(l): return "Glimmerfin" in l), "board text shown")
	check(s.story["flags"].get("mystery_vanishing_glimmerfin_started", false), "mystery started")
	eq(s.lock_reason, "", "lock released")
	_end(town)


func test_maren_starter_options_carry_kin_for_the_preview() -> void:
	var s := GameState.new_game("Ivy", Rng.new(1))
	s.story["flags"]["parent_intro"] = true
	var town := _overworld("brookhollow_town", "start", s)
	town.test_runner.picks = [3]  # "Let me think"
	town.player.position = town.npcs[0]["node"].position + Vector2(0, 44)
	town.facing = Vector2.UP
	town.interact()
	var offered: Array = town.test_runner.offered
	check(not offered.is_empty(), "Maren offered a choice")
	if not offered.is_empty():
		var opts: Array = offered[0]
		eq(opts.slice(0, 3).map(func(o): return o.get("kin", "") if o is Dictionary else ""),
			["cindrel", "drizzlet", "sproutle"], "each starter option names its kin")
		check(opts.slice(0, 3).all(func(o): return o is Dictionary and str(o["about"]) != ""),
			"each starter option has an about line")
		eq(opts[3], "Let me think", "a plain option stays a label")
	eq(s.party.members.size(), 0, "no kin taken")
	_end(town)
