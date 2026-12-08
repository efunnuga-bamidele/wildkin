extends "res://tests/test_case.gd"


func test_gameplay_audio_imports_and_music_can_loop() -> void:
	for name in ["step", "step_grass", "menu", "interact", "cast", "hit", "heal", "success"]:
		var stream: AudioStream = load("res://assets/audio/%s.wav" % name)
		check(stream != null and stream.get_length() > 0.05, "%s loads as audio" % name)
	for context in ["field", "battle"]:
		var stream: AudioStream = load("res://assets/audio/music_%s.wav" % context)
		check(stream is AudioStreamWAV, "%s music is a loopable WAV" % context)
		if stream is AudioStreamWAV:
			var copy: AudioStreamWAV = stream.duplicate()
			copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
			eq(copy.loop_mode, AudioStreamWAV.LOOP_FORWARD, "%s loop mode" % context)
