## Art-directed walking frames with neutral turnaround poses.
extends Node2D

const HEIGHT := 104.0
## Walk frames per second on the side view at the overworld walking speed
## (REFERENCE_SPEED px/s). Slower movement keeps most of the cadence and takes
## shorter steps instead, so a pose never holds while the ground slides past.
const CADENCE := 8.5
const REFERENCE_SPEED := 148.0
## Share of CADENCE kept as the speed falls towards zero, before the fade below.
const CADENCE_BASE := 0.9
## Below this share of REFERENCE_SPEED (a creep along a wall) the cadence fades
## to a stop with the speed.
const CADENCE_FADE := 0.1
## Facing: a diagonal keeps (or takes) the side view unless the vertical axis
## clearly dominates, and a turn between side and front/back while moving
## diagonally must hold for TURN_TICKS ticks, so stick jitter cannot flicker it.
const VERTICAL_RATIO := 1.6
const SIDE_RATIO := 1.15
const DIAGONAL_RATIO := 2.5
const TURN_TICKS := 6
const ROOT := "res://assets/animation/"
const VIEW_INDEX := {"front": 0, "left": 1, "back": 2}
const RIGHT_IDLE_PROFILES := ["player_b"]
## Share of a figure's height, from the top, that holds the head and torso.
const TORSO_FRACTION := 0.45
## Walking toward or away from the camera: the ground is foreshortened on
## screen, so a step covers fewer screen pixels than it does side-on.
const DEPTH_STRIDE := 0.8
## Front and back steps are drawn as two legs below this share of the height,
## each lifted in turn, under a head and torso held by the top of the head.
const HIP_FRACTION := 0.64
const STEP_LIFT := 5.0
const STEP_BOB := 1.5
## Bottom share of a figure searched for the feet and the gap between them.
const FEET_FRACTION := 0.3

static var _cache: Dictionary = {}

var _sheets: Dictionary
var _reverse_idle_profile := false

var _view := "front"
var _mirrored := false
var _frame := 0
var _travel := 0.0
var _moving := false
var _settle := 0.0
var _time := 0.0
var _pending_view := ""
var _pending_ticks := 0


static func supports(portrait: String) -> bool:
	var prefix := ROOT + portrait
	if not ResourceLoader.exists(prefix + "_turnaround.png"):
		return false
	if ResourceLoader.exists(prefix + "_walk.png"):
		return true
	for view in VIEW_INDEX:
		if not ResourceLoader.exists(prefix + "_walk_" + view + ".png"):
			return false
	return true


func _init(portrait: String) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not _cache.has(portrait):
		var prefix := ROOT + portrait
		var sheets := {"idle": _read_sheet(load(prefix + "_turnaround.png"), 3, 1)}
		var walk_path := prefix + "_walk.png"
		if ResourceLoader.exists(walk_path):
			var atlas := _read_sheet(load(walk_path), 4, 3)
			for view in VIEW_INDEX:
				var start: int = VIEW_INDEX[view] * 4
				sheets[view] = atlas.slice(start, start + 4)
		else:
			for view in VIEW_INDEX:
				sheets[view] = _read_sheet(load(prefix + "_walk_" + view + ".png"), 2, 2)
		sheets["lead"] = {"front": _lead_leg(sheets["front"]), "back": _lead_leg(sheets["back"])}
		_cache[portrait] = sheets
	_sheets = _cache[portrait]
	_reverse_idle_profile = portrait in RIGHT_IDLE_PROFILES


static func _read_sheet(texture: Texture2D, columns: int, rows: int) -> Array[Dictionary]:
	var source := texture.get_image()
	if source.is_compressed():
		source.decompress()
	source.convert(Image.FORMAT_RGBA8)
	var frames: Array[Dictionary] = []
	var height_sum := 0.0
	for row in rows:
		for column in columns:
			var start := Vector2i(column * source.get_width() / columns, row * source.get_height() / rows)
			var end := Vector2i((column + 1) * source.get_width() / columns, (row + 1) * source.get_height() / rows)
			var body := _figure_bounds(source, Rect2i(start, end - start))
			var crop := body.grow(4).intersection(Rect2i(Vector2i.ZERO, source.get_size()))
			# Register every frame by its feet on y and its head and torso on x. The
			# bounding-box centre swings with the stride (legs spread on contact
			# frames, close on passing ones), which slid the body back and forth
			# over the planted foot.
			var torso_x := _torso_x(source, body)
			var anchor := Vector2(torso_x, body.end.y) - Vector2(crop.position)
			var feet := _feet(source, body, torso_x)
			frames.append({"texture": texture, "region": Rect2(crop), "anchor": anchor, "height": body.size.y,
				"top": float(body.position.y - crop.position.y), "split": feet.x - crop.position.x,
				"lifts": Vector2(body.end.y - feet.y, body.end.y - feet.z)})
			height_sum += body.size.y
	for frame in frames:
		var reference_height: float = frame["height"] if rows == 1 else height_sum / frames.size()
		frame["scale"] = HEIGHT / maxf(1.0, reference_height)
	return frames



## Mean x of the opaque pixels in the top part of a figure (head and torso),
## which stays put over the hips while the legs and arms swing.
static func _torso_x(source: Image, body: Rect2i) -> float:
	var sum := 0.0
	var count := 0
	for y in range(body.position.y, body.position.y + int(body.size.y * TORSO_FRACTION)):
		for x in range(body.position.x, body.end.x):
			if source.get_pixel(x, y).a >= 0.5:
				sum += x
				count += 1
	return sum / count if count > 0 else body.get_center().x


## The gap between the legs and the lowest row of each foot, as
## (gap x, left foot bottom y, right foot bottom y), from the bottom profile
## of the figure: the gap is the highest point of that profile near the torso.
static func _feet(source: Image, body: Rect2i, torso_x: float) -> Vector3:
	var from := body.end.y - int(body.size.y * FEET_FRACTION)
	var bottoms := PackedInt32Array()
	bottoms.resize(body.size.x)
	bottoms.fill(-1)
	for x in body.size.x:
		for y in range(body.end.y - 1, from - 1, -1):
			if source.get_pixel(body.position.x + x, y).a >= 0.5:
				bottoms[x] = y
				break
	var reach := int(body.size.x * 0.25)
	var centre := int(torso_x) - body.position.x
	var split := clampi(centre, 0, body.size.x - 1)
	for x in range(maxi(0, centre - reach), mini(body.size.x, centre + reach)):
		if bottoms[x] < bottoms[split] or (bottoms[x] == bottoms[split] and absi(x - centre) < absi(split - centre)):
			split = x
	var lows := Vector2(body.end.y, body.end.y)
	for side in 2:
		var low := -1
		for x in (range(0, split) if side == 0 else range(split + 1, body.size.x)):
			low = maxi(low, bottoms[x])
		if low >= 0:
			lows[side] = low + 1
	return Vector3(body.position.x + split + 0.5, lows.x, lows.y)


## Which leg (1 the left of the picture, -1 the right) the artwork lifts on the
## second frame and plants on the fourth, so the drawn step agrees with it.
static func _lead_leg(frames: Array) -> int:
	var lean := 0.0
	for i in [1, 3]:
		var lifts: Vector2 = frames[i]["lifts"]
		lean += (lifts.x - lifts.y) * (1.0 if i == 1 else -1.0)
	return 1 if lean >= 0.0 else -1


## Screen rectangles and texture regions that draw one front or back frame
## mid-step: the head and torso registered by the top of the head and raised
## by `bob`, and each leg stretched from the hip down to the ground, its foot
## raised by its share of `lifts` (left of the picture, right).
static func step_pieces(pose: Dictionary, lifts: Vector2, bob: float) -> Array:
	var s: float = pose["scale"]
	var region: Rect2 = pose["region"]
	var anchor: Vector2 = pose["anchor"]
	var top: float = pose["top"]
	var hip := top + float(pose["height"]) * HIP_FRACTION
	var head_y := -HEIGHT - bob
	var hip_y := head_y + (hip - top) * s
	var pieces := [[Rect2(-anchor.x * s, head_y - top * s, region.size.x * s, hip * s),
		Rect2(region.position, Vector2(region.size.x, hip))]]
	var split: float = pose["split"]
	for side in 2:
		var x0 := 0.0 if side == 0 else split
		var x1 := split if side == 0 else region.size.x
		# Dest pixels per source pixel, so the bottom of this leg lands on its
		# lifted ground line whatever the frame's own height.
		var k := (-lifts[side] - hip_y) / (anchor.y - hip)
		pieces.append([Rect2((x0 - anchor.x) * s, hip_y, (x1 - x0) * s, (region.size.y - hip) * k),
			Rect2(region.position + Vector2(x0, hip), Vector2(x1 - x0, region.size.y - hip))])
	return pieces


## Foot lifts (left, right) and body rise at a point of the stride: feet down
## mid-way through the first and third frames, one foot up mid-way through
## the second and fourth, the body highest as a leg swings past.
static func step_shape(travel: float, lead: int) -> Array:
	var swing := sin(TAU * (travel - 0.125)) * lead
	return [Vector2(maxf(0.0, swing), maxf(0.0, -swing)) * STEP_LIFT, STEP_BOB * absf(swing)]


## The figure drawn for one grid cell. Sheets are not packed exactly on their
## grid (heads and feet cross into neighbouring cells), so the search reaches
## past the cell and keeps the band of opaque rows, then columns, that overlaps
## the cell most. Almost invisible stray alpha pixels are ignored.
static func _figure_bounds(source: Image, cell: Rect2i) -> Rect2i:
	var reach := Vector2i(cell.size.x / 8, cell.size.y / 8)
	var window := cell.grow_individual(reach.x, reach.y, reach.x, reach.y).intersection(Rect2i(Vector2i.ZERO, source.get_size()))
	var image := source.get_region(window)
	var pixels := image.get_data()
	var width := image.get_width()
	var rows := PackedInt32Array()
	rows.resize(image.get_height())
	for index in range(3, pixels.size(), 4):
		if pixels[index] >= 128:
			rows[(index >> 2) / width] += 1
	var cell_local := Rect2i(cell.position - window.position, cell.size)
	var band_y := _best_run(rows, cell_local.position.y, cell_local.end.y)
	var columns := PackedInt32Array()
	columns.resize(width)
	for y in range(band_y.x, band_y.y):
		for x in width:
			if pixels[(y * width + x) * 4 + 3] >= 128:
				columns[x] += 1
	var band_x := _best_run(columns, cell_local.position.x, cell_local.end.x)
	if band_x.y <= band_x.x or band_y.y <= band_y.x:
		return cell
	return Rect2i(window.position + Vector2i(band_x.x, band_y.x), Vector2i(band_x.y - band_x.x, band_y.y - band_y.x))


## The [start, end) run of non-empty counts with the most overlap with [lo, hi).
static func _best_run(counts: PackedInt32Array, lo: int, hi: int) -> Vector2i:
	var best := Vector2i.ZERO
	var best_overlap := 0
	var start := -1
	for i in counts.size() + 1:
		var filled := i < counts.size() and counts[i] > 0
		if filled and start < 0:
			start = i
		elif not filled and start >= 0:
			var overlap := mini(i, hi) - maxi(start, lo)
			if overlap > best_overlap:
				best_overlap = overlap
				best = Vector2i(start, i)
			start = -1
	return best

## Walk frames per second on the side view at `speed` px/s.
static func cadence(speed: float) -> float:
	var share := speed / REFERENCE_SPEED
	return CADENCE * (CADENCE_BASE + (1.0 - CADENCE_BASE) * share) * clampf(share / CADENCE_FADE, 0.0, 1.0)


## The view for `direction` seen from `view`: near-45° diagonals take the side
## view, and the band between SIDE_RATIO and VERTICAL_RATIO keeps the current one.
static func facing_view(direction: Vector2, view: String) -> String:
	var ratio := absf(direction.y) / maxf(absf(direction.x), 0.0001)
	var vertical := ratio > (SIDE_RATIO if view != "left" else VERTICAL_RATIO)
	if not vertical:
		return "left"
	return "back" if direction.y < 0.0 else "front"


## `distance` is the travel over one physics tick.
func set_motion(direction: Vector2, distance: float, _fast: bool = false) -> void:
	var old_view := _view
	var old_mirrored := _mirrored
	var old_frame := _frame
	var was_moving := _moving
	_moving = distance > 0.12
	if direction != Vector2.ZERO:
		var view := facing_view(direction, _view)
		var ratio := absf(direction.y) / maxf(absf(direction.x), 0.0001)
		var diagonal := ratio > 1.0 / DIAGONAL_RATIO and ratio < DIAGONAL_RATIO
		# Side <-> front/back while walking a diagonal waits for the input to
		# settle; a clear turn, a reversal or a start from rest is immediate.
		var crossing := (view == "left") != (_view == "left")
		if crossing and diagonal and was_moving and _moving:
			_pending_ticks = _pending_ticks + 1 if _pending_view == view else 1
			_pending_view = view
		else:
			_pending_ticks = 0
		if _pending_ticks > 0 and _pending_ticks < TURN_TICKS:
			view = _view
		else:
			_pending_ticks = 0
			_pending_view = ""
		_view = view
		_mirrored = direction.x > 0.0 if _view == "left" else false
	if _moving:
		_settle = 0.0
		var speed := distance * Engine.physics_ticks_per_second
		var frames := cadence(speed) * (1.0 if _view == "left" else 1.0 / DEPTH_STRIDE)
		_travel = fposmod(_travel + frames / (4.0 * Engine.physics_ticks_per_second), 1.0)
		_frame = int(4.0 * _travel)
	elif was_moving:
		_settle = 0.055 if old_view == _view and old_mirrored == _mirrored else 0.0
		_travel = 0.0
	elif old_view != _view or old_mirrored != _mirrored:
		_settle = 0.0
	if old_view != _view or old_mirrored != _mirrored or old_frame != _frame or was_moving != _moving:
		queue_redraw()


func _process(delta: float) -> void:
	_settle = maxf(0.0, _settle - delta)
	_time = fposmod(_time + delta, 2.4)
	queue_redraw()


func _draw() -> void:
	var walking := _moving or _settle > 0.0
	var pose: Dictionary = _sheets[_view][_frame] if walking else _sheets["idle"][VIEW_INDEX[_view]]
	var scale_factor: float = pose["scale"]
	var breath := 1.0 if walking else 1.0 + 0.009 * (1.0 - cos(_time * TAU / 2.4))
	var region: Rect2 = pose["region"]
	var anchor: Vector2 = pose["anchor"]
	var reverse_pose := _reverse_idle_profile and not walking and _view == "left"
	var mirror := _mirrored != reverse_pose
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if mirror else 1.0, breath))
	if walking and _view != "left":
		var shape := step_shape(_travel, _sheets["lead"][_view]) if _moving else [Vector2.ZERO, 0.0]
		for piece in step_pieces(pose, shape[0], shape[1]):
			draw_texture_rect_region(pose["texture"], piece[0], piece[1])
		return
	draw_texture_rect_region(pose["texture"], Rect2(-anchor * scale_factor, region.size * scale_factor), region)
