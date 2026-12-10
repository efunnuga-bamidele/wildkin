extends "res://tests/test_case.gd"

const Overworld := preload("res://scripts/overworld/overworld.gd")
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")


## Follow the map's normal story scripts, with deterministic choices and victories.
## A > entry follows a physical exit, while story warps advance the runner directly.
func _follow(runner: StoryRunner, route: String) -> void:
	for action in route.replace("\n", " ").replace("\t", " ").split(" ", false):
		var map_id: String = runner.state.player["map_id"]
		var map := Overworld.load_map(map_id)
		if action.begins_with(">"):
			var destination := action.substr(1)
			var exits: Array = map.get("exits", []).filter(func(exit): return exit["to_map"] == destination)
			check(not exits.is_empty(), "%s has a physical exit to %s" % [map_id, destination])
			if not exits.is_empty():
				check(Overworld.load_map(destination)["entries"].has(exits[0]["to_entry"]), "travel entry exists")
				runner.state.player["map_id"] = destination
			continue
		var fields := action.split(":")
		runner.picks.clear()
		if fields.size() > 1:
			var choice := fields[1]
			if choice.is_valid_int():
				runner.picks.append(choice.to_int())
			else:
				var mystery := GameData.mystery(choice)
				runner.picks.append(mystery["options"].find(mystery["answer"]))
		var sites: Array = map.get("triggers", []) + map.get("npcs", []) + map.get("signs", [])
		var matches := sites.filter(func(site): return site.get("id") == fields[0])
		check(not matches.is_empty(), "%s contains %s" % [map_id, fields[0]])
		if not matches.is_empty():
			var site: Dictionary = matches[0]
			check(StoryRunner.passes(runner.flags(), site), "%s is available at this point in the story" % fields[0])
			runner.run(site.get("script", []))


func test_fresh_campaign_connects_every_story_battle_to_credits() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(42)))
	runner.auto = true
	_follow(runner, """
		parent farewell >brookhollow_town elder_maren:1 >fernway_path_1
		juno_battle order_scout fernway_nim >fernway_path_2 fernway_perrin acolyte_sela
		>willowmere_trail_a >willowmere_trail_b
		>mossgate_town gardener_wynn mossgate_sedge mossgate_toma >mossgate_greenhouse grove_fern
		>mossgate_town >willowmere_trail_b >thornwood_gate
		thornwood_lever_west thornwood_lever_north thornwood_lever_north thornwood_lever_east thornwood_bloom_gate
		scout_ferris >thornwood_gate >willowmere_trail_b >mossgate_town >mossgate_greenhouse warden_oren
		>mossgate_town >willowmere_trail_b >willowmere_trail_a >fernway_path_2
		>brinecoast_meadow >brinecoast_road juno_road_battle >saltreach
	""")
	eq(runner.battles.size(), 10, "Brookhollow, Mossgate, Thornwood and Juno on the coast road require ten bouts")
	_follow(runner, """
		rowan_ashby net_mender pier_watch pier_steps rowan_ashby:vanishing_glimmerfin
		acolyte_bram salt_dock_check headland_watch
		salt_rope_landing salt_false_lights salt_wren salt_signal_test harbour_return tide_hall >cinderpeak
	""")
	eq(runner.battles.size(), 17, "the Tide Sigil follows the Saltreach investigation")
	_follow(runner, """
		foreman_tamsin miner_odo smith_lad mine_tunnel foreman_tamsin:silent_mine
		cinder_olen lower_mine_hatch cinder_shift_team cinder_cart_keeper cinder_relay_watch
		cinder_hoist_guard safety_bell cinder_grate_trial cinder_signal_crew captain_rusk mine_exit forge_hall >galewatch
		post_clerk letter_rack gale_porter courier_ridge_path juno_ridge_battle gale_lio_run gale_lumi_run gale_interceptor
		relay_mast gale_mast_test gale_relay_watch ridge_return gale_hall voltara_tram
	""")
	eq(runner.battles.size(), 34, "the Ember and Gale Sigils unlock Voltara")
	var saves := SaveSystem.new("user://campaign-test-%d" % Time.get_ticks_usec())
	eq(saves.autosave(runner.state), OK, "mid-campaign progress saves")
	var loaded := saves.load(SaveSystem.AUTOSAVE)
	check(loaded["ok"], "mid-campaign save reloads")
	if loaded["ok"]:
		runner.state = loaded["state"]
	saves.delete(SaveSystem.AUTOSAVE)
	DirAccess.remove_absolute(saves.base_dir)
	_follow(runner, """
		tram_relay volt_hall auction_runner_pip freight_gate juno_freight_battle
		voltara_inspector voltara_carrier voltara_clearance freight_return
		auction_service_door auction_broker auction_cipher auction_silas auction_dais auction_exit
		auction_rowan:auction_ledger northbound_tram west_shelter frost_hall high_pass_gate juno_pass_battle
		winter_herd pass_mira pass_thorne shelter_basin_trail winter_supplies
		winter_ice_team winter_cold_run winter_signal_watch captain_holt basin_exit ironhold_trail
	""")
	eq(runner.battles.size(), 53, "the Volt and Frost chapters precede Ironhold")
	_follow(runner, """
		test_bell iron_hall foundry_depot juno_foundry_reveal forge_station service_shutter
		ironhold_floor_escort ironhold_pressure_check ironhold_signal_check captain_holt_foundry
		recorder recorder recorder depot_exit hollowmoor_road moor_relay
		moor_tess moor_reed moor_lark moor_harl moor_nyra citadel_causeway
		vent_gate citadel_orin citadel_tevi citadel_lee citadel_merrit citadel_alen citadel_juno
		wardstone_dais wardstone_dais wardstone_dais citadel_exit summit_path
	""")
	eq(runner.state.level_cap(), 70, "restoring Stillheart unlocks the Council cap")
	_follow(runner, "corwin isolde pell rhea_goldmantle maren sanctum_exit parent")
	eq(runner.battles.size(), 80, "all required bouts reach the credits without practice")
	eq(runner.state.story["sigils"], ["grove", "tide", "ember", "gale", "volt", "frost", "iron", "shade"], "all eight sigils in order")
	eq(runner.state.player["map_id"], "brookhollow_home", "the credits return home")
	check(runner.flags().get("wildkin_credits_seen", false), "the credits unlock the postgame")
	check(runner.state.player["champion"], "the finished save records the champion")
	eq(runner.state.level_cap(), 100, "the credits unlock the final cap")


func test_optional_match_log_counts_every_authored_win_once() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(44)))
	runner.auto = true
	eq(runner.state.practice_progress(), Vector2i(0, 411), "a fresh log lists all 411 optional matches")
	runner.flags().merge({"starter": "cindrel", "night_auction_closed": true, "stillheart_evacuated": true})
	var hosts := {}
	for file in DirAccess.get_files_at("res://data/maps"):
		if not file.ends_with(".json"):
			continue
		var map_id := file.get_basename()
		var map := Overworld.load_map(map_id)
		for site in map.get("npcs", []) + map.get("signs", []):
			for step in site.get("script", []):
				if step["do"] != "trial_board":
					continue
				var board_id: String = step["id"]
				check(not hosts.has(board_id), "practice board has a single host: " + board_id)
				hosts[board_id] = true
				check(StoryRunner.passes(runner.flags(), site), "practice host is available: " + board_id)
				runner.state.player["map_id"] = map_id
				var groups: Array = GameData.practice_trials[board_id]["groups"]
				for group_index in groups.size():
					var trainers: Array = groups[group_index]["trainers"]
					for trainer_index in trainers.size():
						var before := runner.battles.size()
						runner.picks = [group_index, trainer_index]
						runner.run(site["script"])
						eq(runner.battles.size(), before + 1, "selecting a new opponent starts exactly one battle")
						runner.picks = [group_index, trainer_index]
						runner.run(site["script"])
						eq(runner.battles.size(), before + 1, "a recorded win cannot be counted twice")
	eq(hosts.size(), GameData.practice_trials.size(), "every practice board has an in-game host")
	eq(runner.battles.size(), 402, "all hosted practice bouts count")
	for site in [["brookhollow_town", "tavi"], ["fernway_path_2", "bridge_keeper_nell"],
			["mossgate_greenhouse", "apprentice_iris"], ["rimefall_high_pass", "pass_rook"],
			["willowmere_trail_a", "willowmere_hiker_tobin"], ["willowmere_trail_a", "willowmere_scholar_ines"],
			["brinecoast_meadow", "brinecoast_angler_pim"], ["brinecoast_meadow", "brinecoast_ranger_hale"],
			["brinecoast_road", "brinecoast_hiker_wells"]]:
		runner.state.player["map_id"] = site[0]
		_follow(runner, site[1])
	eq(runner.battles.size(), 411, "nine standalone bouts complete the log")
	var reloaded := GameState.from_dict(runner.state.to_dict())
	eq(reloaded.practice_progress(), Vector2i(411, 411), "the complete log survives a save round trip")
