extends "res://tests/test_case.gd"

const MAP_DIR := "res://data/maps/"
## Maps that exits may name before they are authored; the Router shows
## "The path ahead is not open yet" for them.
const KNOWN_MISSING := []
const Overworld := preload("res://scripts/overworld/overworld.gd")
const DirectionalWalkArt := preload("res://scripts/overworld/directional_walk_art.gd")
const GameNode := preload("res://scripts/autoload/game.gd")
const WindFoliage := preload("res://scripts/overworld/wind_foliage.gd")


func _map_ids() -> Array:
	return Array(DirAccess.get_files_at(MAP_DIR)).filter(func(f): return f.ends_with(".json")).map(
		func(f): return f.get_basename())


func _poly(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size() - 1, 2):
		out.append(Vector2(flat[i], flat[i + 1]))
	return out


func test_maps_load_and_exits_lead_somewhere() -> void:
	var ids := _map_ids()
	check(ids.has("brookhollow_town"), "town map exists")
	for id in ids:
		var m := Overworld.load_map(id)
		check(not m.is_empty(), id + " parses")
		check(ResourceLoader.exists(m.get("image", "")), id + " image exists")
		for e in m.get("exits", []):
			check(ids.has(e["to_map"]) or KNOWN_MISSING.has(e["to_map"]),
				"%s exit %s -> %s" % [id, e["id"], e["to_map"]])
			if ids.has(e["to_map"]):
				check(Overworld.load_map(e["to_map"])["entries"].has(e["to_entry"]),
					"%s exit %s entry %s" % [id, e["id"], e["to_entry"]])


func test_entries_and_npcs_are_outside_blocked() -> void:
	for id in _map_ids():
		var m := Overworld.load_map(id)
		var spots: Dictionary = m["entries"].duplicate()
		for n in m.get("npcs", []):
			spots["npc " + n["id"]] = n["pos"]
		for key in spots:
			var p := Vector2(spots[key][0], spots[key][1])
			for poly in m["blocked"]:
				check(not Geometry2D.is_point_in_polygon(p, _poly(poly)), "%s %s is blocked" % [id, key])


## Arriving inside an exit would bounce the player straight back out.
func test_no_entry_sits_inside_an_exit() -> void:
	for id in _map_ids():
		var m := Overworld.load_map(id)
		for key in m["entries"]:
			var p := Vector2(m["entries"][key][0], m["entries"][key][1])
			for e in m.get("exits", []):
				var r := Rect2(e["rect"][0], e["rect"][1], e["rect"][2], e["rect"][3])
				check(not r.grow(8.0).has_point(p), "%s entry %s is inside exit %s" % [id, key, e["id"]])


func test_wild_loss_routes_to_the_most_recent_hearth_shrine() -> void:
	var state := GameState.new_game("Ivy", Rng.new(92))
	eq(Overworld.wild_loss_destination(state), PackedStringArray(["brookhollow_town", "shrine"]),
		"the legacy Brookhollow shrine id still resolves")
	for map_id in _map_ids():
		var data := Overworld.load_map(map_id)
		if data.has("shrine"):
			state.player["last_shrine"] = map_id
			eq(Overworld.wild_loss_destination(state), PackedStringArray([map_id, "shrine"]),
				"the last used shrine chooses its authored arrival")
	state.player["last_shrine"] = "missing"
	eq(Overworld.wild_loss_destination(state), PackedStringArray([GameState.START_MAP, "start"]),
		"an unavailable shrine recovers at home")


## Walking straight down from the home door entry reaches the exit strip on
## the floor before the player's feet touch the wall or the door canopy.
func test_home_door_exit_is_reached_on_the_floor_walking_down() -> void:
	var m := Overworld.load_map("brookhollow_home")
	var entry := Vector2(m["entries"]["door"][0], m["entries"]["door"][1])
	var exit: Array = m["exits"][0]["rect"]
	var r := Rect2(exit[0], exit[1], exit[2], exit[3])
	var radius := Overworld.FEET_RADIUS / float(m["scale"])
	var feet := entry
	var reached := false
	while feet.y < 1024.0:
		if m["blocked"].any(func(poly): return Geometry2D.is_point_in_polygon(feet + Vector2(0, radius), _poly(poly))):
			break
		if r.has_point(feet):
			reached = true
			break
		feet.y += 1.0
	check(reached, "home exit reached at %s before the wall" % feet)
	check(feet.y < 720.0 - radius, "home exit fires above the wall top, at %s" % feet)


func test_blocked_polygons_are_valid() -> void:
	for id in _map_ids():
		for poly in Overworld.load_map(id)["blocked"]:
			check(poly.size() >= 6 and poly.size() % 2 == 0, "%s polygon shape" % id)
			check(not Geometry2D.triangulate_polygon(_poly(poly)).is_empty(), "%s polygon %s" % [id, str(poly.slice(0, 2))])


func test_town_houses_are_blocked() -> void:
	var m := Overworld.load_map("brookhollow_town")
	# Points inside the player's house, the market stall, the shrine and the observatory.
	for p in [Vector2(200, 450), Vector2(1150, 450), Vector2(770, 250), Vector2(1200, 150)]:
		var hit := false
		for poly in m["blocked"]:
			hit = hit or Geometry2D.is_point_in_polygon(p, _poly(poly))
		check(hit, "town point %s is blocked" % p)


func test_each_map_builds() -> void:
	for id in _map_ids():
		var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
		var m := Overworld.load_map(id)
		var entry: String = m["entries"].keys()[0]
		ow.build(id, entry)
		eq(ow.player.position, Vector2(m["entries"][entry][0], m["entries"][entry][1]) * float(m["scale"]), id + " player at entry")
		eq(ow.get_node("Blocked").get_child_count(), m["blocked"].size() + 4 + int(m.has("frostbridge")),
			id + " collision polygons + edges")
		eq(ow.npcs.size(), m.get("npcs", []).size(), id + " npcs")
		ow.free()


func test_talk_prompt_appears_only_near_an_npc() -> void:
	var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
	ow.build("brookhollow_town", "start")
	check(not ow.npcs.is_empty(), "town has people")
	var person: Dictionary = ow.npcs[0]
	ow.player.position = person["node"].position + Vector2(30, 0)
	ow._update_chat_bubbles(false)
	check(person["bubble"].visible, "nearby person offers Talk")
	ow._update_chat_bubbles(true)
	check(not person["bubble"].visible, "dialogue lock hides the prompt")
	ow.player.position += Vector2(5000, 5000)
	ow._update_chat_bubbles(false)
	check(not person["bubble"].visible, "prompt hides beyond talking range")
	ow.free()


func test_thaw_pool_only_opens_the_authored_frostbridge_strip() -> void:
	var ow := Overworld.new()
	ow.build("rimefall_shelter_basin", "start")
	var crossing := Vector2(765, 257)
	check(not ow._ice.visible, "the open water has no ice art")
	check(Geometry2D.is_point_in_polygon(crossing * ow.scale_f, ow._ice_barrier.polygon),
		"the temporary barrier covers the crossing")
	check(not _blocked_at(ow.map, crossing), "the fixed cliff collision leaves room for the bridge")
	check(_blocked_at(ow.map, Vector2(690, 257)), "the water beside it remains blocked")
	ow.free()


func test_wind_sways_painted_canopies_and_grass_reacts_to_player() -> void:
	var ow: Node2D = Overworld.new()
	ow.build("fernway_path_1", "north")
	var background: Sprite2D = ow.get_child(0)
	check(background.material is ShaderMaterial, "tree canopies get wind displacement")
	var foliage: Node2D = ow.get_node("WindFoliage")
	check(not foliage._clumps.is_empty(), "painted grass has animated blades")
	check(not foliage._motes.is_empty(), "wind carries small leaves")
	var clump: Vector2 = foliage._clumps[0]
	var far: float = WindFoliage.blade_sway(clump, clump + Vector2(1000, 0), 0.0, 0)
	var near: float = WindFoliage.blade_sway(clump, clump + Vector2(-10, 0), 0.0, 0)
	check(near > far + 8.0, "walking beside grass bends it away from the player")
	ow.free()


func test_game_new_save_load_round_trip() -> void:
	var dir := "user://test_saves/game_%d" % Time.get_ticks_usec()
	var g: Node = GameNode.new()
	g.saves = SaveSystem.new(dir)
	g.new_game("Ivy", "player_b")
	g.state.party.add(Kin.create("cindrel", 5, Rng.new(1)))
	g.state.world["game_minutes"] = 1234
	eq(g.save_slot(2), OK, "save")
	var before: Dictionary = g.state.to_dict()
	g.new_game("Other", "player_a")
	check(g.load_slot(2), "load")
	eq(g.state.player["name"], "Ivy", "name")
	eq(g.portrait(), "player_b", "look")
	eq(g.state.party.members[0].species_id, "cindrel", "party")
	eq(g.state.to_dict(), before, "whole state")
	g.state.lock_reason = "battle"
	eq(g.autosave(), ERR_BUSY, "no autosave while locked")
	g.saves.delete(2)
	DirAccess.remove_absolute(dir)
	g.free()


func test_encounters_respect_day_and_night() -> void:
	var table := {"day": [["pipwind", 2, 6, 10]], "night": [["gloomrat", 3, 3, 1]]}
	var rng := Rng.new(42)
	for i in 50:
		var d := Encounters.pick(table, false, rng)
		eq(d[0], "pipwind", "day species")
		check(d[1] >= 2 and d[1] <= 6, "day level")
		eq(Encounters.pick(table, true, rng), ["gloomrat", 3], "night")
	eq(Encounters.pick({"day": [["pipwind", 2, 6, 1]]}, true, rng), [], "no night table")
	check(Encounters.is_night(20 * 60) and Encounters.is_night(5 * 60 + 59), "night hours")
	check(not Encounters.is_night(6 * 60) and not Encounters.is_night(19 * 60 + 59), "day hours")
	check(Encounters.is_night(24 * 60 + 2 * 60), "wraps days")


func test_new_game_starts_at_home() -> void:
	var s := GameState.new_game("Ivy", Rng.new(3))
	eq(s.player["map_id"], "brookhollow_home", "start map")
	check(Overworld.load_map(s.player["map_id"])["entries"].has("start"), "home has a start entry")


func test_exits_are_reachable_and_routes_go_both_ways() -> void:
	var ids := _map_ids()
	for id in ids:
		var m := Overworld.load_map(id)
		for e in m.get("exits", []):
			var r: Array = e["rect"]
			var c := Vector2(r[0] + r[2] * 0.5, r[1] + r[3] * 0.5)
			for poly in m["blocked"]:
				check(not Geometry2D.is_point_in_polygon(c, _poly(poly)), "%s exit %s is blocked" % [id, e["id"]])
			if ids.has(e["to_map"]):
				var back: Array = Overworld.load_map(e["to_map"]).get("exits", []).filter(
					func(x): return x["to_map"] == id)
				check(not back.is_empty(), "%s has a way back to %s" % [e["to_map"], id])
	for link in [["brookhollow_town", "fernway_path_1"], ["fernway_path_1", "fernway_path_2"],
			["brookhollow_town", "brookhollow_home"], ["fernway_path_2", "willowmere_trail_a"],
			["willowmere_trail_a", "willowmere_trail_b"], ["willowmere_trail_b", "mossgate_town"],
			["willowmere_trail_b", "thornwood_gate"], ["thornwood_gate", "thornwood_heart"],
			["fernway_path_2", "brinecoast_meadow"], ["brinecoast_meadow", "brinecoast_road"], ["brinecoast_road", "saltreach"]]:
		check(Overworld.load_map(link[0])["exits"].any(func(x): return x["to_map"] == link[1]),
			"%s links to %s" % link)


func test_fernway_encounter_tables() -> void:
	# JSON numbers parse as floats.
	var day := [["glimmerfin", 2.0, 6.0, 20.0], ["pipwind", 2.0, 6.0, 20.0], ["acornling", 2.0, 6.0, 20.0],
		["pebbun", 2.0, 6.0, 20.0], ["emberpup", 3.0, 6.0, 4.0]]
	for id in ["fernway_path_1", "fernway_path_2"]:
		var m := Overworld.load_map(id)
		eq(m["encounters"]["day"], day, id + " day table")
		eq(m["encounters"]["night"], day + [["gloomrat", 3.0, 6.0, 15.0]], id + " night table")
		check(not m["grass"].is_empty(), id + " has tall grass")
		for row in m["encounters"]["night"]:
			GameData.load_all()
			check(GameData.species.has(row[0]), "%s species %s" % [id, row[0]])


## Holds `action` for `seconds` of physics frames through the real movement
## code and returns the player's source-pixel position after each frame.
func _walk(ow: Node2D, start_src: Vector2, action: String, seconds: float) -> Array:
	ow.player.position = start_src * ow.scale_f
	var path: Array = []
	var dt := 1.0 / Engine.physics_ticks_per_second
	var actions := action.split("+")
	for a in actions:
		Input.action_press(a)
	for i in int(seconds / dt):
		ow._physics_process(dt)
		path.append(ow.player.position / ow.scale_f)
	for a in actions:
		Input.action_release(a)
	return path


func _town() -> Node2D:
	GameNode.ensure_input()
	var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
	ow.build("brookhollow_town", "start")
	(Engine.get_main_loop() as SceneTree).root.add_child(ow)
	return ow


func test_player_cannot_walk_into_a_house() -> void:
	var ow := _town()
	var house := PackedVector2Array()
	for poly in ow.map["blocked"]:
		if Geometry2D.is_point_in_polygon(Vector2(200, 780), _poly(poly)):
			house = _poly(poly)
	check(not house.is_empty(), "south-west house is blocked")
	var path := _walk(ow, Vector2(260, 925), "move_up", 2.0)
	check(path[-1].y < 920.0, "player moved up")
	for p in path:
		if Geometry2D.is_point_in_polygon(p, house):
			check(false, "player entered the house at %s" % p)
			break
	ow.free()


func test_player_cannot_walk_into_the_stream_beside_the_bridge() -> void:
	var ow := _town()
	# Open water just north of the bridge's west end, in source pixels.
	var water := Rect2(470, 570, 60, 50)
	var path := _walk(ow, Vector2(430, 590), "move_right", 2.0)
	check(path[-1].x > 435.0, "player moved right")
	for p in path:
		if water.has_point(p):
			check(false, "player walked into the stream at %s" % p)
			break
	ow.free()


func test_overworld_walk_preserves_original_character_art() -> void:
	var ow: Node2D = Overworld.new()
	ow.build("brookhollow_home", "start", "player_avatar")
	var character: Node2D = ow.player_sprite
	var art: Node2D = character.get_node("DirectionalWalk")
	check(GameNode.LOOKS.has("player_avatar"), "the avatar is selectable")
	eq(ow.npcs[0]["sprite"].get_node("DirectionalWalk")._sheets["front"][0]["texture"].resource_path,
		"res://assets/animation/parent_walk.png", "parent uses her dedicated directional art")
	for i in 8:
		character.set_motion(Vector2.LEFT, 2.5)
	eq([art._view, art._mirrored, art._frame], ["left", false, 1], "left profile advances to the passing pose")
	for i in 8:
		character.set_motion(Vector2.RIGHT, 2.5)
	eq([art._view, art._mirrored], ["left", true], "right mirrors the profile")
	for i in 8:
		character.set_motion(Vector2.UP, 2.5)
	eq([art._view, art._mirrored], ["back", false], "up shows the back pose")
	character.set_motion(Vector2.ZERO, 0.0)
	eq([art._view, art._moving], ["back", false], "idle keeps the back view")
	ow.free()



func test_auburn_player_loads_its_own_directional_art() -> void:
	var ow: Node2D = Overworld.new()
	ow.build("brookhollow_home", "start", "player_b")
	var art: Node2D = ow.player_sprite.get_node("DirectionalWalk")
	ow.player_sprite.set_motion(Vector2.UP, 16.0)
	eq(art._view, "back", "moving up uses the auburn character's rear view")
	eq(art._sheets["back"][0]["texture"].resource_path,
		"res://assets/animation/player_b_walk_back.png", "auburn character has her own artwork")
	ow.free()



func test_cast_and_new_character_assets_have_directional_art() -> void:
	var WalkArt := preload("res://scripts/overworld/directional_walk_art.gd")
	for look in GameNode.LOOKS + ["parent", "elder_maren", "shopkeeper", "juno", "order_grunt", "rhea", "tavi", "rowan"]:
		check(ResourceLoader.exists("res://assets/portraits/%s.png" % look), "%s has a dialogue portrait" % look)
		check(WalkArt.supports(look), "%s has a turnaround and walking sheets" % look)
		var art := WalkArt.new(look)
		eq(art._sheets["idle"].size(), 3, "%s has three idle views" % look)
		for view in ["front", "left", "back"]:
			eq(art._sheets[view].size(), 4, "%s has four %s walk frames" % [look, view])
		art.free()



func _bridge_step(ow: Node2D, target: Vector2) -> KinematicCollision2D:
	return ow.player.move_and_collide(target * ow.scale_f - ow.player.position)


func test_brookhollow_bridge_has_open_deck_and_solid_rails() -> void:
	var world := _town()
	world.player.position = Vector2(472, 677) * world.scale_f
	# Below the far-left pier, up the steps, over the deck, then along the
	# path behind the near-right lantern.
	for point in [Vector2(495, 705), Vector2(525, 702), Vector2(540, 688), Vector2(562, 676),
			Vector2(597, 659), Vector2(636, 659), Vector2(677, 659), Vector2(706, 658), Vector2(748, 661)]:
		check(_bridge_step(world, point) == null, "walkable bridge deck at %s" % point)
	world.player.position = Vector2(640, 659) * world.scale_f
	check(_bridge_step(world, Vector2(640, 615)) != null, "far rail prevents walking into the water")
	world.player.position = Vector2(640, 659) * world.scale_f
	check(_bridge_step(world, Vector2(640, 717)) != null, "near rail prevents walking through the parapet")
	world.player.position = Vector2(640, 659) * world.scale_f
	world.push_player(Vector2(0, 70))
	check(world.player.position.y / world.scale_f < 677, "scripted pushes also respect the near rail")
	world.free()


func test_brookhollow_bridge_posts_and_rails_are_not_standable() -> void:
	var r := preload("res://tests/reachability.gd").new(Overworld.load_map("brookhollow_town"))
	var solid := {"far-left pier": Vector2(515, 680), "far-right pier base": Vector2(660, 655),
		"near-left post": Vector2(570, 712), "near-right post": Vector2(722, 665),
		"far rail": Vector2(600, 630), "near rail": Vector2(650, 690)}
	for name in solid:
		check(not r.standable(solid[name]), "feet cannot stand on the bridge's %s" % name)
	for point in [Vector2(500, 704), Vector2(540, 688), Vector2(600, 660), Vector2(660, 660),
			Vector2(696, 656), Vector2(720, 660), Vector2(760, 660)]:
		check(r.is_reached(point), "bridge crossing reaches %s" % point)


func test_brookhollow_near_right_lantern_is_drawn_over_the_path_behind_it() -> void:
	var fg: Dictionary = Overworld.load_map("brookhollow_town")["foreground"][0]
	for point in [Vector2(714, 660), Vector2(722, 645), Vector2(730, 660)]:
		check(Geometry2D.is_point_in_polygon(point, _poly(fg["shape"])), "lantern at %s is foreground" % point)
	check(not Geometry2D.is_point_in_polygon(Vector2(742, 650), _poly(fg["shape"])), "path beside the lantern is not")


func test_fernway_bridge_deck_and_rail_collision() -> void:
	var world: Node2D = Overworld.new()
	world.build("fernway_path_2", "south")
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	world.player.position = Vector2(472, 941) * world.scale_f
	# Below the far-left post, up the steps between the two left posts, over
	# the deck, then out behind the near-right lantern.
	for point in [Vector2(500, 962), Vector2(530, 962), Vector2(546, 956), Vector2(563, 945), Vector2(578, 930),
			Vector2(597, 921), Vector2(615, 915), Vector2(640, 909), Vector2(670, 909), Vector2(700, 909),
			Vector2(728, 908), Vector2(765, 898), Vector2(791, 900)]:
		check(_bridge_step(world, point) == null, "walkable Fernway crossing at %s" % point)
	world.player.position = Vector2(640, 909) * world.scale_f
	check(_bridge_step(world, Vector2(640, 870)) != null, "far parapet is solid")
	world.player.position = Vector2(640, 909) * world.scale_f
	check(_bridge_step(world, Vector2(640, 960)) != null, "near parapet is solid")
	world.free()


func test_fernway_return_exit_follows_the_painted_bridge_approach() -> void:
	var map := Overworld.load_map("fernway_path_2")
	var reach := preload("res://tests/reachability.gd").new(map)
	var exit: Dictionary = map["exits"].filter(func(e): return e["to_map"] == "fernway_path_1")[0]
	var area: Array = exit["rect"]
	var trigger := Rect2(area[0], area[1], area[2], area[3])
	check(trigger.has_point(Vector2(514, 1000)), "the return trigger is on the dirt path west of the stream")
	for y in range(968, 1001, 4):
		check(reach.is_reached(Vector2(514, y)), "straight approach to the return exit at y %d" % y)
	check(not trigger.has_point(Vector2(514, 968)), "arriving from Path 1 does not immediately send the player back")
	eq(exit["to_entry"], "south", "return spawns at the matching end of Path 1")


func test_fernway_bridge_posts_and_rails_are_not_standable() -> void:
	var r := preload("res://tests/reachability.gd").new(Overworld.load_map("fernway_path_2"))
	var solid := {"far-left post base": Vector2(530, 944), "far-right post base": Vector2(690, 900),
		"near-left post top": Vector2(598, 950), "near-right post top": Vector2(757, 920),
		"far rail": Vector2(620, 893), "near rail": Vector2(660, 930)}
	for name in solid:
		check(not r.standable(solid[name]), "feet cannot stand on the Fernway bridge's %s" % name)
	for point in [Vector2(500, 960), Vector2(548, 956), Vector2(580, 928), Vector2(616, 916), Vector2(640, 908),
			Vector2(672, 908), Vector2(700, 908), Vector2(728, 908), Vector2(764, 900)]:
		check(r.is_reached(point), "Fernway bridge crossing reaches %s" % point)


func test_avatar_does_not_animate_from_subpixel_wall_recovery() -> void:
	var WalkArt := preload("res://scripts/overworld/directional_walk_art.gd")
	var art := WalkArt.new("player_avatar")
	art.set_motion(Vector2.UP, 0.08)
	eq([art._moving, art._travel], [false, 0.0], "collision recovery is not walking")
	for i in 8:
		art.set_motion(Vector2.UP, 2.5)
	eq([art._moving, art._frame], [true, 1], "walk phase only advances on real travel")
	art.free()


## Opaque bounds of one drawn frame in the sprite's own space (origin at the feet).
func _drawn_bounds(pose: Dictionary) -> Rect2:
	var image: Image = pose["texture"].get_image()
	var region := Rect2i(pose["region"])
	var tile := image.get_region(region)
	tile.convert(Image.FORMAT_RGBA8)
	var lo := Vector2i(region.size)
	var hi := Vector2i(-1, -1)
	for y in tile.get_height():
		for x in tile.get_width():
			if tile.get_pixel(x, y).a >= 0.5:
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	var used := Rect2(lo, hi - lo + Vector2i.ONE)
	check(used.position.x > 0 and used.position.y > 0 and used.end.x < region.size.x and used.end.y < region.size.y,
		"frame %s is not clipped by its slice" % region)
	return Rect2((used.position - pose["anchor"]) * pose["scale"], used.size * pose["scale"])


func test_walk_frames_are_registered_by_the_feet_and_not_clipped() -> void:
	var WalkArt := preload("res://scripts/overworld/directional_walk_art.gd")
	for look in GameNode.LOOKS + ["parent", "elder_maren", "shopkeeper", "juno", "order_grunt", "rhea", "tavi", "rowan"]:
		var art := WalkArt.new(look)
		for view in ["front", "left", "back"]:
			var first := _drawn_bounds(art._sheets[view][0])
			for i in range(1, 4):
				var b := _drawn_bounds(art._sheets[view][i])
				# Side frames register by the torso instead (test_walk), so the
				# spread legs may shift the box centre there.
				check(view == "left" or absf(b.get_center().x - first.get_center().x) <= 4.0,
					"%s %s frame %d centre x %.1f vs %.1f" % [look, view, i, b.get_center().x, first.get_center().x])
				check(absf(b.end.y - first.end.y) <= 3.0,
					"%s %s frame %d ground %.1f vs %.1f" % [look, view, i, b.end.y, first.end.y])
		art.free()


func test_brookhollow_landmarks_are_solid() -> void:
	var m := Overworld.load_map("brookhollow_town")
	var landmarks := {"hearth shrine": Vector2(780, 330), "shrine roof": Vector2(780, 160),
		"general store": Vector2(1150, 470), "observatory": Vector2(1150, 170), "north-west house": Vector2(260, 230),
		"west house": Vector2(200, 450), "north-east house": Vector2(1380, 350), "south-east house": Vector2(1280, 700),
		"south-west house": Vector2(200, 780), "stream": Vector2(760, 900)}
	for name in landmarks:
		var solid := false
		for poly in m["blocked"]:
			solid = solid or Geometry2D.is_point_in_polygon(landmarks[name], _poly(poly))
		check(solid, "%s is blocked" % name)


func _blocked_at(m: Dictionary, p: Vector2) -> bool:
	for poly in m["blocked"]:
		if Geometry2D.is_point_in_polygon(p, _poly(poly)):
			return true
	return false


func _assert_landmarks(id: String, solid: Dictionary, open: Dictionary) -> void:
	var m := Overworld.load_map(id)
	for name in solid:
		check(_blocked_at(m, solid[name]), "%s %s is blocked" % [id, name])
	for name in open:
		check(not _blocked_at(m, open[name]), "%s %s is walkable" % [id, name])


## True when a foreground piece covers the `body` pixel and sorts in front of
## a player standing with their feet at `feet` (all in source pixels).
func _drawn_over(id: String, feet: Vector2, body: Vector2) -> bool:
	for fg in Overworld.load_map(id).get("foreground", []):
		if Geometry2D.is_point_in_polygon(body, _poly(fg["shape"])) and float(fg["baseline"]) > feet.y:
			return true
	return false


func test_home_landmarks_are_solid() -> void:
	_assert_landmarks("brookhollow_home", {"hearth": Vector2(780, 360), "dining table": Vector2(530, 540),
		"bookshelf": Vector2(1085, 600), "stairs": Vector2(1250, 250), "armchair": Vector2(1250, 540),
		"kitchen stove": Vector2(220, 480), "south wall": Vector2(400, 760),
		"door canopy": Vector2(770, 700), "canopy cap": Vector2(770, 665), "canopy slope": Vector2(880, 710),
		"front door": Vector2(770, 780), "front steps": Vector2(770, 930)},
		{"rug": Vector2(830, 540), "floor above the door": Vector2(770, 630)})
	# The way out is the floor strip just above the door canopy, never the canopy or wall.
	var exit: Dictionary = Overworld.load_map("brookhollow_home")["exits"][0]
	var r := Rect2(exit["rect"][0], exit["rect"][1], exit["rect"][2], exit["rect"][3])
	check(r.end.y <= 720.0 and r.end.y >= 653.0, "home exit is a floor strip touching the door canopy")


func test_fernway_path_1_landmarks_are_solid() -> void:
	_assert_landmarks("fernway_path_1", {"pond": Vector2(850, 600), "pond tree trunk": Vector2(915, 430),
		"market": Vector2(250, 430), "north-west house": Vector2(250, 180), "east house": Vector2(1350, 450),
		"west fence": Vector2(200, 620), "south rocks": Vector2(980, 950), "path rock": Vector2(530, 285),
		"meadow fence": Vector2(1380, 688)},
		{"path beside the pond tree": Vector2(900, 305), "south path": Vector2(650, 900)})
	check(_drawn_over("fernway_path_1", Vector2(900, 315), Vector2(900, 305)), "pond tree canopy hides a player behind it")


func test_fernway_path_2_landmarks_are_solid() -> void:
	_assert_landmarks("fernway_path_2", {"shrine": Vector2(760, 450), "market": Vector2(1100, 720),
		"observatory": Vector2(1250, 400), "stream": Vector2(430, 500), "meadow tree trunk": Vector2(575, 140),
		"west house": Vector2(200, 420), "south-west house": Vector2(180, 700)},
		{"crossroads": Vector2(700, 750), "bridge deck": Vector2(640, 909)})
	check(_drawn_over("fernway_path_2", Vector2(895, 760), Vector2(915, 730)), "market awning hides a player beside it")
	check(_drawn_over("fernway_path_2", Vector2(935, 480), Vector2(915, 455)), "shrine banner hides a player beside it")


func test_saltreach_landmarks_are_solid() -> void:
	_assert_landmarks("saltreach", {"tide hall": Vector2(520, 200), "market": Vector2(870, 330),
		"pier": Vector2(1300, 450), "open sea": Vector2(1300, 150), "lighthouse island": Vector2(1300, 280),
		"well": Vector2(690, 520), "red cottage": Vector2(300, 450), "thatched cottage": Vector2(300, 720),
		"blue cottage": Vector2(870, 760), "beach rock": Vector2(1170, 815), "beach fence": Vector2(1160, 892),
		"south rocks": Vector2(300, 960)},
		{"tide hall steps": Vector2(595, 345), "market front": Vector2(870, 540), "beach": Vector2(1260, 800),
			"west lane": Vector2(60, 410), "cinder road": Vector2(1205, 975)})
	check(_drawn_over("saltreach", Vector2(870, 640), Vector2(870, 630)), "blue cottage roof hides a player behind it")
	check(_drawn_over("saltreach", Vector2(100, 575), Vector2(100, 560)), "west tree canopy hides a player under it")


func test_workroom_preserves_detailed_art_for_all_player_looks() -> void:
	for look in GameNode.LOOKS:
		var world: Node2D = Overworld.new()
		world.build("brookhollow_workroom", "door", look)
		var background: Sprite2D = world.get_child(0)
		eq(background.texture.get_size(), Vector2(1536, 1024), "room keeps the full-resolution texture")
		eq(world.map_size, Vector2(1440, 960), "room returns to its original size")
		near(world.player_sprite.scale.y, 1.85, 0.001, "workroom character is scaled to the furniture")
		eq(world.player.position, Vector2(720, 792), "feet stay aligned to the door spawn")
		check(world.player.find_children("*", "Camera2D", false, false).size() == 1, "camera follows the player through the room")
		check(background.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST, "painted room uses smooth sampling")
		var art: Node2D = world.player_sprite.get_node_or_null("DirectionalWalk")
		check(art != null, "%s has directional art in the workroom" % look)
		if art != null:
			var frame: Dictionary = art._sheets["front"][0]
			check(frame["texture"].resource_path.get_file().begins_with("%s_walk" % look),
				"%s keeps its selected full-resolution walking art" % look)
		world.free()


func test_workroom_notebook_shows_read_prompt_and_records_field_note() -> void:
	var world: Node2D = Overworld.new()
	world.build("brookhollow_workroom", "door")
	var notebook: Dictionary = world.map["signs"][1]
	var rect := Rect2(notebook["rect"][0], notebook["rect"][1], notebook["rect"][2], notebook["rect"][3])
	var prompt: Button = world._sign_prompts[1]
	world._update_chat_bubbles(false)
	check(not prompt.visible, "reading prompt stays hidden at the entrance")
	world.facing = Vector2.UP
	world.player.position = rect.get_center() * world.scale_f + Vector2.DOWN * Overworld.TALK_REACH
	world._update_chat_bubbles(false)
	check(prompt.visible, "reading prompt appears when facing the notebook")
	world.facing = Vector2.RIGHT
	world._update_chat_bubbles(false)
	check(prompt.visible, "reading prompt remains available when walking past the notebook")
	var runner := preload("res://scripts/overworld/story_runner.gd").new(GameState.new_game("Ivy", Rng.new(1)))
	runner.auto = true
	runner.run(notebook["script"])
	var menu := preload("res://scripts/ui/pause_menu.gd")
	check("The Quiet Brook" in menu.journal_lines(runner.flags())[0], "reading records the clue in the Journal")
	world.free()


func test_every_npc_has_full_body_field_art() -> void:
	for filename in DirAccess.get_files_at("res://data/maps"):
		if not filename.ends_with(".json"):
			continue
		var map := Overworld.load_map(filename.get_basename())
		for npc in map.get("npcs", []):
			var art_id: String = npc.get("sprite", npc["portrait"])
			check(DirectionalWalkArt.supports(art_id), "%s needs a full-body walk sheet" % npc["id"])


func test_late_campaign_landmarks_leave_real_openings() -> void:
	var landmarks := {
		"rimefall": [Vector2(765, 219), Vector2(608, 909), Vector2(927, 910)],
		"rimefall_shelter_basin": [Vector2(390, 212), Vector2(690, 257), Vector2(1173, 208),
			Vector2(570, 913), Vector2(907, 911)],
		"ironhold": [Vector2(756, 202), Vector2(551, 924), Vector2(973, 921)],
		"hollowmoor": [Vector2(709, 214), Vector2(620, 881), Vector2(874, 875), Vector2(1500, 485)],
		"stillheart_citadel": [Vector2(766, 290), Vector2(643, 974), Vector2(894, 971)],
		"summit_sanctum": [Vector2(283, 371), Vector2(593, 371), Vector2(940, 371), Vector2(1251, 371),
			Vector2(636, 940), Vector2(891, 941)],
	}
	for map_id in landmarks:
		var map := Overworld.load_map(map_id)
		for point in landmarks[map_id]:
			check(_blocked_at(map, point), "%s has a solid footprint at %s" % [map_id, point])
		check(not _blocked_at(map, Vector2(768, 974)), "%s leaves the centre gate open" % map_id)


func test_resident_patrol_walks_pauses_near_player_and_stops_at_wall() -> void:
	var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
	ow.build("rimefall", "start")
	(Engine.get_main_loop() as SceneTree).root.add_child(ow)
	var actor: Dictionary = ow.npcs.filter(func(n): return n["data"]["id"] == "rimefall_bex")[0]
	var body: CharacterBody2D = actor["node"]
	var start := body.position
	actor["pause"] = 0.0
	for i in 30:
		ow._update_resident_patrols(1.0 / 60.0, false)
	check(body.position.x > start.x + 20.0, "Bex walks toward the next waypoint")

	ow.player.position = body.position + Vector2(75, 0)
	var paused := body.position
	for i in 30:
		ow._update_resident_patrols(1.0 / 60.0, false)
	eq(body.position, paused, "Bex stops within interaction range")

	ow.player.position = Vector2(760, 956) * ow.scale_f
	actor["patrol"] = PackedVector2Array([start, Vector2(505, 260) * ow.scale_f])
	actor["target"] = 1
	for i in 360:
		ow._update_resident_patrols(1.0 / 60.0, false)
		check(not _blocked_at(ow.map, body.position / ow.scale_f), "the resident stays out of the building")
	ow.free()


func _home() -> Node2D:
	GameNode.ensure_input()
	var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
	ow.build("brookhollow_home", "start")
	(Engine.get_main_loop() as SceneTree).root.add_child(ow)
	return ow


func _exit_rect(ow: Node2D, id: String) -> Rect2:
	for e in ow.map["exits"]:
		if e["id"] == id:
			var r: Array = e["rect"]
			return Rect2(r[0], r[1], r[2], r[3])
	return Rect2()


func test_new_game_start_is_not_beside_the_workroom_exit() -> void:
	# On the phone, the first step down or left from the start warped into the
	# Workroom before the player had met their parent.
	var ow := _home()
	var workroom := _exit_rect(ow, "workroom")
	var start: Array = ow.map["entries"]["start"]
	for action in ["move_down", "move_left", "move_down+move_left"]:
		for p in _walk(ow, Vector2(start[0], start[1]), action, 0.4):
			if workroom.has_point(p):
				check(false, "a short %s from the start enters the Workroom exit at %s" % [action, p])
				break
	ow.free()


func test_walking_down_beside_the_door_canopy_leaves_the_house() -> void:
	# On the phone, holding down just right of the door slid the player along the
	# canopy's slope and never reached the front door exit.
	var ow := _home()
	var door := _exit_rect(ow, "front_door")
	for x in [700.0, 770.0, 840.0, 880.0]:
		var path := _walk(ow, Vector2(x, 560), "move_down", 2.0)
		check(path.any(func(p): return door.has_point(p)), "walking down from x=%d reaches the front door" % x)
	# The parent's farewell (Salves, first-time intro) must fire before any way out.
	var farewell: Array = ow.map["triggers"].filter(func(t): return t["id"] == "farewell")[0]["rect"]
	var f := Rect2(farewell[0], farewell[1], farewell[2], farewell[3])
	check(f.position.x <= door.position.x and f.end.x >= door.end.x, "the farewell spans the whole door exit")
	check(f.position.y < door.position.y, "the farewell starts above the door exit")
	ow.free()


func test_workroom_exit_sits_at_the_arch_and_points_up() -> void:
	var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
	ow.build("brookhollow_home", "start")
	var labels := ow.get_children().filter(func(c): return c is Label).map(func(c): return c.text)
	check(labels.has("Workroom ↑"), "the Workroom marker points up into the arch: %s" % [labels])
	check(_exit_rect(ow, "workroom").position.y < 345, "the exit is at the back wall, not mid-floor")
	ow.free()


func test_exit_markers_stay_on_the_map() -> void:
	for id in ["brinecoast_meadow", "brinecoast_road", "fernway_path_2", "thornwood_gate"]:
		var ow: Node2D = load("res://scenes/overworld/overworld.tscn").instantiate()
		ow.build(id, "")
		for c in ow.get_children():
			if c is Label:
				check(c.position.x >= 0 and c.position.x + c.get_minimum_size().x <= ow.map_size.x,
					"%s marker '%s' fits across the map" % [id, c.text])
				check(c.position.y >= 0, "%s marker '%s' is below the top edge" % [id, c.text])
		ow.free()
