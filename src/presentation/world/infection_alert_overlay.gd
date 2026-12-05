extends Node2D
## Presentation-only reminders. Timing never advances the simulation.

const ALERT_DURATION: float = 5.0
const COOLDOWN_DURATION: float = 5.0
const FLASH_INTERVAL: float = 0.5
const GLINT_PERIOD: float = 1.6
const GLINT_DURATION: float = 0.45
const GLINT_POINTS := [
	Vector2(0, -12),
	Vector2(3, -3),
	Vector2(9, 0),
	Vector2(3, 3),
	Vector2(0, 12),
	Vector2(-3, 3),
	Vector2(-9, 0),
	Vector2(-3, -3)
]
const GLINT_OFFSETS := [Vector2(-29, -64), Vector2(16, -88), Vector2(32, -52), Vector2(-8, -37)]

var terrain_layer: TileMapLayer
var _crop_warnings: Node2D
var _infected: Array[Vector2i] = []
var _dry_crops: Array[Vector2i] = []
var _harvest_ready: Array[Vector2i] = []
var _glint_polygon := PackedVector2Array(GLINT_POINTS)
var _glint_phase: float = 0.0
var _enabled: bool = false
var _visible_seconds: float = 0.0
var _cooldown_seconds: float = 0.0
var _cleaning_station_alert_visible: bool = false
var _cleaning_station_alert_position: Vector2


func _ready() -> void:
	z_index = 100
	_crop_warnings = Node2D.new()
	_crop_warnings.draw.connect(_draw_crop_warnings)
	_update_warning_opacity()
	add_child(_crop_warnings)


func show_snapshot(
	snapshot: FieldGridState,
	crops: CropDatabase = null,
	carried_source: Vector2i = Vector2i(-1, -1)
) -> void:
	var infected: Array[Vector2i] = []
	var dry_crops: Array[Vector2i] = []
	var harvest_ready: Array[Vector2i] = []
	if snapshot != null:
		for y: int in range(snapshot.height):
			for x: int in range(snapshot.width):
				var cell: FieldCellState = snapshot.get_cell(Vector2i(x, y))
				if cell == null or not cell.has_crop or cell.coordinates == carried_source:
					continue
				if cell.infected_fraction > 0.0:
					infected.append(cell.coordinates)
				if crops == null:
					continue
				var crop: CropData = crops.get_crop(cell.crop_type)
				if crop == null:
					continue
				var is_dry: bool = (
					cell.soil != null
					and crop.growth_profile != null
					and cell.soil.moisture < crop.growth_profile.moisture_minimum
				)
				if is_dry:
					dry_crops.append(cell.coordinates)
				elif (
					not cell.has_active_disease
					and cell.infected_fraction <= 0.0
					and cell.is_mature(crop)
				):
					harvest_ready.append(cell.coordinates)
	if harvest_ready != _harvest_ready:
		_harvest_ready = harvest_ready
		_glint_phase = 0.0
		queue_redraw()
	if infected == _infected and dry_crops == _dry_crops:
		return
	_infected = infected
	_dry_crops = dry_crops
	if _infected.is_empty() and _dry_crops.is_empty():
		_visible_seconds = 0.0
	_update_warning_opacity()
	if _crop_warnings != null:
		_crop_warnings.queue_redraw()


func set_alerts_enabled(enabled: bool) -> void:
	_enabled = enabled
	_glint_phase = 0.0
	if not enabled:
		_visible_seconds = 0.0
	_update_warning_opacity()
	if not _harvest_ready.is_empty():
		queue_redraw()


func _process(delta: float) -> void:
	if not _enabled:
		return
	if not _harvest_ready.is_empty():
		var was_glinting: bool = _glint_phase < GLINT_DURATION
		_glint_phase = fmod(_glint_phase + delta, GLINT_PERIOD)
		if was_glinting != (_glint_phase < GLINT_DURATION):
			queue_redraw()
	var was_visible := is_flash_visible()
	_cooldown_seconds = maxf(0.0, _cooldown_seconds - delta)
	if _visible_seconds > 0.0:
		_visible_seconds = maxf(0.0, _visible_seconds - delta)
	if (not _infected.is_empty() or not _dry_crops.is_empty()) and _cooldown_seconds <= 0.0:
		_visible_seconds = ALERT_DURATION
		_cooldown_seconds = ALERT_DURATION + COOLDOWN_DURATION
	if was_visible != is_flash_visible():
		_update_warning_opacity()


func _update_warning_opacity() -> void:
	# Opacity keeps the CanvasItem's drawing commands cached across flashes.
	if _crop_warnings != null:
		_crop_warnings.self_modulate.a = 1.0 if is_flash_visible() else 0.0


func is_flash_visible() -> bool:
	return (
		_enabled
		and _visible_seconds > 0.0
		and int((ALERT_DURATION - _visible_seconds) / FLASH_INTERVAL) % 2 == 0
	)


func set_cleaning_station_alert(show_alert: bool, world_position: Vector2 = Vector2.ZERO) -> void:
	var center: Vector2 = to_local(world_position)
	if _cleaning_station_alert_visible == show_alert and _cleaning_station_alert_position == center:
		return
	_cleaning_station_alert_visible = show_alert
	_cleaning_station_alert_position = center
	queue_redraw()


func _draw_disease_warning(canvas: CanvasItem, center: Vector2) -> void:
	canvas.draw_circle(center, 16.0, Color(0.22, 0.08, 0.02, 0.95))
	canvas.draw_circle(center, 13.0, Color(1.0, 0.75, 0.12))
	canvas.draw_string(
		ThemeDB.fallback_font,
		center + Vector2(-5, 9),
		"!",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		26,
		Color(0.25, 0.06, 0.02)
	)


func _draw() -> void:
	if _cleaning_station_alert_visible:
		_draw_disease_warning(self, _cleaning_station_alert_position)
	if terrain_layer == null:
		return
	if _enabled and _glint_phase < GLINT_DURATION:
		for coordinates: Vector2i in _harvest_ready:
			var center: Vector2 = to_local(
				terrain_layer.to_global(terrain_layer.map_to_local(coordinates))
			)
			for index: int in range(GLINT_OFFSETS.size()):
				var glint_scale: float = 1.0 if index == 1 else 0.62
				draw_set_transform(center + GLINT_OFFSETS[index], 0.0, Vector2.ONE * glint_scale)
				draw_colored_polygon(_glint_polygon, Color(1.0, 0.91, 0.53))
		draw_set_transform(Vector2.ZERO)


func _draw_crop_warnings() -> void:
	if terrain_layer == null:
		return
	for coordinates: Vector2i in _infected:
		var center: Vector2 = (
			to_local(terrain_layer.to_global(terrain_layer.map_to_local(coordinates)))
			+ Vector2(0, -72)
		)
		_draw_disease_warning(_crop_warnings, center)
	for coordinates: Vector2i in _dry_crops:
		var center: Vector2 = (
			to_local(terrain_layer.to_global(terrain_layer.map_to_local(coordinates)))
			+ Vector2(0, -72)
		)
		if _infected.has(coordinates):
			center.x += 36.0
		_crop_warnings.draw_circle(center, 16.0, Color(0.02, 0.12, 0.24, 0.95))
		var drop: PackedVector2Array = PackedVector2Array(
			[
				center + Vector2(0, -12),
				center + Vector2(8, -1),
				center + Vector2(10, 4),
				center + Vector2(8, 9),
				center + Vector2(4, 12),
				center + Vector2(-4, 12),
				center + Vector2(-8, 9),
				center + Vector2(-10, 4),
				center + Vector2(-8, -1)
			]
		)
		_crop_warnings.draw_colored_polygon(drop, Color(0.15, 0.7, 1.0))
		_crop_warnings.draw_circle(center + Vector2(-3, 4), 2.5, Color(0.75, 0.95, 1.0))
