## One kin on the battlefield: its art (front or back view) or, when the art
## is missing, a rounded silhouette tinted with its element colour.
## The node's origin is the kin's feet; `body` is what animations move.
extends Control

const ELEMENT_COLORS := {
	"Ember": Color("#E8642C"), "Tide": Color("#2F8FD6"), "Grove": Color("#4FA83D"),
	"Gale": Color("#8CCFE6"), "Stone": Color("#A6865A"), "Shade": Color("#6A4B9C"),
	"Frost": Color("#A9E4F5"), "Volt": Color("#F2C230"), "Metal": Color("#8D97A8"),
	"Spirit": Color("#F7E7A8"), "Neutral": Color("#B8B8B8"),
}
const BREATH_SPEED := 2.2
const BOB_SPEED := 1.6
## Mixes the kin's art toward flash_color: hit flashes, glows, send-outs.
const FLASH_SHADER := """shader_type canvas_item;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash = 0.0;
void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash);
}
"""

static var _flash_shader: Shader

var kin: Kin
var back_view := false
var side_size := 300.0
var bob_enabled := true
var bob_phase := 0.0
var idle_speed := 1.0  ## the two sides breathe at different rates so they never sync

var bob: Control       ## idle bob offset only
var body: Control      ## lunges, shakes, faints and shrinks move this
var _art: TextureRect
var _name: Label
var _time := 0.0


static func element_color(element: String) -> Color:
	return ELEMENT_COLORS.get(element, ELEMENT_COLORS["Neutral"])


static func art_path(p_kin: Kin, back: bool) -> String:
	return species_art_path(p_kin.species_id, back)


static func species_art_path(species_id: String, back: bool) -> String:
	var sp := GameData.species_data(species_id)
	return "res://assets/kin/%s/%03d_%s.png" % ["back" if back else "front", int(sp["no"]), species_id]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bob = Control.new()
	bob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bob)
	body = Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _flash_shader == null:
		_flash_shader = Shader.new()
		_flash_shader.code = FLASH_SHADER
	body.material = ShaderMaterial.new()
	body.material.shader = _flash_shader
	bob.add_child(body)
	_art = TextureRect.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.use_parent_material = true
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	body.add_child(_art)
	_name = Label.new()
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 22)
	_name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_name.add_theme_constant_override("outline_size", 6)
	body.add_child(_name)
	body.draw.connect(_draw_fallback)


func show_kin(p_kin: Kin, p_back: bool, p_size: float) -> void:
	kin = p_kin
	back_view = p_back
	side_size = p_size
	body.size = Vector2(p_size, p_size)
	body.position = Vector2(-p_size / 2.0, -p_size)
	body.pivot_offset = Vector2(p_size / 2.0, p_size)
	body.scale = Vector2.ONE
	body.modulate = Color.WHITE
	body.rotation = 0.0
	set_flash(0.0)
	_art.size = body.size
	var path := art_path(kin, back_view)
	_art.texture = load(path) if ResourceLoader.exists(path) else null
	_art.visible = _art.texture != null
	_name.visible = _art.texture == null
	_name.text = kin.display_name()
	_name.size = Vector2(p_size, 30)
	_name.position = Vector2(0, p_size + 2.0)   # below the silhouette
	visible = true
	body.queue_redraw()
	queue_redraw()


## Soft dark ellipse under the feet; it stays put while the kin bobs.
func _draw() -> void:
	if kin == null:
		return
	var r := Vector2(side_size * 0.30, side_size * 0.055)
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(Vector2(cos(a) * r.x, sin(a) * r.y - side_size * 0.07))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.14))
	for i in 32:
		pts[i] = Vector2(pts[i].x * 0.65, (pts[i].y + side_size * 0.07) * 0.65 - side_size * 0.07)
	draw_colored_polygon(pts, Color(0, 0, 0, 0.16))


func has_art() -> bool:
	return _art.texture != null


## Position of the kin's middle, in the parent's coordinates.
func center() -> Vector2:
	return position + Vector2(0, -side_size * 0.45)


## 0 = normal art, 1 = solid `color` silhouette. Tween this for flashes.
func set_flash(amount: float, color: Color = Color.WHITE) -> void:
	var m: ShaderMaterial = body.material
	m.set_shader_parameter("flash", amount)
	m.set_shader_parameter("flash_color", color)


## Idle: breathe (squash and stretch about the feet) and bob gently.
func _process(delta: float) -> void:
	if not bob_enabled:
		bob.scale = Vector2.ONE
		bob.position = Vector2.ZERO
		return
	_time += delta * idle_speed
	var breath := sin(_time * BREATH_SPEED + bob_phase)
	bob.scale = Vector2(1.0 - 0.012 * breath, 1.0 + 0.028 * breath)
	bob.position.y = -side_size * 0.014 * (0.5 + 0.5 * sin(_time * BOB_SPEED + bob_phase * 1.7))


func _draw_fallback() -> void:
	if kin == null or has_art():
		return
	var s := side_size
	var col := element_color(kin.element())
	var dark := col.darkened(0.45)
	var mid := Vector2(s * 0.5, s * 0.66)
	_ellipse(mid, Vector2(s * 0.3, s * 0.26), dark)
	_ellipse(mid, Vector2(s * 0.28, s * 0.24), col)
	var head := Vector2(s * 0.5, s * 0.34)
	for dx in [-1.0, 1.0]:
		var ear := PackedVector2Array([head + Vector2(dx * s * 0.08, -s * 0.08),
			head + Vector2(dx * s * 0.2, -s * 0.26), head + Vector2(dx * s * 0.2, -s * 0.04)])
		body.draw_colored_polygon(ear, dark)
	body.draw_circle(head, s * 0.18, dark)
	body.draw_circle(head, s * 0.165, col.lightened(0.1))
	if not back_view:
		for dx in [-1.0, 1.0]:
			body.draw_circle(head + Vector2(dx * s * 0.06, s * 0.0), s * 0.025, Color(0.1, 0.1, 0.12))


func _ellipse(c: Vector2, r: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	body.draw_colored_polygon(pts, color)
