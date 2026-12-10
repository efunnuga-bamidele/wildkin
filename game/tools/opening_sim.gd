## Opening-chapter balance model. Plays the real story scripts from a new game
## to Oren's Grove Sigil with each starter, fighting every required bout in the
## battle engine with a simple player policy, and records win rates per bout.
## Run it from the command line with tools/balance_sim.gd; tests/test_balance.gd
## gates the results.
##
## Player model: picks the strongest move (AI.best_move), sends out the next
## healthy kin, heals at the shrine before every bout, learns stronger moves,
## accepts evolutions, takes Nim's Pebbun and bonds a level-6 Pipwind on Fernway.
## Before each bout it fights `wild_per_route` wild battles from the route table.
## With `smart_lead` it leads with the kin that has the best matchup.
class_name OpeningSim
extends RefCounted

const Overworld := preload("res://scripts/overworld/overworld.gd")
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")
const STARTERS := ["cindrel", "drizzlet", "sproutle"]
const ROUTE := """
	parent farewell >brookhollow_town elder_maren:%d >fernway_path_1
	juno_battle order_scout fernway_nim >fernway_path_2 fernway_perrin acolyte_sela
	>willowmere_trail_a >willowmere_trail_b
	>mossgate_town gardener_wynn mossgate_sedge mossgate_toma >mossgate_greenhouse grove_fern
	>willowmere_trail_b >thornwood_gate thornwood_lever_west thornwood_lever_east thornwood_bloom_gate
	scout_ferris >thornwood_heart scout_ferris >mossgate_greenhouse warden_oren
"""
const WILD_TABLE := [["glimmerfin", 2, 6], ["pipwind", 2, 6], ["acornling", 2, 6], ["pebbun", 2, 6]]

var rng: Rng
var wild_per_route := 4
var smart_lead := false
var stats := {}         ## starter -> {bout label -> [wins, fights, summed top level]}
var current := ""
var reached_oren := {}  ## starter -> runs that earned the Grove Sigil


func run(seeds: int) -> void:
	GameData.load_all()
	for i in STARTERS.size():
		current = STARTERS[i]
		stats[current] = {}
		reached_oren[current] = 0
		for seed in seeds:
			_play(i, seed + 1)


## Win rate (0..1) for the first bout whose label starts with `keeper`.
func win_rate(starter: String, keeper: String) -> float:
	for label in stats[starter]:
		if label.begins_with(keeper):
			var row: Array = stats[starter][label]
			return float(row[0]) / row[1]
	return 0.0


func _play(starter_index: int, seed: int) -> void:
	rng = Rng.new(seed * 7919 + starter_index)
	var runner := StoryRunner.new(GameState.new_game("Sim", Rng.new(seed)))
	runner.auto = true
	runner.battle_hook = _fight.bind(runner)
	for action in (ROUTE % starter_index).replace("\n", " ").replace("\t", " ").split(" ", false):
		if not _step(runner, action):
			return
		if action == ">fernway_path_2" and runner.state.party.members.size() < 6:
			runner.state.party.add(Kin.create("pipwind", 6, rng))
	if runner.state.story["sigils"].has("grove"):
		reached_oren[current] += 1


## Returns false when the run is over (a required bout was lost).
func _step(runner: StoryRunner, action: String) -> bool:
	var map: Dictionary = Overworld.load_map(runner.state.player["map_id"])
	if action.begins_with(">"):
		runner.state.player["map_id"] = action.substr(1)
		return true
	var fields := action.split(":")
	runner.picks.clear()
	if fields.size() > 1:
		runner.picks.append(fields[1].to_int())
	var sites: Array = map.get("triggers", []) + map.get("npcs", []) + map.get("signs", [])
	var site: Array = sites.filter(func(s): return s.get("id") == fields[0])
	if site.is_empty():
		push_error("no site %s" % fields[0])
		return false
	var before: int = runner.battles.size()
	var here: String = runner.state.player["map_id"]
	runner.run(site[0].get("script", []))
	for i in range(before, runner.battles.size()):
		if runner.battles[i].get("_result", "won") != "won":
			# A loss the story recovers from (Juno sends you home) carries on;
			# walk back to where the bout was. Any other loss ends the run.
			if runner.state.player["map_id"] == here:
				return false
			runner.state.player["map_id"] = here
	return true


func _fight(config: Dictionary, runner: StoryRunner) -> String:
	var party: Party = config["player_party"]
	party.heal_all()
	for i in wild_per_route:
		_wild(party, int(config["level_cap"]))
	party.heal_all()
	var label := "%s (%s)" % [config["keeper_name"], ", ".join(
		config["enemy_party"].members.map(func(k): return "%s %d" % [k.species_id, k.level]))]
	if smart_lead:
		_choose_lead(party, config["enemy_party"].members[0])
	var result := _battle(party.members, config["enemy_party"].members, config, "keeper")
	var row: Array = stats[current].get_or_add(label, [0, 0, 0])
	row[1] += 1
	row[2] += party.members.reduce(func(m, k): return maxi(m, k.level), 0)
	if result == "won":
		row[0] += 1
	config["_result"] = result
	_grow(party)
	return result


func _choose_lead(party: Party, foe_kin: Kin) -> void:
	var foe := Battler.new(foe_kin)
	var best := 0
	var best_value := -INF
	for i in party.members.size():
		var me := Battler.new(party.members[i])
		var value := _matchup(me, foe) - _matchup(foe, me)
		if value > best_value:
			best_value = value
			best = i
	party.swap(0, best)


func _matchup(me: Battler, foe: Battler) -> float:
	var usable := AI.usable_moves(me.kin)
	if usable.is_empty():
		return 0.0
	var move := GameData.move(me.kin.moves[AI.best_move(me, foe, usable, "")]["id"])
	return BattleMath.compute_damage(me, foe, move, "")["damage"] / float(maxi(1, foe.kin.max_hp()))


func _wild(party: Party, cap: int) -> void:
	var row: Array = rng.pick(WILD_TABLE)
	var foe := Kin.create(row[0], rng.randi_range(row[1], row[2]), rng)
	_battle(party.members, [foe], {"ai_tier": AI.Tier.WILD, "level_cap": cap}, "wild")
	_grow(party)
	party.heal_all()


func _battle(mine: Array, theirs: Array, config: Dictionary, kind: String) -> String:
	var engine := BattleEngine.new()
	engine.start(mine, theirs, rng, {"kind": kind, "ai_tier": int(config.get("ai_tier", 1)),
		"level_cap": int(config.get("level_cap", 100)), "share_xp": true})
	for turn in 200:
		if engine.result != "":
			break
		if engine.awaiting_switch:
			engine.submit_action({"type": "switch", "index": AI.choose_replacement(0, mine)})
			continue
		var me: Battler = engine.battlers[0]
		var usable := AI.usable_moves(me.kin)
		var index := -1 if usable.is_empty() else AI.best_move(me, engine.battlers[1], usable, engine.weather)
		engine.submit_action({"type": "move", "index": index})
	return engine.result if engine.result != "" else "lost"


## Learn any stronger learnset move and evolve when ready, as a player would.
func _grow(party: Party) -> void:
	for kin in party.members:
		for entry in kin.species()["learnset"]:
			if int(entry[0]) > kin.level or kin.knows(entry[1]):
				continue
			var move: Dictionary = GameData.move(entry[1])
			if kin.moves.size() < Kin.MAX_MOVES:
				kin.add_move(entry[1])
				continue
			var weakest := 0
			for i in kin.moves.size():
				if _power(kin.moves[i]) < _power(kin.moves[weakest]):
					weakest = i
			if int(move.get("power", 0)) > _power(kin.moves[weakest]):
				Progression.replace_move(kin, weakest, entry[1])
		if Progression.can_evolve(kin):
			Progression.evolve(kin)


func _power(slot: Variant) -> int:
	var id: String = slot["id"] if slot is Dictionary else str(slot)
	var p: Variant = GameData.move(id).get("power", 0)
	return int(p) if p != null else 0


func report(seeds: int) -> void:
	print("Opening balance: %d runs per starter, %d wild battles before each bout, %s lead" % [seeds,
		wild_per_route, "matchup-picked" if smart_lead else "starter"])
	for starter in STARTERS:
		print("\n%s: reached the Grove Sigil in %d/%d runs" % [starter.capitalize(), reached_oren[starter], seeds])
		for label in stats[starter]:
			var row: Array = stats[starter][label]
			print("  %3d%%  %s  [%d/%d]  your top level %.1f" % [roundi(100.0 * row[0] / row[1]), label,
				row[0], row[1], float(row[2]) / row[1]])
