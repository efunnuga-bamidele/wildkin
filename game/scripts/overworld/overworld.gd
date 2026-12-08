## One walkable map built from res://data/maps/<id>.json. Map coordinates are
## source-image pixels; everything is multiplied by the map's `scale`.
extends Node2D

const WalkSprite := preload("res://scripts/overworld/walk_sprite.gd")
const DIRECTIONS := {"down": Vector2.DOWN, "up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT}
const StoryRunner := preload("res://scripts/overworld/story_runner.gd")
const WindFoliage := preload("res://scripts/overworld/wind_foliage.gd")
const WALK_SPEED := 148.0
const ACCELERATION := 1250.0
const BRAKING := 1800.0
const RUN_FACTOR := 1.8
const FEET_RADIUS := 16.0
const TALK_REACH := 56.0

var map_id := ""
var map := {}
var scale_f := 1.5
var map_size := Vector2.ZERO
var player: CharacterBody2D
var player_sprite: Node2D
var facing := Vector2.DOWN
var entities := Node2D.new()
var npcs: Array = []  ## [{node, data}]
var _grass: Array = []  ## PackedVector2Array in world coords
var _wind_foliage: Node2D
var _canopy_material: ShaderMaterial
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
		build(game.state.player["map_id"], router.pending_entry if router else "", game.portrait())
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
	scale_f = float(map.get("scale", 1.5))
	var bg := Sprite2D.new()
	bg.texture = load(map["image"])
	WindFoliage.apply_canopy_wind(bg, id)
	_canopy_material = bg.material as ShaderMaterial
	bg.centered = false
	bg.scale = Vector2(scale_f, scale_f)
	add_child(bg)
	map_size = bg.texture.get_size() * scale_f
	var walls := StaticBody2D.new()
	walls.name = "Blocked"
	add_child(walls)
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
	for foreground in map.get("foreground", []):
		_add_foreground(bg.texture, foreground)
	for n in map.get("npcs", []):
		var body := StaticBody2D.new()
		body.position = _v(n["pos"])
		var cs := CollisionShape2D.new()
		cs.shape = CircleShape2D.new()
		cs.shape.radius = FEET_RADIUS + 6.0
		body.add_child(cs)
		var sprite := WalkSprite.new()
		body.add_child(sprite)
		# "sprite" picks the overworld look for people with a dialogue portrait but no walk art.
		sprite.setup(n.get("sprite", n["portrait"]), Color(0.98, 0.84, 0.55))
		sprite.set_motion(DIRECTIONS.get(n.get("facing", "down"), Vector2.DOWN), 0.0)
		var bubble := _chat_bubble()
		bubble.pressed.connect(interact)
		body.add_child(bubble)
		entities.add_child(body)
		npcs.append({"node": body, "data": n, "shape": cs, "sprite": sprite, "bubble": bubble})
	refresh_npcs()
	player = CharacterBody2D.new()
	player.name = "Player"
	player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	shape.shape.radius = FEET_RADIUS
	player.add_child(shape)
	player_sprite = WalkSprite.new()
	player.add_child(player_sprite)
	player_sprite.setup(portrait, Color(0.55, 0.85, 1.0))
	var entries: Dictionary = map.get("entries", {})
	var pos: Array = entries.get(entry_id, entries.values()[0] if not entries.is_empty() else [100, 100])
	player.position = _v(pos)
	entities.add_child(player)
	_wind_foliage.configure(id, map.get("grass", []), scale_f, player, map_size)
	var cam := Camera2D.new()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(map_size.x)
	cam.limit_bottom = int(map_size.y)
	# Moves on physics ticks; physics interpolation smooths it between them.
	cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	player.add_child(cam)


## Repaint the near side of a tall object in the same feet-sorted layer as people.
func _add_foreground(texture: Texture2D, data: Dictionary) -> void:
	var baseline := float(data["baseline"]) * scale_f
	var positions := _pts(data["shape"])
	var uvs := PackedVector2Array()
	for i in positions.size():
		uvs.append(positions[i] / scale_f)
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
	_update_chat_bubbles(locked)
	if locked:
		return
	if game and game.state and moved > 0.0:
		game.state.player["tile_x"] = int(player.position.x / scale_f)
		game.state.player["tile_y"] = int(player.position.y / scale_f)
	if _check_triggers():
		return
	_check_exits()
	if moved > 0.0 and in_grass(player.position):
		_grass_travel += moved / scale_f
		while _grass_travel >= Encounters.STEP_PX and not _busy:
			_grass_travel -= Encounters.STEP_PX
			_roll_encounter()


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
	for s in map.get("signs", []):
		if _rect(s["rect"]).has_point(src):
			_sfx("interact")
			if s.has("script"):
				_run_locked("cutscene", func(): await run_script(s["script"]))
			else:
				_run_locked("cutscene", func(): await _router().say([s["text"]]))
			return
	if map.has("shrine") and _rect(map["shrine"]["rect"]).grow(12).has_point(src):
		_sfx("heal")
		var game := _game()
		if game and game.state:
			game.state.party.heal_all()
			game.state.player["last_shrine"] = map_id
		_run_locked("cutscene", func(): await _router().say(
			["The Hearth Shrine's warm light washes over you.", "Your kin are fully restored."]))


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
	var near := {} if locked else _chat_target()
	for n in npcs:
		n["bubble"].visible = n == near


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
			var body: StaticBody2D = n["node"]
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
	if game == null or game.state == null or game.state.party.members.is_empty():
		return
	if not game.rng.chance(Encounters.CHANCE):
		return
	var night := Encounters.is_night(game.state.world["game_minutes"])
	var pick := Encounters.pick(map.get("encounters", {}), night, game.rng)
	if pick.is_empty():
		return
	var wild := Kin.create(pick[0], pick[1], game.rng)
	wild.met_location = map_id
	var seen_count: int = game.state.record_seen(wild.species_id)
	var mine := Party.new()
	mine.members = game.state.party.members
	var foes := Party.new()
	foes.add(wild)
	var config := {"kind": "wild", "ai_tier": 0, "player_party": mine,
		"enemy_party": foes, "background": "bg_grass_night" if night else "bg_grass_day",
		"bag": game.state.bag, "level_cap": game.level_cap(), "is_night": night,
		"seen_counts": {wild.species_id: seen_count}, "share_xp": game.settings.get_value("shared_xp"),
		"map_id": map_id}
	_busy = true
	var out := {}
	await _router().start_battle(config, func(r: Dictionary): out.merge(r))
	# A loss warps home; stay busy so no exit or encounter fires during the fade.
	_busy = await _after_wild_battle(out)


## Applies a wild battle's outcome to the save: bonded kin join the party
## (or the box when it is full), a loss sends the player home healed.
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
				kin.original_keeper_id = str(state.player.get("name", ""))
				kin.met_location = map_id
				var where: String = state.party.add(kin)
				var entry: Dictionary = state.atlas.get(kin.species_id, {"seen": 1, "first_seen":
					int(Time.get_unix_time_from_system())})
				entry["bonded"] = true
				state.atlas[kin.species_id] = entry
				state.stats["kin_bonded"] = int(state.stats.get("kin_bonded", 0)) + 1
				if where == "box":
					await _router().say(["%s was sent to the Kin Box." % kin.display_name()])
		"lost":
			var lost_coins := int(int(state.player.get("coins", 0)) / 10)
			state.player["coins"] = int(state.player.get("coins", 0)) - lost_coins
			state.party.heal_all()
			await _router().say(["You hurried home to rest...",
				"You dropped %d coins on the way." % lost_coins])
			_router().go_to_map("brookhollow_home", "start")
			return true
	return false


func _open_menu() -> void:
	var menu := preload("res://scripts/ui/pause_menu.gd").new()
	_run_locked("menu", func():
		add_child(menu)
		await menu.closed
		menu.queue_free())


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
