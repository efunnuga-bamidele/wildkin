## XP curves, XP gain and sharing, level-ups, move learning and evolution.
## Functions that change a kin return event dictionaries for the UI to show.
class_name Progression
extends RefCounted

const MAX_LEVEL := 100
const GROWTH_FACTOR := {"fast": 0.8, "medium": 1.0, "slow": 1.25}
const KEEPER_MULT := 1.5
const SHARE_FRACTION := 0.5


## Cumulative XP needed to reach `level` (level 1 starts at 0).
static func xp_for_level(level: int, growth: String) -> int:
	if level <= 1:
		return 0
	return int(floor(GROWTH_FACTOR[growth] * level * level * level))


static func xp_gain(xp_yield: int, enemy_level: int, keeper_battle: bool, xp_mult: float = 1.0) -> int:
	var amount := float(floori(xp_yield * enemy_level / 6.0))
	if keeper_battle:
		amount *= KEEPER_MULT
	return int(floor(amount * xp_mult))


## XP for one kin defeating `enemy`, including a held learning charm.
static func xp_for_defeat(kin: Kin, enemy: Kin, keeper_battle: bool) -> int:
	var mult := 1.0
	if kin.held_item != "":
		mult = float(GameData.item(kin.held_item)["data"].get("xp_mult", 1.0))
	return xp_gain(int(enemy.species()["xp_yield"]), enemy.level, keeper_battle, mult)


## Fighters get full XP; with sharing on, the rest of the party gets half.
## Worn-out kin get nothing.
static func award_defeat(party: Array, fighters: Array, enemy: Kin, keeper_battle: bool,
		share: bool, level_cap: int) -> Array:
	var events: Array = []
	for kin in party:
		if kin.is_fainted():
			continue
		var amount := xp_for_defeat(kin, enemy, keeper_battle)
		if not fighters.has(kin):
			if not share:
				continue
			amount = int(floor(amount * SHARE_FRACTION))
		events.append_array(add_xp(kin, amount, level_cap))
	return events


## Adds XP and processes level-ups. Kin at or above the soft cap gain nothing.
static func add_xp(kin: Kin, amount: int, level_cap: int = MAX_LEVEL) -> Array:
	if kin.level >= mini(level_cap, MAX_LEVEL):
		return [{"type": "xp", "kin": kin.display_name(), "amount": 0, "capped": true}]
	var growth: String = kin.species()["growth"]
	var before := kin.xp
	kin.xp = mini(kin.xp + amount, xp_for_level(mini(level_cap, MAX_LEVEL), growth))
	var events: Array = [{"type": "xp", "kin": kin.display_name(), "amount": kin.xp - before, "capped": false}]
	var start_level := kin.level
	while kin.level < MAX_LEVEL and kin.xp >= xp_for_level(kin.level + 1, growth):
		level_up(kin)
		events.append({"type": "level_up", "kin": kin.display_name(), "level": kin.level})
		events.append_array(learn_level_moves(kin))
	if kin.level > start_level and can_evolve(kin):
		events.append({"type": "evolve_ready", "kin": kin.display_name(),
			"into": kin.species()["evolves_to"]})
	return events


## Raises the level by one, keeping damage taken.
static func level_up(kin: Kin) -> void:
	var damage := kin.max_hp() - kin.hp
	kin.level += 1
	kin.recalc()
	kin.hp = maxi(0, kin.max_hp() - damage)


## Learnset moves for the kin's current level: learned automatically while it
## knows fewer than 4, otherwise reported as a pending "choose forget" event.
static func learn_level_moves(kin: Kin) -> Array:
	var events: Array = []
	for entry in kin.species()["learnset"]:
		var move_id: String = entry[1]
		if int(entry[0]) != kin.level or kin.knows(move_id):
			continue
		if kin.moves.size() < Kin.MAX_MOVES:
			kin.add_move(move_id)
			events.append({"type": "learn", "kin": kin.display_name(), "move": move_id})
		else:
			events.append({"type": "learn_pending", "kin": kin.display_name(), "move": move_id})
	return events


## Resolves a pending learn: replaces the move at `forget_index`.
static func replace_move(kin: Kin, forget_index: int, move_id: String) -> void:
	kin.moves[forget_index] = {"id": move_id, "uses": int(GameData.move(move_id)["uses"])}


static func can_evolve(kin: Kin) -> bool:
	var sp := kin.species()
	return sp["evolves_to"] != null and sp["evolve_level"] != null \
		and kin.level >= int(sp["evolve_level"])


## Applies an evolution the player accepted, keeping damage taken.
static func evolve(kin: Kin) -> void:
	var damage := kin.max_hp() - kin.hp
	kin.species_id = kin.species()["evolves_to"]
	kin.recalc()
	kin.hp = maxi(0, kin.max_hp() - damage)
