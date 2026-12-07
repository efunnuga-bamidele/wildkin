## Art-directed walking frames with neutral turnaround poses.
extends Node2D

const HEIGHT := 104.0
const WALK_STRIDE := 108.0
const RUN_STRIDE := 138.0
const ROOT := "res://assets/animation/"
const VIEW_INDEX := {"front": 0, "left": 1, "back": 2}
const RIGHT_IDLE_PROFILES := ["player_b"]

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
		_cache[portrait] = sheets
	_sheets = _cache[portrait]
	_reverse_idle_profile = portrait in RIGHT_IDLE_PROFILES


static func _read_sheet(texture: Texture2D, columns: int, rows: int) -> Array[Dictionary]:
	var source := texture.get_image()
	var frames: Array[Dictionary] = []
	var height_sum := 0.0
	for row in rows:
		for column in columns:
			var start := Vector2i(column * source.get_width() / columns, row * source.get_height() / rows)
			var end := Vector2i((column + 1) * source.get_width() / columns, (row + 1) * source.get_height() / rows)
			var tile := source.get_region(Rect2i(start, end - start))
			tile.convert(Image.FORMAT_RGBA8)
			var body := _alpha_bounds(tile)
			var head_strip := tile.get_region(Rect2i(0, body.position.y, tile.get_width(), maxi(1, int(body.size.y * 0.27))))
			var head := _alpha_bounds(head_strip)
			var crop := body.grow(4).intersection(Rect2i(Vector2i.ZERO, tile.get_size()))
			var anchor := Vector2(head.get_center().x, body.end.y) - Vector2(crop.position)
			frames.append({"texture": texture, "region": Rect2(start + crop.position, crop.size), "anchor": anchor, "height": body.size.y})
			height_sum += body.size.y
	for frame in frames:
		var reference_height: float = frame["height"] if rows == 1 else height_sum / frames.size()
		frame["scale"] = HEIGHT / maxf(1.0, reference_height)
	return frames



## Ignore almost invisible stray alpha pixels when registering the head and feet.
static func _alpha_bounds(image: Image) -> Rect2i:
	var pixels := image.get_data()
	var width := image.get_width()
	var lo := image.get_size()
	var hi := Vector2i(-1, -1)
	for index in range(3, width * image.get_height() * 4, 4):
		if pixels[index] < 128:
			continue
		var pixel := (index - 3) >> 2
		var x := pixel % width
		var y := pixel / width
		lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
		hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	return Rect2i(lo, hi - lo + Vector2i.ONE) if hi.x >= 0 else Rect2i(Vector2i.ZERO, image.get_size())

func set_motion(direction: Vector2, distance: float, fast: bool = false) -> void:
	var old_view := _view
	var old_mirrored := _mirrored
	var old_frame := _frame
	var was_moving := _moving
	if direction != Vector2.ZERO:
		# Keep the current axis near a diagonal to avoid rapid profile/front flicker.
		var axis_bias := -0.13 if _view == "left" else 0.13
		if absf(direction.x) - absf(direction.y) > axis_bias:
			_view = "left"
			_mirrored = direction.x > 0.0
		else:
			_view = "back" if direction.y < 0.0 else "front"
			_mirrored = false
	_moving = distance > 0.12
	if _moving:
		_settle = 0.0
		var stride := RUN_STRIDE if fast else WALK_STRIDE
		_travel = fposmod(_travel + distance / stride, 1.0)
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
	draw_texture_rect_region(pose["texture"], Rect2(-anchor * scale_factor, region.size * scale_factor), region)
