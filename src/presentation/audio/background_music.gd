extends AudioStreamPlayer
## Keeps one music track playing across menu and field scenes.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().scene_changed.connect(_start_in_game_scene)
	_start_in_game_scene.call_deferred()


func _start_in_game_scene() -> void:
	if stream != null:
		return
	var scene: Node = get_tree().current_scene
	if (
		scene == null
		or (
			scene.scene_file_path
			not in [
				"res://src/presentation/menu/main_menu.tscn",
				"res://field_prototype.tscn",
			]
		)
	):
		return
	get_tree().scene_changed.disconnect(_start_in_game_scene)
	playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	stream = load("res://assets/audio/bg.mp3") as AudioStreamMP3

	var settings := SettingsController.new()
	settings.load_settings()
	apply_levels(settings.state)
	settings.free()
	play()


func _exit_tree() -> void:
	stop()
	stream = null


func apply_levels(levels: SettingsState) -> void:
	volume_linear = levels.master_volume * levels.music_volume * 0.28
