## Difficulty curve of the required campaign: replays the story route the
## campaign test follows, winning every bout, and records each required battle's
## enemy levels against the level cap at that moment.
## Run: "$G" --headless --path game -s tools/curve_report.gd
class_name CurveSim
extends RefCounted

const Overworld := preload("res://scripts/overworld/overworld.gd")
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")
const ROUTE := [
	"""		parent farewell >brookhollow_town elder_maren:1 >fernway_path_1
		juno_battle order_scout fernway_nim >fernway_path_2 fernway_perrin acolyte_sela
		>willowmere_trail_a >willowmere_trail_b
		>mossgate_town gardener_wynn mossgate_sedge mossgate_toma >mossgate_greenhouse grove_fern
		>mossgate_town >willowmere_trail_b >thornwood_gate
		thornwood_lever_west thornwood_lever_north thornwood_lever_north thornwood_lever_east thornwood_bloom_gate
		scout_ferris >thornwood_gate >willowmere_trail_b >mossgate_town >mossgate_greenhouse warden_oren
		>mossgate_town >willowmere_trail_b >willowmere_trail_a >fernway_path_2
		>brinecoast_meadow >brinecoast_road juno_road_battle >saltreach
	""",
	"""		rowan_ashby net_mender pier_watch pier_steps rowan_ashby:vanishing_glimmerfin
		acolyte_bram salt_dock_check headland_watch
		salt_rope_landing salt_false_lights salt_wren salt_signal_test harbour_return tide_hall >cinderpeak
	""",
	"""		foreman_tamsin miner_odo smith_lad mine_tunnel foreman_tamsin:silent_mine
		cinder_olen lower_mine_hatch cinder_shift_team cinder_cart_keeper cinder_relay_watch
		cinder_hoist_guard safety_bell cinder_grate_trial cinder_signal_crew captain_rusk mine_exit forge_hall >galewatch
		post_clerk letter_rack gale_porter courier_ridge_path juno_ridge_battle gale_lio_run gale_lumi_run gale_interceptor
		relay_mast gale_mast_test gale_relay_watch ridge_return gale_hall voltara_tram
	""",
	"""		tram_relay volt_hall auction_runner_pip freight_gate juno_freight_battle
		voltara_inspector voltara_carrier voltara_clearance freight_return
		auction_service_door auction_broker auction_cipher auction_silas auction_dais auction_exit
		auction_rowan:auction_ledger northbound_tram west_shelter frost_hall high_pass_gate juno_pass_battle
		winter_herd pass_mira pass_thorne shelter_basin_trail winter_supplies
		winter_ice_team winter_cold_run winter_signal_watch captain_holt basin_exit ironhold_trail
	""",
	"""		test_bell iron_hall foundry_depot juno_foundry_reveal forge_station service_shutter
		ironhold_floor_escort ironhold_pressure_check ironhold_signal_check captain_holt_foundry
		recorder recorder recorder depot_exit hollowmoor_road moor_relay
		moor_tess moor_reed moor_lark moor_harl moor_nyra citadel_causeway
		vent_gate citadel_orin citadel_tevi citadel_lee citadel_merrit citadel_alen citadel_juno
		wardstone_dais wardstone_dais wardstone_dais citadel_exit summit_path
	""",
	"""corwin isolde pell rhea_goldmantle maren sanctum_exit parent""",
]


## [{n, who, top, avg, cap}] for every required battle, in story order.
static func curve() -> Array:
	GameData.load_all()
	var runner := StoryRunner.new(GameState.new_game("Ivy", Rng.new(42)))
	runner.auto = true
	for leg in ROUTE:
		_follow(runner, leg)
	var rows := []
	for i in runner.battles.size():
		var c: Dictionary = runner.battles[i]
		var levels: Array = c["enemy_party"].members.map(func(k): return k.level)
		var total := 0
		for l in levels:
			total += l
		rows.append({"n": i + 1, "who": str(c.get("keeper_name", "wild")), "top": levels.max(),
			"avg": float(total) / levels.size(), "cap": int(c["level_cap"])})
	return rows


static func _follow(runner: StoryRunner, route: String) -> void:
	for action in route.replace("\n", " ").replace("\t", " ").split(" ", false):
		if action.begins_with(">"):
			runner.state.player["map_id"] = action.substr(1)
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
		var map := Overworld.load_map(runner.state.player["map_id"])
		for site in map.get("triggers", []) + map.get("npcs", []) + map.get("signs", []):
			if site.get("id") == fields[0]:
				runner.run(site.get("script", []))
				break
