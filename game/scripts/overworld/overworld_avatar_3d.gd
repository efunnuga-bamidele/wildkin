## Renders a skinned character into the painted overworld at its feet.
## Map coordinates, collision and interactions continue to come from the map.
extends Node2D

const AvatarModel := preload("res://scripts/overworld/avatar_model.gd")
const VIEW_SIZE := 256
const ORTHO_HEIGHT := 2.66
const MODEL_FOCUS := Vector3(0.0, 1.0, 0.0)
const CAMERA_LOCATION := Vector3(0.0, 2.65, 5.0)
const STRIDE := 68.0
const SCALE := 0.57

var model: Node3D
var _portrait: String
var _viewport: SubViewport
var _idle_clock := 0.0
var _animation: AnimationPlayer
var _walk_length := 1.0
var _yaw := 0.0
var _travel := 0.0
var _phase := 0.0


func _init(portrait: String) -> void:
	_portrait = portrait


func _ready() -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(VIEW_SIZE, VIEW_SIZE)
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_viewport)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = ORTHO_HEIGHT
	_viewport.add_child(camera)
	camera.position = CAMERA_LOCATION
	camera.look_at(MODEL_FOCUS)
	camera.current = true

	model = AvatarModel.instantiate(_portrait)
	_viewport.add_child(model)
	_animation = model.find_child("AnimationPlayer", true, false)
	_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var walk := _animation.get_animation("Walk")
	walk.loop_mode = Animation.LOOP_LINEAR
	_walk_length = walk.length
	_animation.play("Walk")
	_animation.seek(0.0, true)

	var canvas := Sprite2D.new()
	canvas.texture = _viewport.get_texture()
	canvas.scale = Vector2.ONE * SCALE
	var ground_offset := camera.global_basis.y.dot(MODEL_FOCUS) * VIEW_SIZE / ORTHO_HEIGHT
	canvas.offset.y = -ground_offset
	add_child(canvas)


func set_motion(direction: Vector2, distance: float) -> void:
	if direction != Vector2.ZERO:
		_yaw = atan2(direction.x, direction.y)
	if distance > 0.05:
		_travel += distance / STRIDE
	else:
		_travel = roundf(_phase * 2.0) * 0.5


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var turning := absf(angle_difference(model.rotation.y, _yaw)) > 0.004
	var stepping := absf(_travel - _phase) > 0.001
	if turning or stepping:
		model.rotation.y = lerp_angle(model.rotation.y, _yaw, 1.0 - exp(-18.0 * delta))
		_phase = lerpf(_phase, _travel, 1.0 - exp(-24.0 * delta))
		model.scale.y = 1.0
		_animation.seek(fposmod(_phase, 1.0) * _walk_length, true)
		_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		var last_tick := int(_idle_clock * 12.0)
		_idle_clock += delta
		if int(_idle_clock * 12.0) != last_tick:
			model.scale.y = 1.0 + 0.008 * sin(_idle_clock * TAU / 2.4)
			_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
