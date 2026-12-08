extends "res://tests/test_case.gd"

const Reachability := preload("res://tests/reachability.gd")


func test_every_map_has_everything_reachable_from_its_spawn() -> void:
	for f in DirAccess.get_files_at("res://data/maps/"):
		if f.ends_with(".json"):
			var id := f.get_basename()
			var missing := Reachability.problems(id)
			check(missing.is_empty(), "%s: cannot reach %s" % [id, ", ".join(missing)])


func test_reachability_flags_a_walled_off_npc_and_a_too_narrow_gap() -> void:
	var m := {
		"image": "res://assets/areas/brookhollow_town.png",
		"scale": 1.5,
		"entries": {"start": [100, 100]},
		# A closed box sealing in the hermit, and a wall at x 300 whose
		# 18px slot is narrower than the player's feet (2 x 16 / 1.5 = 21.3px).
		"blocked": [
			[600, 200, 800, 200, 800, 400, 600, 400, 600, 380, 780, 380, 780, 220, 600, 220],
			[600, 200, 620, 200, 620, 400, 600, 400],
			[300, 0, 320, 0, 320, 500, 300, 500],
			[300, 518, 320, 518, 320, 1024, 300, 1024],
		],
		"npcs": [{"id": "hermit", "pos": [700, 300]}, {"id": "neighbour", "pos": [200, 300]},
			{"id": "beyond", "pos": [450, 300]}],
		"exits": [{"id": "east", "rect": [1500, 400, 36, 100]}],
	}
	var r := Reachability.new(m)
	eq(r.unreachable(), ["exit east", "npc hermit", "npc beyond"] as Array[String], "sealed npc, slot and exit")
	check(r.is_reached(Vector2(200, 400)), "open ground near the spawn is reached")
	m["blocked"][3] = [300, 525, 320, 525, 320, 1024, 300, 1024]
	eq(Reachability.new(m).unreachable(), ["npc hermit"] as Array[String], "a 25px slot fits the player")
