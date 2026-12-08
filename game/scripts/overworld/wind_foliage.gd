## Wind in painted tree canopies and grass blades that part around the player.
extends Node2D

const CanopyShader := preload("res://assets/shaders/canopy_wind.gdshader")
const MAX_CLUMPS := 85
const CANOPIES := {
	"brookhollow_town": [Vector4(.09, .07, .09, .11), Vector4(.31, .04, .085, .08),
		Vector4(.61, .045, .07, .08), Vector4(.74, .045, .09, .08), Vector4(.95, .07, .07, .09),
		Vector4(.59, .64, .07, .08), Vector4(.98, .41, .06, .08),
		Vector4(.26, .43, .032, .045), Vector4(.54, .39, .03, .04), Vector4(.98, .47, .03, .05)],
	"fernway_path_1": [Vector4(.065, .06, .07, .10), Vector4(.28, .05, .075, .09),
		Vector4(.60, .035, .07, .07), Vector4(.97, .10, .065, .09), Vector4(.59, .39, .07, .09),
		Vector4(.03, .69, .07, .09), Vector4(.34, .35, .035, .04), Vector4(.70, .40, .04, .045)],
	"fernway_path_2": [Vector4(.08, .06, .08, .10), Vector4(.28, .055, .08, .09),
		Vector4(.39, .08, .07, .09), Vector4(.65, .05, .07, .08), Vector4(.97, .08, .06, .09),
		Vector4(.97, .31, .06, .08), Vector4(.62, .91, .075, .08), Vector4(.31, .26, .035, .04)],
	"mossgate_town": [Vector4(.04, .05, .06, .09), Vector4(.27, .03, .08, .07),
		Vector4(.50, .035, .09, .07), Vector4(.76, .035, .08, .07), Vector4(.96, .055, .06, .08),
		Vector4(.62, .64, .07, .08), Vector4(.36, .41, .04, .045), Vector4(.63, .40, .04, .045)],
	"thornwood_maze_1": [Vector4(.075, .05, .07, .09), Vector4(.23, .035, .07, .08),
		Vector4(.69, .04, .07, .08), Vector4(.96, .055, .06, .08),
		Vector4(.25, .59, .055, .06), Vector4(.69, .60, .06, .055)],
	"thornwood_maze_2": [Vector4(.07, .06, .07, .09), Vector4(.16, .05, .07, .08),
		Vector4(.44, .035, .06, .07), Vector4(.77, .045, .07, .08), Vector4(.96, .04, .06, .07),
		Vector4(.61, .62, .07, .08), Vector4(.37, .28, .05, .045), Vector4(.64, .55, .045, .05)],
}

var _clumps: Array[Vector2] = []
var _motes: Array[Vector2] = []
var _map_size := Vector2.ZERO
var _player: Node2D
var _time := 0.0


static func apply_canopy_wind(background: Sprite2D, map_id: String) -> void:
	if not CANOPIES.has(map_id):
		return
	var material := ShaderMaterial.new()
	material.shader = CanopyShader
	material.set_shader_parameter("zone_count", CANOPIES[map_id].size())
	material.set_shader_parameter("zones", PackedVector4Array(CANOPIES[map_id]))
	background.material = material


func configure(map_id: String, grass: Array, scale_factor: float, player: Node2D,
		map_size: Vector2) -> void:
	_player = player
	_map_size = map_size
	var rng := RandomNumberGenerator.new()
	rng.seed = map_id.hash()
	if not map_id.contains("home") and not map_id.contains("greenhouse"):
		for i in 32:
			_motes.append(Vector2(rng.randf_range(0.0, map_size.x),
				rng.randf_range(0.0, map_size.y)))
	for raw in grass:
		var poly := PackedVector2Array()
		for index in range(0, raw.size(), 2):
			poly.append(Vector2(raw[index], raw[index + 1]) * scale_factor)
		if poly.size() < 3:
			continue
		var bounds := Rect2(poly[0], Vector2.ZERO)
		for point in poly:
			bounds = bounds.expand(point)
		var count := mini(MAX_CLUMPS, maxi(15, roundi(bounds.get_area() / 9000.0)))
		for trial in count * 7:
			if _clumps.size() >= MAX_CLUMPS * grass.size():
				break
			var point := Vector2(rng.randf_range(bounds.position.x, bounds.end.x),
				rng.randf_range(bounds.position.y, bounds.end.y))
			if Geometry2D.is_point_in_polygon(point, poly):
				_clumps.append(point)
				count -= 1
				if count <= 0:
					break


func _process(delta: float) -> void:
	_time += delta
	if not _clumps.is_empty() or not _motes.is_empty():
		queue_redraw()


func _draw() -> void:
	if _player == null:
		return
	for i in _motes.size():
		var start := _motes[i]
		var point := Vector2(fposmod(start.x + _time * (15.0 + float(i % 5) * 4.0), _map_size.x),
			start.y + sin(_time * 0.75 + float(i) * 1.63) * 13.0)
		var tint := Color("#f3e7ae") if i % 3 == 0 else Color("#a7be69")
		tint.a = 0.38
		draw_colored_polygon(PackedVector2Array([point + Vector2(-4, 0),
			point + Vector2(1, -2), point + Vector2(5, 0), point + Vector2(0, 2)]), tint)
	for i in _clumps.size():
		var pos := _clumps[i]
		var sway := blade_sway(pos, _player.position, _time, i)
		for blade in 3:
			var root := pos + Vector2(float(blade - 1) * 5.0, 0.0)
			var tip := root + Vector2(sway * (0.8 + blade * 0.1) + float(blade - 1) * 4.0,
				-19.0 - float((i + blade) % 4) * 3.0)
			var color := Color("#a8bd49") if (i + blade) % 3 == 0 else Color("#5d903c")
			color.a = 0.75
			draw_polyline(PackedVector2Array([root, root.lerp(tip, 0.54) + Vector2(-2, 0), tip]),
				color, 2.0, true)


static func blade_sway(pos: Vector2, player_pos: Vector2, time: float, index: int) -> float:
	var wind := sin(time * 1.35) * 4.0 + sin(time * 0.43) * 3.0
	var rustle := maxf(0.0, 1.0 - player_pos.distance_to(pos) / 65.0)
	var push := signf(pos.x - player_pos.x) * rustle * 14.0
	return wind + sin(time * 2.0 + float(index) * 0.87) * 2.0 + push
