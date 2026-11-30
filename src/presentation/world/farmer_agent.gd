class_name FarmerAgent
extends Node2D
## Visual locomotion only. Arrival is an intent; Logic owns the task and mutation.

signal arrived(action_id: int, coordinates: Vector2i)
@export_range(1.0, 2000.0) var walk_speed: float = 360.0
var _action_id: int = -1
var _stop: Vector2i = Vector2i(-1, -1)
var _destination: Vector2 = Vector2.ZERO
var _walking: bool = false
var _tool_motion: String = ""
var _tool_target: Vector2
var _work_remaining: float = 0.0

# Both sheets face down, down-left, left, up-left, then up.
const ROWS := ["down", "down_left", "left", "up_left", "up"]
var _sprite: AnimatedSprite2D
var _facing_row: int = 0

func _ready() -> void:
	_sprite = AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	_add_sheet(frames, preload("res://assets/art/character/Character0_Idle.png"), "idle", 8, 6.0)
	_add_sheet(frames, preload("res://assets/art/character/Character0_Run.png"), "run", 4, 10.0)
	_add_sheet(frames, preload("res://assets/art/character/Character0_Dig_Showel.png"), "dig", 6, 10.0, false)
	_add_sheet(frames, preload("res://assets/art/character/Character0_InteractHoldingTool.png"), "interact", 3, 6.0, false)
	_add_sheet(frames, preload("res://assets/art/character/Character0_InteractHoldingTool_WaterCan.png"), "water", 3, 6.0, false)
	_sprite.sprite_frames = frames
	_sprite.position.y = -48.0
	add_child(_sprite)
	_play_motion()

func _add_sheet(frames: SpriteFrames, sheet: Texture2D, motion: String, columns: int, fps: float, loop: bool = true) -> void:
	var size: Vector2 = sheet.get_size() / Vector2(columns, ROWS.size())
	for row: int in range(ROWS.size()):
		var clip := StringName(motion + "_" + str(ROWS[row]))
		frames.add_animation(clip)
		frames.set_animation_speed(clip, fps)
		frames.set_animation_loop(clip, loop)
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

func walk_to(action_id: int, coordinates: Vector2i, destination: Vector2, action_kind: int = -1, target_center: Vector2 = Vector2.ZERO) -> void:
	if _walking and action_id == _action_id and coordinates == _stop:
		return
	_action_id = action_id
	_stop = coordinates
	_destination = destination
	_tool_target = target_center
	match action_kind:
		SimulationEnums.FieldActionKind.DIG_GRASS, SimulationEnums.FieldActionKind.REMOVE_CROP, SimulationEnums.FieldActionKind.REMOVE_FENCE:
			_tool_motion = "dig"
		SimulationEnums.FieldActionKind.PLANT, SimulationEnums.FieldActionKind.HARVEST, SimulationEnums.FieldActionKind.MOVE_CROP, SimulationEnums.FieldActionKind.FERTILIZE, SimulationEnums.FieldActionKind.FENCE:
			_tool_motion = "interact"
		SimulationEnums.FieldActionKind.WATER_SOIL, SimulationEnums.FieldActionKind.MAKE_PADDY:
			_tool_motion = "water"
		_:
			_tool_motion = ""
	_walking = true
	_play_motion()

func stop() -> void:
	_walking = false
	_action_id = -1
	_play_motion()

func _process(delta: float) -> void:
	if _work_remaining > 0.0:
		_work_remaining = maxf(0.0, _work_remaining - delta)
		if _work_remaining > 0.0:
			return
		_play_motion()
	if not _walking or not is_finite(walk_speed) or walk_speed <= 0.0:
		return
	global_position = global_position.move_toward(_destination, walk_speed * delta)
	if global_position.is_equal_approx(_destination):
		_walking = false
		if _tool_motion.is_empty() or _sprite == null:
			_play_motion()
		else:
			_face(_tool_target - global_position)
			var clip := StringName(_tool_motion + "_" + str(ROWS[_facing_row]))
			_sprite.play(clip)
			_work_remaining = _sprite.sprite_frames.get_frame_count(clip) / _sprite.sprite_frames.get_animation_speed(clip)
		# A listener may immediately schedule the next stop. Keep this emission's
		# arguments stable for every listener, even under synchronous re-entry.
		var completed_id: int = _action_id
		var completed_stop: Vector2i = _stop
		arrived.emit(completed_id, completed_stop)

func _draw() -> void:
	# Feet are at the node origin, which also provides the depth-sort position.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.48))
	draw_circle(Vector2.ZERO, 19.0, Color(0.05, 0.12, 0.1, 0.45))
	draw_arc(Vector2.ZERO, 19.0, 0.0, TAU, 32, Color(0.85, 1.0, 0.8), 2.0, true)
