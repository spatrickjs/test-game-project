class_name CleaningStationPanel
extends CanvasLayer

signal closed
signal item_cleaned(item: FarmingController.CleaningItem)

const InspectorTheme = preload("res://src/presentation/ui/inspectors/inspector_theme.gd")
const ITEMS: Array[FarmingController.CleaningItem] = [
	FarmingController.CleaningItem.GLOVES,
	FarmingController.CleaningItem.BOOTS,
	FarmingController.CleaningItem.SHOVEL,
]
const ITEM_NAMES: Array[String] = ["Gloves", "Boots", "Shovel"]
const ITEM_TEXTURES: Array[Texture2D] = [
	preload("res://assets/art/cleaning_station/gloves.png"),
	preload("res://assets/art/cleaning_station/boots.png"),
	preload("res://assets/art/cleaning_station/shovel.png"),
]
const DIRT_TEXTURES: Array[Texture2D] = [
	preload("res://assets/art/cleaning_station/dirt.png"),
	preload("res://assets/art/cleaning_station/dirt1.png"),
	preload("res://assets/art/cleaning_station/dirt2.png"),
]
const DIRT_POSITIONS: Array = [
	[Vector2(0.24, 0.46), Vector2(0.32, 0.71), Vector2(0.75, 0.51)],
	[Vector2(0.30, 0.28), Vector2(0.23, 0.56), Vector2(0.72, 0.69)],
	[Vector2(0.50, 0.12), Vector2(0.33, 0.74), Vector2(0.63, 0.80)],
]
const DIRT_SIZES: Array = [[62.0, 50.0, 58.0], [58.0, 50.0, 64.0], [30.0, 29.0, 29.0]]
const BRUSH_TEXTURE = preload("res://assets/art/cleaning_station/scrub_brush.png")
const GOLD_PANEL_TEXTURE = preload("res://assets/art/background/panel_gold.png")
const BRUSH_SIZE := Vector2(68, 63)
const BRUSH_CONTACT := Vector2(34, 47)
const PANEL_SIZE := Vector2(840, 520)
const BACK_BUTTON_SIZE := Vector2(164, 50)
const WORK_SURFACE_SIZE := Vector2(350, 220)
const MOUSE_POINTER: int = -1
const NO_POINTER: int = -2

var _item_index: int = 0
var _active_pointer: int = NO_POINTER
var _last_contact: Vector2
var _remaining: Array[PackedFloat32Array] = []
var _dirt: Array[TextureRect] = []
var _work_surface: ColorRect
var _equipment: TextureRect
var _brush: TextureRect
var _item_label: Label
var _set_label: Label
var _progress: ProgressBar
var _previous_button: Button
var _next_button: Button
var _close_button: TextureButton


func _ready() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	hide()
	_build_panel()


func open(clean_items: Array[FarmingController.CleaningItem]) -> void:
	_remaining.clear()
	for item: FarmingController.CleaningItem in ITEMS:
		var dirt := PackedFloat32Array()
		dirt.resize(DIRT_TEXTURES.size())
		dirt.fill(0.0 if clean_items.has(item) else 1.0)
		_remaining.append(dirt)
	show()
	_select_item(0)
	_close_button.grab_focus()


func close() -> void:
	if not visible:
		return
	_end_stroke()
	hide()
	_remaining.clear()
	closed.emit()


func _build_panel() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.10, 0.08, 0.05, 0.69)
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	backdrop.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var card := PanelContainer.new()
	card.custom_minimum_size = PANEL_SIZE
	center.add_child(card)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	card.add_child(rows)

	var header := HBoxContainer.new()
	rows.add_child(header)
	var title_spacer := Control.new()
	title_spacer.custom_minimum_size.x = BACK_BUTTON_SIZE.x
	header.add_child(title_spacer)
	var title := Label.new()
	var heading_font := FontVariation.new()
	heading_font.variation_embolden = 1.2
	title.text = "CLEANING STATION"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", heading_font)
	title.add_theme_color_override("font_color", Color(0.26, 0.17, 0.09))
	title.add_theme_font_size_override("font_size", 28)
	header.add_child(title)
	_close_button = TextureButton.new()
	_close_button.texture_normal = preload("res://assets/art/buttons/back_button.png")
	_close_button.ignore_texture_size = true
	_close_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_close_button.custom_minimum_size = BACK_BUTTON_SIZE
	_close_button.tooltip_text = "Back to field"
	header.add_child(_close_button)
	_close_button.pressed.connect(close)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(content)
	var instructions := Label.new()
	instructions.text = "Drag the brush over the dirt."
	instructions.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(instructions)

	_item_label = Label.new()
	_item_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_item_label.add_theme_font_override("font", heading_font)
	_item_label.add_theme_font_size_override("font_size", 18)
	content.add_child(_item_label)

	_work_surface = ColorRect.new()
	_work_surface.color = Color("#e4d2ad99")
	_work_surface.custom_minimum_size = WORK_SURFACE_SIZE
	_work_surface.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_work_surface.clip_contents = true
	content.add_child(_work_surface)
	_work_surface.resized.connect(_layout_item)
	_equipment = _add_texture(_work_surface)
	for texture: Texture2D in DIRT_TEXTURES:
		var overlay: TextureRect = _add_texture(_work_surface)
		overlay.texture = texture
		_dirt.append(overlay)
	_brush = _add_texture(_work_surface)
	_brush.texture = BRUSH_TEXTURE
	_brush.size = BRUSH_SIZE
	_brush.hide()

	_progress = ProgressBar.new()
	_progress.max_value = 1.0
	_progress.step = 0.0
	_progress.custom_minimum_size = Vector2(WORK_SURFACE_SIZE.x, 16)
	_progress.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_progress.show_percentage = false
	content.add_child(_progress)
	_set_label = Label.new()
	_set_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_set_label)

	var navigation := HBoxContainer.new()
	navigation.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(navigation)
	_previous_button = _add_button(navigation, "‹")
	_previous_button.tooltip_text = "Previous item"
	_previous_button.pressed.connect(func() -> void: _select_item(_item_index - 1))
	_next_button = _add_button(navigation, "›")
	_next_button.tooltip_text = "Next item"
	_next_button.pressed.connect(func() -> void: _select_item(_item_index + 1))

	InspectorTheme.apply(card, [])
	var gold_panel := StyleBoxTexture.new()
	gold_panel.texture = GOLD_PANEL_TEXTURE
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		gold_panel.set_texture_margin(side, 44.0)
		gold_panel.set_content_margin(side, 40.0)
	card.add_theme_stylebox_override("panel", gold_panel)
	_progress.add_theme_stylebox_override(
		"background", InspectorTheme.box(Color("#e7dcc5"), Color("#d3c3a3"), 7)
	)
	_progress.add_theme_stylebox_override(
		"fill", InspectorTheme.box(Color("#75934e"), Color("#637e41"), 7)
	)


func _add_button(parent: Container, caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(48, 44)
	button.add_theme_stylebox_override(
		"disabled", InspectorTheme.box(Color("#e7dcc580"), Color("#b48a4c55"), 10)
	)
	button.add_theme_color_override("font_disabled_color", Color("#49372a66"))
	parent.add_child(button)
	return button


func _add_texture(parent: Control) -> TextureRect:
	var view := TextureRect.new()
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	parent.add_child(view)
	return view


func _select_item(index: int) -> void:
	_item_index = clampi(index, 0, ITEMS.size() - 1)
	_end_stroke()
	_equipment.texture = ITEM_TEXTURES[_item_index]
	_previous_button.disabled = _item_index == 0
	_layout_item()
	_refresh_progress()


func _layout_item() -> void:
	if _equipment == null or _equipment.texture == null or _dirt.size() != DIRT_TEXTURES.size():
		return
	var texture_size: Vector2 = _equipment.texture.get_size()
	var available: Vector2 = (_work_surface.size - Vector2(32, 24)).max(Vector2.ONE)
	_equipment.size = (
		texture_size * minf(available.x / texture_size.x, available.y / texture_size.y)
	)
	_equipment.position = (_work_surface.size - _equipment.size) * 0.5
	for index: int in range(_dirt.size()):
		var center: Vector2 = DIRT_POSITIONS[_item_index][index]
		var diameter: float = DIRT_SIZES[_item_index][index] * 0.85
		_dirt[index].size = Vector2(diameter, diameter)
		_dirt[index].position = (
			_equipment.position + center * _equipment.size - _dirt[index].size * 0.5
		)


func _refresh_progress() -> void:
	var item_progress: float = _get_item_progress(_remaining[_item_index])
	for index: int in range(_dirt.size()):
		var strength: float = _remaining[_item_index][index]
		_dirt[index].modulate.a = strength
		_dirt[index].visible = strength > 0.0
	_progress.value = item_progress
	_next_button.disabled = item_progress < 1.0 or _item_index == ITEMS.size() - 1
	_item_label.text = ITEM_NAMES[_item_index] + ("  ✓" if item_progress == 1.0 else "")
	var clean_count: int = 0
	for dirt: PackedFloat32Array in _remaining:
		if _get_item_progress(dirt) == 1.0:
			clean_count += 1
	_set_label.text = (
		"✓ All equipment clean"
		if clean_count == ITEMS.size()
		else "%d of %d clean" % [clean_count, ITEMS.size()]
	)


func _get_item_progress(dirt: PackedFloat32Array) -> float:
	var amount_remaining: float = 0.0
	for strength: float in dirt:
		amount_remaining += strength
	return 1.0 - amount_remaining / float(dirt.size())


func _input(event: InputEvent) -> void:
	if not visible or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_try_begin_stroke(event.index, event.position)
		elif event.index == _active_pointer:
			_end_stroke()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _active_pointer:
		_drag_to(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_try_begin_stroke(MOUSE_POINTER, event.position)
		elif _active_pointer == MOUSE_POINTER:
			_end_stroke()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _active_pointer == MOUSE_POINTER:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_drag_to(event.position)
		else:
			_end_stroke()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _try_begin_stroke(pointer: int, viewport_position: Vector2) -> void:
	var point: Vector2 = (
		_work_surface.get_global_transform_with_canvas().affine_inverse() * viewport_position
	)
	if (
		_active_pointer != NO_POINTER
		or not Rect2(Vector2.ZERO, _work_surface.size).has_point(point)
	):
		return
	_active_pointer = pointer
	_last_contact = point
	_brush.position = point - BRUSH_CONTACT
	_brush.show()
	get_viewport().set_input_as_handled()


func _end_stroke() -> void:
	_active_pointer = NO_POINTER
	_brush.hide()


func _drag_to(viewport_position: Vector2) -> void:
	var point: Vector2 = (
		_work_surface.get_global_transform_with_canvas().affine_inverse() * viewport_position
	)
	_brush.position = point - BRUSH_CONTACT
	get_viewport().set_input_as_handled()
	var movement: Vector2 = point - _last_contact
	var distance: float = movement.length()
	var dirt: PackedFloat32Array = _remaining[_item_index]
	if distance <= 0.0 or _get_item_progress(dirt) == 1.0:
		_last_contact = point
		return

	var direction: Vector2 = movement / distance
	var changed: bool = false
	for index: int in range(dirt.size()):
		if dirt[index] == 0.0:
			continue
		var overlay: TextureRect = _dirt[index]
		var center: Vector2 = overlay.position + overlay.size * 0.5
		var radius: float = overlay.size.x * 0.37
		var scrubbed: float = _distance_inside_dirt(center, radius, direction, distance)
		if scrubbed > 0.0:
			dirt[index] = maxf(0.0, dirt[index] - scrubbed / (radius * 5.0))
			changed = true
	_last_contact = point
	if not changed:
		return
	_remaining[_item_index] = dirt
	_refresh_progress()
	if _get_item_progress(dirt) == 1.0:
		item_cleaned.emit(ITEMS[_item_index])


func _distance_inside_dirt(
	center: Vector2, radius: float, direction: Vector2, distance: float
) -> float:
	var to_center: Vector2 = center - _last_contact
	var along_stroke: float = to_center.dot(direction)
	var half_chord_squared: float = radius * radius - to_center.cross(direction) ** 2
	if half_chord_squared <= 0.0:
		return 0.0
	var half_chord: float = sqrt(half_chord_squared)
	var enter_distance: float = clampf(along_stroke - half_chord, 0.0, distance)
	var exit_distance: float = clampf(along_stroke + half_chord, 0.0, distance)
	return exit_distance - enter_distance
