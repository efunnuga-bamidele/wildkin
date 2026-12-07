## One 1v1 battle between two parties of up to 6 kin. Side 0 is the player,
## side 1 the enemy. submit_action() plays a turn and returns event dicts.
## Actions: {type:"move", index} | {type:"switch", index}
##   | {type:"item", item, target?, move_index?} | {type:"run"}
class_name BattleEngine
extends RefCounted

const PLAYER := 0
const ENEMY := 1
const WEATHER_TURNS := 5
const REST_TURNS := 2
const STRUGGLE := {"name": "Struggle", "element": "Neutral", "category": "strike", "power": 50,
	"accuracy": null, "uses": 0, "priority": 0, "effect": {"kind": "recoil", "fraction": 0.25}}
## Non-move actions go first in this order; moves come after.
const ACTION_RANK := {"switch": 0, "item": 1, "bond": 2, "run": 3, "move": 4}

var rng: Rng
var options := {}
var parties := [[], []]
var active := [0, 0]
var battlers := [null, null]
var weather := ""
var weather_turns := 0
var ambient_weather := ""   ## the battle's starting weather, restored when move-set weather ends
var turn := 1
var flee_attempts := 0
var result := ""            ## "", won, lost, fled, bonded
var awaiting_switch := false  ## player must choose a replacement
var bonded_kin: Kin = null
var _fighters := {}         ## enemy party index -> Array of player Kin that faced it
var _events: Array = []
var _reported_faint: Array = []  ## kin whose faint was already announced
var _daze_applied_turn := [-1, -1]  ## turn each side was last dazed (no tick that turn)


## options: kind ("wild"|"keeper"), ai_tier, weather, is_night, in_cave,
## seen_count, level_cap, share_xp, bag (Bag), player_id.
func start(player_party: Array, enemy_party: Array, p_rng: Rng, p_options: Dictionary = {}) -> Array:
	rng = p_rng
	options = p_options
	parties = [player_party, enemy_party]
	weather = options.get("weather", "")
	ambient_weather = weather
	weather_turns = -1  # ambient weather lasts the whole battle
	_events = []
	for side in [PLAYER, ENEMY]:
		active[side] = AI.choose_replacement(0, parties[side])
		battlers[side] = Battler.new(parties[side][active[side]])
		_emit({"type": "send_out", "side": side, "slot": active[side], "kin": _name(side)})
	_note_fighter()
	return _flush()


func is_wild() -> bool:
	return options.get("kind", "wild") == "wild"


func submit_action(action: Dictionary) -> Array:
	if result != "":
		return [{"type": "invalid", "reason": "battle over"}]
	var problem := _validate(action)
	if problem != "":
		return [{"type": "invalid", "reason": problem}]
	if awaiting_switch:
		_switch(PLAYER, int(action["index"]))
		awaiting_switch = false
		return _flush()
	_emit({"type": "turn", "turn": turn})
	var enemy_action := AI.choose_action(int(options.get("ai_tier", AI.Tier.WILD)), battlers[ENEMY],
		battlers[PLAYER], parties[ENEMY], active[ENEMY], weather, rng)
	var queued := [battlers[PLAYER].kin, battlers[ENEMY].kin]  # kin each action was chosen for
	var order := _order([[PLAYER, action], [ENEMY, enemy_action]])
	for entry in order:
		if result != "":
			break
		var side: int = entry[0]
		var act: Dictionary = entry[1]
		if battlers[side].kin != queued[side]:
			continue  # the kin this action was chosen for left the field
		if battlers[side].kin.is_fainted() and act["type"] == "move":
			continue
		_perform(side, act)
		_check_faints()
	if result == "":
		_end_of_turn()
		_check_faints()
	turn += 1
	return _flush()


# --- ordering -----------------------------------------------------------

func _rank(action: Dictionary) -> int:
	if action["type"] == "item" and GameData.item(action["item"])["pocket"] == "charm":
		return ACTION_RANK["bond"]
	return ACTION_RANK[action["type"]]


func _priority(side: int, action: Dictionary) -> int:
	if action["type"] != "move":
		return 0
	return int(_move_data(side, int(action["index"]))["priority"])


func _order(entries: Array) -> Array:
	var a: Array = entries[0]
	var b: Array = entries[1]
	var ka := [_rank(a[1]), -_priority(a[0], a[1]), -battlers[a[0]].order_speed()]
	var kb := [_rank(b[1]), -_priority(b[0], b[1]), -battlers[b[0]].order_speed()]
	for i in 3:
		if ka[i] != kb[i]:
			return [a, b] if ka[i] < kb[i] else [b, a]
	return [a, b] if rng.chance(0.5) else [b, a]


# --- validation ---------------------------------------------------------

func _validate(action: Dictionary) -> String:
	var party: Array = parties[PLAYER]
	match action.get("type", ""):
		"switch":
			var i := int(action.get("index", -1))
			if i < 0 or i >= party.size() or party[i].is_fainted() or (i == active[PLAYER] and not awaiting_switch):
				return "cannot switch to that kin"
			if battlers[PLAYER].rooted and not awaiting_switch:
				return "rooted"
			return ""
	if awaiting_switch:
		return "choose next kin"
	match action.get("type", ""):
		"move":
			var i := int(action.get("index", -1))
			var moves: Array = battlers[PLAYER].kin.moves
			if AI.usable_moves(battlers[PLAYER].kin).is_empty():
				return "" if i == -1 else "no uses left"
			if i < 0 or i >= moves.size() or int(moves[i]["uses"]) <= 0:
				return "no uses left"
		"run":
			if not is_wild():
				return "cannot flee from a Keeper"
		"item":
			var id: String = action.get("item", "")
			if not GameData.items.has(id):
				return "unknown item"
			var bag: Bag = options.get("bag")
			if bag != null and bag.count(id) <= 0:
				return "none left"
			var pocket: String = GameData.item(id)["pocket"]
			if pocket == "charm" and not is_wild():
				return "keeper-owned kin cannot be bonded"
			if pocket not in ["charm", "care", "battle"]:
				return "cannot use that here"
			if pocket == "care":
				return _care_problem(GameData.item(id)["data"], action)
		_:
			return "unknown action"
	return ""


func _care_problem(data: Dictionary, action: Dictionary) -> String:
	var t := int(action.get("target", active[PLAYER]))
	if t < 0 or t >= parties[PLAYER].size():
		return "no such kin"
	var kin: Kin = parties[PLAYER][t]
	if data.has("revive") != kin.is_fainted():
		return "it would have no effect"
	if data.has("restore_uses"):
		var mi := int(action.get("move_index", -1))
		if mi < 0 or mi >= kin.moves.size():
			return "choose a move"
	return ""


# --- actions ------------------------------------------------------------

func _perform(side: int, action: Dictionary) -> void:
	match action["type"]:
		"switch":
			_switch(side, int(action["index"]))
		"run":
			_run()
		"item":
			_use_item(side, action)
		"move":
			_use_move(side, int(action["index"]))


func _switch(side: int, index: int) -> void:
	battlers[side].reset()
	active[side] = index
	battlers[side] = Battler.new(parties[side][index])
	_emit({"type": "switch", "side": side, "slot": index, "kin": _name(side)})
	_note_fighter()


func _run() -> void:
	flee_attempts += 1
	var p := BattleMath.flee_chance(battlers[PLAYER].eff_stat("spd"), battlers[ENEMY].eff_stat("spd"),
		flee_attempts)
	var ok := rng.chance(p)
	_emit({"type": "flee", "success": ok})
	if ok:
		_finish("fled")


func _use_item(side: int, action: Dictionary) -> void:
	var id: String = action["item"]
	var item := GameData.item(id)
	var bag: Bag = options.get("bag")
	if bag != null:
		bag.remove(id)
	var data: Dictionary = item["data"]
	match item["pocket"]:
		"charm":
			var target: Kin = battlers[ENEMY].kin
			var ctx := {"is_night": options.get("is_night", false), "in_cave": options.get("in_cave", false),
				"turn": turn, "seen_count": options.get("seen_count", 0)}
			var res := Bonding.attempt(target, id, ctx, rng)
			_emit({"type": "bond", "item": id, "chance": res["chance"], "shakes": res["shakes"],
				"success": res["success"]})
			if res["success"]:
				target.original_keeper_id = options.get("player_id", "player")
				bonded_kin = target
				_finish("bonded")
		"battle":
			var b: Battler = battlers[side]
			var change := b.change_stage(data["stat"], int(data["stages"]))
			_emit({"type": "item", "side": side, "item": id, "kin": _name(side)})
			_emit({"type": "stat", "side": side, "stat": data["stat"], "change": change})
		"care":
			var kin: Kin = parties[side][int(action.get("target", active[side]))]
			var healed := 0
			if data.has("heal"):
				healed = mini(int(data["heal"]), kin.max_hp() - kin.hp)
				kin.hp += healed
			if data.has("revive"):
				healed = int(floor(kin.max_hp() * float(data["revive"])))
				kin.hp = healed
				_reported_faint.erase(kin)
			if data.has("cure") and (data["cure"] == "all" or data["cure"] == kin.status):
				kin.status = ""
				kin.status_turns = 0
			if data.has("restore_uses"):
				var m: Dictionary = kin.moves[int(action["move_index"])]
				m["uses"] = mini(int(GameData.move(m["id"])["uses"]), int(m["uses"]) + int(data["restore_uses"]))
			_emit({"type": "item", "side": side, "item": id, "kin": kin.display_name(), "healed": healed})


func _move_data(side: int, index: int) -> Dictionary:
	if index < 0:
		return STRUGGLE
	return GameData.move(battlers[side].kin.moves[index]["id"])


func _use_move(side: int, index: int) -> void:
	var user: Battler = battlers[side]
	var target: Battler = battlers[1 - side]
	if not _can_act(side):
		return
	var move := _move_data(side, index)
	var move_id: String = "struggle" if index < 0 else user.kin.moves[index]["id"]
	if index >= 0:
		user.kin.moves[index]["uses"] = int(user.kin.moves[index]["uses"]) - 1
	var effect: Dictionary = move["effect"]
	var ev := {"type": "move", "side": side, "kin": _name(side), "move": move_id, "hit": true,
		"damage": 0, "crit": false, "effectiveness": 1.0}
	var aims_at_foe: bool = BattleMath.is_damaging(move) or (effect.get("target", "foe") == "foe" \
		and effect.get("kind", "") in ["status", "stat", "stats", "daze", "root"])
	if aims_at_foe and not BattleMath.rolls_hit(rng, move["accuracy"], user.stages["acc"], target.stages["eva"]):
		ev["hit"] = false
		_emit(ev)
		return
	var dealt := 0
	if BattleMath.is_damaging(move):
		var res := BattleMath.compute_damage(user, target, move, weather, rng)
		dealt = mini(int(res["damage"]), target.kin.hp)
		target.kin.hp -= dealt
		ev["damage"] = dealt
		ev["crit"] = res["crit"]
		ev["effectiveness"] = res["effectiveness"]
		target.guarded = false
	_emit(ev)
	if dealt > 0 and move["element"] == "Ember" and target.kin.status == "chill":
		_set_status(1 - side, "")
		_emit({"type": "status", "side": 1 - side, "kin": _name(1 - side), "status": "chill", "change": "thawed"})
	_apply_effect(side, effect, dealt)


func _can_act(side: int) -> bool:
	var b: Battler = battlers[side]
	var kin := b.kin
	var reason := ""
	match kin.status:
		"drowse":
			if kin.status_turns > 0:
				kin.status_turns -= 1
				reason = "drowse"
			else:
				_set_status(side, "")
				_emit({"type": "status", "side": side, "kin": _name(side), "status": "drowse", "change": "ended"})
		"chill":
			if kin.status_turns <= 0:
				_set_status(side, "")
				_emit({"type": "status", "side": side, "kin": _name(side), "status": "chill", "change": "ended"})
			else:
				kin.status_turns -= 1
				if rng.chance(0.2):
					reason = "frozen"
		"jolt":
			if rng.chance(0.25):
				reason = "jolt"
	if reason == "" and b.daze_turns > 0 and rng.chance(0.25):
		reason = "daze"
	if reason != "":
		_emit({"type": "cant_act", "side": side, "kin": _name(side), "reason": reason})
		return false
	return true


func _set_status(side: int, status: String) -> void:
	var kin: Kin = battlers[side].kin
	kin.status = status
	match status:
		"drowse":
			kin.status_turns = rng.randi_range(1, 3)
		"chill":
			kin.status_turns = rng.randi_range(2, 5)
		_:
			kin.status_turns = 0


func _apply_effect(side: int, effect: Dictionary, dealt: int) -> void:
	var kind: String = effect.get("kind", "")
	if kind == "":
		return
	var user: Battler = battlers[side]
	var foe_side := 1 - side
	var target_side := side if effect.get("target", "foe") == "self" else foe_side
	if effect.has("chance") and not rng.chance(float(effect["chance"])):
		return
	if target_side == foe_side and battlers[foe_side].kin.is_fainted() and kind in ["status", "stat", "stats", "daze", "root"]:
		return
	match kind:
		"status":
			if battlers[foe_side].kin.status == "":
				_set_status(foe_side, effect["status"])
				_emit({"type": "status", "side": foe_side, "kin": _name(foe_side), "status": effect["status"], "change": "inflicted"})
		"stat":
			_stage(target_side, effect["stat"], int(effect["stages"]))
		"stats":
			for s in effect["stats"]:
				_stage(target_side, s, int(effect["stats"][s]))
		"daze":
			battlers[foe_side].daze_turns = Battler.DAZE_TURNS
			_daze_applied_turn[foe_side] = turn
			_emit({"type": "status", "side": foe_side, "kin": _name(foe_side), "status": "daze", "change": "inflicted"})
		"drain":
			_heal(side, maxi(1, int(floor(dealt * float(effect["fraction"])))))
		"recoil":
			var lost := mini(user.kin.hp, maxi(1, int(floor(dealt * float(effect["fraction"])))))
			user.kin.hp -= lost
			_emit({"type": "recoil", "side": side, "kin": _name(side), "damage": lost})
		"heal":
			_heal(side, int(floor(user.kin.max_hp() * float(effect["fraction"]))))
		"root_heal":
			user.rooted = true
			user.root_heal = float(effect["fraction"])
			_emit({"type": "status", "side": side, "kin": _name(side), "status": "rooted", "change": "inflicted"})
		"root":
			battlers[target_side].rooted = true
			_emit({"type": "status", "side": target_side, "kin": _name(target_side), "status": "rooted", "change": "inflicted"})
		"guard":
			user.guarded = true
			_emit({"type": "status", "side": side, "kin": _name(side), "status": "guarded", "change": "inflicted"})
		"weather":
			weather = effect["weather"]
			weather_turns = WEATHER_TURNS
			_emit({"type": "weather", "weather": weather, "change": "started"})
		"rest":
			_heal(side, user.kin.max_hp() - user.kin.hp)
			user.kin.status = "drowse"
			user.kin.status_turns = REST_TURNS
			_emit({"type": "status", "side": side, "kin": _name(side), "status": "drowse", "change": "inflicted"})


func _stage(side: int, stat: String, amount: int) -> void:
	var change: int = battlers[side].change_stage(stat, amount)
	_emit({"type": "stat", "side": side, "kin": _name(side), "stat": stat, "change": change})


func _heal(side: int, amount: int) -> void:
	var kin: Kin = battlers[side].kin
	amount = mini(amount, kin.max_hp() - kin.hp)
	kin.hp += amount
	_emit({"type": "heal", "side": side, "kin": _name(side), "amount": amount})


# --- turn end, faints, result ------------------------------------------

func _end_of_turn() -> void:
	for side in [PLAYER, ENEMY]:
		var b: Battler = battlers[side]
		var kin := b.kin
		if kin.is_fainted():
			continue
		var frac: float = {"scorch": 1.0 / 12.0, "blight": 1.0 / 8.0}.get(kin.status, 0.0)
		if frac > 0.0:
			var lost := mini(kin.hp, maxi(1, int(floor(kin.max_hp() * frac))))
			kin.hp -= lost
			_emit({"type": "status_damage", "side": side, "kin": _name(side), "status": kin.status, "damage": lost})
		if b.root_heal > 0.0 and not kin.is_fainted():
			_heal(side, maxi(1, int(floor(kin.max_hp() * b.root_heal))))
		if b.daze_turns > 0 and _daze_applied_turn[side] != turn:
			b.daze_turns -= 1
			if b.daze_turns == 0:
				_emit({"type": "status", "side": side, "kin": _name(side), "status": "daze", "change": "ended"})
	if weather_turns > 0:
		weather_turns -= 1
		if weather_turns == 0:
			_emit({"type": "weather", "weather": weather, "change": "ended"})
			weather = ambient_weather
			weather_turns = -1 if ambient_weather != "" else 0


func _check_faints() -> void:
	for side in [ENEMY, PLAYER]:
		var kin: Kin = battlers[side].kin
		if not kin.is_fainted() or (side == PLAYER and awaiting_switch):
			continue
		if _reported_faint.has(kin):
			continue
		_reported_faint.append(kin)
		_emit({"type": "faint", "side": side, "kin": _name(side)})
		if side == ENEMY:
			_award_xp(kin)
	if result != "":
		return
	if _all_fainted(ENEMY):
		_finish("won")
	elif _all_fainted(PLAYER):
		_finish("lost")
	else:
		if battlers[ENEMY].kin.is_fainted():
			_switch(ENEMY, AI.choose_replacement(int(options.get("ai_tier", 0)), parties[ENEMY]))
		if battlers[PLAYER].kin.is_fainted() and not awaiting_switch:
			awaiting_switch = true
			_emit({"type": "choose_next"})


func _award_xp(enemy: Kin) -> void:
	var fighters: Array = _fighters.get(active[ENEMY], [])
	var alive := fighters.filter(func(k): return not k.is_fainted())
	_events.append_array(Progression.award_defeat(parties[PLAYER], alive, enemy, not is_wild(),
		options.get("share_xp", true), int(options.get("level_cap", Progression.MAX_LEVEL))))


func _note_fighter() -> void:
	var list: Array = _fighters.get(active[ENEMY], [])
	if not list.has(battlers[PLAYER].kin):
		list.append(battlers[PLAYER].kin)
	_fighters[active[ENEMY]] = list


func _all_fainted(side: int) -> bool:
	for k in parties[side]:
		if not k.is_fainted():
			return false
	return true


func _finish(p_result: String) -> void:
	result = p_result
	awaiting_switch = false
	for side in [PLAYER, ENEMY]:
		for k in parties[side]:
			k.clear_battle_statuses()
	_emit({"type": "end", "result": result})


func _name(side: int) -> String:
	return battlers[side].kin.display_name()


func _emit(ev: Dictionary) -> void:
	_events.append(ev)


func _flush() -> Array:
	var out := _events
	_events = []
	return out
