extends "res://tests/test_case.gd"

const Overworld := preload("res://scripts/overworld/overworld.gd")
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")


func _runner() -> StoryRunner:
	var r := StoryRunner.new(GameState.new_game("Ivy", Rng.new(5)), Rng.new(7))
	r.auto = true
	r.state.story["flags"]["starter"] = "sproutle"
	r.state.party.add(Kin.create("sproutle", 10, Rng.new(1)))
	return r


## Runs the script of the npc, sign or trigger with this id on the map.
func _do(r: StoryRunner, map_id: String, id: String) -> void:
	var m := Overworld.load_map(map_id)
	for s in m.get("npcs", []) + m.get("signs", []) + m.get("triggers", []):
		if s.get("id", "") == id:
			r.state.player["map_id"] = map_id
			await r.run(s["script"])
			return
	check(false, "%s has no %s" % [map_id, id])


func _flag(r: StoryRunner, f: String) -> bool:
	return r.state.story["flags"].get(f, false)


func test_every_quest_step_has_text_and_a_flag() -> void:
	GameData.load_all()
	check(GameData.quests.size() >= 6, "at least six side quests")
	for id in GameData.quests:
		var q: Dictionary = GameData.quests[id]
		check(str(q.get("title", "")) != "" and str(q.get("region", "")) != "", "%s has a title and region" % id)
		check(not q["steps"].is_empty(), "%s has steps" % id)
		eq(str(q["steps"].back()["flag"]), "quest_%s_done" % id, "%s ends on its done flag" % id)


func test_lost_pup_gives_the_emberpup_once() -> void:
	var r := _runner()
	await _do(r, "fernway_path_1", "fernway_rustling_bush")
	check(not _flag(r, "lost_pup_found"), "the bush hides nothing before the quest starts")
	await _do(r, "brookhollow_town", "neighbour_hazel")
	check(_flag(r, "quest_lost_pup_started"), "Hazel starts the quest")
	await _do(r, "fernway_path_1", "fernway_rustling_bush")
	await _do(r, "brookhollow_town", "neighbour_hazel")
	check(_flag(r, "quest_lost_pup_done"), "returning completes it")
	eq(r.state.party.members.back().species_id, "emberpup", "the pup joins the party")
	var size := r.state.party.members.size()
	await _do(r, "brookhollow_town", "neighbour_hazel")
	eq(r.state.party.members.size(), size, "the pup is given only once")


func test_seeds_for_the_hush_needs_five_glowseeds() -> void:
	var r := _runner()
	await _do(r, "mossgate_town", "old_bryony")
	r.state.bag.add("glowseed", 3)
	await _do(r, "mossgate_town", "old_bryony")
	check(not _flag(r, "quest_seeds_for_the_hush_done"), "three seeds are not enough")
	eq(r.state.bag.count("glowseed"), 3, "a failed hand-in keeps the seeds")
	await _do(r, "willowmere_trail_a", "willowmere_glowseed")
	await _do(r, "willowmere_trail_a", "willowmere_glowseed")
	await _do(r, "willowmere_trail_b", "glade_glowseed")
	eq(r.state.bag.count("glowseed"), 5, "each hidden seed is picked up once")
	var charms := r.state.bag.count("learning_charm")
	await _do(r, "mossgate_town", "old_bryony")
	check(_flag(r, "quest_seeds_for_the_hush_done"), "five seeds complete it")
	eq(r.state.bag.count("glowseed"), 0, "the seeds are handed over")
	eq(r.state.bag.count("learning_charm"), charms + 1, "Bryony gives a Learning Charm")


func test_harbour_choir_needs_all_four_singers() -> void:
	var r := _runner()
	await _do(r, "saltreach", "choirmaster_dell")
	var frogs := [["saltreach", "choir_frog_pier"], ["saltreach", "choir_frog_market"],
		["saltreach_headland", "choir_frog_headland"], ["brinecoast_meadow", "choir_frog_pond"]]
	for f in frogs.slice(0, 3):
		await _do(r, f[0], f[1])
	check(not _flag(r, "choir_frogs_found"), "three singers are not the whole choir")
	await _do(r, frogs[3][0], frogs[3][1])
	check(_flag(r, "choir_frogs_found"), "the fourth singer completes the search")
	await _do(r, "saltreach", "choirmaster_dell")
	check(_flag(r, "quest_harbour_choir_done"), "Dell completes the quest")
	eq(r.state.party.members.back().species_id, "mirefrog", "a Mirefrog joins")


func test_warm_voices_needs_a_kin_of_each_element() -> void:
	var r := _runner()
	await _do(r, "rimefall", "sister_halvard")
	await _do(r, "rimefall", "warm_snowlet")
	check(not _flag(r, "warm_snowlet_woken"), "a Grove party cannot wake the Snowlet")
	for pair in [["chillfin", "warm_snowlet"], ["buzzbit", "warm_ampbee"], ["halolet", "warm_halolet"]]:
		r.state.party.add(Kin.create(pair[0], 30, Rng.new(2)))
		await _do(r, "rimefall", pair[1])
		check(_flag(r, pair[1] + "_woken"), "%s answers its own element" % pair[1])
	check(_flag(r, "warm_voices_all_woken"), "all three are awake")
	await _do(r, "rimefall", "sister_halvard")
	check(_flag(r, "quest_warm_voices_done"), "Halvard completes the quest")


func test_moor_stories_and_junos_journal_complete_after_every_part() -> void:
	var r := _runner()
	await _do(r, "hollowmoor", "old_fenwick")
	for id in ["moor_stone_north", "moor_stone_west", "moor_stone_east", "moor_stone_south"]:
		await _do(r, "hollowmoor", id)
	await _do(r, "hollowmoor", "old_fenwick")
	check(_flag(r, "quest_moor_stories_done"), "four stones complete Moor Stories")
	await _do(r, "galewatch", "juno_page_galewatch")
	check(not _flag(r, "juno_page_galewatch_found"), "the pages appear only after Juno rejoins")
	r.state.story["flags"]["juno_rejoined"] = true
	var pages := [["galewatch", "juno_page_galewatch"], ["voltara", "juno_page_voltara"],
		["rimefall", "juno_page_rimefall"], ["ironhold", "juno_page_ironhold"]]
	for p in pages:
		check(not _flag(r, "quest_junos_journal_done"), "not done before %s" % p[1])
		await _do(r, p[0], p[1])
	check(_flag(r, "quest_junos_journal_done"), "the fourth page completes the journal")


func test_journal_lists_started_and_finished_quests() -> void:
	var flags := {}
	var lines := PauseMenu.quest_lines(flags)
	eq(lines.size(), 1, "no quest pages before any start")
	check(str(lines[0]).begins_with("0 of"), "the summary counts done quests")
	flags["quest_lost_pup_started"] = true
	lines = PauseMenu.quest_lines(flags)
	check("Search the bushes" in str(lines[1]), "an active quest shows its next step")
	flags["lost_pup_found"] = true
	flags["quest_lost_pup_done"] = true
	lines = PauseMenu.quest_lines(flags)
	check(str(lines[0]).begins_with("1 of"), "one quest done")
	check("Done" in str(lines[1]) and "Lost Pup" in str(lines[1]), "a finished quest is listed as done")
	flags["quest_moor_bells_started"] = true
	lines = PauseMenu.quest_lines(flags)
	check("In progress" in str(lines[1]) and "Done" in str(lines[2]), "quests in progress come before the done list")


func test_mapmaker_pays_once_per_region_walked() -> void:
	var r := _runner()
	await _do(r, "brookhollow_town", "cartographer_quill")
	await _do(r, "brookhollow_town", "cartographer_quill")
	check(not _flag(r, "mapmaker_region_1"), "nothing is paid before the walk")
	for m in ["brookhollow_town", "fernway_path_1", "fernway_path_2", "willowmere_trail_a", "willowmere_trail_b",
			"mossgate_town", "thornwood_gate", "thornwood_heart"]:
		r.state.visit_map(m)
	await _do(r, "brookhollow_town", "cartographer_quill")
	check(_flag(r, "mapmaker_region_1"), "the first region is paid")
	for m in ["brinecoast_meadow", "brinecoast_road", "saltreach", "saltreach_headland"]:
		r.state.visit_map(m)
	await _do(r, "brookhollow_town", "cartographer_quill")
	check(_flag(r, "quest_mapmaker_done"), "the coast completes the map")


func test_visited_maps_are_remembered_and_saved() -> void:
	var st := GameState.new_game("Ivy", Rng.new(1))
	st.visit_map("fernway_path_1")
	check(st.has_visited(["fernway_path_1"]), "a visit is remembered")
	check(not st.has_visited(["fernway_path_1", "saltreach"]), "an unvisited map is not")
	var back := GameState.from_dict(st.to_dict())
	check(back.has_visited(["fernway_path_1"]), "visits survive a save round trip")


func test_branns_masterwork_keeps_items_until_all_three_are_brought() -> void:
	var r := _runner()
	await _do(r, "cinderpeak", "smith_garrow")
	await _do(r, "saltreach_headland", "headland_pearl")
	await _do(r, "galewatch_courier_ridge", "ridge_old_coin")
	await _do(r, "cinderpeak", "smith_garrow")
	eq([r.state.bag.count("pearl"), r.state.bag.count("old_coin")], [1, 1], "a short hand-in returns everything")
	await _do(r, "rimefall_high_pass", "pass_starshard")
	await _do(r, "cinderpeak", "smith_garrow")
	check(_flag(r, "quest_branns_masterwork_done"), "all three complete the masterwork")
	eq(r.state.bag.count("master_charm"), 1, "Garrow gives a Master Charm")


func test_ilkas_letters_and_tram_trouble() -> void:
	var r := _runner()
	await _do(r, "galewatch", "postmaster_wynne")
	await _do(r, "hollowmoor", "maud_ashlow")
	await _do(r, "galewatch", "postmaster_wynne")
	check(_flag(r, "quest_ilkas_letters_done"), "delivering the letters completes Ilka's Letters")
	await _do(r, "voltara", "engineer_pellann")
	for n in [["voltara", "tram_node_1"], ["voltara", "tram_node_2"], ["voltara", "tram_node_3"],
			["voltara_freight_yard", "tram_node_4"]]:
		await _do(r, n[0], n[1])
	check(not _flag(r, "tram_nodes_fixed"), "four of five nodes is not enough")
	await _do(r, "voltara_freight_yard", "tram_node_5")
	await _do(r, "voltara", "engineer_pellann")
	check(_flag(r, "quest_tram_trouble_done"), "five nodes complete Tram Trouble")


func test_juno_offers_a_weekly_rematch_at_home_after_the_credits() -> void:
	var m := Overworld.load_map("brookhollow_town")
	var juno: Dictionary = m["npcs"].filter(func(n): return n["id"] == "juno_home")[0]
	var r := _runner()
	check(not StoryRunner.passes(r.state.story["flags"], juno), "Juno is away until the credits")
	r.state.story["flags"]["wildkin_credits_seen"] = true
	r.state.story["flags"]["juno_starter"] = "drizzlet"
	check(StoryRunner.passes(r.state.story["flags"], juno), "Juno is home after the credits")
	r.picks = [0]
	r.battle_results = ["won"]
	await _do(r, "brookhollow_town", "juno_home")
	eq(r.battles.size(), 1, "the rematch starts")
	eq(r.battles[0]["enemy_party"].members.back().species_id, "maelstrusk", "she brings her final starter form")
	r.picks = [0]
	await _do(r, "brookhollow_town", "juno_home")
	eq(r.battles.size(), 1, "the rematch waits a week")


func test_daily_visitor_changes_each_day_and_gifts_once_a_day() -> void:
	var r := _runner()
	r.today = 700
	var said := r.said.size()
	await _do(r, "brookhollow_town", "daily_visitor")
	var first := str(r.said[said])
	await _do(r, "brookhollow_town", "daily_visitor")
	check(r.said.any(func(l): return "Come back tomorrow" in str(l)), "a second visit the same day gives nothing")
	r.today = 701
	said = r.said.size()
	await _do(r, "brookhollow_town", "daily_visitor")
	check(str(r.said[said]) != first, "a new day brings a different visitor")
	eq(int(r.state.world["daily_visitor_day"]), 701, "the gift day is recorded")


func test_ice_sculptor_needs_all_three_elements_over_any_visits() -> void:
	var r := _runner()
	await _do(r, "rimefall", "sculptor_halde")
	r.state.party.add(Kin.create("snowlet", 30, Rng.new(1)))
	await _do(r, "rimefall", "sculptor_halde")
	check(_flag(r, "halde_saw_frost") and not _flag(r, "quest_ice_sculptor_done"), "a Frost kin alone is not enough")
	r.state.party.add(Kin.create("ventail", 30, Rng.new(1)))
	r.state.party.add(Kin.create("halolet", 30, Rng.new(1)))
	await _do(r, "rimefall", "sculptor_halde")
	check(_flag(r, "quest_ice_sculptor_done"), "Frost, Gale and Spirit finish the statues")


func test_collection_quests_finish_when_every_spot_is_found() -> void:
	var tours := [
		["ironhold", "apprentice_tamsin", "forge_apprentice", [["cinderpeak_lower_mine", "ore_vein_1"], ["cinderpeak_lower_mine", "ore_vein_2"], ["ironhold_foundry", "ore_vein_3"]]],
		["mossgate_town", "lamplighter_osk", "lantern_lighter", [["thornwood_gate", "lantern_1"], ["thornwood_heart", "lantern_2"], ["willowmere_trail_a", "lantern_3"], ["willowmere_trail_b", "lantern_4"]]],
		["galewatch", "kite_maker_bree", "kite_festival", [["galewatch_courier_ridge", "kite_point_1"], ["galewatch_courier_ridge", "kite_point_2"], ["galewatch", "kite_point_3"]]],
		["mossgate_greenhouse", "keeper_juniper", "greenhouse_bees", [["mossgate_greenhouse", "lost_bee_1"], ["mossgate_town", "lost_bee_2"], ["fernway_path_2", "lost_bee_3"]]],
		["hollowmoor", "bellringer_tobiah", "moor_bells", [["hollowmoor", "fog_bell_1"], ["hollowmoor", "fog_bell_2"], ["hollowmoor", "fog_bell_3"]]],
		["cinderpeak", "surveyor_odile", "hot_springs", [["cinderpeak", "steam_vent_1"], ["cinderpeak", "steam_vent_2"], ["cinderpeak_lower_mine", "steam_vent_3"]]],
		["saltreach", "collector_pip", "shell_collector", [["brinecoast_meadow", "spiral_shell"], ["brinecoast_road", "fan_shell"], ["saltreach_headland", "star_shell"]]],
		["voltara_auction", "auctioneer_marisol", "lost_lots", [["voltara_auction", "lost_lot_1"], ["voltara", "lost_lot_2"], ["voltara_freight_yard", "lost_lot_3"]]],
		["rimefall_shelter_basin", "quartermaster_bryn", "warm_blankets", [["rimefall_shelter_basin", "shelter_tent_1"], ["rimefall_shelter_basin", "shelter_tent_2"], ["rimefall_shelter_basin", "shelter_tent_3"]]],
		["galewatch", "courier_finch", "courier_rush", [["mossgate_town", "parcel_mossgate"], ["saltreach", "parcel_saltreach"], ["cinderpeak", "parcel_cinderpeak"]]],
		["rimefall", "astronomer_vela", "stargazer", [["rimefall_high_pass", "star_point_1"], ["galewatch_courier_ridge", "star_point_2"], ["cinderpeak", "star_point_3"]]],
		["brookhollow_town", "assistant_cole", "rheas_notes", [["brookhollow_home", "rhea_note_1"], ["brookhollow_town", "rhea_note_2"], ["fernway_path_1", "rhea_note_3"]]],
	]
	for t in tours:
		var r := _runner()
		await _do(r, t[3][0][0], t[3][0][1])
		check(not _flag(r, t[3][0][1] + "_found"), "%s: spots do nothing before the quest" % t[2])
		await _do(r, t[0], t[1])
		for i in t[3].size():
			await _do(r, t[3][i][0], t[3][i][1])
			if i < t[3].size() - 1:
				await _do(r, t[0], t[1])
				check(not _flag(r, "quest_%s_done" % t[2]), "%s: not done with spots missing" % t[2])
		await _do(r, t[0], t[1])
		check(_flag(r, "quest_%s_done" % t[2]), "%s: done once every spot is found" % t[2])


func test_spring_pilgrim_carries_the_shell_to_the_heartspring() -> void:
	var r := _runner()
	await _do(r, "heartspring", "heartspring_shrine_keeper")
	check(not _flag(r, "pilgrim_offering_left"), "no shell, no offering")
	await _do(r, "saltreach", "pilgrim_ama")
	await _do(r, "heartspring", "heartspring_shrine_keeper")
	await _do(r, "saltreach", "pilgrim_ama")
	check(_flag(r, "quest_spring_pilgrim_done"), "the shell reaches the spring")
	eq(r.state.bag.count("good_rod"), 1, "Ama gives her husband's rod")


func test_marens_remedy_and_field_notes() -> void:
	var r := _runner()
	await _do(r, "brookhollow_town", "maren_remedy")
	r.state.bag.add("rich_salve", 2)
	await _do(r, "brookhollow_town", "maren_remedy")
	eq(r.state.bag.count("rich_salve"), 2, "salves come back while the leaf is missing")
	r.state.bag.add("revive_leaf", 1)
	await _do(r, "brookhollow_town", "maren_remedy")
	check(_flag(r, "quest_marens_remedy_done"), "the remedy is brewed")
	eq(r.state.bag.count("full_salve"), 3, "Maren gives three Full Salves")
	await _do(r, "brookhollow_town", "naturalist_ellis")
	for sp in ["pebbun", "zaplet"]:
		r.state.party.add(Kin.create(sp, 20, Rng.new(1)))
	await _do(r, "brookhollow_town", "naturalist_ellis")
	check(not _flag(r, "quest_field_notes_done"), "two of three elements is not enough")
	r.state.party.add(Kin.create("boltpup", 20, Rng.new(1)))
	await _do(r, "brookhollow_town", "naturalist_ellis")
	check(_flag(r, "quest_field_notes_done"), "Stone, Volt and Metal complete the notes")


func test_starter_survey_and_night_watch() -> void:
	var r := _runner()
	await _do(r, "fernway_path_1", "researcher_odo")
	await _do(r, "fernway_path_1", "researcher_odo")
	check(_flag(r, "starter_survey_saw_grove") and not _flag(r, "quest_starter_survey_done"), "one line is not a survey")
	r.state.party.add(Kin.create("cindrel", 10, Rng.new(1)))
	r.state.party.add(Kin.create("drizzlet", 10, Rng.new(1)))
	await _do(r, "fernway_path_1", "researcher_odo")
	check(_flag(r, "quest_starter_survey_done"), "all three lines finish the survey")
	await _do(r, "hollowmoor", "child_nell")
	await _do(r, "hollowmoor", "child_nell")
	check(not _flag(r, "quest_night_watch_done"), "Nell waits for a Shade kin")
	r.state.party.add(Kin.create("murkling", 20, Rng.new(1)))
	await _do(r, "hollowmoor", "child_nell")
	check(_flag(r, "quest_night_watch_done"), "a Shade kin calms Nell")


func test_there_are_thirty_side_quests() -> void:
	GameData.load_all()
	check(GameData.quests.size() >= 30, "the design asks for thirty side quests")
