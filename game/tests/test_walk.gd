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
	# 4 frames per stride: 2 s at 148 px/s over a 108 px stride is ~11 frames.
	check(walk_changes >= 10 and walk_changes <= 12, "walk cycles about 5.5 frames/s (%d)" % walk_changes)
	check(absi(run_changes - 2 * walk_changes) <= 2, "double speed, double cadence (%d vs %d)" % [run_changes, walk_changes])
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
