@tool
extends EditorScript


## Attach the comparison script only; retain authored atlas animations and cells.
func _run() -> void:
	await run_setup()


func run_setup() -> int:
	var tree: SceneTree = EditorInterface.get_base_control().get_tree()
	for frame: int in range(10):
		await tree.process_frame
	while EditorInterface.get_resource_filesystem().is_scanning():
		await tree.process_frame
	var path: String = "res://field_prototype.tscn"
	EditorInterface.open_scene_from_path(path)
	for frame: int in range(5):
		await tree.process_frame
	var scene: Node = EditorInterface.get_edited_scene_root()
	if scene == null or scene.scene_file_path != path:
		return 1
	var trees: TileMapLayer = scene.get_node_or_null("World/Trees") as TileMapLayer
	if trees == null:
		return 1
	var script: Script = load("res://src/presentation/world/tree_sway.gd") as Script
	if trees.get_script() != null and trees.get_script() != script:
		push_error("Trees already has another script; preserving it.")
		return 1
	trees.set_script(script)
	EditorInterface.mark_scene_as_unsaved()
	if EditorInterface.save_scene() != OK:
		return 1
	print("TREE_SWAY_SETUP_PASS")
	return 0
