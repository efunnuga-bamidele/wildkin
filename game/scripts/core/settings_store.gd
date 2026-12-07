## Options shared by every save slot, kept in user://settings.cfg (§15.3).
class_name SettingsStore
extends RefCounted

const DEFAULT_PATH := "user://settings.cfg"
## key -> [config section, default]. A stored value of the wrong type is ignored.
const DEFAULTS := {
	"music_volume": ["audio", 0.8],
	"sfx_volume": ["audio", 0.8],
	"text_speed": ["text", "fast"],          ## slow, normal, fast, instant
	"text_size": ["text", "normal"],         ## normal, large
	"battle_animations": ["gameplay", true],
	"shared_xp": ["gameplay", true],
	"screen_shake": ["gameplay", true],
	"touch_controls_size": ["controls", 1.0],
	"touch_controls_opacity": ["controls", 0.6],
	"one_handed": ["controls", false],
	"force_touch_controls": ["controls", false],  ## show them without a touchscreen
	"colourblind_icons": ["accessibility", false],
}

var path: String
var values := {}


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path
	for key in DEFAULTS:
		values[key] = DEFAULTS[key][1]


func get_value(key: String) -> Variant:
	return values[key]


func set_value(key: String, value: Variant) -> void:
	assert(DEFAULTS.has(key), "unknown setting " + key)
	values[key] = value


## Reads the file; missing keys keep their defaults. ERR_FILE_NOT_FOUND on a
## first run is normal and leaves every default in place.
func load() -> Error:
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	if err != OK:
		return err
	for key in DEFAULTS:
		var v: Variant = cfg.get_value(DEFAULTS[key][0], key, DEFAULTS[key][1])
		if typeof(v) == typeof(DEFAULTS[key][1]):
			values[key] = v
	return OK


func save() -> Error:
	var cfg := ConfigFile.new()
	for key in DEFAULTS:
		cfg.set_value(DEFAULTS[key][0], key, values[key])
	return cfg.save(path)
