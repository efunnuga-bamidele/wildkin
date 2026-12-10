## Runs the small story scripts that maps attach to NPCs ("script") and to
## trigger areas ("triggers"). A script is an array of steps; each step is a
## dict with "do" and may carry "requires"/"unless" flag conditions.
##
## Conditions are flag names ("starter") or "flag=value" ("starter=drizzlet").
## Values in steps that start with "$" read a flag ("$juno_starter").
##
## Steps:
##   say       {text: String|Array, portrait}
##   choice    {text, portrait, max_party_size?, options: [{label, kin?, about?, flag?, value?, steps?}]}
##             an option with "kin" (a species id) and "about" (one line) shows
##             that kin's art, name and type while it is focused
##   cases     {cases: [{requires?, unless?, steps}]}  runs the first case that passes
##   set_flag  {flag, value?}            value defaults to true
##   give_item {item, amount?}
##   give_coins {amount}
##   give_kin  {species, level, nickname?: bool}
##   heal_party {}
##   battle    {keeper_name, portrait, party: [[species, level]], ai_tier, background,
##              won?: steps, lost?: steps}
##   trial_board {id}                  offers the optional bouts at a local club
##   wild_battle {species, level, background, bonded?: steps, otherwise?: steps}
##   fish {catches, background}       casts with a rod and starts a wild encounter
##   atlas_gate {exclude, open: steps} checks bonded species before running open
##   weekly_rematch {id, party}         reopens seven in-game days after a win
##   faction_rematches {challengers}   offers postgame battles with faction leaders
##   echo_arena {bouts, rewards}       seven level-50 rounds and a prize exchange
##   credits {}                        unlocks postgame after the credits return
##   keeper_battle {id, background?, won?: steps, lost?: steps}
##                 battles keepers.json[id]: intro, battle, and on a win the defeat
##                 line, the prize and an entry in story.beaten_keepers. Does
##                 nothing (no branch either) once that keeper is beaten.
##   award_sigil {id}                    adds id to story.sigils once (raises the level cap)
##   council_run {ids: [...], background?, won?: steps, lost?: steps}
##                 keepers.json battles back to back with no healing between;
##                 stops at the first loss. Beaten keepers are fought again.
##   start_mystery {mystery}             mysteries.json[mystery]; sets mystery_<id>_started
##                 and announces it once
##   add_clue  {mystery, clue}           sets clue_<clue> and shows the clue's text once
##   deduce    {mystery, portrait?}      asks the mystery's question until it is answered
##                 right (reward + mystery_<id>_solved) or the player picks
##                 "Not yet"; a wrong answer shows the hint. Does nothing once
##                 solved. In auto mode it stops when `picks` runs out.
##   move_npc  {npc, to: [x, y]}         source pixels
##   hide_npc  {npc}
##   push_player {by: [dx, dy]}          source pixels
##   warp      {map, entry}              ends the script (the map is replaced)
##   start_quest {quest}                 quests.json[quest]; sets quest_<id>_started and announces it once
##   complete_quest {quest}              sets quest_<id>_done and announces it once
##   take_item {item, amount?, have?: steps, lack?: steps}
##                 removes the items and runs have, or runs lack if there are too few
##   party_check {element, yes?: steps, no?: steps}  a party kin of that element?
##   visited   {maps, yes?: steps, no?: steps}       has the player been to every map?
##   arcade    {}                       opens the Voltara Arcade (nothing in auto mode)
##   contest   {}                       a Kin Contest: pick a quality, rank and kin
##   circle    {ids, prize}             the postgame Circle: the keepers back to back
##                                      with no healing, weekly, 5 levels higher
##                                      per clear up to 90
##   daily_visitor {visitors: [{name, lines, gift: {item, amount}}]}
##                 today's visitor (by the real-time day) says hello and gives
##                 their gift once per day
##
## In auto mode (tests) nothing waits on UI: choices come from `picks`,
## battles end with `battle_results` in order (then `battle_result`), and
## lines and battle configs are logged.
extends RefCounted

const DEFAULT_BACKGROUND := "bg_grass_day"

var state: GameState
var host: Node = null    ## the overworld, for NPC and player steps; may be null
var router: Node = null  ## the Router autoload; unused in auto mode
var rng: Rng
var auto := false
var autosave_requested := false
var picks: Array = []        ## auto: option index for each choice step, in order
var nickname := ""           ## auto: the answer to nickname prompts
var battle_result := "won"   ## auto: how battles end once battle_results runs out
var battle_results: Array = []  ## auto: how each battle ends, in order
var said: Array = []         ## auto: [portrait, line] for every line shown
var offered: Array = []      ## auto: the options of every choice shown
var battles: Array = []      ## auto: every battle config started
var battle_hook := Callable()  ## auto: if set, plays each battle config and returns its result
var _stopped := false


func _init(p_state: GameState, p_rng: Rng = null) -> void:
	state = p_state
	rng = p_rng if p_rng != null else Rng.new(Time.get_ticks_usec())


## True when `entry`'s "requires" all hold and none of its "unless" do.
static func passes(flags: Dictionary, entry: Dictionary) -> bool:
	for c in entry.get("requires", []):
		if not _holds(flags, str(c)):
			return false
	for c in entry.get("unless", []):
		if _holds(flags, str(c)):
			return false
	return true


static func _holds(flags: Dictionary, cond: String) -> bool:
	var eq := cond.find("=")
	if eq < 0:
		# Flags may hold strings (e.g. starter = "cindrel"); any truthy value holds.
		var v = flags.get(cond, false)
		return true if v else false
	return str(flags.get(cond.left(eq), "")) == cond.substr(eq + 1)


func flags() -> Dictionary:
	return state.story["flags"]


func run(steps: Array) -> void:
	_stopped = false
	autosave_requested = false
	await _run(steps)


func _run(steps: Array) -> void:
	for step in steps:
		if _stopped:
			return
		if passes(flags(), step):
			await _step(step)


func _step(s: Dictionary) -> void:
	match str(s["do"]):
		"say":
			var text: Variant = s["text"]
			await _say(text if text is Array else [text], s.get("portrait", ""))
		"choice":
			if state.party.members.size() > int(s.get("max_party_size", Party.MAX_PARTY)):
				return
			var opts: Array = s["options"].map(_option_view)
			var idx := await _choose(str(s.get("text", "")), opts, s.get("portrait", ""))
			var opt: Dictionary = s["options"][idx]
			if opt.has("flag"):
				flags()[opt["flag"]] = _val(opt.get("value", true))
			await _run(opt.get("steps", []))
		"cases":
			for c in s["cases"]:
				if passes(flags(), c):
					await _run(c.get("steps", []))
					break
		"set_flag":
			flags()[s["flag"]] = _val(s.get("value", true))
		"start_quest":
			var started := "quest_%s_started" % s["quest"]
			if not flags().get(started, false):
				flags()[started] = true
				autosave_requested = true
				await _say(["New side quest: %s." % GameData.quest(str(s["quest"]))["title"]], "")
		"complete_quest":
			var done := "quest_%s_done" % s["quest"]
			if not flags().get(done, false):
				flags()["quest_%s_started" % s["quest"]] = true
				flags()[done] = true
				autosave_requested = true
				await _say(["Side quest complete: %s." % GameData.quest(str(s["quest"]))["title"]], "")
		"take_item":
			var item := str(s["item"])
			var amount := int(s.get("amount", 1))
			if state.bag.count(item) >= amount:
				state.bag.remove(item, amount)
				autosave_requested = true
				await _run(s.get("have", []))
			else:
				await _run(s.get("lack", []))
		"arcade":
			if not auto and router:
				await router.open_arcade()
			autosave_requested = true
		"daily_visitor":
			await _daily_visitor(s)
		"contest":
			await _contest()
		"visited":
			var ok := state.has_visited(s["maps"])
			await _run(s.get("yes", []) if ok else s.get("no", []))
		"party_check":
			var element := str(s["element"])
			var found := state.party.members.any(func(k): return GameData.species_data(k.species_id)["element"] == element)
			await _run(s.get("yes", []) if found else s.get("no", []))
		"give_item":
			await _give_item(str(s["item"]), int(s.get("amount", 1)))
			autosave_requested = autosave_requested or bool(s.get("save", false))
		"give_coins":
			await _give_coins(int(s["amount"]))
		"give_kin":
			await _give_kin(s)
		"heal_party":
			state.party.heal_all()
		"battle":
			await _battle(s)
		"credits":
			if not auto and router:
				await router.show_credits()
			state.player["champion"] = true
			flags()["wildkin_credits_seen"] = true
			autosave_requested = true
		"trial_board":
			await _trial_board(str(s["id"]))
		"wild_battle":
			await _wild_battle(s)
		"fish":
			await _fish(s)
		"frostbridge":
			if not state.can_use_frostbridge():
				await _say(["The pool is too deep to cross. Bring the Frost Sigil and a Frost kin."], "")
			elif await _choose("Freeze a path over the pool?", ["Freeze the crossing", "Leave"], "") == 0:
				flags()[s["flag"]] = true
				autosave_requested = true
				await _say(["Ice spreads across the pool. The crossing is solid."], "")
		"ironkey":
			if not state.story["sigils"].has("iron"):
				await _say(["An Accord lock seals the cabinet. The Iron Sigil fits its keyway."], "")
			elif await _choose("Open the Accord lock with Ironkey?", ["Open cabinet", "Leave"], "") == 0:
				await _run(s["open"])
		"wait_for_dusk":
			var minutes := int(state.world["game_minutes"])
			if Encounters.is_night(minutes):
				await _say(["It is already dark enough to follow the old markings."], "")
			elif await _choose("Rest here until dusk?", ["Wait until dusk", "Leave"], "") == 0:
				state.world["game_minutes"] = minutes - posmod(minutes, 1440) + 20 * 60
				autosave_requested = true
		"nightsight":
			if state.can_use_nightsight():
				await _run(s["discover"])
		"tidewalk":
			var partner := state.tidewalk_partner()
			if partner == null:
				await _say(["You need the Tide Sigil and a Tide or Frost kin to cross here."], "")
			elif await _choose("Ride with %s across the shallows?" % partner.display_name(), ["Cross", "Stay here"], "") == 0:
				if host:
					await host.ride_tidewalk(partner, s["route"])
				autosave_requested = true
		"atlas_gate":
			await _atlas_gate(s)
		"weekly_rematch":
			await _weekly_rematch(s)
		"faction_rematches":
			await _faction_rematches(s)
		"echo_arena":
			await _echo_arena(s)
		"keeper_battle":
			var id := str(s["id"])
			if not beaten_keepers().has(id):
				var won := await _keeper_fight(id, s.get("background", ""))
				await _run(s.get("won" if won else "lost", []))
		"award_sigil":
			var sigils: Array = state.story["sigils"]
			if not sigils.has(str(s["id"])):
				sigils.append(str(s["id"]))
		"circle":
			await _circle(s)
		"council_run":
			var all_won := true
			for id in s["ids"]:
				if not await _keeper_fight(str(id), s.get("background", "")):
					all_won = false
					break
			await _run(s.get("won" if all_won else "lost", []))
		"start_mystery":
			var id := str(s["mystery"])
			var flag := "mystery_%s_started" % id
			if not flags().get(flag, false):
				flags()[flag] = true
				_event_music("mystery")
				await _say(["New mystery in your Journal: %s." % GameData.mystery(id)["title"]], "")
				_event_music("")
		"add_clue":
			await _add_clue(str(s["mystery"]), str(s["clue"]))
		"deduce":
			await _deduce(str(s["mystery"]), str(s.get("portrait", "")))
		"move_npc":
			if host:
				await host.move_npc(str(s["npc"]), Vector2(s["to"][0], s["to"][1]), auto)
		"hide_npc":
			if host:
				host.hide_npc(str(s["npc"]))
		"push_player":
			if host:
				host.push_player(Vector2(s["by"][0], s["by"][1]))
		"warp":
			_stopped = true
			if auto or router == null:
				state.player["map_id"] = str(s["map"])
			else:
				# Not awaited: the scene change frees the overworld running this script.
				router.go_to_map(str(s["map"]), str(s.get("entry", "")))
		_:
			push_error("unknown story step: %s" % s["do"])


func _give_kin(s: Dictionary) -> void:
	var species := str(_val(s["species"]))
	var kin := Kin.create(species, int(s["level"]), rng)
	kin.met_location = state.player.get("map_id", "")
	kin.original_keeper_id = str(state.player.get("name", ""))
	state.party.add(kin)
	var entry: Dictionary = state.atlas.get(species, {"seen": 0, "bonded": false,
		"first_seen": int(Time.get_unix_time_from_system())})
	entry["seen"] = maxi(1, int(entry["seen"]))
	entry["bonded"] = true
	state.atlas[species] = entry
	autosave_requested = true
	await _say(["%s joined your party!" % kin.display_name()], "")
	if s.get("nickname", false):
		var nick := nickname
		if not auto and router != null:
			nick = await router.ask_text("Give %s a nickname? Leave it empty to skip." % kin.display_name())
		kin.nickname = nick.strip_edges().left(12)


func _give_item(id: String, n: int) -> void:
	state.bag.add(id, n)
	var item_name: String = GameData.item(id)["name"]
	await _say(["You received %d %s%s." % [n, item_name, "s" if n > 1 else ""]], "")


func _give_coins(n: int) -> void:
	state.player["coins"] = int(state.player["coins"]) + n
	await _say(["You received %d coins." % n], "")


func beaten_keepers() -> Array:
	return state.story.get_or_add("beaten_keepers", [])


func _battle(s: Dictionary) -> void:
	var result := await _fight(str(s.get("keeper_name", "")), str(s.get("portrait", "")), s["party"],
		int(s.get("ai_tier", 1)), str(s.get("background", DEFAULT_BACKGROUND)))
	await _run(s.get("won" if result == "won" else "lost", []))


func _trial_board(id: String) -> void:
	GameData.load_all()
	var board: Dictionary = GameData.practice_trials[id]
	var groups: Array = board["groups"]
	var group_names: Array = groups.map(func(group): return group["label"])
	group_names.append("Leave")
	var group_index := await _choose("%s: Who would you like to practise with?" % board["host"], group_names, "")
	if group_index >= groups.size():
		return

	var trainers: Array = groups[group_index]["trainers"]
	var names := []
	for trainer in trainers:
		var complete: bool = flags().get(GameData.practice_win_flag(id, trainer["id"]), false)
		names.append(trainer["name"] + ("  ✓" if complete else ""))
	names.append("Leave")
	var index := await _choose("Choose an optional match.", names, "")
	if index >= trainers.size():
		return
	var trainer: Dictionary = trainers[index]
	var completion := GameData.practice_win_flag(id, trainer["id"])
	if flags().get(completion, false):
		await _say(["%s: Good match earlier. I’ll be cheering for you on the trail." % trainer["name"]], "")
		return

	await _say(["%s: %s" % [trainer["name"], trainer["intro"]]], "")
	if await _fight("Keeper " + trainer["name"], "", trainer["party"], 1, board["background"]) == "won":
		flags()[completion] = true
		await _give_coins(30 * int(trainer["party"].back()[1]))
		autosave_requested = true
	else:
		state.party.heal_all()
		await _say(["The practice host treats your kin. Try again whenever you’re ready."], "")


func _atlas_gate(step: Dictionary) -> void:
	GameData.load_all()
	var missing := 0
	for species in GameData.species:
		if species != step.get("exclude", "") and not state.atlas.get(species, {}).get("bonded", false):
			missing += 1
	if missing > 0:
		await _say(["The Vault opens when the Atlas records a bond with every other kin. Remaining: %d." % missing], "")
		return
	await _run(step.get("open", []))


func _faction_rematches(step: Dictionary) -> void:
	var challengers: Array = step["challengers"]
	var options: Array = []
	for challenger in challengers:
		options.append(str(GameData.keeper(str(challenger["id"]))["name"]))
	options.append("Leave")
	var pick := await _choose("Battle Hall  •  Which former rival would you like to face?",
		options, str(step.get("portrait", "")))
	if pick < challengers.size():
		await _weekly_rematch(challengers[pick], "faction")


func _contest() -> void:
	var cats: Array = Contest.CATEGORIES.keys()
	var c := await _choose("Which quality will you show?", cats.map(func(k): return Contest.CATEGORIES[k]) + ["Leave"], "")
	if c >= cats.size():
		return
	var ranks := Contest.open_ranks(flags())
	var r := await _choose("Which rank?", ranks.map(func(k): return Contest.RANKS[k][0]), "")
	var rank: String = ranks[r]
	var names: Array = state.party.members.map(func(k): return "%s  Lv %d" % [k.display_name(), k.level])
	var k := await _choose("Who will compete?", names, "")
	var kin: Kin = state.party.members[k]
	var category: String = cats[c]
	var rows := Contest.judge(kin, category, rank, rng)
	var lines := ["The judges score the %s %s contest:" % [Contest.RANKS[rank][0], Contest.CATEGORIES[category]]]
	for i in rows.size():
		lines.append("%d. %s  (%d)" % [i + 1, rows[i][0], rows[i][1]])
	await _say(["\n".join(lines)], "")
	if not rows[0][2]:
		await _say(["Not this time. Training raises a kin's qualities. Try again!"], "")
		return
	var flag := "contest_%s_%s" % [category, rank]
	var first: bool = not flags().get(flag, false)
	flags()[flag] = true
	if Contest.all_won(flags(), "great"):
		flags()["contest_great_all"] = true
	autosave_requested = true
	await _say(["%s wins the %s contest!" % [kin.display_name(), Contest.CATEGORIES[category]]], "")
	if first:
		var prize: Array = Contest.RANKS[rank]
		await _give_prize({"coins": int(prize[3]), "items": {str(prize[4]): 1}})


const CIRCLE_MAX_LEVEL := 90


## Levels the Circle adds after `clears` wins: 5 per clear, until the strongest
## kin reaches CIRCLE_MAX_LEVEL.
static func circle_bonus(clears: int, top_level: int) -> int:
	return clampi(clears * 5, 0, maxi(0, CIRCLE_MAX_LEVEL - top_level))


func _circle(step: Dictionary) -> void:
	var timers: Dictionary = state.world.get_or_add("respawn_timers", {})
	var now := int(state.world.get("game_minutes", 0))
	if now < int(timers.get("circle", 0)):
		var days := ceili(float(int(timers["circle"]) - now) / 1440.0)
		await _say(["The Circle gathers again in %d in-game day(s)." % days], "")
		return
	if state.party.first_healthy_index() < 0:
		await _say(["Bring a healthy party. The Circle allows no healing between battles."], "")
		return
	var clears := int(state.world.get("circle_clears", 0))
	var ids: Array = step["ids"]
	var top := 0
	for id in ids:
		for row in GameData.keeper(str(id))["party"]:
			top = maxi(top, int(row[1]))
	var bonus := circle_bonus(clears, top)
	var title := "The Circle" + ("" if clears == 0 else "  •  Round %d (+%d levels)" % [clears + 1, bonus])
	if await _choose("%s  •  Four battles, no healing between. Items are allowed. Begin?" % title, ["Begin", "Later"], "") != 0:
		return
	var lock := state.lock_reason
	for id in ids:
		var k := GameData.keeper(str(id))
		var portrait := str(k.get("portrait", ""))
		await _say([str(k["intro"])], portrait)
		var party: Array = k["party"].map(func(row): return [row[0], mini(CIRCLE_MAX_LEVEL, int(row[1]) + bonus)])
		if await _fight("%s %s" % [k["class"], k["name"]], portrait, party, int(k["ai_tier"]), str(k["background"])) != "won":
			state.lock_reason = lock
			await _say(["The Circle ends here this time. Rest, and come back when you're ready."], "")
			return
		await _say([str(k["defeat"])], portrait)
	state.lock_reason = lock
	state.world["circle_clears"] = clears + 1
	timers["circle"] = int(state.world.get("game_minutes", 0)) + 7 * 1440
	flags()["circle_won"] = true
	await _say(["You stand alone in the Circle. The Sanctum bells ring out across Aldermere."], "")
	await _give_prize(step.get("prize", {}))
	autosave_requested = true


## The real-time day number, for the daily visitor. Tests set it.
var today := -1


func _daily_visitor(step: Dictionary) -> void:
	var day := today if today >= 0 else int(Time.get_unix_time_from_system() / 86400.0)
	var visitors: Array = step["visitors"]
	var v: Dictionary = visitors[posmod(day, visitors.size())]
	await _say(v["lines"], str(v.get("portrait", "")))
	if int(state.world.get("daily_visitor_day", -1)) == day:
		await _say(["%s: Come back tomorrow, someone else will be passing through." % v["name"]], "")
		return
	state.world["daily_visitor_day"] = day
	var gift: Dictionary = v["gift"]
	await _give_item(str(gift["item"]), int(gift.get("amount", 1)))
	autosave_requested = true


func _weekly_rematch(step: Dictionary, group: String = "council") -> void:
	var id := str(step["id"])
	var timer_key := "%s_rematch_%s" % [group, id]
	var timers: Dictionary = state.world.get_or_add("respawn_timers", {})
	var now := int(state.world.get("game_minutes", 0))
	if now < int(timers.get(timer_key, 0)):
		var minutes_left := int(timers[timer_key]) - now
		var days := ceili(float(minutes_left) / 1440.0)
		await _say(["This rematch returns in %d in-game day(s)." % days], "")
		return
	var keeper := GameData.keeper(id)
	var name := str(keeper["name"])
	var portrait := str(keeper.get("portrait", ""))
	if state.party.first_healthy_index() < 0 and not auto:
		await _say(["Bring a healthy kin partner to enter the hall."], "")
		return
	var title := "Council" if group == "council" else "Battle Hall"
	if await _choose("%s  •  Challenge %s to a rematch?" % [title, name], ["Rematch", "Later"], portrait) != 0:
		return
	if step.has("intro"):
		await _say([str(step["intro"])], portrait)
	var background := str(step.get("background", keeper.get("background", DEFAULT_BACKGROUND)))
	var lock := state.lock_reason
	var result := await _fight(name, portrait, step["party"], 3, background)
	state.lock_reason = lock
	if result == "won":
		timers[timer_key] = int(state.world.get("game_minutes", 0)) + 7 * 1440
		if step.has("defeat"):
			await _say([str(step["defeat"])], portrait)
		await _give_prize(step.get("prize", {"coins": 3000}))
		autosave_requested = true
	else:
		state.party.heal_all()
		await _say(["The hall tenders heal your team. You can try again."], "")


func _echo_arena(step: Dictionary) -> void:
	var portrait := str(step.get("portrait", ""))
	var points := int(state.stats.get("echo_points", 0))
	var best := int(state.stats.get("echo_best_streak", 0))
	var menu := await _choose("Echo Arena  •  %d points  •  Best %d/7" % [points, best],
		["Enter the seven-round challenge", "Exchange Echo Points", "Leave"], portrait)
	if menu == 1:
		await _echo_exchange(step["rewards"], points, portrait)
	if menu != 0:
		return
	if state.party.members.is_empty():
		await _say(["Bring a kin partner to enter the arena."], portrait)
		return
	await _say(["Your active party enters at level 50 with full health. Health and moves carry between rounds. The arena supplies its own items and there is no experience gain."], portrait)
	var team := Party.new()
	for member in state.party.members:
		var echo := Kin.from_dict(member.to_dict())
		echo.level = 50
		echo.xp = Progression.xp_for_level(50, echo.species()["growth"])
		echo.recalc()
		echo.heal_full()
		team.add(echo)
	var supplies := Bag.new()
	supplies.add("rich_salve", 3)
	supplies.add("ether_drop", 2)
	var lock := state.lock_reason
	var bouts: Array = step["bouts"]
	var wins := 0
	for bout in bouts:
		var name := str(bout["name"])
		if await _choose("Round %d of %d  •  %s" % [wins + 1, bouts.size(), name],
				["Battle", "End run and collect points"], portrait) != 0:
			break
		var result := await _fight(name, "", bout["party"], int(bout["ai_tier"]), "arena_dex",
			team, supplies, 50)
		state.lock_reason = lock
		if result != "won":
			break
		wins += 1
	var earned := wins + (5 if wins == bouts.size() else 0)
	if earned > 0:
		state.stats["echo_points"] = points + earned
		state.stats["echo_best_streak"] = maxi(best, wins)
		autosave_requested = true
	await _say(["Run complete. %d of %d rounds won. You earned %d Echo Points." %
		[wins, bouts.size(), earned]], portrait)


func _echo_exchange(rewards: Array, points: int, portrait: String) -> void:
	var labels: Array = []
	for reward in rewards:
		var item := GameData.item(str(reward["item"]))
		labels.append("%s  •  %d points" % [item["name"], reward["cost"]])
	labels.append("Back")
	var pick := await _choose("Prize exchange  •  %d Echo Points" % points, labels, portrait)
	if pick >= rewards.size():
		return
	var reward: Dictionary = rewards[pick]
	var cost := int(reward["cost"])
	if points < cost:
		await _say(["Win more rounds to earn this prize."], portrait)
		return
	state.stats["echo_points"] = points - cost
	await _give_item(str(reward["item"]), 1)
	autosave_requested = true


func _fish(step: Dictionary) -> void:
	var rod := ""
	for item in ["fine_rod", "good_rod", "old_rod"]:
		if state.bag.count(item) > 0:
			rod = item
			break
	if rod.is_empty():
		await _say(["You need a rod to fish here. Ask Tobias in Brookhollow."], "")
		return
	var tier := int(GameData.item(rod)["data"]["rod"])
	var catches: Array = step["catches"].filter(func(catch_data): return int(catch_data[2]) <= tier)
	if catches.is_empty():
		await _say(["The current is too strong for this rod. Try again with a better one."], "")
		return
	if state.party.first_healthy_index() < 0:
		await _say(["Rest your kin before casting."], "")
		return
	if await _choose("Cast your %s?" % GameData.item(rod)["name"], ["Cast", "Leave"], "") != 0:
		return
	var bite: Array = rng.pick(catches)
	await _say(["The float dips. A kin is on the line!"], "")
	await _wild_battle({"species": bite[0], "level": Encounters.postgame_level(int(bite[1]), flags()), "background": step["background"],
		"bonded": [{"do": "say", "text": "Your catch chose to travel with you."}]})


func _wild_battle(step: Dictionary) -> void:
	if state.party.members.is_empty():
		return
	if state.party.members.size() >= Party.MAX_PARTY and not state.party.boxes.any(func(box): return box.has(null)):
		await _say(["Make room in your party or Kin Box before approaching."], "")
		return
	var species := str(step["species"])
	var wild := Kin.create(species, int(step["level"]), rng)
	Encounters.apply_lens(wild, state.bag, rng)
	var location := str(state.player.get("map_id", ""))
	wild.met_location = location
	var foes := Party.new()
	foes.add(wild)
	var seen := state.record_seen(species)
	var config := {"kind": "wild", "ai_tier": 2, "player_party": state.party,
		"enemy_party": foes, "background": str(step.get("background", DEFAULT_BACKGROUND)),
		"bag": state.bag, "map_id": location, "seen_counts": {species: seen},
		"level_cap": state.level_cap()}
	var out := {}
	if auto or router == null:
		battles.append(config)
		var result := battle_result if battle_results.is_empty() else str(battle_results.pop_front())
		out = {"result": result, "bonded": wild if result == "bonded" else null}
	else:
		await router.start_battle(config, func(result: Dictionary): out.merge(result))
	var bonded: Kin = out.get("bonded")
	if bonded != null:
		if state.record_bond(bonded, location) == "box":
			await _say(["%s was sent to the Kin Box." % bonded.display_name()], "")
		await _run(step.get("bonded", []))
		autosave_requested = true
	else:
		if out.get("result") == "lost":
			state.party.heal_all()
		await _run(step.get("otherwise", []))


## One keepers.json battle with its lines and prize. True when it was won.
func _keeper_fight(id: String, background: String) -> bool:
	var k := GameData.keeper(id)
	var portrait := str(k.get("portrait", ""))
	var intro: Variant = k.get("intro", [])
	await _say(intro if intro is Array else [intro], portrait)
	if background == "":
		background = str(k.get("background", DEFAULT_BACKGROUND))
	var who := "%s %s" % [k["class"], k["name"]]
	if await _fight(who, portrait, k["party"], int(k["ai_tier"]), background) != "won":
		return false
	var defeat: Variant = k.get("defeat", [])
	await _say(defeat if defeat is Array else [defeat], portrait)
	await _give_prize(k.get("prize", {}))
	if not beaten_keepers().has(id):
		beaten_keepers().append(id)
	return true


## Pays {coins?, items?: {id: amount}}.
func _give_prize(prize: Dictionary) -> void:
	if int(prize.get("coins", 0)) > 0:
		await _give_coins(int(prize["coins"]))
	for item in prize.get("items", {}):
		await _give_item(str(item), int(prize["items"][item]))


func _add_clue(mystery_id: String, clue_id: String) -> void:
	var flag := "clue_" + clue_id
	if flags().get(flag, false):
		return
	var clue: Array = GameData.mystery(mystery_id)["clues"].filter(func(c): return c["id"] == clue_id)
	assert(not clue.is_empty(), "add_clue: %s is not a clue of %s" % [clue_id, mystery_id])
	flags()[flag] = true
	_event_music("mystery")
	await _say(["Clue noted in your Journal: %s" % clue[0]["text"]], "")
	_event_music("")


func _deduce(mystery_id: String, portrait: String) -> void:
	var solved := "mystery_%s_solved" % mystery_id
	if flags().get(solved, false):
		return
	var m := GameData.mystery(mystery_id)
	var options: Array = m["options"]
	var labels: Array = options + ["Not yet"]
	_event_music("mystery")
	while true:
		if (auto or router == null) and picks.is_empty():
			_event_music("")
			return
		var idx := await _choose(str(m["question"]), labels, portrait)
		if idx >= options.size():
			_event_music("")
			return
		if str(options[idx]) == str(m["answer"]):
			flags()[solved] = true
			await _say(["Mystery solved: %s!" % m["title"]], portrait)
			await _give_prize(m.get("reward", {}))
			_event_music("")
			return
		await _say([str(m["hint"])], portrait)


func _event_music(context: String) -> void:
	if auto or router == null:
		return
	var sound := router.get_node_or_null("/root/Sfx")
	if sound != null:
		sound.set_music_context(context)


## Starts a keeper battle with the real party and returns "won" or "lost".
func _fight(keeper_name: String, portrait: String, party: Array, ai_tier: int, background: String,
		field_team: Party = null, battle_bag: Bag = null, level_cap: int = 0) -> String:
	var foes := Party.new()
	for row in party:
		var k := Kin.create(str(_val(row[0])), int(row[1]), rng)
		k.original_keeper_id = keeper_name
		foes.add(k)
	var mine := Party.new()
	mine.members = state.party.members if field_team == null else field_team.members
	var config := {"kind": "keeper", "ai_tier": ai_tier,
		"keeper_name": keeper_name if keeper_name != "" else "The Keeper", "keeper_portrait": portrait,
		"player_party": mine, "enemy_party": foes, "background": background,
		"bag": state.bag if battle_bag == null else battle_bag,
		"level_cap": level_cap if level_cap > 0 else state.level_cap(),
		"map_id": state.player.get("map_id", "")}
	var out := {"result": battle_result}
	if auto or router == null:
		battles.append(config)
		if battle_hook.is_valid():
			out["result"] = str(battle_hook.call(config))
		elif not battle_results.is_empty():
			out["result"] = str(battle_results.pop_front())
	else:
		await router.start_battle(config, func(r: Dictionary): out["result"] = r.get("result", "lost"))
	return str(out["result"])


func _say(lines: Array, portrait: String) -> void:
	if auto or router == null:
		for l in lines:
			said.append([portrait, str(l)])
		return
	await router.say(lines, portrait)


## What a choice option shows: its label, or {label, kin, about} for a kin preview.
static func _option_view(o: Dictionary) -> Variant:
	if not o.has("kin"):
		return str(o["label"])
	return {"label": str(o["label"]), "kin": str(o["kin"]), "about": str(o.get("about", ""))}


## `options` holds labels or {label, kin, about} (see DialogBox.show_choice).
func _choose(text: String, options: Array, portrait: String) -> int:
	if auto or router == null:
		said.append([portrait, text])
		offered.append(options)
		return clampi(int(picks.pop_front()) if not picks.is_empty() else 0, 0, options.size() - 1)
	return await router.choose(text, options, portrait)


func _val(v: Variant) -> Variant:
	if v is String and v.begins_with("$"):
		return flags().get(v.substr(1), "")
	return v
