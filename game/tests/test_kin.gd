extends "res://tests/test_case.gd"


func test_create_picks_last_four_moves() -> void:
	var k := Kin.create("cindrel", 20, Rng.new(9))
	var ids := k.moves.map(func(m): return m["id"])
	eq(ids, ["stoke", "cinder_claw", "heat_shimmer", "flare_lash"], "last 4 learnset moves <= 20")
	eq(k.moves[0]["uses"], int(GameData.move("stoke")["uses"]), "full uses")
	eq(k.xp, Progression.xp_for_level(20, "medium"), "xp matches level")


func test_round_trip() -> void:
	var k := Kin.create("cindrel", 23, Rng.new(4))
	k.nickname = "Ash"
	k.hp -= 7
	k.status = "scorch"
	k.tp["atk"] = 40
	k.held_item = "learning_charm"
	k.met_location = "fernway"
	k.original_keeper_id = "player"
	k.moves[1]["uses"] = 3
	k.recalc()
	var d := k.to_dict()
	eq(Kin.from_dict(d).to_dict(), d, "direct round trip")
	var via_json: Dictionary = JSON.parse_string(JSON.stringify(d))
	var back := Kin.from_dict(via_json)
	eq(back.to_dict(), d, "JSON round trip")
	eq(back.stat("atk"), k.stat("atk"), "stats recomputed")


func test_party_and_bag_round_trip() -> void:
	var p := Party.new()
	for i in 8:
		p.add(Kin.create("sproutle", 5 + i, Rng.new(i)))
	eq(p.members.size(), 6, "party capped at 6")
	check(p.boxes[0][0] != null and p.boxes[0][1] != null, "overflow to box")
	check(p.deposit(0, 3, 7), "deposit")
	var pd := p.to_dict()
	eq(Party.from_dict(JSON.parse_string(JSON.stringify(pd))).to_dict(), pd, "party round trip")
	var bag := Bag.new()
	bag.add("salve", 2)
	bag.add("bond_charm", 5)
	check(bag.remove("salve"), "remove one")
	check(not bag.remove("salve", 5), "cannot remove more than held")
	eq(bag.count("salve"), 1, "count")
	eq(bag.items_in("charm"), ["bond_charm"], "pocket listing")
	var bd := bag.to_dict()
	eq(Bag.from_dict(JSON.parse_string(JSON.stringify(bd))).to_dict(), bd, "bag round trip")
