extends "res://tests/test_case.gd"


func test_native_cast_has_skinned_meshes_and_walk_animation() -> void:
	var CharacterModel := preload("res://scripts/overworld/avatar_model.gd")
	var GameNode := preload("res://scripts/autoload/game.gd")
	for look in GameNode.LOOKS + ["parent", "elder_maren", "shopkeeper", "juno", "order_grunt"]:
		var model: Node3D = CharacterModel.instantiate(look)
		var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
		var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		check(skeleton != null and skeleton.get_bone_count() >= 10, "%s has a 3D biped skeleton" % look)
		check(player != null and player.has_animation("Walk"), "%s has an imported walk animation" % look)
		if player and player.has_animation("Walk"):
			check(player.get_animation("Walk").get_track_count() > 0, "%s walk animates the bones" % look)
		model.free()
