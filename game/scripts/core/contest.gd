## Kin Contests in Voltara: a kin shows off one quality against three rival
## entries of the same rank. Scores come from the kin's own stats plus a
## small appeal roll, so training a kin is what wins.
class_name Contest
extends RefCounted

const CATEGORIES := {
	"charm": "Charm", "grace": "Grace", "might": "Might", "wit": "Wit"}
## rank id -> [title, rival level, rival species, prize coins, prize item]
const RANKS := {
	"normal": ["Normal Rank", 20, ["petalpip", "pebbun", "buzzbit"], 1500, "swift_charm"],
	"great": ["Great Rank", 40, ["skyfang", "hexcat", "geodon"], 4000, "learning_charm"],
	"master": ["Master Rank", 60, ["tempestral", "nocturrine", "prismadon"], 9000, "master_charm"],
}
const RANK_ORDER := ["normal", "great", "master"]


static func quality(kin: Kin, category: String) -> int:
	match category:
		"might":
			return kin.stat("atk")
		"grace":
			return kin.stat("spd")
		"wit":
			return kin.stat("foc")
		_:
			return int(kin.friendship * 0.5) + int(kin.stat("res") * 0.5)


static func score(kin: Kin, category: String, rng: Rng) -> int:
	return quality(kin, category) + rng.randi_range(0, 15)


## The ranks a player may enter: Great after any Normal win, Master after any Great win.
static func open_ranks(flags: Dictionary) -> Array:
	var out := ["normal"]
	for i in range(1, RANK_ORDER.size()):
		var below: String = RANK_ORDER[i - 1]
		if CATEGORIES.keys().any(func(c): return flags.get("contest_%s_%s" % [c, below], false)):
			out.append(RANK_ORDER[i])
	return out


## Scores for the player's kin and three rivals, best first: [[name, score, is_player]].
static func judge(kin: Kin, category: String, rank: String, rng: Rng) -> Array:
	var r: Array = RANKS[rank]
	var rows := [[kin.display_name(), score(kin, category, rng), true]]
	for sp in r[2]:
		var rival := Kin.create(str(sp), int(r[1]), rng)
		rows.append([rival.display_name(), score(rival, category, rng), false])
	rows.sort_custom(func(a, b): return a[1] > b[1] or (a[1] == b[1] and a[2]))
	return rows


static func all_won(flags: Dictionary, rank: String) -> bool:
	return CATEGORIES.keys().all(func(c): return flags.get("contest_%s_%s" % [c, rank], false))
