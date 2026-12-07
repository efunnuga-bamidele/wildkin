## Item counts grouped by each item's pocket.
class_name Bag
extends RefCounted

var pockets := {}  ## pocket -> {item_id: count}


func add(id: String, amount: int = 1) -> void:
	var pocket: String = GameData.item(id)["pocket"]
	if not pockets.has(pocket):
		pockets[pocket] = {}
	pockets[pocket][id] = int(pockets[pocket].get(id, 0)) + amount


## Removes `amount` if there are enough. Returns false otherwise.
func remove(id: String, amount: int = 1) -> bool:
	var have := count(id)
	if have < amount:
		return false
	var pocket: Dictionary = pockets[GameData.item(id)["pocket"]]
	if have == amount:
		pocket.erase(id)
	else:
		pocket[id] = have - amount
	return true


func count(id: String) -> int:
	return int(pockets.get(GameData.item(id)["pocket"], {}).get(id, 0))


func items_in(pocket: String) -> Array:
	return pockets.get(pocket, {}).keys()


func to_dict() -> Dictionary:
	return {"pockets": pockets.duplicate(true)}


static func from_dict(d: Dictionary) -> Bag:
	var b := Bag.new()
	for pocket in d["pockets"]:
		for id in d["pockets"][pocket]:
			b.add(id, int(d["pockets"][pocket][id]))
	return b
