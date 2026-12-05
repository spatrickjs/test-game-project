class_name SeedDrawer
extends Control

signal opened

const SWIPE_DISTANCE := 24.0
const TOOL_WIDTH := 86.0
const VISIBLE_TOOLS := 3
const EDGE_OPACITY := 0.78

@export var _toggle: Button
@export var _tray: PanelContainer
var _open_y: float
var _open := false
var _slide: Tween
var _pointer := -2
var _origin: Vector2
var _outside_pointer := -2
var _outside_origin: Vector2
var _tool_scroll: ScrollContainer
var _tool_row: HBoxContainer
var _tool_pitch: int
var _tool_finger: int = -1
var _tool_touch_start: Vector2
var _tool_start_offset: int
var _tool_dragging: bool = false


func _ready() -> void:
	_tray.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_open_y = _tray.position.y
	_tray.position.y = _closed_y()
	_tray.hide()
	_toggle.pressed.connect(func() -> void: _set_open(not _open))


func setup(world: FieldWorldView) -> void:
	world.register_ui_input_root(_toggle)
	world.register_ui_input_root(_tray)


func add_horizontal_scroll(row: HBoxContainer) -> void:
	var reveal: Control = _tray.get_parent() as Control
	_tool_scroll = ScrollContainer.new()
	_tool_scroll.name = "ToolScroll"
	_tool_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_tool_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tool_scroll.follow_focus = true
	_tray.add_child(_tool_scroll)
	row.reparent(_tool_scroll, false)
	_tool_row = row
	var gap: int = row.get_theme_constant("separation")
	_tool_pitch = roundi(TOOL_WIDTH) + gap
	for button: Button in row.get_children():
		button.custom_minimum_size.x = TOOL_WIDTH
	# The spacers allow the first and last tools to reach the center.
	for at_start: bool in [true, false]:
		var spacer := Control.new()
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spacer.custom_minimum_size.x = TOOL_WIDTH
		row.add_child(spacer)
		if at_start:
			row.move_child(spacer, 0)
	var width: float = TOOL_WIDTH * VISIBLE_TOOLS + gap * (VISIBLE_TOOLS - 1)
	reveal.position.x += (reveal.size.x - width) * 0.5
	reveal.size.x = width
	_tray.size.x = width
	_tool_scroll.get_h_scroll_bar().value_changed.connect(_update_tool_opacity)
	_tool_scroll.resized.connect(_update_tool_opacity)
	row.sort_children.connect(_update_tool_opacity)
	_tool_scroll.set_deferred("scroll_horizontal", _tool_pitch)
	_update_tool_opacity.call_deferred()


func _update_tool_opacity(_value: float = 0.0) -> void:
	var center: float = _tool_scroll.scroll_horizontal + _tool_scroll.size.x * 0.5
	for child: Control in _tool_row.get_children():
		if child is Button:
			var slots: float = absf(child.position.x + child.size.x * 0.5 - center) / _tool_pitch
			var edge_alpha: float = lerpf(1.0, EDGE_OPACITY, minf(slots, 1.0))
			child.modulate.a = edge_alpha * (1.0 - smoothstep(1.25, 1.5, slots))


func _handle_tool_scroll(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and event.device != InputEvent.DEVICE_ID_EMULATION:
		if (
			event.pressed
			and not event.canceled
			and _tool_finger == -1
			and _contains(_tool_scroll, event.position)
		):
			_tool_finger = event.index
			_tool_touch_start = event.position
			_tool_start_offset = _tool_scroll.scroll_horizontal
			_tool_dragging = false
			return true
		if event.index == _tool_finger:
			if not event.pressed:
				_tool_finger = -1
				if _tool_dragging:
					var index: int = roundi(float(_tool_scroll.scroll_horizontal) / _tool_pitch)
					_tool_scroll.scroll_horizontal = index * _tool_pitch
				elif (
					not event.canceled
					and _contains(_tool_scroll, event.position)
					and event.position.distance_to(_tool_touch_start) < SWIPE_DISTANCE
				):
					for child: Control in _tool_row.get_children():
						if (
							child is Button
							and not child.disabled
							and _contains(child, event.position)
						):
							child.pressed.emit()
							break
			return true
	elif event is InputEventScreenDrag and event.index == _tool_finger:
		var travel: Vector2 = event.position - _tool_touch_start
		if _tool_dragging or absf(travel.x) > 12.0:
			_tool_dragging = true
			_tool_scroll.scroll_horizontal = _tool_start_offset - roundi(travel.x)
		return true
	elif event is InputEventMouse:
		var over_tray: bool = _contains(_tool_scroll, event.position)
		if event.device == InputEvent.DEVICE_ID_EMULATION and (over_tray or _tool_finger != -1):
			return true
		if event is InputEventMouseButton and over_tray and event.pressed:
			match event.button_index:
				MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT:
					_tool_scroll.scroll_horizontal += _tool_pitch
					return true
				MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT:
					_tool_scroll.scroll_horizontal -= _tool_pitch
					return true
	return false  # gdlint: ignore=max-returns


func _closed_y() -> float:
	return _open_y + _tray.size.y


func handle_pointer(event: InputEvent, keep_open: bool) -> bool:
	if _open and _tool_scroll != null and _handle_tool_scroll(event):
		return true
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
		if (
			_open
			and not keep_open
			and not _contains(_tray.get_parent() as Control, point)
			and not _contains(_tray, point)
		):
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
	return true  # gdlint: ignore=max-returns


func reset_pointer() -> void:
	if _pointer != -2:
		_toggle.button_up.emit()
	_pointer = -2
	_outside_pointer = -2
	_tool_finger = -1


func close_immediately() -> void:
	reset_pointer()
	_open = false
	if _slide != null:
		_slide.kill()
	_tray.position.y = _closed_y()
	_tray.hide()


func _contains(control: Control, point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, control.size).has_point(
		control.get_global_transform_with_canvas().affine_inverse() * point
	)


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
