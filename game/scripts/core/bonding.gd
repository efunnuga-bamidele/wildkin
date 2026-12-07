## Bonding (catching) chance, charm context rules and the cosmetic shake count.
class_name Bonding
extends RefCounted

const HEART_CHARM := "heart_charm"
const SEEN_FOR_BONUS := 10
const FRIENDSHIP_BONUS := 1.1


## Charm multiplier in context. ctx keys: is_night, in_cave, turn.
static func charm_mult(item_id: String, target_element: String, ctx: Dictionary) -> float:
	var data: Dictionary = GameData.item(item_id)["data"]
	var mult := float(data["charm"])
	if data.get("when", "") == "night_or_cave" and not (ctx.get("is_night", false) or ctx.get("in_cave", false)):
		return 1.0
	if data.has("elements") and not target_element in data["elements"]:
		return 1.0
	if data.has("turn") and int(ctx.get("turn", 1)) != int(data["turn"]):
		return 1.0
	return mult


static func status_mult(status: String) -> float:
	match status:
		"drowse", "chill":
			return 2.0
		"":
			return 1.0
		_:
			return 1.5


static func chance(max_hp: int, hp: int, bond_rate: float, charm: float, status: String,
		seen_count: int) -> float:
	var hp_factor := (3.0 * max_hp - 2.0 * hp) / (3.0 * max_hp)
	var friend := FRIENDSHIP_BONUS if seen_count >= SEEN_FOR_BONUS else 1.0
	return clampf(hp_factor * bond_rate * charm * status_mult(status) * friend, 0.0, 1.0)


## One roll decides. Returns {success, chance, shakes, refused}.
## Shakes (0-3) only animate: 3 on success, closer misses shake more.
static func attempt(target: Kin, item_id: String, ctx: Dictionary, rng: Rng) -> Dictionary:
	if target.original_keeper_id != "":
		return {"success": false, "chance": 0.0, "shakes": 0, "refused": true}
	var p := 1.0
	if item_id != HEART_CHARM:
		var sp := target.species()
		p = chance(target.max_hp(), target.hp, float(sp["bond_rate"]),
			charm_mult(item_id, sp["element"], ctx), target.status, int(ctx.get("seen_count", 0)))
	var r := rng.randf()
	var success := r < p
	var shakes := 3 if success else mini(2, int(floor(3.0 * p / maxf(r, 0.000001))))
	return {"success": success, "chance": p, "shakes": shakes, "refused": false}
