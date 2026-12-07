## Four-direction chibi animation. The parent origin stays at the feet.
extends Node2D

const Badge := preload("res://scripts/overworld/badge.gd")
const COLUMNS := 9
const ROWS := 4
const STRIDE := 56.0
const MAP_HEIGHT := 108.0

var _sprite: Sprite2D
var _fallback: Node2D
var _row := 0
var _cycle := 0.0
var _idle_time := 0.0
var _moving := false


func setup(portrait: String, ring: Color) -> void:
	var path := "res://assets/walk/%s.png" % portrait
	if not ResourceLoader.exists(path):
		_fallback = Badge.new()
		add_child(_fallback)
		_fallback.setup(portrait, ring)
		return
	_sprite = Sprite2D.new()
	_sprite.texture = load(path)
	_sprite.hframes = COLUMNS
	_sprite.vframes = ROWS
	_sprite.scale = Vector2.ONE * (MAP_HEIGHT * COLUMNS / _sprite.texture.get_width())
	_sprite.offset.y = -float(_sprite.texture.get_width()) / COLUMNS * 0.335
	add_child(_sprite)


func set_motion(direction: Vector2, distance: float, fast: bool = false) -> void:
	if _fallback:
		_fallback.face(direction.x)
		_fallback.walk(distance > 0.0, fast)
		return
	if direction != Vector2.ZERO:
		if absf(direction.y) >= absf(direction.x):
			_row = 2 if direction.y < 0.0 else 0
		else:
			_row = 1 if direction.x < 0.0 else 3
	_moving = distance > 0.0
	if _moving:
		_cycle = fposmod(_cycle + distance / STRIDE, 1.0)
		_sprite.frame = _row * COLUMNS + 1 + int(_cycle * (COLUMNS - 1))
	else:
		_cycle = 0.0
		_sprite.frame = _row * COLUMNS



func _process(delta: float) -> void:
	if not _sprite or not is_visible_in_tree():
		return
	_idle_time = 0.0 if _moving else fposmod(_idle_time + delta, 2.0)
	_sprite.scale.y = _sprite.scale.x * (1.0 + 0.018 * (1.0 - cos(PI * _idle_time)))


func _draw() -> void:
	if _fallback:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 16.0, Color(0.04, 0.03, 0.04, 0.23), true, -1.0, true)
	draw_circle(Vector2.ZERO, 11.0, Color(0.04, 0.03, 0.04, 0.15), true, -1.0, true)
