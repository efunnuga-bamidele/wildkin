## Drives battle.tscn headless through its public handlers, animations off.
extends "res://tests/test_case.gd"

const BATTLE := preload("res://scenes/battle/battle.tscn")
const Demo := preload("res://scripts/debug/battle_demo.gd")
const MAX_STEPS := 4000

var _result: Dictionary = {}
var _finished_count := 0


func _open(cfg: Dictionary) -> Control:
	var ui: Control = BATTLE.instantiate()
	ui.battle_animations = false
	(Engine.get_main_loop() as SceneTree).root.add_child(ui)
	ui.finished.connect(func(r):
		_result = r
		_finished_count += 1)
	ui.setup(cfg)
	return ui


func _close(ui: Control) -> void:
	ui.get_parent().remove_child(ui)
	ui.free()


## Plays until finished. `turn` decides each command-menu action.
func _drive(ui: Control, turn: Callable) -> int:
	var steps := 0
	while _finished_count == 0 and steps < MAX_STEPS:
		steps += 1
		match ui.state:
			"message":
				ui.confirm()
			"command":
				turn.call(ui)
			"forced_kin":
				ui.choose_kin(ui.engine.parties[0].find(ui.engine.parties[0].filter(
					func(k): return not k.is_fainted())[0]))
			"learn":
				ui.choose_option(-1)
			_:
				failures.append("stuck in state " + ui.state)
				break
	return steps


func _fight(ui: Control) -> void:
	ui.open_fight()
	var kin: Kin = ui.engine.battlers[0].kin
	for i in kin.moves.size():
		if int(kin.moves[i]["uses"]) > 0 and BattleMath.is_damaging(GameData.move(kin.moves[i]["id"])):
			ui.choose_move(i)
			return
	ui.choose_move(0)


func test_wild_battle_plays_to_finished() -> void:
	var ui := _open(Demo.wild_config(3))
	eq(ui.state, "message", "intro waits on a message")
	_drive(ui, _fight)
	eq(_finished_count, 1, "finished emitted once")
	eq(_result.get("result", ""), "won", "player wins vs weaker wild kin")
	eq(ui.state, "done", "ui done")
	_close(ui)


func test_shared_experience_setting_excludes_benched_kin() -> void:
	var config := Demo.wild_config(3)
	config["share_xp"] = false
	var party: Party = config["player_party"]
	var foe := Party.new()
	foe.add(Kin.create("sproutle", 2, Rng.new(17)))
	config["enemy_party"] = foe
	var bench: Kin = party.members[1]
	var bench_xp := bench.xp
	var lead: Kin = party.members[0]
	var lead_xp := lead.xp
	var ui := _open(config)
	_drive(ui, _fight)
	eq(_result.get("result", ""), "won", "the lead wins the encounter")
	check(lead.xp > lead_xp, "the participating kin earns experience")
	eq(bench.xp, bench_xp, "the benched kin does not receive shared experience")
	_close(ui)


func test_fight_menu_shows_moves_and_back() -> void:
	var ui := _open(Demo.wild_config(3))
	while ui.state == "message":
		ui.confirm()
	eq(ui.state, "command", "command menu after intro")
	ui.open_fight()
	eq(ui.state, "fight", "fight menu open")
	eq(ui._msg.visible, false, "message text hidden behind the move list")
	ui.back()
	eq(ui.state, "command", "back to commands")
	eq(ui._msg.visible, true, "message text back with the command menu")
	ui.open_bag()
	eq(ui._msg.visible, false, "message text hidden behind the bag list")
	_close(ui)


func test_bonding_attempt_completes() -> void:
	var cfg := Demo.wild_config(5)
	cfg["bag"].add("heart_charm", 1)  # charm 999: always bonds
	var ui := _open(cfg)
	var throw := func(u: Control):
		u.open_bag()
		eq(u.state, "bag", "bag open")
		u.select_item("heart_charm")
	_drive(ui, throw)
	eq(_result.get("result", ""), "bonded", "bonded")
	check(_result.get("bonded") is Kin, "bonded kin returned")
	eq(cfg["bag"].count("heart_charm"), 0, "charm used")
	_close(ui)


func test_failed_charm_then_battle_continues() -> void:
	var cfg := Demo.wild_config(9)
	var ui := _open(cfg)
	var thrown := [false]
	var turn := func(u: Control):
		if not thrown[0]:
			thrown[0] = true
			u.engine.rng.force([0.99, 0.99, 0.99, 0.99, 0.99, 0.99, 0.99, 0.99])
			u.open_bag()
			u.select_item("bond_charm")
		else:
			_fight(u)
	_drive(ui, turn)
	eq(cfg["bag"].count("bond_charm"), 4, "one charm used")
	check(_result.get("result", "") in ["won", "lost", "bonded"], "battle ended: %s" % _result)
	_close(ui)


func test_keeper_battle_two_enemies_completes() -> void:
	var cfg := Demo.keeper_config(11)
	var ui := _open(cfg)
	_drive(ui, _fight)
	eq(_finished_count, 1, "finished")
	check(_result.get("result", "") in ["won", "lost"], "keeper result: %s" % _result)
	eq(cfg["enemy_party"].members.size(), 2, "two enemy kin")
	_close(ui)


func test_run_is_refused_in_keeper_battle() -> void:
	var ui := _open(Demo.keeper_config(11))
	while ui.state == "message":
		ui.confirm()
	ui.run_away()
	eq(ui.state, "message", "refusal message shown")
	while ui.state == "message":
		ui.confirm()
	eq(ui.state, "command", "back to commands")
	eq(ui.engine.result, "", "battle still on")
	_close(ui)
