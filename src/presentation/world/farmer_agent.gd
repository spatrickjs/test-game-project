class_name FarmerAgent
extends Node2D
## Visual locomotion only. Arrival is an intent; Logic owns the task and mutation.

signal arrived(action_id: int, coordinates: Vector2i)
const KIND = SimulationEnums.FieldActionKind
const FUNGICIDE = SimulationEnums.FieldActionKind.APPLY_FUNGICIDE
const BACTERICIDE = SimulationEnums.FieldActionKind.APPLY_BACTERICIDE
const PROTECTANT = SimulationEnums.FieldActionKind.APPLY_PROTECTANT
const ENHANCER = SimulationEnums.FieldActionKind.APPLY_ENHANCER
const INSECTICIDE = SimulationEnums.FieldActionKind.APPLY_INSECTICIDE

# Both sheets face down, down-left, left, up-left, then up.
const ROWS := ["down", "down_left", "left", "up_left", "up"]
const WORK_ANIMATION_REPEATS: int = 2
const PROGRESS_WIDTH: float = 64.0
const PROGRESS_OFFSET := Vector2(-32.0, -72.0)

@export_range(1.0, 2000.0) var walk_speed: float = 360.0
var _action_id: int = -1
var _stop: Vector2i = Vector2i(-1, -1)
var _destination: Vector2 = Vector2.ZERO
var _walking: bool = false
var _tool_motion: String = ""
var _tool_target: Vector2
var _work_remaining: float = 0.0
var _work_duration: float = 0.0
var _progress_track: ColorRect
var _progress_fill: ColorRect
var _disease_particles: CPUParticles2D

var _sprite: AnimatedSprite2D
var _facing_row: int = 0


func _ready() -> void:
	_sprite = AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	_add_sheet(frames, preload("res://assets/art/character/Character0_Idle.png"), "idle", 8, 6.0)
	_add_sheet(frames, preload("res://assets/art/character/Character0_Run.png"), "run", 4, 10.0)
	_add_sheet(
		frames, preload("res://assets/art/character/Character0_Dig_Showel.png"), "dig", 6, 10.0
	)
	_add_sheet(
		frames,
		preload("res://assets/art/character/Character0_InteractHoldingTool.png"),
		"interact",
		3,
		6.0
	)
	_add_sheet(
		frames,
		preload("res://assets/art/character/Character0_InteractHoldingTool_WaterCan.png"),
		"water",
		3,
		6.0
	)
	_sprite.sprite_frames = frames
	_sprite.position.y = -48.0
	add_child(_sprite)
	_progress_track = ColorRect.new()
	_progress_track.color = Color(0.09, 0.12, 0.08, 0.9)
	_progress_track.size = Vector2(PROGRESS_WIDTH + 4.0, 10.0)
	_progress_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_track.z_index = 3
	_progress_track.hide()
	add_child(_progress_track)
	_progress_fill = ColorRect.new()
	_progress_fill.color = Color(0.75, 0.9, 0.35)
	_progress_fill.position = Vector2(2.0, 2.0)
	_progress_fill.size = Vector2(0.0, 6.0)
	_progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_track.add_child(_progress_fill)
	_play_motion()


func set_carrying_disease(carrying: bool) -> void:
	if _disease_particles == null:
		if not carrying:
			return
		_disease_particles = CPUParticles2D.new()
		_disease_particles.name = "DiseaseCarryParticles"
		_disease_particles.emitting = false
		_disease_particles.amount = 6
		_disease_particles.fixed_fps = 30
		_disease_particles.lifetime = 0.8
		_disease_particles.local_coords = true
		_disease_particles.position = Vector2(0.0, -36.0)
		_disease_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_disease_particles.emission_rect_extents = Vector2(11.0, 8.0)
		_disease_particles.direction = Vector2.UP
		_disease_particles.spread = 45.0
		_disease_particles.gravity = Vector2.ZERO
		_disease_particles.initial_velocity_min = 14.0
		_disease_particles.initial_velocity_max = 32.0
		_disease_particles.scale_amount_min = 4.0
		_disease_particles.scale_amount_max = 7.0
		_disease_particles.color = Color(0.74, 0.38, 0.98, 0.9)
		add_child(_disease_particles)
	_disease_particles.emitting = carrying
	_disease_particles.visible = carrying


func _add_sheet(
	frames: SpriteFrames, sheet: Texture2D, motion: String, columns: int, fps: float
) -> void:
	var size: Vector2 = sheet.get_size() / Vector2(columns, ROWS.size())
	for row: int in range(ROWS.size()):
		var clip := StringName(motion + "_" + str(ROWS[row]))
		frames.add_animation(clip)
		frames.set_animation_speed(clip, fps)
		frames.set_animation_loop(clip, true)
		for column: int in range(columns):
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(Vector2(column, row) * size, size)
			frame.filter_clip = true
			frames.add_frame(clip, frame)


func _play_motion() -> void:
	if _sprite == null or _work_remaining > 0.0:
		return
	var motion := "idle"
	if _walking:
		var direction := _destination - global_position
		if not direction.is_zero_approx():
			# Measure from screen-down. Mirroring supplies the three right-facing views.
			_face(direction)
			motion = "run"
	_sprite.play(StringName(motion + "_" + str(ROWS[_facing_row])))


func _face(direction: Vector2) -> void:
	if not direction.is_zero_approx():
		_facing_row = roundi(absf(Vector2.DOWN.angle_to(direction)) / (PI / 4.0))
		_sprite.flip_h = direction.x > 0.0 and _facing_row in [1, 2, 3]


func walk_to(
	action_id: int,
	coordinates: Vector2i,
	destination: Vector2,
	action_kind: int = -1,
	target_center: Vector2 = Vector2.ZERO
) -> void:
	if (_walking or _work_remaining > 0.0) and action_id == _action_id and coordinates == _stop:
		return
	_action_id = action_id
	_stop = coordinates
	_destination = destination
	_tool_target = target_center
	match action_kind:
		KIND.DIG_GRASS, KIND.REMOVE_CROP, KIND.REMOVE_FENCE:
			_tool_motion = "dig"
		KIND.PLANT, KIND.HARVEST, KIND.MOVE_CROP, KIND.FERTILIZE, KIND.FENCE:
			_tool_motion = "interact"
		SimulationEnums.FieldActionKind.WATER_SOIL, SimulationEnums.FieldActionKind.MAKE_PADDY:
			_tool_motion = "water"
		FUNGICIDE, BACTERICIDE, PROTECTANT, ENHANCER, INSECTICIDE:
			_tool_motion = "interact"
		_:
			_tool_motion = ""
	_walking = true
	_play_motion()


func stop() -> void:
	_walking = false
	_action_id = -1
	_work_remaining = 0.0
	if _progress_track != null:
		_progress_track.hide()
	_play_motion()


func _process(delta: float) -> void:
	if _work_remaining > 0.0:
		_work_remaining = maxf(0.0, _work_remaining - delta)
		if _work_remaining > 0.0:
			_progress_fill.size.x = PROGRESS_WIDTH * (1.0 - _work_remaining / _work_duration)
			return
		_progress_track.hide()
		_play_motion()
		_emit_arrival()
		return
	if not _walking or not is_finite(walk_speed) or walk_speed <= 0.0:
		return
	global_position = global_position.move_toward(_destination, walk_speed * delta)
	if global_position.is_equal_approx(_destination):
		_walking = false
		if _tool_motion.is_empty() or _sprite == null:
			_play_motion()
			_emit_arrival()
		else:
			_face(_tool_target - global_position)
			var clip := StringName(_tool_motion + "_" + str(ROWS[_facing_row]))
			_sprite.play(clip)
			var clip_duration: float = (
				_sprite.sprite_frames.get_frame_count(clip)
				/ _sprite.sprite_frames.get_animation_speed(clip)
			)
			_work_duration = clip_duration * WORK_ANIMATION_REPEATS
			_work_remaining = _work_duration
			_progress_track.global_position = _tool_target + PROGRESS_OFFSET
			_progress_fill.size.x = 0.0
			_progress_track.show()


func _emit_arrival() -> void:
	# A listener can start the next leg before the other listeners receive this arrival.
	var action_id: int = _action_id
	var coordinates: Vector2i = _stop
	arrived.emit(action_id, coordinates)


func _draw() -> void:
	# Feet are at the node origin, which also provides the depth-sort position.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.48))
	draw_circle(Vector2.ZERO, 19.0, Color(0.05, 0.12, 0.1, 0.45))
	draw_arc(Vector2.ZERO, 19.0, 0.0, TAU, 32, Color(0.85, 1.0, 0.8), 2.0, true)
