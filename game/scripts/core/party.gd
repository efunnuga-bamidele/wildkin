## The player's party (up to 6) and the Kin Box (20 boxes x 30 slots).
class_name Party
extends RefCounted

const MAX_PARTY := 6
const BOX_COUNT := 20
const BOX_SIZE := 30

var members: Array = []  ## Array of Kin
var boxes: Array = []    ## BOX_COUNT arrays of BOX_SIZE slots (Kin or null)


func _init() -> void:
	for b in BOX_COUNT:
		var box: Array = []
		box.resize(BOX_SIZE)
		boxes.append(box)


## Adds to the party, or the first free box slot when the party is full.
## Returns "party", "box" or "" when everything is full.
func add(kin: Kin) -> String:
	if members.size() < MAX_PARTY:
		members.append(kin)
		return "party"
	for box in boxes:
		var slot: int = box.find(null)
		if slot >= 0:
			box[slot] = kin
			return "box"
	return ""


func swap(i: int, j: int) -> void:
	var tmp: Kin = members[i]
	members[i] = members[j]
	members[j] = tmp


## Moves a party member into a box slot. The party keeps at least one kin.
func deposit(index: int, box: int, slot: int) -> bool:
	if members.size() <= 1 or boxes[box][slot] != null:
		return false
	boxes[box][slot] = members[index]
	members.remove_at(index)
	return true


func withdraw(box: int, slot: int) -> bool:
	if members.size() >= MAX_PARTY or boxes[box][slot] == null:
		return false
	members.append(boxes[box][slot])
	boxes[box][slot] = null
	return true


func first_healthy_index() -> int:
	for i in members.size():
		if not members[i].is_fainted():
			return i
	return -1


func all_fainted() -> bool:
	return first_healthy_index() == -1


func heal_all() -> void:
	for k in members:
		k.heal_full()


func to_dict() -> Dictionary:
	var stored: Array = []
	for b in BOX_COUNT:
		for s in BOX_SIZE:
			if boxes[b][s] != null:
				stored.append({"box": b, "slot": s, "kin": boxes[b][s].to_dict()})
	return {"members": members.map(func(k): return k.to_dict()), "boxes": stored}


static func from_dict(d: Dictionary) -> Party:
	var p := Party.new()
	for kd in d["members"]:
		p.members.append(Kin.from_dict(kd))
	for e in d["boxes"]:
		p.boxes[int(e["box"])][int(e["slot"])] = Kin.from_dict(e["kin"])
	return p
