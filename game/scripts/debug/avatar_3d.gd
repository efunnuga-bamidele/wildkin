## Native Godot preview of the first skinned character and its Blender walk cycle.
extends Node3D

const AvatarModel := preload("res://scripts/overworld/avatar_model.gd")

var _model: Node3D
var _animation: AnimationPlayer


func _ready() -> void:
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("#253931")
	add_child(environment)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.85
	add_child(camera)
	camera.position = Vector3(0.0, 2.0, 5.0)
	camera.look_at(Vector3(0.0, 1.05, 0.0))

	_model = AvatarModel.instantiate()
	add_child(_model)
	_animation = _model.find_child("AnimationPlayer", true, false)
	if _animation and _animation.has_animation("Walk"):
		_animation.get_animation("Walk").loop_mode = Animation.LOOP_LINEAR
		_animation.play("Walk")

	var overlay := CanvasLayer.new()
	add_child(overlay)
	var tools := HBoxContainer.new()
	tools.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tools.offset_left = -136
	tools.offset_right = 136
	tools.offset_top = -83
	tools.offset_bottom = -28
	tools.alignment = BoxContainer.ALIGNMENT_CENTER
	overlay.add_child(tools)
	var playback := Button.new()
	playback.text = "Pause walk"
	playback.custom_minimum_size = Vector2(155, 54)
	playback.disabled = _animation == null or not _animation.has_animation("Walk")
	playback.pressed.connect(func():
		if _animation.is_playing():
			_animation.pause()
			playback.text = "Play walk"
		else:
			_animation.play()
			playback.text = "Pause walk")
	tools.add_child(playback)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(110, 54)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/title/title.tscn"))
	tools.add_child(back)


func _process(delta: float) -> void:
	_model.rotate_y(delta * 0.52)
