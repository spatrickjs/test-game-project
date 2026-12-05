extends SceneTree
var _failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var tiles: TileSet = TileSet.new()
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	var image: Image = Image.create(64, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	atlas.texture = ImageTexture.create_from_image(image)
	atlas.texture_region_size = Vector2i(16, 16)
	atlas.create_tile(Vector2i.ZERO)
	atlas.set_tile_animation_columns(Vector2i.ZERO, 4)
	atlas.set_tile_animation_frames_count(Vector2i.ZERO, 4)
	tiles.add_source(atlas, 4)
	var layer: TileMapLayer = preload("res://src/presentation/world/tree_sway.gd").new()
	layer.tile_set = tiles
	layer.set_cell(Vector2i(2, 3), 4, Vector2i.ZERO)
	root.add_child(layer)
	await process_frame
	_check(
		atlas.get_tile_animation_frames_count(Vector2i.ZERO) == 4,
		"Shared original animation remains four frames"
	)
	_check(layer.tile_set != tiles, "Sway uses isolated TileSet")
	var changed: TileSetAtlasSource = layer.tile_set.get_source(4) as TileSetAtlasSource
	_check(
		changed.get_tile_animation_frames_count(Vector2i.ZERO) == 1,
		"Sway freezes atlas on first frame"
	)
	_check(changed.texture == atlas.texture, "Sway shares the existing texture")
	_check(
		atlas.get_tile_data(Vector2i.ZERO, 0).material == null,
		"Original tile material remains unchanged"
	)
	_check(
		changed.get_tile_data(Vector2i.ZERO, 0).material is ShaderMaterial,
		"Sway shader is attached"
	)
	layer.sway_pixels = 20.0
	var effect: ShaderMaterial = changed.get_tile_data(Vector2i.ZERO, 0).material as ShaderMaterial
	_check(
		is_equal_approx(float(effect.get_shader_parameter("sway_pixels")), 20.0),
		"Live tuning reaches shader"
	)
	layer.motion_mode = 1
	_check(layer.tile_set == tiles, "Original Frames restores original resource")
	layer.motion_mode = 2
	changed = layer.tile_set.get_source(4) as TileSetAtlasSource
	_check(changed.get_tile_animation_frames_count(Vector2i.ZERO) == 1, "Still has one frame")
	_check(changed.get_tile_data(Vector2i.ZERO, 0).material == null, "Still has no sway shader")
	_check(layer.get_used_cells() == [Vector2i(2, 3)], "Painted cells remain unchanged")
	layer.free()
	await process_frame
	for failure: String in _failures:
		print("FAIL: " + failure)
	if _failures.is_empty():
		print("TREE_SWAY_TEST_PASS")
	quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
