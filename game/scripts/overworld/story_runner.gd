## Runs the small story scripts that maps attach to NPCs ("script") and to
## trigger areas ("triggers"). A script is an array of steps; each step is a
## dict with "do" and may carry "requires"/"unless" flag conditions.
##
## Conditions are flag names ("starter") or "flag=value" ("starter=drizzlet").
## Values in steps that start with "$" read a flag ("$juno_starter").
##
## Steps:
##   say       {text: String|Array, portrait}
##   choice    {text, portrait, options: [{label, flag?, value?, steps?}]}
##   cases     {cases: [{requires?, unless?, steps}]}  runs the first case that passes
##   set_flag  {flag, value?}            value defaults to true
##   give_item {item, amount?}
##   give_coins {amount}
##   give_kin  {species, level, nickname?: bool}
##   heal_party {}
##   battle    {keeper_name, portrait, party: [[species, level]], ai_tier, background,
##              won?: steps, lost?: steps}
##   move_npc  {npc, to: [x, y]}         source pixels
##   hide_npc  {npc}
##   push_player {by: [dx, dy]}          source pixels
##   warp      {map, entry}              ends the script (the map is replaced)
##
## In auto mode (tests) nothing waits on UI: choices come from `picks`,
## battles end with `battle_result`, and lines and battle configs are logged.
extends RefCounted

var state: GameState
var host: Node = null    ## the overworld, for NPC and player steps; may be null
var router: Node = null  ## the Router autoload; unused in auto mode
var rng: Rng
var auto := false
var picks: Array = []        ## auto: option index for each choice step, in order
var nickname := ""           ## auto: the answer to nickname prompts
var battle_result := "won"   ## auto: how battles end
var said: Array = []         ## auto: [portrait, line] for every line shown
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
			var labels: Array = s["options"].map(func(o): return str(o["label"]))
			var idx := await _choose(str(s.get("text", "")), labels, s.get("portrait", ""))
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
			var n := int(s.get("amount", 1))
			state.bag.add(s["item"], n)
			var item_name: String = GameData.item(s["item"])["name"]
			await _say(["You received %d %s%s." % [n, item_name, "s" if n > 1 else ""]], "")
		"give_coins":
			state.player["coins"] = int(state.player["coins"]) + int(s["amount"])
			await _say(["You received %d coins." % int(s["amount"])], "")
		"give_kin":
			await _give_kin(s)
		"heal_party":
			state.party.heal_all()
		"battle":
			await _battle(s)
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


func _battle(s: Dictionary) -> void:
	var foes := Party.new()
	for row in s["party"]:
		var k := Kin.create(str(_val(row[0])), int(row[1]), rng)
		k.original_keeper_id = str(s.get("keeper_name", ""))
		foes.add(k)
	var mine := Party.new()
	mine.members = state.party.members
	var config := {"kind": "keeper", "ai_tier": int(s.get("ai_tier", 1)),
		"keeper_name": s.get("keeper_name", "The Keeper"), "keeper_portrait": s.get("portrait", ""),
		"player_party": mine, "enemy_party": foes, "background": s.get("background", "bg_grass_day"),
		"bag": state.bag, "map_id": state.player.get("map_id", "")}
	var out := {"result": battle_result}
	if auto or router == null:
		battles.append(config)
	else:
		await router.start_battle(config, func(r: Dictionary): out["result"] = r.get("result", "lost"))
	await _run(s.get("won" if out["result"] == "won" else "lost", []))


func _say(lines: Array, portrait: String) -> void:
	if auto or router == null:
		for l in lines:
			said.append([portrait, str(l)])
		return
	await router.say(lines, portrait)


func _choose(text: String, labels: Array, portrait: String) -> int:
	if auto or router == null:
		said.append([portrait, text])
		return clampi(int(picks.pop_front()) if not picks.is_empty() else 0, 0, labels.size() - 1)
	return await router.choose(text, labels, portrait)


func _val(v: Variant) -> Variant:
	if v is String and v.begins_with("$"):
		return flags().get(v.substr(1), "")
	return v
