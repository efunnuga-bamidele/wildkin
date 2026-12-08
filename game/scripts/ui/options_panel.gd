## The options list shared by the title screen and the pause menu. Every
## change is written to the SettingsStore and saved at once; the touch
## controls read the store each frame, so their changes show live.
## Emits `done` when the player presses Done.
extends VBoxContainer

signal done

const SPEEDS := ["slow", "normal", "fast", "instant"]
## key -> [label, min, max]
const SLIDERS := {
	"music_volume": ["Music volume", 0.0, 1.0],
	"sfx_volume": ["Sound volume", 0.0, 1.0],
	"touch_controls_size": ["Touch control size", 0.5, 1.5],
	"touch_controls_opacity": ["Touch control opacity", 0.2, 1.0],
}
const TOGGLES := {
	"battle_animations": "Battle animations",
	"screen_shake": "Screen shake",
	"shared_xp": "Shared experience",
	"force_touch_controls": "Always show touch controls",
}

var settings: SettingsStore


func _init(st: SettingsStore) -> void:
	settings = st
	custom_minimum_size = Vector2(400, 0)
	add_theme_constant_override("separation", 6)
	var heading := Label.new()
	heading.text = "Adventure settings"
	heading.add_theme_font_size_override("font_size", 27)
	heading.add_theme_color_override("font_color", Color("#203a34"))
	add_child(heading)
	var speed := OptionButton.new()
	for s in SPEEDS:
		speed.add_item("Text speed: " + s)
	speed.select(maxi(0, SPEEDS.find(settings.get_value("text_speed"))))
	speed.item_selected.connect(func(i): set_setting("text_speed", SPEEDS[i]))
	speed.custom_minimum_size = Vector2(0, 48)
	speed.add_theme_font_size_override("font_size", 22)
	speed.add_theme_color_override("font_color", Color("#203a34"))
	speed.add_theme_color_override("font_focus_color", Color("#203a34"))
	speed.add_theme_color_override("font_hover_color", Color("#203a34"))
	var speed_style := StyleBoxFlat.new()
	speed_style.bg_color = Color("#f2e5c7")
	speed_style.border_color = Color("#c69b54")
	speed_style.set_border_width_all(2)
	speed_style.set_corner_radius_all(8)
	speed.add_theme_stylebox_override("normal", speed_style)
	speed.add_theme_stylebox_override("hover", speed_style)
	add_child(speed)
	for key in SLIDERS:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 20)
		label.add_theme_color_override("font_color", Color("#203a34"))
		add_child(label)
		var sl := HSlider.new()
		sl.min_value = SLIDERS[key][1]
		sl.max_value = SLIDERS[key][2]
		sl.step = 0.05
		sl.value = settings.get_value(key)
		sl.custom_minimum_size = Vector2(0, 28)
		var show := func(v: float): label.text = "%s: %d%%" % [SLIDERS[key][0], roundi(v * 100.0)]
		show.call(sl.value)
		sl.value_changed.connect(func(v): show.call(v); set_setting(key, v))
		add_child(sl)
	for key in TOGGLES:
		var cb := CheckButton.new()
		cb.text = TOGGLES[key]
		cb.button_pressed = settings.get_value(key)
		cb.add_theme_font_size_override("font_size", 22)
		cb.add_theme_color_override("font_color", Color("#203a34"))
		for theme_state in ["font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
			cb.add_theme_color_override(theme_state, Color("#203a34"))
		cb.toggled.connect(func(on): set_setting(key, on))
		add_child(cb)
	var ok := Button.new()
	ok.text = "Done"
	ok.custom_minimum_size = Vector2(0, 52)
	ok.add_theme_font_size_override("font_size", 24)
	ok.add_theme_color_override("font_color", Color("#203a34"))
	ok.add_theme_color_override("font_focus_color", Color("#203a34"))
	ok.add_theme_color_override("font_hover_color", Color("#203a34"))
	ok.pressed.connect(func():
		get_node("/root/Sfx").play("menu")
		done.emit())
	add_child(ok)


func set_setting(key: String, value: Variant) -> void:
	settings.set_value(key, value)
	settings.save()
