## An overworld cutout using the same artwork as dialogue and character select.
## Portraits without legs use the trouser and boot shapes from the full-body avatar.
extends Node2D

const Badge := preload("res://scripts/overworld/badge.gd")
const Avatar3D := preload("res://scripts/overworld/overworld_avatar_3d.gd")
const AvatarModel := preload("res://scripts/overworld/avatar_model.gd")
const DirectionalWalkArt := preload("res://scripts/overworld/directional_walk_art.gd")
const AVATAR_TEXTURE := preload("res://assets/portraits/player_avatar.png")
const STRIDE := 50.0
const PORTRAIT_HEIGHT := 108.0
const HIP_FRACTION := 0.625
const LEG_SCALE := 0.16

static var _bounds: Dictionary = {}

var _portrait: Texture2D
var _portrait_rect: Rect2
var _avatar_rect: Rect2
var _upper: Node2D
var _legs: Array[Node2D] = []
var _fallback: Node2D
var _directional: Node2D
var _facing := Vector2.DOWN
var _stride := 0.0
var _idle_time := 0.0
var _moving := false


func setup(portrait: String, ring: Color) -> void:
	if DisplayServer.get_name() != "headless" and ResourceLoader.exists(AvatarModel.model_path(portrait)):
		_directional = Avatar3D.new(portrait)
		_directional.name = "SkinnedAvatar"
		add_child(_directional)
		return
	if DirectionalWalkArt.supports(portrait):
		_directional = DirectionalWalkArt.new(portrait)
		_directional.name = "DirectionalWalk"
		add_child(_directional)
		return
	var path := "res://assets/portraits/%s.png" % portrait
	if not ResourceLoader.exists(path):
		_fallback = Badge.new()
		add_child(_fallback)
		_fallback.setup(portrait, ring)
		return
	_portrait = load(path)
	_portrait_rect = _visible_bounds(_portrait)
	_avatar_rect = _visible_bounds(AVATAR_TEXTURE)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_upper = Node2D.new()
	_upper.name = "PortraitCutout"
	for side in [-1, 1]:
		var leg := Node2D.new()
		leg.draw.connect(_draw_leg.bind(leg, side))
		_legs.append(leg)
		add_child(leg)
	_upper.draw.connect(_draw_upper)
	add_child(_upper)
	_pose()


static func _visible_bounds(texture: Texture2D) -> Rect2:
	var path := texture.resource_path
	if not _bounds.has(path):
		_bounds[path] = Rect2(texture.get_image().get_used_rect())
	return _bounds[path]


func set_motion(direction: Vector2, distance: float, fast: bool = false) -> void:
	if _directional:
		_directional.set_motion(direction, distance)
		return
	if _fallback:
		_fallback.face(direction.x)
		_fallback.walk(distance > 0.0, fast)
		return
	if direction != Vector2.ZERO:
		_facing = direction.normalized()
	_moving = distance > 0.0
	_stride = fposmod(_stride + distance / STRIDE, 1.0) if _moving else 0.0
	_pose()


func _process(delta: float) -> void:
	if not _portrait or _moving:
		return
	_idle_time = fposmod(_idle_time + delta, 2.2)
	_pose()


func _pose() -> void:
	var phase := _stride * TAU
	var swing := sin(phase) if _moving else 0.0
	var bob := 2.4 * absf(swing) if _moving else 0.65 * (1.0 - cos(_idle_time * TAU / 2.2))
	var flip := -1.0 if _facing.x < -0.15 else 1.0
	var legs_height := _leg_height()
	var half_spacing := _leg_width() * 0.5
	_upper.position = Vector2(1.8 * swing, -legs_height - bob)
	_upper.rotation = (0.065 * _facing.x + 0.035 * swing) if _moving else 0.0
	_upper.scale.x = flip
	for i in _legs.size():
		var side := -1.0 if i == 0 else 1.0
		var leg := _legs[i]
		leg.position = Vector2(side * half_spacing, -legs_height - bob * 0.45 - maxf(0.0, side * swing) * 3.0)
		leg.rotation = side * swing * (0.36 if absf(_facing.x) > 0.25 else 0.16)


func _leg_width() -> float:
	return _avatar_rect.size.x * LEG_SCALE * 0.5


func _leg_height() -> float:
	return _avatar_rect.size.y * LEG_SCALE * (1.0 - HIP_FRACTION)


func _draw_upper() -> void:
	var source := _portrait_rect
	var upper_height := PORTRAIT_HEIGHT - _leg_height()
	var width := upper_height * source.size.x / source.size.y
	_upper.draw_texture_rect_region(_portrait, Rect2(-width * 0.5, -upper_height, width, upper_height), source)


func _draw_leg(leg: Node2D, side: int) -> void:
	var source := _avatar_rect
	source.position.y += floorf(source.size.y * HIP_FRACTION)
	source.size.y = _avatar_rect.end.y - source.position.y
	source.size.x *= 0.5
	if side > 0:
		source.position.x += source.size.x
	var width := _leg_width()
	leg.draw_texture_rect_region(AVATAR_TEXTURE, Rect2(-width * 0.5, 0.0, width, _leg_height() + 1.0), source)


func _draw() -> void:
	if _fallback:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	for radius in [18.0, 16.0, 14.0, 12.0, 10.0]:
		draw_circle(Vector2.ZERO, radius, Color(0.04, 0.03, 0.04, 0.085), true, -1.0, true)
