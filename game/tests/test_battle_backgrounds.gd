## The painted battle backgrounds and their platform spots.
extends "res://tests/test_case.gd"

const BattleUI := preload("res://scripts/ui/battle_ui.gd")


func _table() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(BattleUI.BG_TABLE))


func test_every_background_in_use_has_a_painting() -> void:
	var table := _table()
	var used := {}
	for file in DirAccess.get_files_at("res://data/maps"):
		if file.ends_with(".json"):
			_collect(JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/" + file)), used)
	_collect(JSON.parse_string(FileAccess.get_file_as_string("res://data/keepers.json")), used)
	check(used.size() > 10, "found the battle backgrounds in use")
	for bg in used:
		check(table.has(bg), "painted background for " + bg)


func test_entries_point_at_paintings_with_platforms_inside_the_image() -> void:
	for bg in _table():
		var entry: Dictionary = _table()[bg]
		check(ResourceLoader.exists(entry["image"]), bg + " painting exists")
		for side in ["player", "enemy"]:
			var p: Array = entry[side]
			check(p[0] > 0.05 and p[0] < 0.95 and p[1] > 0.05 and p[1] < 0.95, bg + " " + side + " spot inside")
		check(entry["player"][1] > entry["enemy"][1], bg + " the player's platform is nearer")
		check(entry["player"][0] < entry["enemy"][0], bg + " the player stands left of the foe")


func test_both_kin_stay_on_screen_above_the_panel_on_phone_and_desktop() -> void:
	for bg in _table():
		var entry: Dictionary = _table()[bg]
		var tex_size: Vector2 = load(entry["image"]).get_size()
		var player := Vector2(entry["player"][0], entry["player"][1])
		var enemy := Vector2(entry["enemy"][0], entry["enemy"][1])
		for view in [Vector2(1280, 720), Vector2(1600, 720), Vector2(1560, 720)]:
			var rect := BattleUI.background_rect(view, tex_size, player)
			check(rect.position.y <= 0.0 and rect.end.y >= view.y, bg + " background covers the screen")
			var feet := rect.position.y + player.y * rect.size.y + 62.0
			check(feet <= view.y - BattleUI.PANEL_H + 10.0, "%s player stands above the panel at %s" % [bg, view])
			var foe := rect.position + enemy * rect.size
			var me := rect.position + player * rect.size
			check(foe.y >= 90.0, "%s foe is below the top edge at %s" % [bg, view])
			check(me.x >= 60.0 and foe.x <= view.x - 60.0, "%s both kin are on screen at %s" % [bg, view])


func _collect(node: Variant, out: Dictionary) -> void:
	if node is Dictionary:
		for k in node:
			if k == "background" and node[k] is String and node[k] != "":
				out[node[k]] = true
			else:
				_collect(node[k], out)
	elif node is Array:
		for v in node:
			_collect(v, out)
