## Full-body overworld art and a contact shadow. Portraits belong to dialogue.
extends Node2D

const DirectionalWalkArt := preload("res://scripts/overworld/directional_walk_art.gd")
const DEFAULT_FIELD_ART := "shopkeeper"

var indoor_shadow := false
var _directional: Node2D


func setup(art_id: String) -> void:
	var resolved := art_id if DirectionalWalkArt.supports(art_id) else DEFAULT_FIELD_ART
	_directional = DirectionalWalkArt.new(resolved)
	_directional.name = "DirectionalWalk"
	add_child(_directional)


func set_motion(direction: Vector2, distance: float, fast: bool = false) -> void:
	_directional.set_motion(direction, distance, fast)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	if indoor_shadow:
		draw_circle(Vector2(0.0, 2.0), 22.0, Color(0.12, 0.06, 0.08, 0.24), true, -1.0, true)
	for radius in [18.0, 16.0, 14.0, 12.0, 10.0]:
		draw_circle(Vector2.ZERO, radius, Color(0.04, 0.03, 0.04, 0.085), true, -1.0, true)
