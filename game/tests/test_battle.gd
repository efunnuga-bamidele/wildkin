extends "res://tests/test_case.gd"


func _kin(species: String, level: int, seed_value: int = 1) -> Kin:
	return Kin.create(species, level, Rng.new(seed_value))


func _engine(player: Array, enemy: Array, seed_value: int = 1, options: Dictionary = {}) -> BattleEngine:
	var eng := BattleEngine.new()
	eng.start(player, enemy, Rng.new(seed_value), options)
	return eng


func _types(events: Array) -> Array:
	return events.map(func(e): return e["type"])


func test_scorch_tick_and_atk_cut() -> void:
	var eng := _engine([_kin("cindrel", 30)], [_kin("sproutle", 30)])
	var k: Kin = eng.battlers[0].kin
	var atk: int = eng.battlers[0].eff_stat("atk")
	k.status = "scorch"
	eq(eng.battlers[0].eff_stat("atk"), int(floor(atk * 0.75)), "ATK x0.75")
	var hp := k.hp
	eng._end_of_turn()
	eq(k.hp, hp - int(floor(k.max_hp() / 12.0)), "lost 1/12")
	check(eng._flush().any(func(e): return e["type"] == "status_damage" and e["status"] == "scorch"), "event")


func test_blight_tick() -> void:
	var eng := _engine([_kin("cindrel", 30)], [_kin("sproutle", 30)])
	var k: Kin = eng.battlers[1].kin
	k.status = "blight"
	var hp := k.hp
	eng._end_of_turn()
	eq(k.hp, hp - int(floor(k.max_hp() / 8.0)), "lost 1/8")


func test_drowse_blocks_then_wakes() -> void:
	var eng := _engine([_kin("cindrel", 30)], [_kin("sproutle", 30)])
	var k: Kin = eng.battlers[0].kin
	k.status = "drowse"
	k.status_turns = 2
	eq(eng._can_act(0), false, "blocked turn 1")
	eq(eng._can_act(0), false, "blocked turn 2")
	eq(eng._can_act(0), true, "wakes and acts")
	eq(k.status, "", "status cleared")


func test_chill_thawed_by_ember_hit() -> void:
	var eng := _engine([_kin("cindrel", 30)], [_kin("sproutle", 30)])
	var foe: Kin = eng.battlers[1].kin
	foe.status = "chill"
	foe.status_turns = 4
	eng._flush()
	eng.battlers[0].kin.moves = [{"id": "spark_flick", "uses": 30}]
	eng.rng.force([0.0, 0.9, 0.5])  # hit, no crit, roll
	eng._use_move(0, 0)
	eq(foe.status, "", "thawed")
	check(eng._flush().any(func(e): return e.get("change", "") == "thawed"), "thaw event")


func test_chill_freezes_sometimes() -> void:
	var eng := _engine([_kin("cindrel", 30)], [_kin("sproutle", 30)])
	var k: Kin = eng.battlers[0].kin
	k.status = "chill"
	k.status_turns = 3
	eng.rng.force([0.1, 0.5])
	eq(eng._can_act(0), false, "frozen on 0.1 < 0.2")
	eq(eng._can_act(0), true, "acts on 0.5")


func test_daze_and_jolt() -> void:
	var eng := _engine([_kin("cindrel", 30)], [_kin("sproutle", 30)])
	var b: Battler = eng.battlers[0]
	var spd := b.order_speed()
	b.daze_turns = 3
	near(b.order_speed(), spd * 0.5, 0.0001, "daze halves order speed")
	eng.rng.force([0.1, 0.9])
	eq(eng._can_act(0), false, "daze lost turn")
	eq(eng._can_act(0), true, "daze acts")
	eng._end_of_turn()
	eng._end_of_turn()
	eng._end_of_turn()
	eq(b.daze_turns, 0, "daze lasts 3 turns")
	b.kin.status = "jolt"
	eq(b.eff_stat("spd"), int(floor(b.kin.stat("spd") * 0.5)), "jolt halves SPD")
	eng.rng.force([0.2])
	eq(eng._can_act(0), false, "jolt lost turn")


func test_guarded_halves_once() -> void:
	var eng := _engine([_kin("cindrel", 30)], [_kin("sproutle", 30)])
	var foe: Battler = eng.battlers[1]
	foe.guarded = true
	var idx := 0
	eng.battlers[0].kin.moves = [{"id": "spark_flick", "uses": 30}]
	eng.rng.force([0.0, 0.9, 1.0, 0.0, 0.9, 1.0])  # hit, no crit, max roll; twice
	var hp := foe.kin.hp
	eng._use_move(0, idx)
	var guarded_dmg := hp - foe.kin.hp
	eq(foe.guarded, false, "guard consumed")
	hp = foe.kin.hp
	eng._use_move(0, idx)
	var normal_dmg := hp - foe.kin.hp
	check(guarded_dmg > 0 and guarded_dmg < normal_dmg, "guarded %d < normal %d" % [guarded_dmg, normal_dmg])


func test_priority_beats_speed() -> void:
	var slow := _kin("sproutle", 30)
	slow.moves = [{"id": "quick_dart", "uses": 30}]
	var fast := _kin("cindrel", 30)
	var eng := _engine([slow], [fast])
	check(eng.battlers[1].order_speed() > eng.battlers[0].order_speed(), "enemy is faster")
	var order := eng._order([[0, {"type": "move", "index": 0}], [1, {"type": "move", "index": 0}]])
	eq(order[0][0], 0, "priority move first")
	slow.moves = [{"id": "vine_snap", "uses": 30}]
	order = eng._order([[0, {"type": "move", "index": 0}], [1, {"type": "move", "index": 0}]])
	eq(order[0][0], 1, "otherwise faster first")


func test_items_before_moves() -> void:
	var player := _kin("sproutle", 30)
	player.hp -= 20
	var eng := _engine([player], [_kin("cindrel", 30)])
	var events := eng.submit_action({"type": "item", "item": "salve"})
	var types := _types(events)
	check(types.find("item") >= 0 and types.find("item") < types.find("move"), "item before enemy move: %s" % [types])


func test_ai_tier1_picks_best() -> void:
	var me := _kin("cindrel", 30)
	me.moves = [{"id": "bump", "uses": 10}, {"id": "stoke", "uses": 10}, {"id": "flare_lash", "uses": 10}]
	var foe := _kin("sproutle", 30)
	var rng := Rng.new()
	rng.force([0.1])
	var act := AI.choose_action(AI.Tier.KEEPER, Battler.new(me), Battler.new(foe), [me], 0, "", rng)
	eq(act, {"type": "move", "index": 2}, "flare_lash: Ember vs Grove with kinship")


func test_ai_wild_only_uses_usable_moves() -> void:
	var me := _kin("cindrel", 30)
	me.moves = [{"id": "bump", "uses": 0}, {"id": "stoke", "uses": 5}]
	var rng := Rng.new(3)
	for i in 20:
		eq(AI.choose_action(AI.Tier.WILD, Battler.new(me), Battler.new(_kin("sproutle", 30)), [me], 0, "", rng)["index"], 1, "only usable")


func test_keeper_battle_blocks_bond_and_run() -> void:
	var eng := _engine([_kin("cindrel", 30)], [_kin("sproutle", 30)], 1, {"kind": "keeper", "ai_tier": 1})
	eq(eng.submit_action({"type": "item", "item": "heart_charm"})[0]["type"], "invalid", "no bonding")
	eq(eng.submit_action({"type": "run"})[0]["type"], "invalid", "no fleeing")
	eq(eng.turn, 1, "no turn consumed")


func _play_wild(seed_value: int) -> Array:
	var player := [_kin("cindrel", 40, 11), _kin("drizzlet", 20, 12)]
	var enemy := [_kin("sproutle", 8, 13)]
	var eng := BattleEngine.new()
	var log := eng.start(player, enemy, Rng.new(seed_value), {"kind": "wild", "share_xp": true})
	var guard := 0
	while eng.result == "" and guard < 50:
		log.append_array(eng.submit_action({"type": "move", "index": AI.usable_moves(eng.battlers[0].kin)[-1]}))
		guard += 1
	return log


func test_full_wild_battle_won() -> void:
	var log := _play_wild(2024)
	eq(log[-1], {"type": "end", "result": "won"}, "won")
	check(log.any(func(e): return e["type"] == "faint" and e["side"] == 1), "wild fainted")
	check(log.any(func(e): return e["type"] == "xp" and e["amount"] > 0), "xp awarded")


func test_same_seed_same_events() -> void:
	var a := _play_wild(77)
	var b := _play_wild(77)
	eq(JSON.stringify(a), JSON.stringify(b), "identical event lists")
	check(a == b, "arrays equal")
	check(a.size() > 5, "non-trivial battle")


func test_bonding_battle() -> void:
	var bag := Bag.new()
	bag.add("heart_charm", 1)
	var wild := _kin("snowlet", 12)
	var eng := _engine([_kin("cindrel", 20)], [wild], 5, {"kind": "wild", "bag": bag, "player_id": "p1"})
	var events := eng.submit_action({"type": "item", "item": "heart_charm"})
	eq(events[-1], {"type": "end", "result": "bonded"}, "bonded")
	eq(eng.bonded_kin, wild, "bonded kin exposed")
	eq(wild.original_keeper_id, "p1", "now owned")
	eq(bag.count("heart_charm"), 0, "charm consumed")


func test_lost_and_choose_next() -> void:
	var weak := [_kin("sproutle", 3, 1), _kin("sproutle", 3, 2)]
	var eng := _engine(weak, [_kin("cindrel", 60)], 9)
	var events := eng.submit_action({"type": "move", "index": 0})
	check(_types(events).has("choose_next"), "asked to choose next")
	eq(eng.submit_action({"type": "move", "index": 0})[0]["type"], "invalid", "must switch first")
	eng.submit_action({"type": "switch", "index": 1})
	events = eng.submit_action({"type": "move", "index": 0})
	eq(events[-1], {"type": "end", "result": "lost"}, "all worn out -> lost")


func test_flee_and_battle_end_status_clear() -> void:
	var player := _kin("cindrel", 30)
	player.status = "drowse"
	player.status_turns = 3
	var eng := _engine([player], [_kin("sproutle", 5)], 4)
	var events := eng.submit_action({"type": "run"})
	eq(events[-1], {"type": "end", "result": "fled"}, "faster kin flees")
	eq(player.status, "", "drowse clears at battle end")


func test_enemy_replacement_does_not_inherit_queued_move() -> void:
	for seed_value in range(1, 11):
		var player := _kin("cindrel", 50, seed_value)
		player.moves = [{"id": "wild_roar", "uses": 30}]
		var first := _kin("sproutle", 5, seed_value)
		first.moves = [{"id": "bump", "uses": 10}, {"id": "wild_roar", "uses": 10}]
		first.hp = 1
		var second := _kin("sproutle", 50, seed_value + 100)
		second.moves = [{"id": "bump", "uses": 10}]
		var eng := _engine([player], [first, second], seed_value, {"kind": "keeper", "ai_tier": 1})
		check(eng.battlers[0].order_speed() > eng.battlers[1].order_speed(), "player is faster")
		var events := eng.submit_action({"type": "move", "index": 0})
		var types := _types(events)
		var sw := types.find("switch")
		check(sw >= 0, "enemy replacement switched in (seed %d): %s" % [seed_value, types])
		for i in range(maxi(sw, 0), events.size()):
			check(not (events[i]["type"] == "move" and events[i]["side"] == 1),
				"no enemy move after replacement (seed %d)" % seed_value)
		eq(eng.result, "", "battle continues")
		events = eng.submit_action({"type": "move", "index": 0})
		check(not _types(events).has("invalid"), "next turn accepted (seed %d)" % seed_value)
		check(events.any(func(e): return e["type"] == "move" and e["side"] == 1), "replacement acts next turn")


func test_revived_kin_faint_is_reported_again() -> void:
	var a := _kin("cindrel", 30)
	var b := _kin("sproutle", 30)
	var eng := _engine([a, b], [_kin("sproutle", 5)])
	a.hp = 0
	eng._check_faints()
	check(eng._flush().any(func(e): return e["type"] == "faint"), "first faint announced")
	eng.submit_action({"type": "switch", "index": 1})
	eng._use_item(0, {"type": "item", "item": "revive_leaf", "target": 0})
	check(a.hp > 0, "revived")
	eng._switch(0, 0)
	eng._flush()
	a.hp = 0
	eng._check_faints()
	check(eng._flush().any(func(e): return e["type"] == "faint" and e["side"] == 0), "second faint announced")


func test_ambient_weather_returns_after_move_weather() -> void:
	var eng := _engine([_kin("cindrel", 30)], [_kin("sproutle", 30)], 1, {"weather": "sun"})
	eng._apply_effect(0, {"kind": "weather", "weather": "rain"}, 0)
	eq(eng.weather, "rain", "move weather replaces ambient")
	for i in BattleEngine.WEATHER_TURNS:
		eng._end_of_turn()
	eq(eng.weather, "sun", "ambient restored")
	eq(eng.weather_turns, -1, "ambient does not expire")
	for i in 10:
		eng._end_of_turn()
	eq(eng.weather, "sun", "ambient persists")
	var calm := _engine([_kin("cindrel", 30)], [_kin("sproutle", 30)])
	calm._apply_effect(0, {"kind": "weather", "weather": "rain"}, 0)
	for i in BattleEngine.WEATHER_TURNS:
		calm._end_of_turn()
	eq(calm.weather, "", "no ambient -> clear")


func test_daze_covers_three_turns_after_the_one_it_was_applied() -> void:
	var eng := _engine([_kin("cindrel", 30)], [_kin("sproutle", 30)])
	var b: Battler = eng.battlers[1]
	eng._apply_effect(0, {"kind": "daze"}, 0)
	eng._end_of_turn()
	eq(b.daze_turns, 3, "no tick on the turn it was applied")
	for expected in [2, 1, 0]:
		eng.turn += 1
		eng._end_of_turn()
		eq(b.daze_turns, expected, "tick on later turns")


func test_first_flee_attempt_counts() -> void:
	var player := _kin("sproutle", 5)
	var wild := _kin("cindrel", 50)
	var eng := _engine([player], [wild], 1, {})
	var spd: int = eng.battlers[0].eff_stat("spd")
	var wild_spd: int = eng.battlers[1].eff_stat("spd")
	var p0 := BattleMath.flee_chance(spd, wild_spd, 0)
	var p1 := BattleMath.flee_chance(spd, wild_spd, 1)
	check(p0 < p1 and p1 < 1.0, "attempts raise the chance")
	eng.rng.force([(p0 + p1) / 2.0])
	eng._run()
	check(eng._flush().any(func(e): return e["type"] == "flee" and e["success"]), "first attempt gets +30")
