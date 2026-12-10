## One walkable map built from res://data/maps/<id>.json. Map coordinates are
## source-image pixels; everything is multiplied by the map's `scale`.
extends Node2D

const WalkSprite := preload("res://scripts/overworld/walk_sprite.gd")
const DIRECTIONS := {"down": Vector2.DOWN, "up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT}
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")
const WindFoliage := preload("res://scripts/overworld/wind_foliage.gd")
const KinSprite := preload("res://scripts/ui/kin_sprite.gd")
const WALK_SPEED := 148.0
const ACCELERATION := 1250.0
const BRAKING := 1800.0
const RUN_FACTOR := 1.8
const FEET_RADIUS := 16.0
const TALK_REACH := 56.0
const RESIDENT_SPEED := 82.0
const RESIDENT_PAUSE := 1.4

var map_id := ""
var map := {}
var scale_f := 1.5
var map_size := Vector2.ZERO
var _sign_prompts: Dictionary = {}
var player: CharacterBody2D
var player_sprite: Node2D
var facing := Vector2.DOWN
var entities := Node2D.new()
var npcs: Array = []  ## [{node, data}]
var _grass: Array = []  ## PackedVector2Array in world coords
var _wind_foliage: Node2D
var _canopy_material: ShaderMaterial
var _lumen: PointLight2D
var _ice: Polygon2D
var _ice_barrier: CollisionPolygon2D
var _nightsight_trail: Node2D
var _grass_travel := 0.0
var _busy := false
var _ready_for_exits := false
## Tests set an auto-mode StoryRunner here; scripts then run without UI.
var test_runner: RefCounted = null


static func load_map(id: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/maps/%s.json" % id))
	return parsed if parsed is Dictionary else {}


func _ready() -> void:
	var game := _game()
	if map_id == "" and game and game.state:
		# A fresh map has nothing running yet. A script that warped (e.g. home
		# after a lost battle) was freed mid-run and never released its lock,
		# which hid the touch controls and froze movement here.
		game.state.lock_reason = ""
		var router := get_node_or_null("/root/Router")
		var entry: String = router.pending_entry if router else ""
		if router:
			router.pending_entry = ""
		build(game.state.player["map_id"], entry, game.portrait())
		if entry.is_empty():
			_restore_position(game.state.player)
		_remember_position(game.state.player)
		game.clock_running = true
		if game.state.can_save():
			game.autosave()
	refresh_npcs()
	_ready_for_exits = false
	await get_tree().create_timer(0.3).timeout
	_ready_for_exits = true


func _exit_tree() -> void:
	var game := _game()
	if game:
		game.clock_running = false


## Builds the map; split from _ready so tests can build without autoloads.
func build(id: String, entry_id: String, portrait: String = "player_a") -> void:
	map_id = id
	map = load_map(id)
	if _state():
		_state().visit_map(id)
	scale_f = float(map.get("scale", 1.5))
	var character_scale := float(map.get("character_scale", 1.0))
	var bg := Sprite2D.new()
	bg.texture = load(map["image"])
	if map.get("pixel_art", false):
		bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	WindFoliage.apply_canopy_wind(bg, id)
	_canopy_material = bg.material as ShaderMaterial
	bg.centered = false
	var layout_size := coordinate_size(map, bg.texture)
	var art_scale := bg.texture.get_size() / layout_size
	bg.scale = Vector2(scale_f, scale_f) / art_scale
	add_child(bg)
	map_size = layout_size * scale_f
	if map.has("nightsight_trail"):
		_build_nightsight_trail()
	var walls := StaticBody2D.new()
	walls.name = "Blocked"
	add_child(walls)
	if map.has("frostbridge"):
		_build_frostbridge(walls)
	for poly in map.get("blocked", []):
		var cp := CollisionPolygon2D.new()
		cp.polygon = _pts(poly)
		walls.add_child(cp)
	for edge in [[Vector2.ZERO, Vector2(map_size.x, 0)], [Vector2(map_size.x, 0), map_size],
			[map_size, Vector2(0, map_size.y)], [Vector2(0, map_size.y), Vector2.ZERO]]:
		var seg := SegmentShape2D.new()
		seg.a = edge[0]
		seg.b = edge[1]
		var cs := CollisionShape2D.new()
		cs.shape = seg
		walls.add_child(cs)
	for poly in map.get("grass", []):
		_grass.append(_pts(poly))
	_wind_foliage = WindFoliage.new()
	_wind_foliage.name = "WindFoliage"
	add_child(_wind_foliage)
	entities.y_sort_enabled = true
	add_child(entities)
	for exit in map.get("exits", []):
		if exit.has("label"):
			var marker := Label.new()
			marker.text = "%s %s" % [exit["label"], exit.get("arrow", "↓")]
			marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
			marker.add_theme_font_size_override("font_size", 20)
			marker.add_theme_color_override("font_outline_color", Color("#291f23"))
			marker.add_theme_constant_override("outline_size", 7)
			var opening := _rect(exit["rect"])
			marker.position = Vector2(opening.get_center().x, opening.position.y) * scale_f
			marker.position -= Vector2(marker.get_minimum_size().x * 0.5, 30)
			# Keep markers for exits on the map's edge fully on the map.
			marker.position.x = clampf(marker.position.x, 8.0,
				maxf(8.0, map_size.x - marker.get_minimum_size().x - 8.0))
			marker.position.y = maxf(marker.position.y, 8.0)
			add_child(marker)
	for foreground in map.get("foreground", []):
		_add_foreground(bg.texture, foreground, art_scale)
	for n in map.get("npcs", []):
		var route: Array = n.get("patrol", [])
		var body: PhysicsBody2D = StaticBody2D.new() if route.is_empty() else CharacterBody2D.new()
		body.position = _v(n["pos"])
		var cs := CollisionShape2D.new()
		cs.shape = CircleShape2D.new()
		cs.shape.radius = FEET_RADIUS + 6.0
		body.add_child(cs)
		var sprite := WalkSprite.new()
		sprite.scale = Vector2.ONE * character_scale
		body.add_child(sprite)
		# "sprite" selects field art independently of the dialogue portrait.
		sprite.setup(n.get("sprite", n["portrait"]))
		sprite.set_motion(DIRECTIONS.get(n.get("facing", "down"), Vector2.DOWN), 0.0)
		var bubble := _chat_bubble()
		bubble.position.y -= 104.0 * (character_scale - 1.0)
		bubble.pressed.connect(interact)
		body.add_child(bubble)
		entities.add_child(body)
		var actor := {"node": body, "data": n, "shape": cs, "sprite": sprite, "bubble": bubble}
		if not route.is_empty():
			var points := PackedVector2Array([body.position])
			for waypoint in route:
				points.append(_v(waypoint))
			actor.merge({"patrol": points, "target": 1, "pause": RESIDENT_PAUSE,
				"speed": 0.0})
		npcs.append(actor)
	refresh_npcs()
	player = CharacterBody2D.new()
	player.name = "Player"
	player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	shape.shape.radius = FEET_RADIUS
	player.add_child(shape)
	player_sprite = WalkSprite.new()
	player_sprite.scale = Vector2.ONE * character_scale
	player_sprite.indoor_shadow = map.get("indoors", false)
	player.add_child(player_sprite)
	player_sprite.setup(portrait)
	var entries: Dictionary = map.get("entries", {})
	var pos: Array = entries.get(entry_id, entries.values()[0] if not entries.is_empty() else [100, 100])
	player.position = _v(pos)
	entities.add_child(player)
	if map.get("lumen_lighting", false):
		_build_lumen_lighting()
	var signs: Array = map.get("signs", [])
	for index in signs.size():
		var sign_data: Dictionary = signs[index]
		if sign_data.has("prompt"):
			var prompt := _chat_bubble()
			prompt.text = str(sign_data["prompt"])
			prompt.position = _rect(sign_data["rect"]).get_center() * scale_f - Vector2(48, 170)
			prompt.pressed.connect(interact)
			add_child(prompt)
			_sign_prompts[index] = prompt
	_wind_foliage.configure(id, map.get("grass", []), scale_f, player, map_size, map.get("indoors", false))
	_wind_foliage.set_background_wind(_canopy_material)
	if map.has("sunbeam"):
		var sunbeam := _rect(map["sunbeam"])
		_wind_foliage.configure_sunbeam(Rect2(sunbeam.position * scale_f, sunbeam.size * scale_f))
	var cam := Camera2D.new()
	cam.name = "FollowCamera"
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(map_size.x)
	cam.limit_bottom = int(map_size.y)
	# Moves on physics ticks; physics interpolation smooths it between them.
	cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	player.add_child(cam)
	if map.get("fill_viewport", false) and is_inside_tree():
		var viewport := get_viewport()
		var fit := func() -> void:
			var visible_size := viewport.get_visible_rect().size
			var zoom_factor := maxf(1.0, maxf(visible_size.x / map_size.x, visible_size.y / map_size.y))
			cam.zoom = Vector2.ONE * zoom_factor
			cam.reset_smoothing()
		fit.call()
		viewport.size_changed.connect(fit)
		cam.tree_exiting.connect(func(): viewport.size_changed.disconnect(fit))


func _build_lumen_lighting() -> void:
	var ambient := CanvasModulate.new()
	ambient.color = Color(0.72, 0.75, 0.83)
	add_child(ambient)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var glow := GradientTexture2D.new()
	glow.width = 256
	glow.height = 256
	glow.gradient = gradient
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	_lumen = PointLight2D.new()
	_lumen.texture = glow
	_lumen.texture_scale = 3.2
	_lumen.energy = 0.65
	_lumen.color = Color("#c4e6ff")
	_lumen.position.y = -36
	player.add_child(_lumen)
	_refresh_lumen()


func _refresh_lumen() -> void:
	if _lumen:
		var state := _state()
		_lumen.enabled = state != null and state.can_use_lumen()


func _build_frostbridge(walls: StaticBody2D) -> void:
	var bridge: Dictionary = map["frostbridge"]
	_ice_barrier = CollisionPolygon2D.new()
	_ice_barrier.polygon = _pts(bridge["barrier"])
	walls.add_child(_ice_barrier)
	_ice = Polygon2D.new()
	_ice.polygon = _pts(bridge["ice"])
	_ice.color = Color("#9ec7dddc")
	add_child(_ice)
	for seam in bridge["seams"]:
		var crack := Line2D.new()
		crack.points = _pts(seam)
		crack.width = 2.0
		crack.default_color = Color("#e4f5facc")
		crack.antialiased = true
		_ice.add_child(crack)
	_refresh_frostbridge()


func _refresh_frostbridge() -> void:
	if _ice == null:
		return
	var state := _state()
	var formed: bool = state != null and state.story["flags"].get(map["frostbridge"]["flag"], false)
	_ice.visible = formed
	_ice_barrier.set_deferred("disabled", formed)


func _build_nightsight_trail() -> void:
	_nightsight_trail = Node2D.new()
	_nightsight_trail.visible = false
	add_child(_nightsight_trail)
	for at in map["nightsight_trail"]:
		var glyph := Line2D.new()
		glyph.points = PackedVector2Array([Vector2(-7, 2), Vector2(0, -5), Vector2(7, 2), Vector2(0, 7)])
		glyph.closed = true
		glyph.width = 2.3
		glyph.antialiased = true
		glyph.default_color = Color("#c9b4f3")
		glyph.position = _v(at)
		_nightsight_trail.add_child(glyph)


static func coordinate_size(data: Dictionary, texture: Texture2D) -> Vector2:
	if data.has("coordinate_size"):
		var dimensions: Array = data["coordinate_size"]
		return Vector2(dimensions[0], dimensions[1])
	return texture.get_size()


## Repaint the near side of a tall object in the same feet-sorted layer as people.
func _add_foreground(texture: Texture2D, data: Dictionary, art_scale: Vector2) -> void:
	var baseline := float(data["baseline"]) * scale_f
	var positions := _pts(data["shape"])
	var uvs := PackedVector2Array()
	for i in positions.size():
		uvs.append(positions[i] / scale_f * art_scale)
		positions[i].y -= baseline
	var piece := Polygon2D.new()
	piece.position.y = baseline
	piece.polygon = positions
	piece.uv = uvs
	piece.texture = texture
	entities.add_child(piece)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var game := _game()
	var locked: bool = _busy or (game != null and game.state != null and game.state.lock_reason != "")
	var dir := Vector2.ZERO if locked else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO:
		facing = dir.normalized()
	var running := Input.is_action_pressed("run")
	var desired := dir * WALK_SPEED * (RUN_FACTOR if running else 1.0)
	var acceleration := BRAKING if dir == Vector2.ZERO else ACCELERATION
	player.velocity = Vector2.ZERO if locked else player.velocity.move_toward(desired, acceleration * delta)
	var before := player.position
	player.move_and_slide()
	var travel := player.position - before
	var moved := travel.length()
	if _canopy_material != null:
		_canopy_material.set_shader_parameter("player_uv", player.position / map_size)
		_canopy_material.set_shader_parameter("player_reaction", clampf(moved / 3.0, 0.0, 1.0))
	player_sprite.set_motion(travel.normalized() if moved > 0.1 else dir, moved, running)
	_update_resident_patrols(delta, locked)
	_update_chat_bubbles(locked)
	if locked:
		return
	if game and game.state and moved > 0.0:
		_remember_position(game.state.player)
	if _check_triggers():
		return
	_check_exits()
	if moved > 0.0 and in_grass(player.position):
		_grass_travel += moved / scale_f
		while _grass_travel >= Encounters.STEP_PX and not _busy:
			_grass_travel -= Encounters.STEP_PX
			_roll_encounter()


func _remember_position(data: Dictionary) -> void:
	data["position_map"] = map_id
	data["tile_x"] = roundi(player.position.x / scale_f)
	data["tile_y"] = roundi(player.position.y / scale_f)


func _restore_position(data: Dictionary) -> void:
	# Legacy saves have coordinates without a reliable map association.
	if data.get("position_map") != map_id:
		return
	var x: Variant = data.get("tile_x")
	var y: Variant = data.get("tile_y")
	if not (x is int and y is int):
		return
	var point := Vector2(x, y)
	if not Rect2(Vector2.ZERO, map_size).grow(-FEET_RADIUS).has_point(point * scale_f):
		return
	for polygon in map.get("blocked", []):
		if Geometry2D.is_point_in_polygon(point * scale_f, _pts(polygon)):
			return
	for exit in map.get("exits", []):
		if _rect(exit["rect"]).has_point(point):
			return
	player.position = point * scale_f
	player.reset_physics_interpolation()
	player.get_node("FollowCamera").reset_smoothing()


func _update_resident_patrols(delta: float, locked: bool) -> void:
	for actor in npcs:
		if not actor.has("patrol") or not actor["node"].visible:
			continue
		var body: CharacterBody2D = actor["node"]
		var sprite: Node2D = actor["sprite"]
		var toward_player := player.position - body.position
		var nearby := toward_player.length_squared() < pow(TALK_REACH * 1.8, 2.0)
		if locked or nearby or actor["pause"] > 0.0:
			sprite.set_motion(toward_player.normalized() if nearby and not locked else Vector2.ZERO, 0.0)
			actor["speed"] = 0.0
			if not locked and not nearby:
				actor["pause"] -= delta
			continue
		var route: PackedVector2Array = actor["patrol"]
		var goal := route[int(actor["target"])]
		var start := body.position
		var direction := start.direction_to(goal)
		actor["speed"] = move_toward(float(actor["speed"]), RESIDENT_SPEED, ACCELERATION * 0.33 * delta)
		var step := start.move_toward(goal, float(actor["speed"]) * delta) - start
		var collision := body.move_and_collide(step)
		sprite.set_motion(direction, start.distance_to(body.position) if collision == null else 0.0)
		if collision != null or body.position.distance_squared_to(goal) < 1.0:
			actor["target"] = (int(actor["target"]) + 1) % route.size()
			actor["pause"] = RESIDENT_PAUSE


func _unhandled_input(event: InputEvent) -> void:
	if _busy or player == null:
		return
	if event.is_action_pressed("confirm"):
		get_viewport().set_input_as_handled()
		interact()
	elif event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		_open_menu()


func in_grass(world_pos: Vector2) -> bool:
	for poly in _grass:
		if Geometry2D.is_point_in_polygon(world_pos, poly):
			return true
	return false


## Talks to, reads or uses whatever is just in front of the player.
func interact() -> void:
	if _busy or player == null:
		return
	var probe := player.position + facing * TALK_REACH
	var near := _chat_target()
	if not near.is_empty():
		_sfx("interact")
		if near["data"].has("script"):
			_run_locked("cutscene", func(): await run_script(near["data"]["script"]))
		else:
			_run_locked("cutscene", func(): await _router().say(near["data"]["dialogue"], near["data"]["portrait"]))
		return
	var src := probe / scale_f
	var sign_index := _target_sign(src)
	if sign_index >= 0:
		var sign_data: Dictionary = map["signs"][sign_index]
		_sfx("interact")
		if sign_data.has("script"):
			_run_locked("cutscene", func(): await run_script(sign_data["script"]))
		else:
			_run_locked("cutscene", func(): await _router().say([sign_data["text"]]))
		return
	if map.has("shrine") and _rect(map["shrine"]["rect"]).grow(12).has_point(src):
		_sfx("heal")
		var game := _game()
		if game and game.state:
			game.state.party.heal_all()
			game.state.visit_shrine(map_id)
		await _run_locked("cutscene", func(): await _router().say(
			["The Hearth Shrine's warm light washes over you.", "Your kin are fully restored."]))
		if game:
			game.autosave()


func _chat_target() -> Dictionary:
	if player == null:
		return {}
	var nearest := {}
	var best := TALK_REACH * 1.7
	for n in npcs:
		if not n["node"].visible:
			continue
		var distance: float = player.position.distance_to(n["node"].position)
		if distance < best:
			best = distance
			nearest = n
	return nearest


func _update_chat_bubbles(locked: bool) -> void:
	if _nightsight_trail:
		var state := _state()
		_nightsight_trail.visible = state != null and state.can_use_nightsight()
	var near := {} if locked else _chat_target()
	for n in npcs:
		n["bubble"].visible = n == near
	if not _sign_prompts.is_empty():
		var target := -1
		if not locked and near.is_empty():
			target = _target_sign((player.position + facing * TALK_REACH) / scale_f)
		for index in _sign_prompts:
			_sign_prompts[index].visible = index == target


func _target_sign(probe: Vector2) -> int:
	var signs: Array = map.get("signs", [])
	var nearby := -1
	var best_distance := TALK_REACH / scale_f
	var feet := player.position / scale_f
	for index in signs.size():
		if signs[index].get("nightsight", false):
			var state := _state()
			if state == null or not state.can_use_nightsight():
				continue
		var bounds := _rect(signs[index]["rect"])
		if bounds.has_point(probe):
			return index
		if _sign_prompts.has(index):
			var closest := feet.clamp(bounds.position, bounds.end)
			var distance := feet.distance_to(closest)
			if distance <= best_distance:
				best_distance = distance
				nearby = index
	return nearby


func _chat_bubble() -> Button:
	var button := Button.new()
	button.text = "Talk"
	button.position = Vector2(-48, -154)
	button.size = Vector2(96, 42)
	button.visible = false
	button.focus_mode = Control.FOCUS_NONE
	button.z_index = 3
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", Color("#233D38"))
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#FFF4D6") if state != "pressed" else Color("#F4D58A")
		style.set_corner_radius_all(13)
		style.set_border_width_all(2)
		style.border_color = Color("#C79645")
		button.add_theme_stylebox_override(state, style)
	return button


func _sfx(name: String, pitch: float = 1.0) -> void:
	var sound := get_node_or_null("/root/Sfx")
	if sound != null:
		sound.play(name, pitch)


## Runs the first trigger whose area holds the player and whose flags pass.
## Scripts set the flags that stop their trigger firing again.
func _check_triggers() -> bool:
	var state := _state()
	if state == null:
		return false
	var src := player.position / scale_f
	for t in map.get("triggers", []):
		if _rect(t["rect"]).has_point(src) and StoryRunner.passes(state.story["flags"], t):
			_run_locked("cutscene", func(): await run_script(t["script"]))
			return true
	return false


func run_script(steps: Array) -> void:
	var runner: RefCounted = test_runner
	if runner == null:
		runner = StoryRunner.new(_state(), _game().rng)
		runner.router = _router()
	runner.host = self
	await runner.run(steps)
	if is_inside_tree():
		refresh_npcs()
		_refresh_frostbridge()
		if runner.autosave_requested:
			var game := _game()
			if game and game.state:
				game.state.lock_reason = ""
				game.autosave()


## Shows the NPCs whose requires/unless flags pass and hides the rest.
func refresh_npcs() -> void:
	var state := _state()
	var flags: Dictionary = state.story["flags"] if state else {}
	for n in npcs:
		var on := StoryRunner.passes(flags, n["data"])
		n["node"].visible = on
		n["shape"].set_deferred("disabled", not on)


func move_npc(id: String, src_pos: Vector2, instant: bool = false) -> void:
	for n in npcs:
		if n["data"]["id"] == id:
			n["node"].visible = true
			n["shape"].set_deferred("disabled", false)
			var to := src_pos * scale_f
			if instant or not is_inside_tree():
				n["node"].position = to
				if n["node"].is_inside_tree():
					n["node"].reset_physics_interpolation()
				return
			var body: PhysicsBody2D = n["node"]
			var sprite: Node2D = n["sprite"]
			var direction := body.position.direction_to(to)
			var duration := clampf(body.position.distance_to(to) / WALK_SPEED, 0.1, 1.5)
			var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			tw.tween_method(func(position: Vector2):
				sprite.set_motion(direction, body.position.distance_to(position))
				body.position = position, body.position, to, duration)
			await tw.finished
			sprite.set_motion(direction, 0.0)
			return


func hide_npc(id: String) -> void:
	for n in npcs:
		if n["data"]["id"] == id:
			n["node"].visible = false
			n["shape"].set_deferred("disabled", true)


func push_player(by_src: Vector2) -> void:
	player.move_and_collide(by_src * scale_f)
	var game := _game()
	if game and game.state and game.state.player["map_id"] == map_id:
		_remember_position(game.state.player)


## Scripted shoreline crossings use authored waypoints over water. Restore
## land collision before giving the movement controls back.
func ride_tidewalk(partner: Kin, route: Array) -> void:
	var mask := player.collision_mask
	player.collision_mask = 0
	player.velocity = Vector2.ZERO
	var mount := Sprite2D.new()
	var art := KinSprite.art_path(partner, false)
	if ResourceLoader.exists(art):
		mount.texture = load(art)
		var bounds := mount.texture.get_size()
		mount.scale *= minf(118.0 / bounds.x, 104.0 / bounds.y)
		mount.position.y = -36
	player.add_child(mount)
	var wake := Line2D.new()
	wake.points = PackedVector2Array([Vector2(-62, -34), Vector2(-24, -23), Vector2.ZERO,
		Vector2(-24, 23), Vector2(-62, 34)])
	wake.width = 3.0
	wake.default_color = Color("#e0ffffa0")
	wake.antialiased = true
	player.add_child(wake)
	player.move_child(wake, 0)
	player.move_child(mount, 1)
	var sprite_height: float = player_sprite.position.y
	player_sprite.position.y = sprite_height - 35.0
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var from := player.position
	for waypoint in route:
		var to := _v(waypoint)
		var direction := from.direction_to(to)
		var duration := maxf(0.05, from.distance_to(to) / 210.0)
		tween.tween_callback(func():
			facing = direction
			wake.rotation = direction.angle()
			player_sprite.set_motion(direction, 0.0))
		tween.tween_property(player, "position", to, duration)
		from = to
	await tween.finished
	player.collision_mask = mask
	player_sprite.position.y = sprite_height
	wake.queue_free()
	mount.queue_free()
	var state := _state()
	if state:
		_remember_position(state.player)


func _check_exits() -> void:
	if not _ready_for_exits:
		return
	var src := player.position / scale_f
	for e in map.get("exits", []):
		if _rect(e["rect"]).has_point(src):
			_busy = true
			var ok: bool = await _router().go_to_map(e["to_map"], e["to_entry"])
			if not ok:
				player.move_and_collide(-facing * 24.0)
			_busy = false
			return


func _roll_encounter() -> void:
	var game := _game()
	if game == null or game.state == null or game.state.party.all_fainted():
		return
	if not game.rng.chance(Encounters.CHANCE):
		return
	var night := Encounters.is_night(game.state.world["game_minutes"])
	var pick := Encounters.pick(map.get("encounters", {}), night, game.rng)
	if pick.is_empty():
		return
	var wild := Kin.create(pick[0], Encounters.postgame_level(pick[1], game.state.story["flags"]), game.rng)
	Encounters.apply_lens(wild, game.state.bag, game.rng)
	wild.met_location = map_id
	var seen_count: int = game.state.record_seen(wild.species_id)
	var mine := Party.new()
	mine.members = game.state.party.members
	var foes := Party.new()
	foes.add(wild)
	var config := {"kind": "wild", "ai_tier": 0, "player_party": mine,
		"enemy_party": foes, "background": "bg_grass_night" if night else "bg_grass_day",
		"bag": game.state.bag, "level_cap": game.level_cap(), "is_night": night,
		"seen_counts": {wild.species_id: seen_count},
		"map_id": map_id}
	_busy = true
	var out := {}
	await _router().start_battle(config, func(r: Dictionary): out.merge(r))
	# A loss warps home; stay busy so no exit or encounter fires during the fade.
	_busy = await _after_wild_battle(out)


## Applies a wild battle's outcome to the save: bonded kin join the party
## (or the box when it is full), a loss returns the player to a recovery point.
## True when the player is leaving this map.
func _after_wild_battle(out: Dictionary) -> bool:
	var game := _game()
	var state = game.state
	match str(out.get("result", "")):
		"won":
			state.stats["battles_won"] = int(state.stats.get("battles_won", 0)) + 1
		"bonded":
			var kin: Kin = out.get("bonded", null)
			if kin != null:
				var where: String = state.record_bond(kin, map_id)
				if where == "box":
					await _router().say(["%s was sent to the Kin Box." % kin.display_name()])
		"lost":
			var lost_coins := int(int(state.player.get("coins", 0)) / 10)
			state.player["coins"] = int(state.player.get("coins", 0)) - lost_coins
			state.party.heal_all()
			var destination := wild_loss_destination(state)
			var location := "home" if destination[0] == GameState.START_MAP else "to the last Hearth Shrine"
			state.lock_reason = "cutscene"
			await _router().say(["You hurried %s to rest..." % location,
				"You dropped %d coins on the way." % lost_coins])
			_router().go_to_map(destination[0], destination[1])
			return true
	return false


static func wild_loss_destination(state: GameState) -> PackedStringArray:
	var shrine_map := str(state.player.get("last_shrine", ""))
	if shrine_map == "brookhollow":
		shrine_map = "brookhollow_town"
	if FileAccess.file_exists("res://data/maps/%s.json" % shrine_map):
		var data := load_map(shrine_map)
		if data.get("entries", {}).has("shrine"):
			return PackedStringArray([shrine_map, "shrine"])
	return PackedStringArray([GameState.START_MAP, "start"])


func _open_menu() -> void:
	var menu := preload("res://scripts/ui/pause_menu.gd").new()
	_run_locked("menu", func():
		add_child(menu)
		await menu.closed
		menu.queue_free()
		_refresh_lumen())


## Runs an async step with movement stopped and lock_reason set.
func _run_locked(reason: String, step: Callable) -> void:
	_busy = true
	var game := _game()
	if game and game.state:
		game.state.lock_reason = reason
	await step.call()
	if game and game.state and game.state.lock_reason == reason:
		game.state.lock_reason = ""
	_busy = false


func _pts(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size() - 1, 2):
		out.append(Vector2(flat[i], flat[i + 1]) * scale_f)
	return out


func _v(a: Array) -> Vector2:
	return Vector2(a[0], a[1]) * scale_f


static func _rect(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])


func _state() -> GameState:
	var game := _game()
	return game.state if game else null


func _game() -> Node:
	return get_node_or_null("/root/Game") if is_inside_tree() else null


func _router() -> Node:
	return get_node_or_null("/root/Router")
