extends "res://tests/test_case.gd"

const Overworld := preload("res://scripts/overworld/overworld.gd")
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")


func _script(map_id: String, id: String) -> Array:
	var map := Overworld.load_map(map_id)
	for site in map.get("signs", []) + map.get("npcs", []):
		if site.get("id") == id:
			return site["script"]
	check(false, "missing story site " + id)
	return []


func test_nightsight_cache_requires_dusk_and_a_shade_partner() -> void:
	var state := GameState.new_game("Ivy", Rng.new(41))
	var runner := StoryRunner.new(state)
	runner.auto = true
	var bench := _script("hollowmoor", "moor_dusk_bench")
	var cache := _script("hollowmoor", "moor_nightsight_cache")
	runner.run(bench)
	check(not Encounters.is_night(state.world["game_minutes"]), "the bench awaits the Shade Sigil")
	state.story["sigils"].append("shade")
	runner.flags()["shade_sigil"] = true
	state.party.add(Kin.create("murkling", 20, Rng.new(42)))
	runner.run(cache)
	eq(state.bag.count("dusk_charm"), 0, "the cache stays hidden in daylight")
	runner.picks = [1]
	runner.run(bench)
	check(not Encounters.is_night(state.world["game_minutes"]), "declining does not advance time")
	runner.run(bench)
	check(runner.autosave_requested and state.can_use_nightsight(), "waiting unlocks the nighttime trail")
	state.party.members.clear()
	runner.run(cache)
	eq(state.bag.count("dusk_charm"), 0, "a Shade partner must be in the party")
	state.party.add(Kin.create("murkling", 20, Rng.new(42)))
	runner.run(cache)
	runner.run(cache)
	eq(state.bag.count("dusk_charm"), 3, "the cache reward can be collected once")


func test_ironkey_reward_can_evolve_runecub_once() -> void:
	var state := GameState.new_game("Ivy", Rng.new(40))
	state.party.add(Kin.create("runecub", 10, Rng.new(41)))
	var runner := StoryRunner.new(state)
	runner.auto = true
	var cabinet := _script("ironhold_foundry", "accord_cabinet")
	runner.run(cabinet)
	eq(state.bag.count("old_accord_shard"), 0, "the cabinet stays sealed before the Iron Sigil")
	state.story["sigils"].append("iron")
	runner.run(cabinet)
	check(runner.autosave_requested, "the cabinet reward requests an autosave")
	runner.run(cabinet)
	eq(state.bag.count("old_accord_shard"), 1, "the cabinet supplies one shard")
	var loaded := GameState.from_dict(state.to_dict())
	check(not loaded.evolve_party_member(0), "an underlevelled Runecub cannot evolve without using the item")
	check(loaded.evolve_party_member(0, "old_accord_shard"), "the shard evolves Runecub early")
	eq(loaded.party.members[0].species_id, "glyphion", "Runecub evolves into Glyphion")
	eq(loaded.bag.count("old_accord_shard"), 0, "the evolution consumes the shard")
	check(loaded.atlas["runecub"]["bonded"] and loaded.atlas["glyphion"]["bonded"], "both forms count in the Atlas")


func test_frostbridge_unlocks_the_thaw_pool_cache_once() -> void:
	var state := GameState.new_game("Ivy", Rng.new(41))
	var runner := StoryRunner.new(state, Rng.new(43))
	runner.auto = true
	var crossing := _script("rimefall_shelter_basin", "thaw_crossing")
	var cache := _script("rimefall_shelter_basin", "thaw_cache")
	runner.run(crossing)
	check(not runner.flags().has("rimefall_pool_frozen"), "crossing needs the Sigil and a Frost partner")
	state.story["sigils"].append("frost")
	runner.run(crossing)
	check(not runner.flags().has("rimefall_pool_frozen"), "the Sigil alone leaves the water open")
	state.party.add(Kin.create("snowlet", 18, Rng.new(44)))
	runner.picks = [1]
	runner.run(crossing)
	check(not runner.flags().has("rimefall_pool_frozen"), "the player can decline")
	runner.run(crossing)
	check(runner.autosave_requested, "forming the ice requests a save")
	var loaded := StoryRunner.new(GameState.from_dict(state.to_dict()))
	loaded.auto = true
	check(loaded.flags().get("rimefall_pool_frozen", false), "the bridge persists across reload")
	loaded.run(cache)
	loaded.run(cache)
	eq(loaded.state.bag.count("starshard"), 1, "the cache supplies one reward")


func test_fishing_rods_unlock_catches_and_bonds_use_the_atlas() -> void:
	var state := GameState.new_game("Ivy", Rng.new(41))
	state.party.add(Kin.create("sproutle", 10, Rng.new(42)))
	var runner := StoryRunner.new(state, Rng.new(43))
	runner.auto = true
	runner.battle_result = "bonded"
	var bank := _script("fernway_path_2", "fernway_fishing_bank")
	runner.run(bank)
	eq(runner.battles.size(), 0, "the brook needs a rod")
	runner.run(_script("brookhollow_town", "tobias"))
	check(runner.autosave_requested, "getting a rod requests a save")
	runner.run(_script("brookhollow_town", "tobias"))
	eq(state.bag.count("old_rod"), 1, "Tobias gives a rod once")
	runner.picks = [1]
	runner.run(bank)
	eq(runner.battles.size(), 0, "the cast can be declined")
	runner.run(bank)
	var caught: Kin = runner.battles[0]["enemy_party"].members[0]
	check(state.atlas[caught.species_id]["bonded"], "a brook catch is registered as bonded")
	var thaw := _script("rimefall_shelter_basin", "rimefall_fishing_pool")
	runner.run(thaw)
	eq(runner.battles.size(), 1, "an old rod cannot fish in the thaw pool")
	runner.flags()["tide_sigil"] = true
	runner.run(_script("saltreach", "saltreach_fishing_pier"))
	eq(state.bag.count("good_rod"), 1, "the Tide Sigil unlocks the Good Rod")
	runner.flags()["frost_sigil"] = true
	runner.run(thaw)
	eq(state.bag.count("fine_rod"), 1, "the Frost Sigil unlocks the Fine Rod")
	var frost: Kin = runner.battles.back()["enemy_party"].members[0]
	eq(frost.element(), "Frost", "the thaw pool produces a Frost encounter")


func test_voltara_tram_respects_ilkas_sigil_and_returns_to_galewatch() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(3)))
	runner.auto = true
	runner.state.player["map_id"] = "galewatch"
	runner.picks = [0]
	runner.run(_script("galewatch", "voltara_tram"))
	eq(runner.state.player["map_id"], "galewatch", "tram remains closed before the Gale Sigil")
	runner.flags()["gale_sigil"] = true
	runner.run(_script("galewatch", "voltara_tram"))
	eq(runner.state.player["map_id"], "voltara", "Gale Sigil opens Voltara")
	runner.picks = [0]
	runner.run(_script("voltara", "return_tram"))
	eq(runner.state.player["map_id"], "galewatch", "return tram reaches Galewatch")
	check(Overworld.load_map("galewatch")["entries"].has("from_voltara"), "return entry exists")


func test_voltara_relay_dex_and_pip_progression() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(3)))
	runner.auto = true
	runner.run(_script("voltara", "volt_hall"))
	eq(runner.battles.size(), 0, "Dex waits until power is restored")
	runner.picks = [1, 0]
	runner.run(_script("voltara", "tram_relay"))
	check(not runner.flags().get("voltara_relay_live", false), "breaker protects an incorrect reset")
	runner.run(_script("voltara", "tram_relay"))
	check(runner.flags().get("voltara_relay_live", false), "correct reset restores power")
	runner.picks = [0, 0, 0]
	runner.battle_results = ["lost", "won", "won"]
	runner.run(_script("voltara", "volt_hall"))
	check(not runner.flags().get("volt_sigil", false), "loss does not grant a Sigil")
	runner.run(_script("voltara", "volt_hall"))
	eq(runner.state.story["sigils"], ["volt"], "Dex awards the Volt Sigil")
	runner.run(_script("voltara", "auction_runner_pip"))
	check(runner.flags().get("voltara_auction_lead", false), "Pip reveals the auction entrance")
	runner.run(_script("voltara", "auction_runner_pip"))
	eq(runner.battles.size(), 3, "the completed battle cannot be repeated")


func test_night_auction_access_bosses_and_ledger() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(6)))
	runner.auto = true
	runner.state.player["map_id"] = "voltara"
	runner.picks = [0]
	var entrance := _script("voltara", "auction_service_door")
	runner.run(entrance)
	eq(runner.state.player["map_id"], "voltara", "without a ticket the auction stays closed")
	runner.flags()["voltara_auction_lead"] = true
	runner.run(entrance)
	eq(runner.state.player["map_id"], "voltara", "the unstamped ticket leaves the auction closed")
	runner.flags()["voltara_clearance_won"] = true
	runner.run(entrance)
	eq(runner.state.player["map_id"], "voltara_auction", "the stamped ticket opens the auction")
	runner.run(_script("voltara_auction", "auction_dais"))
	eq(runner.battles.size(), 0, "Orla waits until Silas is defeated")
	runner.picks = [0, 0, 0, 0, 1, 0]
	runner.battle_results = ["won", "won", "lost", "won"]
	runner.run(_script("voltara_auction", "auction_broker"))
	runner.run(_script("voltara_auction", "auction_cipher"))
	runner.run(_script("voltara_auction", "auction_silas"))
	runner.run(_script("voltara_auction", "auction_dais"))
	check(not runner.flags().get("night_auction_closed", false), "losing to Orla leaves the auction open")
	runner.run(_script("voltara_auction", "auction_dais"))
	check(runner.flags().get("night_auction_closed", false), "beating Orla ends the auction")
	runner.run(_script("voltara_auction", "auction_dais"))
	eq(runner.battles.size(), 4, "the completed auction cannot pay out twice")
	runner.run(_script("voltara", "auction_rowan"))
	check(runner.flags().get("rowan_has_auction_records", false), "Rowan receives the records")
	check(runner.flags().get("mystery_auction_ledger_solved", false), "all three clues can solve the ledger")
	runner.run(_script("voltara_auction", "auction_exit"))
	eq(runner.state.player["map_id"], "voltara", "the service exit returns to Voltara")


func test_rimefall_tram_shelter_sigil_and_mystery() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(7)))
	runner.auto = true
	runner.state.player["map_id"] = "voltara"
	runner.run(_script("voltara", "northbound_tram"))
	eq(runner.state.player["map_id"], "voltara", "Rowan must arrange passage")
	runner.flags()["rowan_has_auction_records"] = true
	runner.run(_script("voltara", "northbound_tram"))
	eq(runner.state.player["map_id"], "rimefall", "northbound tram reaches Rimefall")

	runner.run(_script("rimefall", "frost_hall"))
	eq(runner.battles.size(), 0, "Sigrun waits for the shelter")
	runner.picks = [1, 0]
	runner.run(_script("rimefall", "west_shelter"))
	check(not runner.flags().get("rimefall_shelters_safe", false), "asking for advice leaves the decision open")
	runner.run(_script("rimefall", "west_shelter"))
	check(runner.flags().get("rimefall_shelters_safe", false), "sending relief opens Frost Hall")

	runner.battle_results = ["lost", "won"]
	runner.picks = [0, 0]
	runner.run(_script("rimefall", "frost_hall"))
	check(not runner.flags().get("frost_sigil", false), "losing leaves the sigil unearned")
	runner.run(_script("rimefall", "frost_hall"))
	eq(runner.state.story["sigils"], ["frost"], "winning awards the Frost Sigil")
	runner.run(_script("rimefall", "east_hut"))
	runner.picks = [1, 0]
	runner.run(_script("rimefall", "frost_hall"))
	check(runner.flags().get("mystery_frozen_choir_solved", false), "Sigrun can confirm the deduction")
	eq(runner.battles.size(), 2, "returning to Sigrun cannot repeat the completed battle")
	runner.run(_script("rimefall", "southbound_tram"))
	eq(runner.state.player["map_id"], "voltara", "southbound tram returns to Voltara")


func test_high_pass_proof_and_evacuation() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(8)))
	runner.auto = true
	runner.state.player["map_id"] = "rimefall"
	runner.run(_script("rimefall", "high_pass_gate"))
	eq(runner.state.player["map_id"], "rimefall", "the trail stays shut until the Frost Sigil")
	runner.flags()["frost_sigil"] = true
	runner.run(_script("rimefall", "high_pass_gate"))
	eq(runner.state.player["map_id"], "rimefall_high_pass", "the pass opens for the rescue")

	var leader := _script("rimefall_high_pass", "pass_thorne")
	var escort := _script("rimefall_high_pass", "pass_mira")
	var herd := _script("rimefall_high_pass", "winter_herd")
	runner.run(leader)
	runner.run(escort)
	eq(runner.battles.size(), 0, "the Vanguard asks for proof before combat")
	runner.battle_results = ["lost", "won", "won", "won"]
	runner.run(herd)
	check(not runner.flags().get("rimefall_herd_evidence", false), "a loss does not record evidence")
	runner.run(herd)
	check(runner.flags().get("rimefall_herd_evidence", false), "calming the herd captures the pulse")
	runner.run(leader)
	eq(runner.battles.size(), 2, "Thorne waits for Mira to prepare the escort")
	runner.run(escort)
	runner.run(leader)
	check(runner.flags().get("rimefall_vanguard_truce", false), "the truce opens the Ironhold lead")
	runner.run(leader)
	runner.run(herd)
	eq(runner.battles.size(), 4, "cleared encounters cannot repeat")
	runner.run(_script("rimefall_high_pass", "rimefall_return"))
	eq(runner.state.player["map_id"], "rimefall", "the trail leads down to town")


func test_ironhold_diagnosis_warden_and_foundry_rescue() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(9)))
	runner.auto = true
	runner.state.player["map_id"] = "rimefall_high_pass"
	runner.run(_script("rimefall_high_pass", "ironhold_trail"))
	eq(runner.state.player["map_id"], "rimefall_high_pass", "ore road waits for the rescue")
	runner.flags()["rimefall_vanguard_truce"] = true
	runner.flags()["winter_signal_watch_won"] = true
	runner.run(_script("rimefall_high_pass", "ironhold_trail"))
	eq(runner.state.player["map_id"], "rimefall_high_pass", "Captain Holt still holds the ore road")
	runner.flags()["holt_basin_won"] = true
	runner.run(_script("rimefall_high_pass", "ironhold_trail"))
	eq(runner.state.player["map_id"], "ironhold", "ore road reaches Ironhold")
	runner.run(_script("ironhold", "iron_hall"))
	eq(runner.battles.size(), 0, "Kael waits for the bell diagnosis")
	runner.picks = [1, 0]
	runner.run(_script("ironhold", "test_bell"))
	check(not runner.flags().get("ironhold_bell_diagnosed", false), "amplifying the loop cannot diagnose it")
	runner.run(_script("ironhold", "test_bell"))
	runner.battle_results = ["lost", "won", "won", "won", "won", "won"]
	runner.run(_script("ironhold", "iron_hall"))
	check(not runner.flags().get("iron_sigil", false), "the sigil requires victory")
	runner.run(_script("ironhold", "iron_hall"))
	eq(runner.state.story["sigils"], ["iron"], "Kael awards the Iron Sigil")
	runner.run(_script("ironhold", "foundry_depot"))
	eq(runner.state.player["map_id"], "ironhold_foundry", "the sigil opens the foundry")
	runner.run(_script("ironhold_foundry", "recorder"))
	eq(runner.battles.size(), 2, "the recorder needs the station and shutter")
	runner.run(_script("ironhold_foundry", "forge_station"))
	runner.run(_script("ironhold_foundry", "service_shutter"))
	runner.run(_script("ironhold_foundry", "recorder"))
	eq(runner.battles.size(), 4, "the recorder waits for the floor and signal crew")
	for id in ["ironhold_floor_escort", "ironhold_pressure_check", "ironhold_signal_check", "captain_holt_foundry"]:
		runner.run(_script("ironhold_foundry", id))
	runner.run(_script("ironhold_foundry", "recorder"))
	runner.run(_script("ironhold_foundry", "recorder"))
	runner.picks = [1, 0]
	runner.run(_script("ironhold_foundry", "recorder"))
	check(not runner.flags().get("ironhold_kin_rescued", false), "the active loop keeps the chamber latched")
	runner.run(_script("ironhold_foundry", "recorder"))
	check(runner.flags().get("ironhold_kin_rescued", false), "disconnecting the recorder frees the kin")
	runner.run(_script("ironhold_foundry", "recorder"))
	eq(runner.battles.size(), 10, "nine story victories, Captain Holt included, and one failed attempt")
	runner.run(_script("ironhold_foundry", "depot_exit"))
	eq(runner.state.player["map_id"], "ironhold", "the depot exit leads outdoors")


func test_hollowmoor_citadel_and_council_homecoming() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(10)))
	runner.auto = true
	runner.state.player["map_id"] = "ironhold"
	runner.run(_script("ironhold", "hollowmoor_road"))
	eq(runner.state.player["map_id"], "ironhold", "the moor road needs Carillon's signal")
	runner.flags()["ironhold_kin_rescued"] = true
	runner.run(_script("ironhold", "hollowmoor_road"))
	eq(runner.state.player["map_id"], "hollowmoor", "the relay leads to Hollowmoor")
	runner.run(_script("hollowmoor", "moor_nyra"))
	eq(runner.battles.size(), 0, "Nyra waits for the relay")
	runner.run(_script("hollowmoor", "moor_relay"))
	runner.run(_script("hollowmoor", "moor_nyra"))
	eq(runner.battles.size(), 0, "Nyra also waits for the watch check")
	for id in ["moor_tess", "moor_reed", "moor_lark", "moor_harl"]:
		runner.run(_script("hollowmoor", id))
	runner.run(_script("hollowmoor", "moor_nyra"))
	eq(runner.state.story["sigils"], ["shade"], "Nyra awards the Shade Sigil")
	runner.run(_script("hollowmoor", "citadel_causeway"))
	eq(runner.state.player["map_id"], "stillheart_citadel", "the causeway reaches Stillheart")
	runner.run(_script("stillheart_citadel", "wardstone_dais"))
	eq(runner.battles.size(), 5, "Ashlow waits for the evacuation")
	runner.run(_script("stillheart_citadel", "vent_gate"))
	runner.run(_script("stillheart_citadel", "citadel_juno"))
	check(not runner.flags().get("stillheart_evacuated", false), "Juno waits for the route")
	for id in ["citadel_orin", "citadel_tevi", "citadel_lee", "citadel_merrit", "citadel_alen"]:
		runner.run(_script("stillheart_citadel", id))
	runner.run(_script("stillheart_citadel", "citadel_juno"))
	check(runner.flags().get("stillheart_evacuated", false), "Juno clears the citadel")
	for i in 3:
		runner.run(_script("stillheart_citadel", "wardstone_dais"))
	check(runner.flags().get("stillheart_restored", false), "local Wardstone control returns")
	eq(runner.battles.size(), 13, "thirteen story bouts before the Council")
	runner.run(_script("stillheart_citadel", "citadel_exit"))
	runner.run(_script("hollowmoor", "summit_path"))
	eq(runner.state.player["map_id"], "summit_sanctum", "restoration opens the Council")
	runner.run(_script("summit_sanctum", "maren"))
	eq(runner.battles.size(), 13, "Maren waits for all four seats")
	for id in ["corwin", "isolde", "pell", "rhea_goldmantle", "maren"]:
		runner.run(_script("summit_sanctum", id))
	check(runner.flags().get("lantern_council_complete", false), "all five lanterns clear the finale")
	runner.run(_script("summit_sanctum", "sanctum_exit"))
	eq(runner.state.player["map_id"], "brookhollow_home", "the Council finale returns home")
	runner.run(_script("brookhollow_home", "parent"))
	check(runner.flags().get("brookhollow_homecoming", false), "parent acknowledges the homecoming")
	eq(runner.battles.size(), 18, "thirteen chapter battles and five Council fights are distinct")


func test_homecoming_credits_and_postgame_nyxhal() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(11)))
	runner.auto = true
	runner.state.party.add(Kin.create("cindrel", 60, Rng.new(11)))
	runner.flags()["stillheart_restored"] = true
	runner.state.player["map_id"] = "stillheart_citadel"
	var dais := _script("stillheart_citadel", "wardstone_dais")
	runner.run(dais)
	eq(runner.battles.size(), 0, "the bondable encounter waits until after credits")
	runner.flags()["lantern_council_complete"] = true
	runner.flags()["brookhollow_homecoming"] = true
	runner.state.player["map_id"] = "brookhollow_home"
	runner.run(_script("brookhollow_home", "parent"))
	check(runner.flags().get("wildkin_credits_seen", false), "pre-credits saves can unlock postgame")
	check(runner.state.player["champion"], "the credits mark the player as champion")
	check(runner.autosave_requested, "the postgame unlock is saved")

	runner.state.player["map_id"] = "stillheart_citadel"
	runner.battle_results = ["won", "bonded"]
	runner.run(dais)
	check(not runner.flags().get("postgame_nyxhal_bonded", false), "defeating it leaves the hunt open")
	runner.run(dais)
	eq(runner.battles[1]["kind"], "wild", "postgame Nyxhal allows bonding charms")
	check(runner.state.atlas["nyxhal"]["bonded"], "a successful bond updates the Atlas")
	eq(runner.state.party.members[1].met_location, "stillheart_citadel", "the guardian joins the party")
	check(runner.autosave_requested, "bonding is saved")
	runner.run(dais)
	eq(runner.battles.size(), 2, "the guardian cannot be caught twice")


func test_voltara_freight_investigation_links_pip_to_the_auction() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(12)))
	runner.auto = true
	runner.state.player["map_id"] = "voltara"
	runner.run(_script("voltara", "freight_gate"))
	eq(runner.state.player["map_id"], "voltara", "the freight office needs Pip’s ticket")
	runner.run(_script("voltara", "tram_relay"))
	runner.run(_script("voltara", "volt_hall"))
	runner.run(_script("voltara", "auction_runner_pip"))
	runner.run(_script("voltara", "freight_gate"))
	eq(runner.state.player["map_id"], "voltara_freight_yard", "the ticket opens the yard")
	runner.run(_script("voltara_freight_yard", "voltara_clearance"))
	eq(runner.battles.size(), 2, "dispatch waits for both manifest copies")
	for id in ["voltara_inspector", "voltara_carrier", "voltara_clearance", "freight_return"]:
		runner.run(_script("voltara_freight_yard", id))
	eq(runner.state.player["map_id"], "voltara", "the freight gate returns to Voltara")
	runner.run(_script("voltara", "auction_service_door"))
	eq(runner.state.player["map_id"], "voltara_auction", "the freight stamp opens the auction")
	for id in ["auction_broker", "auction_silas", "auction_dais"]:
		runner.run(_script("voltara_auction", id))
	eq(runner.battles.size(), 8, "eight story matches without a practice bout")
	check(runner.flags().get("night_auction_closed", false), "the shipment investigation closes the auction")


func test_voltara_auction_remains_open_to_an_existing_investigator() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(12)))
	runner.auto = true
	runner.state.player["map_id"] = "voltara"
	runner.flags()["auction_broker_beaten"] = true
	runner.flags()["voltara_auction_lead"] = true
	runner.run(_script("voltara", "auction_service_door"))
	eq(runner.state.player["map_id"], "voltara_auction", "existing auction progress preserves re-entry")


func test_voltara_practice_hosts_offer_fifty_distinct_bouts() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(13)))
	runner.auto = true
	var boards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/practice_trials.json"))
	var names := {}
	for id in boards:
		if not id.begins_with("volt_"):
			continue
		var map_id := "voltara_freight_yard"
		if id in ["volt_square", "volt_tram"]:
			map_id = "voltara"
		elif id == "volt_auction_club":
			map_id = "voltara_auction"
		var script := _script(map_id, id)
		var groups: Array = boards[id]["groups"]
		for i in groups.size():
			var trainers: Array = groups[i]["trainers"]
			for j in trainers.size():
				var name: String = trainers[j]["name"]
				check(not names.has(name), "unique challenger " + name)
				names[name] = true
				runner.picks = [i, j]
				runner.run(script)
				eq(runner.battles.back()["keeper_name"], "Keeper " + name, "selects the authored team")
	eq(runner.battles.size(), 50, "50 optional Voltara matches")


func test_rimefall_chapter_finishes_the_overflow_shelter_run() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(14)))
	runner.auto = true
	runner.state.player["map_id"] = "rimefall"
	runner.run(_script("rimefall", "west_shelter"))
	runner.run(_script("rimefall", "frost_hall"))
	runner.run(_script("rimefall", "high_pass_gate"))
	for id in ["winter_herd", "pass_mira", "pass_thorne"]:
		runner.run(_script("rimefall_high_pass", id))
	runner.run(_script("rimefall_high_pass", "ironhold_trail"))
	eq(runner.state.player["map_id"], "rimefall_high_pass", "the ore road waits for the shelter run")
	runner.run(_script("rimefall_high_pass", "shelter_basin_trail"))
	eq(runner.state.player["map_id"], "rimefall_shelter_basin", "the truce opens the basin")
	runner.run(_script("rimefall_shelter_basin", "winter_signal_watch"))
	eq(runner.battles.size(), 4, "the watch waits until the supplies and markers are in place")
	for id in ["winter_supplies", "winter_ice_team", "winter_cold_run", "winter_signal_watch", "captain_holt", "basin_exit"]:
		runner.run(_script("rimefall_shelter_basin", id))
	eq(runner.state.player["map_id"], "rimefall_high_pass", "the basin trail returns to the high pass")
	runner.run(_script("rimefall_high_pass", "ironhold_trail"))
	eq(runner.state.player["map_id"], "ironhold", "the new signal opens Ironhold")
	eq(runner.battles.size(), 9, "nine story battles, Captain Holt included, and no practice bouts")


func test_rimefall_practice_hosts_offer_forty_nine_optional_bouts() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(14)))
	runner.auto = true
	var boards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/practice_trials.json"))
	var names := {}
	for id in boards:
		if not id.begins_with("winter_"):
			continue
		var map_id := "rimefall_shelter_basin"
		if id in ["winter_market", "winter_tram"]:
			map_id = "rimefall"
		elif id == "winter_pass":
			map_id = "rimefall_high_pass"
		var script := _script(map_id, id)
		var groups: Array = boards[id]["groups"]
		for i in groups.size():
			var trainers: Array = groups[i]["trainers"]
			for j in trainers.size():
				var name: String = trainers[j]["name"]
				check(not names.has(name), "unique challenger " + name)
				names[name] = true
				runner.picks = [i, j]
				runner.run(script)
				eq(runner.battles.back()["keeper_name"], "Keeper " + name, "the roster selects the authored team")
	runner.run(_script("rimefall_high_pass", "pass_rook"))
	eq(runner.battles.size(), 49, "48 roster bouts plus Rook’s practice")


func test_ironhold_existing_recorder_progress_preserves_access() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(17)))
	runner.auto = true
	runner.flags()["ironhold_quill_cleared"] = true
	runner.flags()["ironhold_unit_cleared"] = true
	runner.run(_script("ironhold_foundry", "recorder"))
	eq(runner.battles.size(), 1, "existing Unit Seven progress leads directly to Ansel")


func test_ironhold_practice_hosts_offer_forty_nine_optional_bouts() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(18)))
	runner.auto = true
	runner.flags()["starter"] = true
	var hosts := {"hooks": "iron_fen", "warmers": "iron_celia", "ore": "iron_torin", "yard": "iron_moss"}
	var boards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/practice_trials.json"))
	var names := {}
	for id: String in boards:
		if not id.begins_with("iron_practice_"):
			continue
		var suffix := id.trim_prefix("iron_practice_")
		var script := _script("ironhold" if hosts.has(suffix) else "ironhold_foundry", hosts.get(suffix, id))
		var groups: Array = boards[id]["groups"]
		for i in groups.size():
			var trainers: Array = groups[i]["trainers"]
			for j in trainers.size():
				var name: String = trainers[j]["name"]
				check(not names.has(name), "unique challenger " + name)
				names[name] = true
				runner.picks = [i, j]
				runner.run(script)
				eq(runner.battles.back()["keeper_name"], "Keeper " + name, "the roster selects the authored team")
	eq(runner.battles.size(), 49, "all Ironhold practice matches are available")


func test_finale_extra_matches_are_optional_and_available_from_their_hosts() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(20)))
	runner.auto = true
	runner.flags()["starter"] = true
	runner.flags()["stillheart_evacuated"] = true
	var boards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/practice_trials.json"))
	var names := {}
	var council_count := 0
	var chapter_count := 0
	for id: String in boards:
		if not id.begins_with("finale_"):
			continue
		var host := id.trim_prefix("finale_")
		var map_id := "hollowmoor"
		if host.begins_with("citadel_"):
			map_id = "stillheart_citadel"
		elif host.begins_with("summit_"):
			map_id = "summit_sanctum"
		var script := _script(map_id, host)
		var groups: Array = boards[id]["groups"]
		var before := runner.battles.size()
		runner.picks = [groups.size()]
		runner.run(script)
		eq(runner.battles.size(), before, "the host lets the player leave")
		for i in groups.size():
			var trainers: Array = groups[i]["trainers"]
			for j in trainers.size():
				var name: String = trainers[j]["name"]
				check(not names.has(name), "unique finale challenger " + name)
				names[name] = true
				runner.picks = [i, j]
				runner.run(script)
				eq(runner.battles.back()["keeper_name"], "Keeper " + name, "the host selects the authored team")
		if map_id == "summit_sanctum":
			council_count += runner.battles.size() - before
		else:
			chapter_count += runner.battles.size() - before
	eq(chapter_count, 56, "Hollowmoor and Stillheart offer fifty-six optional bouts")
	eq(council_count, 30, "the Sanctum offers thirty optional bouts")


func test_heartspring_hunts_and_vault_atlas_gate() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(21)))
	runner.auto = true
	runner.state.party.add(Kin.create("cindrel", 80, Rng.new(21)))
	runner.state.player["map_id"] = "stillheart_citadel"
	var entrance := _script("stillheart_citadel", "heartspring_path")
	runner.run(entrance)
	eq(runner.state.player["map_id"], "stillheart_citadel", "the Heartspring waits for the credits")
	runner.flags()["wildkin_credits_seen"] = true
	runner.run(entrance)
	eq(runner.state.player["map_id"], "heartspring", "the Heartspring opens after the credits")
	var lumora := _script("heartspring", "lumora_pool")
	runner.battle_results = ["lost", "bonded", "bonded"]
	runner.run(lumora)
	check(not runner.flags().get("postgame_lumora_bonded", false), "Lumora can be retried after losing")
	runner.run(lumora)
	check(runner.state.atlas["lumora"]["bonded"], "bonding with Lumora records it in the Atlas")
	check(runner.autosave_requested, "bonding requests a save")
	runner.run(lumora)
	eq(runner.battles.size(), 2, "Lumora cannot be caught twice")
	var vault := _script("heartspring", "vault_stairs")
	for species in GameData.species:
		if species != "aeonhart":
			runner.state.atlas[species] = {"seen": 1, "bonded": species != "cindrel"}
	runner.run(vault)
	eq(runner.state.player["map_id"], "heartspring", "sighting an unbonded kin does not complete the Atlas")
	runner.state.atlas["cindrel"]["bonded"] = true
	runner.run(vault)
	eq(runner.state.player["map_id"], "origins_vault", "all other bonds unlock the Vault")
	runner.run(_script("origins_vault", "aeonhart_altar"))
	check(runner.state.atlas["aeonhart"]["bonded"], "Aeonhart can be bonded in the Vault")
	runner.run(_script("origins_vault", "vault_exit"))
	runner.run(_script("heartspring", "heartspring_exit"))
	eq(runner.state.player["map_id"], "stillheart_citadel", "both passages work in reverse")


func test_council_rematch_win_cooldown_is_saved_and_losses_can_retry() -> void:
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(22)))
	runner.auto = true
	runner.flags()["council_corwin_won"] = true
	var rematch := _script("summit_sanctum", "corwin")
	runner.run(rematch)
	eq(runner.battles.size(), 0, "rematches wait for the credits")
	runner.flags()["wildkin_credits_seen"] = true
	runner.picks = [1]
	runner.run(rematch)
	eq(runner.battles.size(), 0, "the player can decline")
	runner.battle_results = ["lost", "won"]
	runner.run(rematch)
	runner.run(rematch)
	eq(runner.battles.size(), 2, "a loss leaves the rematch open")
	check(runner.autosave_requested, "the rematch win and cooldown request a save")
	var coins := int(runner.state.player["coins"])
	runner.run(rematch)
	eq(runner.battles.size(), 2, "the same seat waits a week after a win")
	eq(int(runner.state.player["coins"]), coins, "the win reward cannot be farmed immediately")
	var loaded := StoryRunner.new(GameState.from_dict(runner.state.to_dict()))
	loaded.auto = true
	loaded.run(rematch)
	eq(loaded.battles.size(), 0, "the cooldown survives a save round trip")
	loaded.state.world["game_minutes"] += 7 * 1440
	loaded.run(rematch)
	eq(loaded.battles.size(), 1, "the rematch returns after a week")


func test_echo_arena_levels_and_rewards_survive_a_save_round_trip() -> void:
	var state := GameState.new_game("Ivy", Rng.new(23))
	var runner := StoryRunner.new(state)
	runner.auto = true
	var kin := Kin.create("solarvane", 83, Rng.new(24))
	kin.hp = 8
	state.party.add(kin)
	var party_before := state.party.to_dict()
	var bag_before := state.bag.to_dict()
	var npcs: Array = Overworld.load_map("voltara")["npcs"]
	var host: Dictionary = npcs.filter(func(n): return n["id"] == "echo_arena_host")[0]
	check(not StoryRunner.passes(runner.flags(), host), "the arena host waits until after the credits")
	runner.flags()["wildkin_credits_seen"] = true
	check(StoryRunner.passes(runner.flags(), host), "the arena host appears after the credits")
	var arena: Array = host["script"]
	runner.battle_results = ["won", "lost"]
	runner.run(arena)
	eq(runner.battles.size(), 2, "the first loss ends a run")
	eq(state.stats["echo_points"], 1, "a single win earns a point")
	runner.run(arena)
	eq(runner.battles.size(), 9, "a full run fights seven rounds")
	for config in runner.battles:
		eq(config["player_party"].members[0].level, 50, "player is normalized to level 50")
		eq(config["level_cap"], 50, "the arena prevents leveling")
		for foe in config["enemy_party"].members:
			eq(foe.level, 50, "opponent stays at level 50")
	eq(state.party.to_dict(), party_before, "the real party stays intact")
	eq(state.bag.to_dict(), bag_before, "the arena supplies are kept separate")
	eq(state.stats["echo_best_streak"], 7, "the longest run is recorded")
	eq(state.stats["echo_points"], 13, "a seven-win run includes the completion bonus")
	check(runner.autosave_requested, "a payout requests an autosave")
	var loaded := StoryRunner.new(GameState.from_dict(state.to_dict()))
	loaded.auto = true
	loaded.picks = [1, 2]
	loaded.run(arena)
	eq(loaded.state.bag.count("master_charm"), 1, "the exchange delivers a prize")
	eq(loaded.state.stats["echo_points"], 1, "the exchange deducts the cost")
	loaded.picks = [1, 2]
	loaded.run(arena)
	eq(loaded.state.bag.count("master_charm"), 1, "insufficient points block another purchase")


func test_faction_rematches_have_independent_cooldowns_and_leave_story_intact() -> void:
	var state := GameState.new_game("Ivy", Rng.new(31))
	var runner := StoryRunner.new(state)
	runner.auto = true
	var npcs: Array = Overworld.load_map("voltara")["npcs"]
	var host: Dictionary = npcs.filter(func(n): return n["id"] == "faction_rematch_host")[0]
	check(not StoryRunner.passes(runner.flags(), host), "the hall host is hidden before the credits")
	runner.flags()["wildkin_credits_seen"] = true
	check(StoryRunner.passes(runner.flags(), host), "the hall opens after the credits")
	var hall: Array = host["script"]
	var original_story := state.story.duplicate(true)
	runner.picks = [0, 1]
	runner.run(hall)
	eq(runner.battles.size(), 0, "the player can decline a rematch")
	runner.battle_results = ["lost"]
	runner.run(hall)
	check(state.world["respawn_timers"].is_empty(), "losing applies no cooldown")
	for option in 4:
		runner.picks = [option, 0]
		runner.run(hall)
		check(runner.autosave_requested, "each first win requests a save")
	eq(runner.battles.size(), 5, "each faction leader can be challenged")
	eq(state.story, original_story, "rematches leave story progression intact")
	eq(state.world["respawn_timers"].size(), 4, "each leader has a separate timer")
	eq(state.bag.count("swift_charm"), 1, "a victory pays the faction prize")
	var loaded := StoryRunner.new(GameState.from_dict(state.to_dict()))
	loaded.auto = true
	loaded.run(hall)
	eq(loaded.battles.size(), 0, "the cooldown persists across reload")
	loaded.state.world["game_minutes"] += 7 * 1440
	loaded.run(hall)
	eq(loaded.battles.size(), 1, "the leader returns after a week")
