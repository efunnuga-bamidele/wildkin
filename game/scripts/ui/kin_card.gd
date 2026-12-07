## Info card for one side's active kin: name, level, element dot, animated HP
## bar and status chip. The player's card also shows HP numbers and an XP bar.
extends PanelContainer

const KinSprite := preload("res://scripts/ui/kin_sprite.gd")
const HP_GREEN := Color("#4CC452")
const HP_AMBER := Color("#E8B33A")
const HP_RED := Color("#E0473C")
const XP_BLUE := Color("#4FA3E8")
const STATUS_COLORS := {
	"scorch": Color("#E8642C"), "blight": Color("#8E4FB0"), "drowse": Color("#7A8699"),
	"chill": Color("#6CC6E6"), "jolt": Color("#E2B21F"),
}
const DRAIN_TIME := 0.6

var is_player := false
var animate := true

var _name: Label
var _level: Label
var _dot: Panel
var _status: PanelContainer
var _status_label: Label
var _hp_bar: ProgressBar
var _hp_fill: StyleBoxFlat
var _hp_text: Label
var _xp_bar: ProgressBar
var _xp_row: HBoxContainer
var _max_hp := 1
var _shown_hp := 0.0


func _init(p_is_player: bool) -> void:
	is_player = p_is_player
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(400, 0)
	add_theme_stylebox_override("panel", _box(Color(0.08, 0.1, 0.14, 0.86), 14, Color(1, 1, 1, 0.25)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)
	_dot = Panel.new()
	_dot.custom_minimum_size = Vector2(18, 18)
	_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_dot)
	_name = _label(26)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.clip_text = true
	top.add_child(_name)
	_status = PanelContainer.new()
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status_label = _label(16)
	_status.add_child(_status_label)
	top.add_child(_status)
	_level = _label(22)
	top.add_child(_level)
	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 8)
	v.add_child(hp_row)
	var hp_tag := _label(16)
	hp_tag.text = "HP"
	hp_tag.add_theme_color_override("font_color", Color("#F2C230"))
	hp_row.add_child(hp_tag)
	_hp_bar = ProgressBar.new()
	_hp_bar.show_percentage = false
	_hp_bar.step = 0.0
	_hp_bar.custom_minimum_size = Vector2(0, 14)
	_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hp_bar.add_theme_stylebox_override("background", _box(Color(0, 0, 0, 0.55), 7))
	_hp_fill = _box(HP_GREEN, 7)
	_hp_bar.add_theme_stylebox_override("fill", _hp_fill)
	hp_row.add_child(_hp_bar)
	_hp_text = _label(20)
	_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hp_text.visible = is_player
	v.add_child(_hp_text)
	_xp_row = HBoxContainer.new()
	_xp_row.add_theme_constant_override("separation", 8)
	_xp_row.visible = is_player
	v.add_child(_xp_row)
	var xp_tag := _label(16)
	xp_tag.text = "XP"
	xp_tag.custom_minimum_size = hp_tag.get_minimum_size()
	xp_tag.add_theme_color_override("font_color", XP_BLUE)
	_xp_row.add_child(xp_tag)
	_xp_bar = ProgressBar.new()
	_xp_bar.show_percentage = false
	_xp_bar.step = 0.0
	_xp_bar.max_value = 1.0
	_xp_bar.custom_minimum_size = Vector2(0, 8)
	_xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_bar.add_theme_stylebox_override("background", _box(Color(0, 0, 0, 0.55), 4))
	_xp_bar.add_theme_stylebox_override("fill", _box(XP_BLUE, 4))
	_xp_row.add_child(_xp_bar)


## shown: {hp, max_hp, level, xp, status} as currently displayed.
func show_kin(kin: Kin, shown: Dictionary) -> void:
	_name.text = kin.display_name()
	_dot.add_theme_stylebox_override("panel", _box(KinSprite.element_color(kin.element()), 9))
	_dot.tooltip_text = kin.element()
	set_level(int(shown["level"]))
	_max_hp = int(shown["max_hp"])
	_hp_bar.max_value = _max_hp
	_set_hp_display(float(shown["hp"]))
	set_status(shown["status"])
	set_xp(kin, int(shown["xp"]), int(shown["level"]), false)
	modulate.a = 1.0
	visible = true


func set_level(level: int) -> void:
	_level.text = "Lv %d" % level


func set_status(status: String) -> void:
	_status.visible = status != ""
	_status_label.text = " %s " % status.to_upper()
	_status.add_theme_stylebox_override("panel", _box(STATUS_COLORS.get(status, Color.GRAY), 6))


## Drains or fills the bar to `hp`. Returns the tween, or null if instant.
func set_hp(hp: int, max_hp: int) -> Tween:
	_max_hp = max_hp
	_hp_bar.max_value = max_hp
	if not animate or not is_inside_tree():
		_set_hp_display(hp)
		return null
	var t := create_tween()
	t.tween_method(_set_hp_display, _shown_hp, float(hp), DRAIN_TIME)
	return t


func set_xp(kin: Kin, xp: int, level: int, anim: bool) -> Tween:
	var growth: String = kin.species()["growth"]
	var lo := Progression.xp_for_level(level, growth)
	var hi := Progression.xp_for_level(level + 1, growth)
	var frac := clampf(float(xp - lo) / maxf(1.0, float(hi - lo)), 0.0, 1.0)
	if level >= Progression.MAX_LEVEL:
		frac = 0.0
	if not anim or not animate or not is_inside_tree():
		_xp_bar.value = frac
		return null
	var t := create_tween()
	t.tween_property(_xp_bar, "value", frac, 0.5)
	return t


func hp_ratio() -> float:
	return _shown_hp / maxf(1.0, float(_max_hp))


func _set_hp_display(value: float) -> void:
	_shown_hp = value
	_hp_bar.value = value
	var r := hp_ratio()
	_hp_fill.bg_color = HP_GREEN if r > 0.5 else (HP_AMBER if r > 0.2 else HP_RED)
	_hp_text.text = "%d / %d" % [int(round(value)), _max_hp]


func _label(font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color.WHITE)
	return l


static func _box(color: Color, radius: int, border: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	if border.a > 0.0:
		sb.set_border_width_all(2)
		sb.border_color = border
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	if radius < 10:
		sb.content_margin_left = 2
		sb.content_margin_right = 2
		sb.content_margin_top = 0
		sb.content_margin_bottom = 0
	return sb
