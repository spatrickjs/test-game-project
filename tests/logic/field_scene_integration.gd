extends SceneTree
const GameplayFixture = preload("res://tests/logic/gameplay_test_fixture.gd")
const InspectorFixture = preload("res://tests/presentation/inspector_test_fixture.gd")
const QueueDriver = preload("res://tests/logic/queued_action_test_driver.gd")
## Exercises the user's Editor-authored scene through real viewport input.
## Does not modify or save the scene or any resources.

var _failures: PackedStringArray = PackedStringArray()
var _intent_count: int = 0
var _close_count: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var packed: PackedScene = load("res://field_prototype.tscn") as PackedScene
	if packed == null:
		_check(false, "Scene failed to load")
		_finish()
		return
	var presenter: FieldPrototypePresenter = packed.instantiate() as FieldPrototypePresenter
	# The user assembles the real inspector in the Editor; inject a test-only
	# fixture until that scene node is saved. Never modify the scene on disk.
	if presenter.tile_inspector == null:
		presenter.tile_inspector = InspectorFixture.create()
		presenter.get_node("HUD").add_child(presenter.tile_inspector)
	# Test-authored layout: runtime must preserve these editor-style settings.
	presenter.hud_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	presenter.hud_panel.position = Vector2(12.0, 12.0)
	presenter.hud_panel.size = Vector2(360.0, 240.0)
	presenter.tile_inspector.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	presenter.tile_inspector.position = Vector2(800.0, 12.0)
	presenter.tile_inspector.size = Vector2(340.0, 560.0)
	GameplayFixture.prepare(presenter, true)
	root.add_child(presenter)
	GameplayFixture.start(presenter)
	for frame: int in range(5):
		await process_frame
	var farming: FarmingController = presenter.farming_controller
	var view: FieldWorldView = presenter.world_view
	_check(farming.is_initialized(), "Farming initialized")
	_check(view.is_processing_unhandled_input(), "World input enabled")
	_check(
		presenter.hud_panel.mouse_filter == Control.MOUSE_FILTER_STOP,
		"HUD panel blocks world input"
	)
	_check(presenter.hud_panel.position == Vector2(12.0, 12.0), "Authored HUD position preserved")
	_check(not presenter.rice_button.button_pressed, "Starts with no planting selection")
	var inspect_position: Vector2i = _find_empty(
		farming.get_grid_snapshot(), SimulationEnums.TerrainType.DRY_SOIL
	)
	_click(
		(
			view.terrain_layer.get_global_transform_with_canvas()
			* view.terrain_layer.map_to_local(inspect_position)
		)
	)
	await process_frame
	_check(presenter.tile_inspector.visible, "Inspect click opens panel")
	_check(
		not farming.get_grid_snapshot().get_cell(inspect_position).has_crop,
		"Inspection does not plant"
	)
	_check(presenter.tile_inspector.crop_name_label.text == "No crop", "Empty tile text")
	# Reconnecting twice must not multiply intents, planting, or turns.
	presenter._connect_signals()
	presenter._connect_signals()
	view.cell_clicked.connect(_count_intent)
	presenter.tile_inspector.close_requested.connect(func() -> void: _close_count += 1)
	_click(presenter.rice_button.get_global_rect().get_center())
	await process_frame
	_check(
		presenter.rice_button.button_pressed and not presenter.tile_inspector.visible,
		"Plant mode closes inspector and highlights crop"
	)
	_check(_intent_count == 0, "HUD click does not reach the field")
	var rice_position: Vector2i = _find_empty(
		farming.get_grid_snapshot(), SimulationEnums.TerrainType.PADDY_MUD
	)
	var viewport_position: Vector2 = (
		view.terrain_layer.get_global_transform_with_canvas()
		* view.terrain_layer.map_to_local(rice_position)
	)
	_check(
		view.get_cell_at_viewport_position(viewport_position) == rice_position,
		"Isometric/camera coordinate conversion"
	)
	_click(viewport_position)
	_check(
		not farming.get_grid_snapshot().get_cell(rice_position).has_crop,
		"Planting is deferred until arrival"
	)
	_check(QueueDriver.finish(presenter), "Farmer completes native planting")
	await process_frame
	var planted: FieldCellState = farming.get_grid_snapshot().get_cell(rice_position)
	_check(_intent_count == 1, "One native click emits one intent")
	_check(
		planted.has_crop and planted.crop_type == SimulationEnums.CropType.RICE,
		"HUD-selected rice planted by viewport click"
	)
	var displayed: FieldGridState = view.crop_overlay.get("_snapshot") as FieldGridState
	_check(
		displayed != null and displayed.get_cell(rice_position).has_crop,
		"Overlay snapshot updated after planting"
	)
	_click(presenter.next_turn_button.get_global_rect().get_center())
	await process_frame
	_check(presenter.turn_controller.turn_index == 1, "Next Turn delivered exactly once")
	_check(_intent_count == 1, "Next Turn button does not emit a planting intent")
	_check(
		farming.get_grid_snapshot().get_cell(rice_position).growth_elapsed_ticks == 1,
		"Growth advanced"
	)
	displayed = view.crop_overlay.get("_snapshot") as FieldGridState
	_check(
		displayed.get_cell(rice_position).growth_elapsed_ticks == 1,
		"Overlay snapshot updated after turn"
	)
	rice_position = _find_empty(farming.get_grid_snapshot(), SimulationEnums.TerrainType.PADDY_MUD)
	viewport_position = (
		view.terrain_layer.get_global_transform_with_canvas()
		* view.terrain_layer.map_to_local(rice_position)
	)
	_click(viewport_position, -1)
	_check(QueueDriver.finish(presenter), "Farmer completes emulated planting")
	await process_frame
	_check(_intent_count == 2, "Emulated mouse click accepted once")
	_check(
		farming.get_grid_snapshot().get_cell(rice_position).has_crop,
		"Emulated click plants selected crop"
	)
	_click(presenter.rice_button.get_global_rect().get_center())
	await process_frame
	_check(
		not presenter.rice_button.button_pressed, "Clicking selected crop returns to Inspect mode"
	)
	_click(viewport_position)
	await process_frame
	_check(presenter.tile_inspector.visible, "Planted crop can be inspected")
	_check(
		presenter.tile_inspector.growth_label.text.contains("0 /"),
		"Inspector displays planting growth"
	)
	var intents_before_panel: int = _intent_count
	_click(presenter.tile_inspector.get_global_rect().get_center())
	await process_frame
	_check(_intent_count == intents_before_panel, "Inspector panel blocks world clicks")
	_click(presenter.next_turn_button.get_global_rect().get_center())
	await process_frame
	_check(
		presenter.tile_inspector.growth_label.text.contains("1 /"), "Turn refreshes inspected crop"
	)
	_click(presenter.tile_inspector.close_button.get_global_rect().get_center())
	await process_frame
	_check(not presenter.tile_inspector.visible, "Close button hides inspector")
	_check(_close_count == 1, "Close button emits close_requested exactly once")
	_click(presenter.next_turn_button.get_global_rect().get_center())
	await process_frame
	_check(not presenter.tile_inspector.visible, "A closed inspector stays closed after turns")
	var diagnostic_cell: FieldCellState = farming.get_grid_snapshot().get_cell(rice_position)
	diagnostic_cell.susceptible_fraction = 1.5
	diagnostic_cell.has_active_disease = true
	presenter.tile_inspector.display_cell(
		diagnostic_cell, farming.crop_database.get_crop(diagnostic_cell.crop_type)
	)
	_check(
		presenter.tile_inspector.susceptible_label.text.contains("INVALID"),
		"Invalid fraction is flagged"
	)
	_check(
		not presenter.tile_inspector.susceptible_bar.visible,
		"Invalid fraction is not clamped into a misleading bar"
	)
	_check(diagnostic_cell.susceptible_fraction == 1.5, "Inspector does not mutate snapshot")
	_check(
		presenter.tile_inspector.disease_label.text.contains("Unknown disease"),
		"Missing disease definition fallback"
	)
	var disease: DiseaseData = DiseaseData.new()
	disease.disease_id = diagnostic_cell.active_disease_id
	disease.display_name = "Test disease"
	presenter.tile_inspector.disease_database = DiseaseDatabase.new()
	presenter.tile_inspector.disease_database.diseases.append(disease)
	presenter.tile_inspector.display_cell(
		diagnostic_cell, farming.crop_database.get_crop(diagnostic_cell.crop_type)
	)
	_check(
		presenter.tile_inspector.disease_label.text.contains("Test disease"),
		"Active disease name resolves"
	)
	var empty_grass: FieldCellState = FieldCellState.new()
	presenter.tile_inspector.display_cell(empty_grass, null)
	_check(
		presenter.tile_inspector.soil_ph_label.text == "No soil data", "Grass has no soil display"
	)
	_check(
		presenter.tile_inspector.state_label.text.contains("Not applicable"),
		"Empty tile epidemic values are not applicable"
	)
	# Exercise authored right anchoring: resize may change position, not offsets.
	presenter.tile_inspector.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	presenter.tile_inspector.offset_left = -352.0
	presenter.tile_inspector.offset_right = -12.0
	presenter.tile_inspector.offset_top = 12.0
	presenter.tile_inspector.offset_bottom = 572.0
	root.content_scale_size = Vector2i(480, 480)
	root.size = Vector2i(480, 480)
	for frame: int in range(3):
		await process_frame
	_check(
		(
			presenter.tile_inspector.anchor_right == 1.0
			and presenter.tile_inspector.anchor_left == 1.0
		),
		"Viewport resize preserves authored anchors"
	)
	_check(
		(
			is_equal_approx(presenter.tile_inspector.offset_right, -12.0)
			and is_equal_approx(presenter.tile_inspector.offset_left, -352.0)
		),
		"Viewport resize preserves authored offsets"
	)
	_check(
		(
			presenter.tile_inspector.scroll_container.vertical_scroll_mode
			== ScrollContainer.SCROLL_MODE_AUTO
		),
		"Small viewport content is scrollable"
	)
	root.content_scale_size = Vector2i(1280, 720)
	root.size = Vector2i(1280, 720)
	await process_frame
	_test_undo_button(presenter)
	presenter.queue_free()
	await process_frame
	_finish()


func _test_undo_button(presenter: FieldPrototypePresenter) -> void:
	var farming: FarmingController = presenter.farming_controller
	var undo: Button = presenter.undo_button
	_check(undo != null, "Saved scene wires Undo")
	if undo == null:
		return
	var point: Vector2 = undo.get_global_rect().get_center()
	var intents: int = _intent_count
	var budget: int = farming.get_max_actions()
	farming.initialize_field()
	_check(
		undo.disabled and not presenter.next_turn_button.disabled,
		"Empty field starts with Undo disabled and Next Turn enabled"
	)
	var target: Vector2i = _find_empty(
		farming.get_grid_snapshot(), SimulationEnums.TerrainType.PADDY_MUD
	)
	var action: FieldAction = FieldAction.new()
	action.kind = SimulationEnums.FieldActionKind.PLANT
	action.crop_type = SimulationEnums.CropType.RICE
	action.target = target
	_check(
		farming.enqueue_action(action) and not undo.disabled,
		"Pending cancellation available at cap"
	)
	_click(point)
	_check(
		(
			not farming.has_pending_actions()
			and undo.disabled
			and not presenter.next_turn_button.disabled
		),
		"Click cancels pending action and refreshes controls"
	)
	_check(presenter.world_view.selection_overlay.queued.is_empty(), "Undo clears pending markers")
	_check(
		farming.enqueue_action(action) and QueueDriver.finish(presenter),
		"Commit one action for HUD Undo"
	)
	farming.reset_actions_remaining()
	_check(undo.disabled, "Refund blocked at action cap")
	_click(point)
	_check(
		farming.get_grid_snapshot().get_cell(target).has_crop,
		"Disabled Undo click preserves completed action"
	)
	farming.try_set_max_actions(budget + 1)
	_check(not undo.disabled, "Action cap increase re-enables Undo")
	_click(point)
	_check(
		undo.disabled and not farming.get_grid_snapshot().get_cell(target).has_crop,
		"One click reverses the only completed action"
	)
	_check(_intent_count == intents, "Undo clicks issue no field intent")

	_test_harvest_undo(presenter, target)


func _test_harvest_undo(presenter: FieldPrototypePresenter, target: Vector2i) -> void:
	var farming: FarmingController = presenter.farming_controller
	var game: GameStateManager = presenter.game_state_manager
	var turns: TurnController = presenter.turn_controller
	_check(
		farming.game_state_manager == game and turns.game_state_manager == game,
		"Harvest accounting uses the playable game manager"
	)
	_check(farming.try_plant(target, SimulationEnums.CropType.RICE), "Plant harvest fixture")
	for step: int in range(4):
		_check(turns.advance_turn(), "Grow harvest fixture")
	var action := FieldAction.new()
	action.kind = SimulationEnums.FieldActionKind.HARVEST
	action.target = target
	farming.cell_changed.connect(
		func(_plot: Vector2i) -> void:
			_check(
				(
					game.harvest_count == 1
					and game.total_score > 0.0
					and not farming.has_pending_actions()
				),
				"First harvest observer sees committed totals and queue"
			)
			_check(not farming.undo_action(), "Harvest observer cannot undo reentrantly"),
		CONNECT_ONE_SHOT
	)
	_check(
		farming.enqueue_action(action) and QueueDriver.finish(presenter), "Playable harvest commits"
	)
	var tally: GameStateManager.CropTally = (
		game.crop_tally.get(SimulationEnums.CropType.RICE) as GameStateManager.CropTally
	)
	_check(
		(
			game.harvest_count == 1
			and tally != null
			and tally.count == 1
			and tally.score == game.total_score
		),
		"Queued harvest is scored exactly once"
	)
	var turn: int = turns.turn_index
	_click(presenter.undo_button.get_global_rect().get_center())
	_check(
		game.harvest_count == 0 and game.total_score == 0.0 and game.crop_tally.is_empty(),
		"Undo restores exact harvest accounting"
	)
	_check(
		farming.get_grid_snapshot().get_cell(target).has_crop and turns.turn_index == turn,
		"Undo restores mature crop without rewinding the turn"
	)
	_check(
		farming.enqueue_action(action) and QueueDriver.finish(presenter),
		"Harvest can be repeated after Undo"
	)
	var receipt := HarvestResult.new()
	receipt.success = true
	receipt.crop_type = SimulationEnums.CropType.RICE
	receipt.score = 1.0
	game.record_harvest(receipt)
	_check(
		presenter.undo_button.disabled and not farming.undo_action(),
		"External harvest accounting invalidates Undo"
	)
	_check(
		farming.try_plant(target, SimulationEnums.CropType.RICE), "Plant winning harvest fixture"
	)
	for step: int in range(4):
		_check(turns.advance_turn(), "Grow winning harvest fixture")
	game.score_goal = int(game.total_score) + 1
	farming.cell_changed.connect(
		func(_plot: Vector2i) -> void:
			_check(
				game.current_state == GameStateManager.State.VICTORY and game.harvest_count == 3,
				"First winning observer sees victory and scored harvest"
			)
			_check(not farming.undo_action(), "Winning commit cannot be undone during notification"),
		CONNECT_ONE_SHOT
	)
	_check(
		farming.enqueue_action(action) and QueueDriver.finish(presenter), "Winning harvest commits"
	)
	_check(presenter.undo_button.disabled and not farming.undo_action(), "Victory disables Undo")


func _click(position: Vector2, device_id: int = 0) -> void:
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.position = position
	press.global_position = position
	press.device = device_id
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	root.push_input(press, true)
	var release: InputEventMouseButton = press.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)


func _find_empty(grid: FieldGridState, terrain: SimulationEnums.TerrainType) -> Vector2i:
	for y: int in range(grid.height):
		for x: int in range(grid.width):
			var cell: FieldCellState = grid.get_cell(Vector2i(x, y))
			if cell.terrain_type == terrain and not cell.has_crop:
				return cell.coordinates
	return Vector2i(-1, -1)


func _count_intent(_coordinates: Vector2i) -> void:
	_intent_count += 1


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _finish() -> void:
	if _failures.is_empty():
		print("FIELD_SCENE_INTEGRATION_PASS")
		quit(0)
	else:
		for failure: String in _failures:
			printerr("FAIL: " + failure)
		quit(1)
