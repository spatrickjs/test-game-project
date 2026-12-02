extends Node
## Scene-local playback for field feedback and background loops.

const QUEUE = preload("res://assets/audio/queue.wav")
const REJECT = preload("res://assets/audio/reject.wav")
const UNDO = preload("res://assets/audio/undo.wav")
const TURN = preload("res://assets/audio/turn.wav")
const OUTBREAK = preload("res://assets/audio/outbreak.wav")
const RECOVERY = preload("res://assets/audio/recovery.wav")
const VICTORY = preload("res://assets/audio/victory.wav")
const GAME_OVER = preload("res://assets/audio/game_over.wav")
const SPRAY = preload("res://assets/audio/spray.wav")
const WATER = preload("res://assets/audio/water.wav")
const FENCE = preload("res://assets/audio/fence.wav")

const ACTION_CUES: Dictionary[SimulationEnums.FieldActionKind, AudioStream] = {
	SimulationEnums.FieldActionKind.PLANT: preload("res://assets/audio/plant.wav"),
	SimulationEnums.FieldActionKind.WATER_SOIL: WATER,
	SimulationEnums.FieldActionKind.MAKE_PADDY: WATER,
	SimulationEnums.FieldActionKind.HARVEST: preload("res://assets/audio/harvest.wav"),
	SimulationEnums.FieldActionKind.DIG_GRASS: preload("res://assets/audio/dig.wav"),
	SimulationEnums.FieldActionKind.FERTILIZE: preload("res://assets/audio/fertilize.wav"),
	SimulationEnums.FieldActionKind.MOVE_CROP: preload("res://assets/audio/move.wav"),
	SimulationEnums.FieldActionKind.REMOVE_CROP: preload("res://assets/audio/remove.wav"),
	SimulationEnums.FieldActionKind.FENCE: FENCE,
	SimulationEnums.FieldActionKind.REMOVE_FENCE: FENCE,
}

const MAX_EFFECT_VOICES: int = 8

var _effects: Array[AudioStreamPlayer] = []
var _ambience: AudioStreamPlayer
var _music: AudioStreamPlayer
var _turn_cues: Array[Tween] = []


func _ready() -> void:
	var settings := SettingsController.new()
	settings.load_settings()
	var levels: SettingsState = settings.state
	settings.free()

	var effects_level: float = levels.master_volume * levels.sfx_volume
	var music_level: float = levels.master_volume * levels.music_volume
	if effects_level > 0.0:
		for voice: int in range(MAX_EFFECT_VOICES):
			_effects.append(_add_player(null, effects_level * 0.65))
	_ambience = _add_loop(preload("res://assets/audio/field_ambience.ogg"), effects_level * 0.35)
	_music = _add_loop(preload("res://assets/audio/field_music.ogg"), music_level * 0.28)


func _exit_tree() -> void:
	stop()


func stop() -> void:
	_cancel_turn_cues()
	set_background_playing(false)
	for player: AudioStreamPlayer in _effects:
		player.stop()


func _add_player(stream: AudioStream, level: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	player.volume_linear = level
	add_child(player)
	return player


func _add_loop(stream: AudioStreamOggVorbis, level: float) -> AudioStreamPlayer:
	var loop := stream.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	return _add_player(loop, level)


func set_background_playing(playing: bool) -> void:
	for player: AudioStreamPlayer in [_ambience, _music]:
		if playing and not player.playing and player.volume_linear > 0.0:
			player.play()
		elif not playing:
			player.stop()


func play_cue(stream: AudioStream) -> void:
	if stream == null:
		return
	for player: AudioStreamPlayer in _effects:
		if not player.playing:
			player.stream = stream
			player.play()
			return


func play_action(kind: SimulationEnums.FieldActionKind) -> void:
	if TreatmentController.kind_to_treatment_id(kind) != &"":
		play_cue(SPRAY)
	else:
		play_cue(ACTION_CUES.get(kind))


func play_turn(outbreak: bool, recovery: bool) -> void:
	play_cue(TURN)
	if _effects.is_empty() or (not outbreak and not recovery):
		return
	for index: int in range(_turn_cues.size() - 1, -1, -1):
		if not _turn_cues[index].is_valid():
			_turn_cues.remove_at(index)
	var sequence := create_tween()
	_turn_cues.append(sequence)
	sequence.tween_interval(TURN.get_length())
	if outbreak:
		sequence.tween_callback(play_cue.bind(OUTBREAK))
		if recovery:
			sequence.tween_interval(OUTBREAK.get_length())
	if recovery:
		sequence.tween_callback(play_cue.bind(RECOVERY))


func _cancel_turn_cues() -> void:
	for sequence: Tween in _turn_cues:
		sequence.kill()
	_turn_cues.clear()


func play_result(victory: bool) -> void:
	_cancel_turn_cues()
	set_background_playing(false)
	play_cue(VICTORY if victory else GAME_OVER)
