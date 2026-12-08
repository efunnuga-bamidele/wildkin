## Runs the small story scripts that maps attach to NPCs ("script") and to
## trigger areas ("triggers"). A script is an array of steps; each step is a
## dict with "do" and may carry "requires"/"unless" flag conditions.
##
## Conditions are flag names ("starter") or "flag=value" ("starter=drizzlet").
## Values in steps that start with "$" read a flag ("$juno_starter").
##
## Steps:
##   say       {text: String|Array, portrait}
##   choice    {text, portrait, options: [{label, kin?, about?, flag?, value?, steps?}]}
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
var picks: Array = []        ## auto: option index for each choice step, in order
var nickname := ""           ## auto: the answer to nickname prompts
var battle_result := "won"   ## auto: how battles end once battle_results runs out
var battle_results: Array = []  ## auto: how each battle ends, in order
var said: Array = []         ## auto: [portrait, line] for every line shown
var offered: Array = []      ## auto: the options of every choice shown
var battles: Array = []      ## auto: every battle config started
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
		"give_item":
			await _give_item(str(s["item"]), int(s.get("amount", 1)))
		"give_coins":
			await _give_coins(int(s["amount"]))
		"give_kin":
			await _give_kin(s)
		"heal_party":
			state.party.heal_all()
		"battle":
			await _battle(s)
		"keeper_battle":
			var id := str(s["id"])
			if not beaten_keepers().has(id):
				var won := await _keeper_fight(id, s.get("background", ""))
				await _run(s.get("won" if won else "lost", []))
		"award_sigil":
			var sigils: Array = state.story["sigils"]
			if not sigils.has(str(s["id"])):
				sigils.append(str(s["id"]))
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
func _fight(keeper_name: String, portrait: String, party: Array, ai_tier: int, background: String) -> String:
	var foes := Party.new()
	for row in party:
		var k := Kin.create(str(_val(row[0])), int(row[1]), rng)
		k.original_keeper_id = keeper_name
		foes.add(k)
	var mine := Party.new()
	mine.members = state.party.members
	var config := {"kind": "keeper", "ai_tier": ai_tier,
		"keeper_name": keeper_name if keeper_name != "" else "The Keeper", "keeper_portrait": portrait,
		"player_party": mine, "enemy_party": foes, "background": background,
		"bag": state.bag, "map_id": state.player.get("map_id", "")}
	var out := {"result": battle_result}
	if auto or router == null:
		battles.append(config)
		if not battle_results.is_empty():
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
