## Wind in painted tree canopies and grass blades that part around the player.
extends Node2D

const CanopyShader := preload("res://assets/shaders/canopy_wind.gdshader")
const MAX_CLUMPS := 85
const SCENE_ZONES := {
	"heartspring": [[0, Vector4(.508, .133, .184, .111)], [0, Vector4(.925, .376, .037, .139)],
		[0, Vector4(.079, .388, .04, .133)], [4, Vector4(.303, .165, .018, .026)],
		[4, Vector4(.693, .165, .018, .026)], [3, Vector4(.189, .026, .032, .036)]],
	"origins_vault": [[1, Vector4(.5, .146, .025, .04)], [1, Vector4(.308, .201, .01, .019)],
		[1, Vector4(.694, .199, .012, .018)], [1, Vector4(.395, .891, .014, .027)],
		[1, Vector4(.603, .891, .014, .027)], [3, Vector4(.903, .841, .057, .071)]],
	"rimefall_shelter_basin": [[0, Vector4(.499, .254, .071, .045)], [1, Vector4(.837, .269, .015, .028)],
		[3, Vector4(.181, .433, .036, .039)], [3, Vector4(.789, .807, .055, .056)]],
	"voltara_freight_yard": [[2, Vector4(.64, .028, .12, .025)], [4, Vector4(.077, .25, .011, .024)],
		[4, Vector4(.537, .326, .012, .026)], [4, Vector4(.335, .797, .015, .03)],
		[4, Vector4(.649, .797, .015, .03)], [3, Vector4(.172, .927, .042, .053)]],
	"galewatch_courier_ridge": [[2, Vector4(.712, .156, .232, .075)], [2, Vector4(.471, .087, .135, .044)],
		[3, Vector4(.173, .771, .085, .10)], [3, Vector4(.822, .707, .119, .108)],
		[3, Vector4(.219, .913, .068, .059)]],
	"cinderpeak_lower_mine": [[1, Vector4(.384, .32, .018, .032)], [1, Vector4(.631, .319, .016, .028)],
		[1, Vector4(.899, .344, .032, .046)], [1, Vector4(.376, .83, .02, .043)], [1, Vector4(.605, .832, .019, .044)]],
	"saltreach_headland": [[0, Vector4(.88, .116, .122, .078)], [0, Vector4(.918, .344, .067, .105)],
		[0, Vector4(.967, .49, .035, .084)], [1, Vector4(.754, .174, .016, .028)],
		[2, Vector4(.449, .018, .105, .029)], [3, Vector4(.759, .806, .057, .059)]],
	"hollowmoor": [[0, Vector4(.971, .421, .044, .103)], [2, Vector4(.687, .039, .13, .043)],
		[3, Vector4(.096, .89, .09, .07)], [3, Vector4(.924, .793, .067, .077)],
		[1, Vector4(.098, .372, .013, .022)], [1, Vector4(.861, .397, .013, .024)]],
	"stillheart_citadel": [[1, Vector4(.072, .125, .012, .033)], [1, Vector4(.268, .125, .012, .033)],
		[1, Vector4(.731, .124, .012, .032)], [1, Vector4(.93, .124, .012, .032)],
		[5, Vector4(.5, .154, .067, .123)]],
	"summit_sanctum": [[2, Vector4(.71, .118, .037, .038)], [3, Vector4(.145, .168, .032, .04)],
		[3, Vector4(.849, .167, .031, .04)], [1, Vector4(.4, .891, .013, .029)],
		[1, Vector4(.602, .893, .013, .029)]],
	"ironhold": [[1, Vector4(.118, .38, .033, .043)], [2, Vector4(.831, .022, .14, .019)],
		[3, Vector4(.838, .82, .05, .072)], [3, Vector4(.329, .347, .045, .037)]],
	"ironhold_foundry": [[1, Vector4(.164, .265, .061, .064)], [1, Vector4(.394, .854, .011, .019)],
		[1, Vector4(.596, .857, .011, .018)]],
	"rimefall_high_pass": [[1, Vector4(.171, .269, .023, .028)], [0, Vector4(.923, .371, .033, .088)],
		[0, Vector4(.925, .622, .043, .115)], [2, Vector4(.428, .015, .11, .018)],
		[3, Vector4(.271, .857, .036, .051)]],
	"rimefall": [[1, Vector4(.419, .291, .016, .029)], [1, Vector4(.602, .29, .016, .029)],
		[2, Vector4(.738, .018, .083, .017)], [3, Vector4(.856, .895, .022, .038)]],
	"voltara_auction": [[4, Vector4(.367, .197, .018, .031)], [4, Vector4(.632, .197, .018, .031)],
		[4, Vector4(.081, .281, .021, .032)], [4, Vector4(.918, .281, .021, .032)]],
	"voltara": [[2, Vector4(.407, .045, .11, .036)], [2, Vector4(.646, .034, .10, .033)],
		[0, Vector4(.74, .109, .02, .045)], [3, Vector4(.037, .479, .035, .075)],
		[3, Vector4(.961, .896, .073, .086)]],
	"brookhollow_home": [[1, Vector4(.515, .293, .043, .053)]],
	"brookhollow_town": [[0, Vector4(.38, .105, .05, .055)],
		[0, Vector4(.43, .78, .085, .08)], [1, Vector4(.508, .266, .022, .037)],
		[3, Vector4(.38, .40, .025, .025)], [3, Vector4(.76, .73, .045, .033)]],
	"fernway_path_1": [[0, Vector4(.52, .555, .065, .072)],
		[0, Vector4(.65, .57, .06, .054)], [3, Vector4(.42, .607, .033, .034)]],
	"fernway_path_2": [[0, Vector4(.218, .252, .042, .044)],
		[0, Vector4(.29, .396, .032, .042)], [0, Vector4(.30, .705, .032, .046)],
		[1, Vector4(.50, .469, .023, .034)], [3, Vector4(.43, .60, .039, .033)],
		[3, Vector4(.37, .204, .054, .055)]],
	"mossgate_town": [[0, Vector4(.305, .24, .036, .045)],
		[0, Vector4(.465, .803, .063, .047)], [1, Vector4(.50, .329, .021, .035)],
		[3, Vector4(.39, .47, .029, .035)]],
	"mossgate_greenhouse": [[3, Vector4(.17, .322, .11, .057)],
		[3, Vector4(.141, .465, .108, .058)], [3, Vector4(.137, .61, .126, .064)],
		[3, Vector4(.827, .338, .113, .052)], [3, Vector4(.86, .464, .11, .053)],
		[3, Vector4(.859, .627, .116, .064)], [3, Vector4(.495, .74, .088, .047)]],
	"galewatch": [[2, Vector4(.565, .124, .13, .064)],
		[2, Vector4(.955, .185, .053, .077)], [0, Vector4(.967, .43, .031, .075)],
		[1, Vector4(.537, .429, .011, .022)], [3, Vector4(.765, .522, .044, .028)],
		[3, Vector4(.916, .854, .076, .091)]],
	"saltreach": [[0, Vector4(.64, .078, .175, .08)], [0, Vector4(.94, .12, .085, .14)],
		[0, Vector4(.93, .60, .11, .20)], [0, Vector4(.46, .527, .026, .016)],
		[3, Vector4(.24, .552, .045, .025)]],
	"cinderpeak": [[0, Vector4(.70, .851, .073, .063)], [0, Vector4(.923, .689, .064, .066)],
		[1, Vector4(.458, .486, .023, .03)], [1, Vector4(.79, .292, .028, .024)],
		[1, Vector4(.83, .54, .025, .022)], [2, Vector4(.477, .04, .065, .035)],
		[3, Vector4(.521, .708, .042, .033)]],
}
const CHIMNEYS := {
	"rimefall_shelter_basin": [Vector2(.175, .108), Vector2(.886, .074)],
	"voltara_freight_yard": [Vector2(.938, .136)],
	"cinderpeak_lower_mine": [Vector2(.908, .097)],
	"saltreach_headland": [Vector2(.754, .182)],
	"hollowmoor": [Vector2(.136, .107)],
	"ironhold": [Vector2(.093, .105)],
	"ironhold_foundry": [Vector2(.913, .066)],
	"rimefall_high_pass": [Vector2(.17, .26)],
	"rimefall": [Vector2(.144, .104), Vector2(.928, .173)],
	"voltara": [Vector2(.187, .087)],
	"brookhollow_home": [Vector2(.127, .081)],
	"brookhollow_town": [Vector2(.197, .114), Vector2(.092, .36), Vector2(.903, .578)],
	"fernway_path_1": [Vector2(.181, .04), Vector2(.88, .044)],
	"fernway_path_2": [Vector2(.145, .283), Vector2(.084, .585), Vector2(.943, .50)],
	"cinderpeak": [Vector2(.622, .045), Vector2(.86, .034), Vector2(.105, .357), Vector2(.099, .529)],
}
const CANOPIES := {
	"rimefall_shelter_basin": [Vector4(.038, .125, .053, .121), Vector4(.972, .149, .044, .143),
		Vector4(.026, .587, .04, .098), Vector4(.979, .739, .037, .114)],
	"galewatch_courier_ridge": [Vector4(.286, .05, .064, .035)],
	"saltreach_headland": [Vector4(.104, .106, .091, .076)],
	"hollowmoor": [Vector4(.094, .047, .1, .1), Vector4(.979, .123, .047, .107)],
	"rimefall_high_pass": [Vector4(.093, .048, .075, .088), Vector4(.173, .529, .058, .106),
		Vector4(.782, .643, .05, .107), Vector4(.918, .83, .043, .085)],
	"rimefall": [Vector4(.053, .12, .06, .12), Vector4(.979, .32, .027, .09),
		Vector4(.041, .73, .049, .14), Vector4(.98, .69, .034, .11)],
	"voltara": [Vector4(.054, .027, .13, .068), Vector4(.934, .03, .11, .073)],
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
	"galewatch": [Vector4(.10, .045, .16, .077), Vector4(.012, .35, .08, .083)],
	"saltreach": [Vector4(.047, .087, .081, .12), Vector4(.03, .652, .057, .075)],
	"cinderpeak": [Vector4(.044, .20, .053, .19), Vector4(.029, .67, .05, .16),
		Vector4(.826, .823, .036, .093), Vector4(.936, .147, .041, .11)],
}

var _clumps: Array[Vector2] = []
var _motes: Array[Vector2] = []
var _map_size := Vector2.ZERO
var _player: Node2D
var _time := 0.0
var _snowing := false
var _indoors := false
var _sunbeam := Rect2()
var _chimneys := PackedVector2Array()
var _smoke: GradientTexture2D
var _background_wind: ShaderMaterial


func set_background_wind(material: ShaderMaterial) -> void:
	_background_wind = material


func configure_sunbeam(bounds: Rect2) -> void:
	_sunbeam = bounds


static func apply_canopy_wind(background: Sprite2D, map_id: String) -> void:
	if not CANOPIES.has(map_id) and not SCENE_ZONES.has(map_id):
		return
	var material := ShaderMaterial.new()
	material.shader = CanopyShader
	var canopy: Array = CANOPIES.get(map_id, [])
	if not canopy.is_empty():
		material.set_shader_parameter("zone_count", canopy.size())
		material.set_shader_parameter("zones", PackedVector4Array(canopy))
	var zones := PackedVector4Array()
	var kinds := PackedInt32Array()
	for zone in SCENE_ZONES.get(map_id, []):
		kinds.append(zone[0])
		zones.append(zone[1])
	material.set_shader_parameter("scene_zone_count", zones.size())
	if not zones.is_empty():
		material.set_shader_parameter("scene_zones", zones)
		material.set_shader_parameter("scene_kinds", kinds)
	background.material = material


func configure(map_id: String, grass: Array, scale_factor: float, player: Node2D,
		map_size: Vector2, indoors: bool = false) -> void:
	_player = player
	_map_size = map_size
	_indoors = indoors
	_snowing = map_id.begins_with("rimefall")
	for origin in CHIMNEYS.get(map_id, []):
		_chimneys.append(origin * map_size)
	if not _chimneys.is_empty():
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.46), Color(1.0, 1.0, 1.0, 0.0)])
		_smoke = GradientTexture2D.new()
		_smoke.gradient = gradient
		_smoke.fill = GradientTexture2D.FILL_RADIAL
		_smoke.fill_from = Vector2(0.5, 0.5)
		_smoke.fill_to = Vector2(1.0, 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = map_id.hash()
	if not indoors:
		for i in (112 if _snowing else 32):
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
	if _background_wind != null:
		_background_wind.set_shader_parameter("wind", wind_at(_time) if not _indoors else wind_at(_time) * 0.35)
	if _sunbeam.has_area() or not _clumps.is_empty() or not _motes.is_empty() or not _chimneys.is_empty():
		queue_redraw()


func _draw() -> void:
	for source_index in _chimneys.size():
		var origin := _chimneys[source_index]
		for index in 8:
			var seed := index * 2.39996 + source_index * 1.71
			var rate := 0.25 + 0.035 * sin(seed)
			var life := fposmod(_time * rate + float(index) / 8.0, 1.0)
			var air := wind_travel(_time) - wind_travel(_time - life / rate)
			var curl := sin(life * 8.0 + seed) * 9.0 * life
			var drift := Vector2(air * (7.0 if _indoors else 34.0) + curl, -life * (92.0 + 14.0 * cos(seed)))
			var growth := lerpf(13.0, 57.0, life)
			var size := Vector2(growth * (1.0 + 0.18 * sin(seed)), growth)
			var opacity := smoothstep(0.0, 0.18, life) * (1.0 - smoothstep(0.38, 1.0, life))
			draw_texture_rect(_smoke, Rect2(origin + drift - size * 0.5, size), false,
				Color(0.9, 0.88, 0.87, opacity * 0.72))
	if _sunbeam.has_area():
		for index in range(14):
			var phase := float(index) * 2.39996
			var progress := fposmod(float(index) * 0.618 + _time * 0.045, 1.0)
			var height := 0.5 + 0.42 * sin(phase + _time * 0.38)
			var point := _sunbeam.position + _sunbeam.size * Vector2(progress, height)
			var alpha := sin(progress * PI) * (0.22 + 0.13 * sin(phase + _time))
			draw_circle(point, 1.4 + 0.5 * (index % 3), Color(1.0, 0.89, 0.62, alpha), true, -1.0, true)
	if _player == null:
		return
	var air := wind_travel(_time)
	for i in _motes.size():
		var start := _motes[i]
		if _snowing:
			var fall := (21.0 + float(i % 9) * 5.0) * _time
			var position := (start + Vector2(air * (35.0 + float(i % 7) * 4.0), fall)).posmodv(_map_size)
			position.x += sin(_time * 1.3 + float(i)) * 14.0
			draw_circle(position, 1.2 + float(i % 4) * 0.45, Color(0.9, 0.95, 1.0, 0.58), true, -1.0, true)
			continue
		var point := Vector2(fposmod(start.x + air * (28.0 + float(i % 5) * 6.0), _map_size.x),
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


static func wind_at(time: float) -> float:
	return 0.35 + 0.42 * sin(time * 0.48) + 0.22 * sin(time * 0.91)


## Integrate the wind so a gust curves a smoke trail without moving it all at once.
static func wind_travel(time: float) -> float:
	return 0.35 * time + 0.42 * (1.0 - cos(time * 0.48)) / 0.48 \
		+ 0.22 * (1.0 - cos(time * 0.91)) / 0.91


static func blade_sway(pos: Vector2, player_pos: Vector2, time: float, index: int) -> float:
	var wind := wind_at(time) * 7.0
	var rustle := maxf(0.0, 1.0 - player_pos.distance_to(pos) / 65.0)
	var push := signf(pos.x - player_pos.x) * rustle * 14.0
	return wind + sin(time * 2.0 + float(index) * 0.87) * 2.0 + push
