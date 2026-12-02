extends AudioStreamPlayer
## Keeps one music track playing across menu and field scenes.


func _ready() -> void:
	if OS.has_feature("mobile_benchmark"):
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	stream = load("res://assets/audio/bg.mp3") as AudioStreamMP3

	var settings := SettingsController.new()
	settings.load_settings()
	apply_levels(settings.state)
	settings.free()
	play()


func apply_levels(levels: SettingsState) -> void:
	volume_linear = levels.master_volume * levels.music_volume * 0.28
