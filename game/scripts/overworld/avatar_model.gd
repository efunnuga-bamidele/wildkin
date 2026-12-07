## Mesh and artwork projection used by the native 3D cast.
extends RefCounted

const ProjectionShader := preload("res://assets/models/avatar_projection.gdshader")



static func model_path(portrait: String) -> String:
	return "res://assets/models/%s.glb" % ("avatar" if portrait == "player_avatar" else portrait)


static func instantiate(portrait: String = "player_avatar") -> Node3D:
	var model: Node3D = load(model_path(portrait)).instantiate()
	var projection := ShaderMaterial.new()
	projection.shader = ProjectionShader
	projection.set_shader_parameter("turnaround", load("res://assets/animation/%s_turnaround.png" % portrait))
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = projection
	return model
