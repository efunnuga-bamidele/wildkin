## Small original feedback sounds shared by the field, menus and battles.
extends Node

const ROOT := "res://assets/audio/"
const NAMES := ["menu", "interact", "cast", "hit", "heal", "success"]
const MUSIC := {
	"title": "res://assets/audio/music_title.wav",
	"town": "res://assets/audio/music_town.wav",
	"route": "res://assets/audio/music_route.wav",
	"mystery": "res://assets/audio/music_mystery.wav",
	"battle": "res://assets/audio/music_battle.wav",
	"keeper": "res://assets/audio/music_keeper.wav",
	"victory": "res://assets/audio/music_victory.wav",
}

var _streams := {}
var _music := AudioStreamPlayer.new()
var _music_scene := ""
var _music_override := ""
var _music_tween: Tween


func set_music_context(context: String) -> void:
	_music_override = context
	_music_scene = ""


static func map_music_context(map_id: String) -> String:
	if map_id.contains("path") or map_id.contains("trail") or map_id.contains("maze"):
		return "route"
	return "town"


func _ready() -> void:
	for name in NAMES:
		var path: String = ROOT + name + ".wav"
		if ResourceLoader.exists(path):
			_streams[name] = load(path)
	add_child(_music)
	_music.volume_db = linear_to_db(0.30)


func _process(_delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var game := get_node_or_null("/root/Game")
	var level := float(game.settings.get_value("music_volume")) if game != null else 0.8
	var target_db := linear_to_db(maxf(level * 0.30, 0.0001))
	if level <= 0.001:
		_music.stream_paused = true
		return
	_music.stream_paused = false
	var scene := get_tree().current_scene
	var path := scene.scene_file_path if scene != null else ""
	var map_id := str(game.state.player.get("map_id", "")) if game != null and game.state != null else ""
	var context := _music_override if _music_override != "" else "battle" if path.contains("/battle/") else map_music_context(map_id) if path.contains("/overworld/") else "title" if path.contains("/title/") else ""
	if context == _music_scene:
		if _music_tween == null or not _music_tween.is_running():
			_music.volume_db = target_db
		return
	_music_scene = context
	if _music_tween != null and _music_tween.is_running():
		_music_tween.kill()
	if _music.playing:
		_music_tween = create_tween()
		_music_tween.tween_property(_music, "volume_db", -50.0, 0.18)
		_music_tween.tween_callback(_start_track.bind(context, target_db))
	else:
		_start_track(context, target_db)


func _start_track(context: String, target_db: float) -> void:
	_music.stop()
	if context != "" and MUSIC.has(context) and ResourceLoader.exists(MUSIC[context]):
		var stream: AudioStream = load(MUSIC[context]).duplicate()
		if stream is AudioStreamWAV:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_music.stream = stream
		_music.volume_db = -50.0
		_music.play()
		_music_tween = create_tween()
		_music_tween.tween_property(_music, "volume_db", target_db, 0.32)
	else:
		_music.stream = null


func play(name: String, pitch: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless" or not _streams.has(name):
		return
	var game := get_node_or_null("/root/Game")
	var volume := float(game.settings.get_value("sfx_volume")) if game != null else 0.8
	if volume <= 0.001:
		return
	var player := AudioStreamPlayer.new()
	player.stream = _streams[name]
	player.volume_db = linear_to_db(volume)
	player.pitch_scale = pitch
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
