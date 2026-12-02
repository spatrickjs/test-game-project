class_name SeedDrawer
extends Control

signal opened

const SWIPE_DISTANCE := 24.0

@export var _toggle: Button
@export var _tray: PanelContainer
var _open_y: float
var _open := false
var _slide: Tween
var _pointer := -2
var _origin: Vector2
var _outside_pointer := -2
var _outside_origin: Vector2


func _ready() -> void:
	_tray.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_open_y = _tray.position.y
	_tray.position.y = _closed_y()
	_tray.hide()
	_toggle.pressed.connect(func() -> void: _set_open(not _open))


func setup(world: FieldWorldView) -> void:
	world.register_ui_input_root(_toggle)
	world.register_ui_input_root(_tray)


func _closed_y() -> float:
	return _open_y + _tray.size.y


func handle_pointer(event: InputEvent, keep_open: bool) -> bool:
	var point: Vector2
	var index: int
	var pressed: bool
	var canceled := false
	if event is InputEventScreenTouch and event.device != InputEvent.DEVICE_ID_EMULATION:
		var touch := event as InputEventScreenTouch
		point = touch.position
		index = touch.index
		pressed = touch.pressed
		canceled = touch.canceled
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		point = event.position
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return _pointer != -2 or _contains(_toggle, point)
		index = -1
		pressed = event.pressed
	else:
		return _pointer != -2 and (event is InputEventScreenDrag or event is InputEventMouseMotion)

	if pressed:
		if _pointer != -2:
			return true
		if not canceled and not _toggle.disabled and _contains(_toggle, point):
			_pointer = index
			_origin = point
			_toggle.button_down.emit()
			return true
		if _open and not keep_open and not _contains(_tray.get_parent() as Control, point) and not _contains(_tray, point):
			_outside_pointer = index
			_outside_origin = point
		return false
	if _outside_pointer == index:
		_outside_pointer = -2
		if not canceled and not keep_open and point.distance_to(_outside_origin) < SWIPE_DISTANCE:
			_set_open(false)
	if _pointer != index:
		return _pointer != -2
	_pointer = -2
	_toggle.button_up.emit()
	if not canceled and not _toggle.disabled:
		var travel: Vector2 = point - _origin
		if absf(travel.y) >= SWIPE_DISTANCE and absf(travel.y) > absf(travel.x):
			_set_open(travel.y < 0.0)
		elif travel.length() < SWIPE_DISTANCE and _contains(_toggle, point):
			_set_open(not _open)
	return true


func reset_pointer() -> void:
	if _pointer != -2:
		_toggle.button_up.emit()
	_pointer = -2
	_outside_pointer = -2


func close_immediately() -> void:
	reset_pointer()
	_open = false
	if _slide != null:
		_slide.kill()
	_tray.position.y = _closed_y()
	_tray.hide()


func _contains(control: Control, point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, control.size).has_point(control.get_global_transform_with_canvas().affine_inverse() * point)


func _set_open(value: bool) -> void:
	if value == _open:
		return
	_open = value
	if _slide != null:
		_slide.kill()
	_tray.show()
	_slide = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_slide.tween_property(_tray, "position:y", _open_y if _open else _closed_y(), 0.18)
	if not _open:
		_slide.tween_callback(_tray.hide)
	else:
		opened.emit()
