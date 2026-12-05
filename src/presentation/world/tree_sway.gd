extends TileMapLayer
## Runtime-only comparison: original painted cells and shared atlas stay untouched.
enum MotionMode { SWAY, ORIGINAL_FRAMES, STILL }

@export_group("Tree Motion")
## Run the scene to preview. Remote Inspector changes apply immediately.
@export var motion_mode: MotionMode = MotionMode.SWAY:
	set(value):
		motion_mode = value
		if is_node_ready():
			_apply_mode()
@export_range(0.0, 40.0, 0.5) var sway_pixels: float = 12.0:
	set(value):
		sway_pixels = value
		_update_materials()
@export_range(0.0, 4.0, 0.05) var sway_speed: float = 1.2:
	set(value):
		sway_speed = value
		_update_materials()
## Bottom portion of the image stays anchored; increase if the trunk is too stiff.
@export_range(0.5, 1.0, 0.01) var anchor_height: float = 0.9:
	set(value):
		anchor_height = value
		_update_materials()

var _original_tiles: TileSet
var _sway_tiles: TileSet
var _still_tiles: TileSet
var _materials: Array[ShaderMaterial] = []


func _ready() -> void:
	_original_tiles = tile_set
	if _original_tiles == null:
		return
	_still_tiles = _copy_tree_sources()
	_sway_tiles = _copy_tree_sources()
	var visited: Dictionary = {}
	for cell: Vector2i in get_used_cells():
		var source_id: int = get_cell_source_id(cell)
		var coords: Vector2i = get_cell_atlas_coords(cell)
		var key: String = "%d:%s" % [source_id, coords]
		if visited.has(key):
			continue
		visited[key] = true
		var original: TileSetAtlasSource = (
			_original_tiles.get_source(source_id) as TileSetAtlasSource
		)
		if original == null or original.texture == null:
			continue
		var still: TileSetAtlasSource = _still_tiles.get_source(source_id) as TileSetAtlasSource
		var sway: TileSetAtlasSource = _sway_tiles.get_source(source_id) as TileSetAtlasSource
		still.set_tile_animation_frames_count(coords, 1)
		sway.set_tile_animation_frames_count(coords, 1)
		var region: Rect2i = original.get_tile_texture_region(coords, 0)
		var dimensions: Vector2 = original.texture.get_size()
		var effect: ShaderMaterial = ShaderMaterial.new()
		effect.shader = preload("res://src/presentation/world/tree_sway.gdshader")
		effect.set_shader_parameter(
			"frame_uv",
			Vector4(
				region.position.x / dimensions.x,
				region.position.y / dimensions.y,
				region.size.x / dimensions.x,
				region.size.y / dimensions.y
			)
		)
		for index: int in range(sway.get_alternative_tiles_count(coords)):
			var alternative: int = sway.get_alternative_tile_id(coords, index)
			sway.get_tile_data(coords, alternative).material = effect
		_materials.append(effect)
	_update_materials()
	_apply_mode()


func _copy_tree_sources() -> TileSet:
	# Copy atlas definitions, not textures or unused terrain/grass sources.
	var result: TileSet = TileSet.new()
	result.tile_size = _original_tiles.tile_size
	result.tile_shape = _original_tiles.tile_shape
	result.tile_layout = _original_tiles.tile_layout
	result.tile_offset_axis = _original_tiles.tile_offset_axis
	for cell: Vector2i in get_used_cells():
		var source_id: int = get_cell_source_id(cell)
		if not result.has_source(source_id):
			result.add_source(
				_original_tiles.get_source(source_id).duplicate(false) as TileSetSource, source_id
			)
	return result


func _apply_mode() -> void:
	if _original_tiles == null:
		return
	match motion_mode:
		MotionMode.SWAY:
			tile_set = _sway_tiles
		MotionMode.ORIGINAL_FRAMES:
			tile_set = _original_tiles
		MotionMode.STILL:
			tile_set = _still_tiles


func _update_materials() -> void:
	for effect: ShaderMaterial in _materials:
		effect.set_shader_parameter("sway_pixels", sway_pixels)
		effect.set_shader_parameter("sway_speed", sway_speed)
		effect.set_shader_parameter("anchor_height", anchor_height)
