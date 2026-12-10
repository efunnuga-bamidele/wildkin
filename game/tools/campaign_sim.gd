## Whole-campaign balance model: the opening model (opening_sim.gd) played over
## every required battle to the credits (the route in curve_sim.gd).
##
## Player model on top of the opening one: before each bout it fights
## `wild_per_route` wild kin a few levels under the level cap, and at every new
## Sigil it bonds one kin of an element it lacks, a little under the cap, until
## the party is full. A lost bout is retried after more training, like a player
## who goes back to grind; running out of retries ends the run. A loss the story
## recovers from by moving the player (Juno's first battle) carries on.
class_name CampaignSim
extends OpeningSim

var retries := 1
var reached_credits := {}
var lost_at := {}       ## starter -> {label -> runs that ended there}
var _pool: Array = []   ## [species_id, element] that can be bonded


func run(seeds: int) -> void:
	GameData.load_all()
	_pool = []
	for id in GameData.species:
		var sp: Dictionary = GameData.species[id]
		if str(sp.get("rarity", "")) in ["common", "uncommon"] and sp.get("evolves_from") == null:
			_pool.append([id, str(sp["element"])])
	for i in STARTERS.size():
		current = STARTERS[i]
		stats[current] = {}
		reached_oren[current] = 0
		reached_credits[current] = 0
		lost_at[current] = {}
		for seed in seeds:
			_play(i, seed + 1)


func _play(starter_index: int, seed: int) -> void:
	rng = Rng.new(seed * 7919 + starter_index)
	var runner := StoryRunner.new(GameState.new_game("Sim", Rng.new(seed)))
	runner.auto = true
	runner.battle_hook = _fight.bind(runner)
	var sigils := 0
	for leg in CurveSim.ROUTE:
		for action in str(leg).replace("elder_maren:1", "elder_maren:%d" % starter_index).replace("\n", " ").replace("\t", " ").split(" ", false):
			if not _step(runner, action):
				return
			if action == ">fernway_path_2" and runner.state.party.members.size() < 6:
				runner.state.party.add(Kin.create("pipwind", 6, rng))
			if runner.state.story["sigils"].size() > sigils:
				sigils = runner.state.story["sigils"].size()
				_bond_new_element(runner.state.party, runner.state.level_cap())
	if runner.flags().get("wildkin_credits_seen", false):
		reached_credits[current] += 1
	if runner.state.story["sigils"].has("grove"):
		reached_oren[current] += 1


func _bond_new_element(party: Party, cap: int) -> void:
	if party.members.size() >= Party.MAX_PARTY:
		return
	var have: Array = party.members.map(func(k): return k.element())
	var options: Array = _pool.filter(func(p): return not have.has(p[1]))
	if options.is_empty():
		return
	var pick: Array = rng.pick(options)
	var kin := Kin.create(pick[0], maxi(5, cap - 6), rng)
	_grow(party)
	party.add(kin)
	_grow(party)


func _step(runner: StoryRunner, action: String) -> bool:
	if action.begins_with(">"):
		runner.state.player["map_id"] = action.substr(1)
		return true
	var fields := action.split(":")
	var pick := -1
	if fields.size() > 1:
		if fields[1].is_valid_int():
			pick = fields[1].to_int()
		else:
			var mystery := GameData.mystery(fields[1])
			pick = mystery["options"].find(mystery["answer"])
	var map: Dictionary = Overworld.load_map(runner.state.player["map_id"])
	var sites: Array = map.get("triggers", []) + map.get("npcs", []) + map.get("signs", [])
	var site: Array = sites.filter(func(s): return s.get("id") == fields[0])
	if site.is_empty():
		push_error("no site %s" % fields[0])
		return false
	var here: String = runner.state.player["map_id"]
	for attempt in retries + 1:
		runner.picks.clear()
		if pick >= 0:
			runner.picks.append(pick)
		var before: int = runner.battles.size()
		runner.run(site[0].get("script", []))
		var lost := false
		for i in range(before, runner.battles.size()):
			if runner.battles[i].get("_result", "won") != "won":
				lost = true
				_note_loss(runner.battles[i])
		if runner.state.player["map_id"] != here and lost:
			# The story recovered from the loss by moving the player (Juno's
			# first battle sends you home): walk back and carry on.
			runner.state.player["map_id"] = here
			return true
		if not lost:
			return true
		var p: Party = runner.state.party
		for i in wild_per_route * 2:
			_wild(p, runner.state.level_cap())
	return false


func _note_loss(config: Dictionary) -> void:
	var label: String = str(config["keeper_name"])
	lost_at[current][label] = int(lost_at[current].get(label, 0)) + 1


## Wild training near the cap: random bondable kin 2 to 5 levels under it.
func _wild(party: Party, cap: int) -> void:
	var row: Array = rng.pick(_pool)
	var foe := Kin.create(row[0], maxi(2, cap - rng.randi_range(2, 5)), rng)
	_battle(party.members, [foe], {"ai_tier": AI.Tier.WILD, "level_cap": cap}, "wild")
	_grow(party)
	party.heal_all()


func report(seeds: int) -> void:
	print("Campaign balance: %d runs per starter, %d wild battles before each bout, %d retry" % [seeds, wild_per_route, retries])
	for starter in STARTERS:
		print("\n%s: reached the credits in %d/%d runs" % [starter.capitalize(), reached_credits[starter], seeds])
		var worst: Array = []
		for label in stats[starter]:
			var row: Array = stats[starter][label]
			worst.append([float(row[0]) / row[1], label, row])
		worst.sort_custom(func(a, b): return a[0] < b[0])
		for w in worst.slice(0, 8):
			print("  %3d%%  %s  [%d/%d]  your top level %.1f" % [roundi(100.0 * w[0]), w[1], w[2][0], w[2][1], float(w[2][2]) / w[2][1]])
		print("  runs ended at: %s" % str(lost_at[starter]))
