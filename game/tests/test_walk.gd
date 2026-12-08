extends "res://tests/test_case.gd"

const Art := preload("res://scripts/overworld/directional_walk_art.gd")
const Overworld := preload("res://scripts/overworld/overworld.gd")
const TICK := 1.0 / 60.0
const SIDE_SHEETS := ["player_a", "player_b", "player_c", "juno", "rhea", "tavi", "parent",
	"shopkeeper", "elder_maren", "order_grunt", "rowan"]


## Frame changes over `ticks` physics ticks moving `step` px per tick.
func _frame_changes(art: Node2D, direction: Vector2, step: float, ticks: int) -> int:
	var changes := 0
	var last: int = art._frame
	for i in ticks:
		art.set_motion(direction, step)
		if art._frame != last:
			changes += 1
			last = art._frame
	return changes


func test_walk_frames_advance_and_cadence_scales_with_speed() -> void:
	var walk: Node2D = Art.new("player_a")
	var run: Node2D = Art.new("player_a")
	var step := Overworld.WALK_SPEED * TICK
	var walk_changes := _frame_changes(walk, Vector2.LEFT, step, 120)
	var run_changes := _frame_changes(run, Vector2.LEFT, step * 2.0, 120)
	# 2 s of a full-speed walk at 8.5 frames/s is 17 frames.
	check(walk_changes >= 16 and walk_changes <= 18, "walk cycles about 8.5 frames/s (%d)" % walk_changes)
	check(run_changes >= walk_changes * 1.35, "running keeps pace with travel (%d vs %d)" % [run_changes, walk_changes])
	walk.free()
	run.free()


func test_walk_cycle_continues_through_repeated_and_slightly_turned_input() -> void:
	var art: Node2D = Art.new("player_a")
	var step := Overworld.WALK_SPEED * TICK
	for i in 10:
		art.set_motion(Vector2.LEFT, step)
	var travel: float = art._travel
	art.set_motion(Vector2.LEFT, step)
	check(art._travel > travel, "same-direction input does not restart the cycle")
	travel = art._travel
	art.set_motion(Vector2.LEFT.rotated(0.2), step)
	check(art._travel > travel and art._view == "left", "a small turn keeps the stride")
	art.free()


## Screen x of the head and torso relative to the feet anchor, per side frame.
func _torso_offsets(portrait: String) -> Array:
	var art: Node2D = Art.new(portrait)
	var out := []
	for frame in art._sheets["left"]:
		var region: Rect2 = frame["region"]
		var image: Image = frame["texture"].get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		var used := image.get_region(Rect2i(region)).get_used_rect()
		var top := int(region.position.y) + used.position.y
		var sum := 0.0
		var count := 0
		for y in range(top, top + int(used.size.y * 0.4)):
			for x in range(int(region.position.x), int(region.end.x)):
				if image.get_pixel(x, y).a >= 0.5:
					sum += x
					count += 1
		out.append((sum / count - region.position.x - frame["anchor"].x) * float(frame["scale"]))
	art.free()
	return out


func test_side_walk_keeps_the_body_over_the_anchor() -> void:
	for portrait in SIDE_SHEETS:
		if not Art.supports(portrait):
			continue
		var offsets := _torso_offsets(portrait)
		var spread: float = offsets.max() - offsets.min()
		check(spread < 2.5, "%s body sways %.1f px between walk frames" % [portrait, spread])


func test_walking_toward_or_away_from_the_camera_steps_at_a_depth_matched_cadence() -> void:
	var side: Node2D = Art.new("player_a")
	var down: Node2D = Art.new("player_a")
	var up: Node2D = Art.new("player_a")
	var step := Overworld.WALK_SPEED * TICK
	var side_changes := _frame_changes(side, Vector2.LEFT, step, 120)
	var down_changes := _frame_changes(down, Vector2.DOWN, step, 120)
	var up_changes := _frame_changes(up, Vector2.UP, step, 120)
	# 2 s at 8.5 / 0.8 frames/s is ~21 frames.
	check(down_changes >= 20 and down_changes <= 22, "walking down cycles about 10.6 frames/s (%d)" % down_changes)
	eq(up_changes, down_changes, "walking up keeps the same cadence as walking down")
	check(down_changes > side_changes, "a foreshortened step is shorter on screen (%d vs %d)" % [down_changes, side_changes])
	side.free()
	down.free()
	up.free()


## Longest run of ticks, in seconds, that one pose is held while moving.
func _longest_hold(art: Node2D, direction: Vector2, step: float, ticks: int) -> float:
	var held := 0
	var longest := 0
	var last := -1
	for i in ticks:
		art.set_motion(direction, step)
		held = held + 1 if art._frame == last else 1
		last = art._frame
		longest = maxi(longest, held)
	return longest * TICK


func test_a_partly_pushed_stick_still_steps_without_skidding() -> void:
	# The touch stick sets the move actions' strengths; get_vector rescales
	# them past the deadzone, so a half-pushed stick walks well below full speed.
	for push in [0.3, 0.5, 1.0]:
		for direction in [Vector2.LEFT, Vector2.DOWN, Vector2(-1, 1).normalized(), Vector2(1, -0.4).normalized()]:
			Input.action_press("move_left" if direction.x < 0.0 else "move_right", absf(direction.x) * push)
			Input.action_press("move_up" if direction.y < 0.0 else "move_down", absf(direction.y) * push)
			var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
			for action in ["move_left", "move_right", "move_up", "move_down"]:
				Input.action_release(action)
			check(input.length() > 0.0, "a %.1f push moves the player" % push)
			var art: Node2D = Art.new("player_a")
			var hold := _longest_hold(art, input.normalized(), input.length() * Overworld.WALK_SPEED * TICK, 180)
			check(hold <= 0.27, "%.1f push towards %s keeps stepping (%.3f s max pose)" % [push, direction, hold])
			art.free()


func test_full_speed_walk_steps_eight_to_ten_frames_a_second_on_every_view() -> void:
	for direction in [Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var art: Node2D = Art.new("player_a")
		var rate := _frame_changes(art, direction, Overworld.WALK_SPEED * TICK, 120) / 2.0
		check(rate >= 8.0 and rate <= 11.0, "walking %s turns over %.1f frames/s" % [direction, rate])
		art.free()


## View changes over `ticks` of walking at `degrees` below the horizontal
## (towards the left), wobbling by up to `wobble` degrees each tick.
func _view_flips(degrees: float, wobble: float, ticks: int) -> int:
	var art: Node2D = Art.new("player_a")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var flips := 0
	var view := ""
	for i in ticks:
		var angle := deg_to_rad(degrees + rng.randf_range(-wobble, wobble))
		art.set_motion(Vector2(-cos(angle), sin(angle)), Overworld.WALK_SPEED * TICK)
		var shown: String = art._view + str(art._mirrored)
		if i > 0 and shown != view:
			flips += 1
		view = shown
	art.free()
	return flips


func test_a_steady_diagonal_never_flickers_between_side_and_front() -> void:
	for degrees in [0.0, 25.0, 45.0, 60.0, 90.0]:
		var flips := _view_flips(degrees, 8.0, 240)
		eq(flips, 0, "a wobbling %d degree walk keeps one view" % degrees)
	var art: Node2D = Art.new("player_a")
	art.set_motion(Vector2(-1, 1).normalized(), 2.0)
	eq(art._view, "left", "a 45 degree diagonal shows the side view")
	var steep := Vector2(-cos(deg_to_rad(65.0)), sin(deg_to_rad(65.0)))
	for i in 5:
		art.set_motion(steep, 2.0)
	eq(art._view, "left", "a brief steer down the diagonal does not turn the sprite")
	art.set_motion(steep, 2.0)
	eq(art._view, "front", "holding the steeper line turns to the front")
	art.set_motion(Vector2.LEFT, 2.0)
	eq(art._view, "left", "a clear turn is immediate")
	art.free()


func test_clear_turn_starts_on_a_planted_pose() -> void:
	var art: Node2D = Art.new("player_a")
	var step := Overworld.WALK_SPEED * TICK
	for i in 18:
		art.set_motion(Vector2.LEFT, step)
	art.set_motion(Vector2.DOWN, step)
	eq(art._view, "front", "clear turn changes facing")
	check(art._turn_pose > 0.0, "turn briefly uses the neutral pose")
	check(art._frame <= 1, "turn restarts the stride near foot plant")
	art.free()
