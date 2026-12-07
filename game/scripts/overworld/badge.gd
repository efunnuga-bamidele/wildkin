## A character drawn as a round portrait badge on a soft shadow, standing in
## for walking sprites. Origin is at the feet. `walk(moving)` bobs it.
extends Node2D

const SIZE := 84.0
## Face area of a 512px portrait, as fractions: centre and side of the crop.
const FACE_CENTER := Vector2(0.52, 0.36)
const FACE_SIDE := 0.56

var texture: Texture2D
var ring := Color(1.0, 0.93, 0.75)
var _body := Node2D.new()
var _tw: Tween


func setup(portrait: String, ring_color: Color = Color(1.0, 0.93, 0.75)) -> void:
	var path := "res://assets/portraits/%s.png" % portrait
	texture = load(path) if ResourceLoader.exists(path) else null
	ring = ring_color
	queue_redraw()
	_body.queue_redraw()


func _ready() -> void:
	add_child(_body)
	_body.draw.connect(_draw_body)


func face(dir_x: float) -> void:
	if dir_x != 0.0:
		_body.scale.x = absf(_body.scale.x) * (-1.0 if dir_x < 0.0 else 1.0)


func walk(moving: bool, fast: bool = false) -> void:
	if moving and (_tw == null or not _tw.is_running()):
		var t := 0.11 if fast else 0.16
		_tw = create_tween()
		var sx := signf(_body.scale.x)
		_tw.tween_property(_body, "position:y", -7.0, t).set_trans(Tween.TRANS_SINE)
		_tw.parallel().tween_property(_body, "scale", Vector2(0.96 * sx, 1.04), t)
		_tw.tween_property(_body, "position:y", 0.0, t).set_trans(Tween.TRANS_SINE)
		_tw.parallel().tween_property(_body, "scale", Vector2(1.04 * sx, 0.96), t)
		_tw.tween_property(_body, "scale", Vector2(sx, 1.0), 0.06)
	elif not moving and _tw != null and not _tw.is_running():
		_body.position.y = 0.0


func _draw() -> void:
	# Shadow at the feet, drawn on the unbobbed node.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, SIZE * 0.42, Color(0, 0, 0, 0.28))
	draw_circle(Vector2.ZERO, SIZE * 0.3, Color(0, 0, 0, 0.18))


func _draw_body() -> void:
	var c := Vector2(0, -SIZE * 0.62)
	var r := SIZE * 0.5
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		var d := Vector2(cos(a), sin(a))
		pts.append(c + d * (r - 4.0))
		uvs.append(FACE_CENTER + d * FACE_SIDE * 0.5)
	_body.draw_circle(c + Vector2(0, 3), r + 1.0, Color(0, 0, 0, 0.25))
	_body.draw_circle(c, r, ring)
	_body.draw_circle(c, r - 4.0, Color(0.86, 0.93, 0.98))
	if texture:
		_body.draw_colored_polygon(pts, Color.WHITE, uvs, texture)
	_body.draw_arc(c, r - 2.0, 0, TAU, 48, ring.darkened(0.25), 2.0, true)
