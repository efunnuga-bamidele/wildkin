## Enemy decision making by tier. Returns actions in the same shape the
## player submits: {type:"move", index} or {type:"switch", index}.
class_name AI
extends RefCounted

enum Tier { WILD, KEEPER, CAPTAIN, WARDEN, CHAMPION }

const WILD_DAMAGE_WEIGHT := 2.0
const KEEPER_BEST_CHANCE := 0.7
const CAPTAIN_SWITCH_CHANCE := 0.3
const KO_BONUS := 1.5


static func choose_action(tier: int, me: Battler, foe: Battler, party: Array, active: int,
		weather: String, rng: Rng) -> Dictionary:
	var usable := usable_moves(me.kin)
	if usable.is_empty():
		return {"type": "move", "index": -1}  # engine falls back to a struggle move
	match tier:
		Tier.WILD:
			return _move(_weighted_random(me.kin, usable, rng))
		Tier.KEEPER:
			if rng.chance(KEEPER_BEST_CHANCE):
				return _move(best_move(me, foe, usable, weather))
			return _move(rng.pick(usable))
		_:
			# Tiers 3 (Warden) and 4 (Champion) will look one turn ahead and use
			# items; until then they play like a Captain.
			return _captain(me, foe, party, active, usable, weather, rng)


## Index of the kin to send in after the active one is worn out.
## Tier 3+ should pick the best counter here; for now the first healthy kin.
static func choose_replacement(_tier: int, party: Array) -> int:
	for i in party.size():
		if not party[i].is_fainted():
			return i
	return -1


static func usable_moves(kin: Kin) -> Array:
	var out: Array = []
	for i in kin.moves.size():
		if int(kin.moves[i]["uses"]) > 0:
			out.append(i)
	return out


## power × accuracy × element × kinship × (1.5 if it would knock out).
static func score(me: Battler, foe: Battler, move: Dictionary, weather: String) -> float:
	if not BattleMath.is_damaging(move):
		return 0.0
	var acc: float = 1.0 if move["accuracy"] == null else float(move["accuracy"])
	var el: String = move["element"]
	var s := float(move["power"]) * acc * TypeChart.multiplier(el, foe.kin.element()) \
		* TypeChart.kinship(el, me.kin.element())
	if BattleMath.compute_damage(me, foe, move, weather)["damage"] >= foe.kin.hp:
		s *= KO_BONUS
	return s


static func best_move(me: Battler, foe: Battler, usable: Array, weather: String) -> int:
	var best: int = usable[0]
	var best_score := -1.0
	for i in usable:
		var s := score(me, foe, GameData.move(me.kin.moves[i]["id"]), weather)
		if s > best_score:
			best_score = s
			best = i
	return best


static func _move(index: int) -> Dictionary:
	return {"type": "move", "index": index}


static func _weighted_random(kin: Kin, usable: Array, rng: Rng) -> int:
	var weights: Array = []
	for i in usable:
		weights.append(WILD_DAMAGE_WEIGHT if BattleMath.is_damaging(GameData.move(kin.moves[i]["id"])) else 1.0)
	return usable[rng.weighted_index(weights)]


static func _captain(me: Battler, foe: Battler, party: Array, active: int, usable: Array,
		weather: String, rng: Rng) -> Dictionary:
	var threat := TypeChart.multiplier(foe.kin.element(), me.kin.element())
	if threat >= 2.0 and not me.rooted:
		var target := -1
		var target_threat := threat
		for i in party.size():
			if i == active or party[i].is_fainted():
				continue
			var t := TypeChart.multiplier(foe.kin.element(), party[i].element())
			if t < target_threat:
				target_threat = t
				target = i
		if target >= 0 and rng.chance(CAPTAIN_SWITCH_CHANCE):
			return {"type": "switch", "index": target}
	var best := best_move(me, foe, usable, weather)
	var can_ko: bool = BattleMath.compute_damage(me, foe, GameData.move(me.kin.moves[best]["id"]), weather)["damage"] >= foe.kin.hp
	if foe.kin.status == "" and not can_ko:
		for i in usable:
			var m := GameData.move(me.kin.moves[i]["id"])
			if m["category"] == "status" and m["effect"].get("kind", "") == "status":
				return _move(i)
	return _move(best)
