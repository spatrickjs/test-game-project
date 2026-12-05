extends SceneTree
## AC-1.6 through AC-1.8. Check the field queue and Tools Bag together.

const Fixture = preload("res://tests/logic/gameplay_test_fixture.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var field: FieldPrototypePresenter = load("res://field_prototype.tscn").instantiate()
	Fixture.prepare(field, true, false)
	root.add_child(field)
	Fixture.start(field)
	field.world_view.farmer_agent.set_process(false)
	var farming: FarmingController = field.farming_controller
	var shop: ShopController = farming.shop_controller
	_check(field._bag_buttons.size() == 7, "Bag contains all seven item buttons")
	for button: Button in field._bag_buttons.values():
		_check(button.disabled, "Empty items are disabled")
	var tray: PanelContainer = field._bag_drawer._tray
	var reveal: Control = tray.get_parent() as Control
	var scroll: ScrollContainer = tray.get_child(0) as ScrollContainer
	field._bag_drawer._toggle.pressed.emit()
	await field._bag_drawer._slide.finished
	await process_frame
	var row: HBoxContainer = scroll.get_child(0) as HBoxContainer
	for button: Button in field._bag_buttons.values():
		_check(
			button.icon != null and button.size.is_equal_approx(field.fence_button.size),
			"%s uses an icon in a standard-size bag slot" % button.name
		)
	var tool_width: float = field.fence_button.size.x
	var gap: int = row.get_theme_constant("separation")
	_check(
		is_equal_approx(reveal.size.x, tool_width * 3 + gap * 2) and row.size.x > scroll.size.x,
		"Tray fits three tools"
	)
	_check(not scroll.get_h_scroll_bar().visible, "No scrollbar is shown")
	var move: Button = field.transfer_button
	_check(
		move.modulate.a > field.fence_button.modulate.a,
		"Center tool is brighter than the outer tool"
	)
	var offset: int = scroll.scroll_horizontal
	var start: Vector2 = scroll.get_global_transform_with_canvas() * Vector2(205, 40)
	var touch := InputEventScreenTouch.new()
	touch.index = 1
	touch.position = start
	touch.pressed = true
	root.push_input(touch, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = start - Vector2(100, 0)
	drag.relative = Vector2(-100, 0)
	root.push_input(drag, true)
	touch.position = drag.position
	touch.pressed = false
	root.push_input(touch, true)
	_check(
		scroll.scroll_horizontal == offset + field._bag_drawer._tool_pitch,
		"Thumb swipe advances a centered tool"
	)
	_check(not move.button_pressed, "Swiping does not select a tool")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = start
	root.push_input(wheel, true)
	_check(scroll.scroll_horizontal == offset, "Mouse wheel scrolls the compact bag")
	var move_center: Vector2 = move.get_global_transform_with_canvas() * (move.size * 0.5)
	touch.position = move_center
	touch.pressed = true
	root.push_input(touch, true)
	touch.pressed = false
	root.push_input(touch, true)
	_check(move.button_pressed, "A stationary thumb tap still selects the centered tool")
	_check(not farming.has_pending_actions(), "Scrolling does not queue a field action")
	var fence := FieldAction.new()
	fence.kind = SimulationEnums.FieldActionKind.FENCE
	_check(not farming.enqueue_action(fence), "Cannot queue an unowned item")
	_check(
		shop.purchase(&"fence", 1, 10) and not field.fence_button.disabled,
		"Purchase enables original Fence button"
	)
	_check(farming.enqueue_action(fence), "Queue the owned fence")
	_check(shop.owned_quantity(&"fence") == 1, "Queuing preserves the owned count")
	var second_fence: FieldAction = fence.copy()
	second_fence.target = Vector2i(1, 0)
	_check(not farming.enqueue_action(second_fence), "One unit cannot reserve two distinct plots")
	_check(
		farming.undo_action() and shop.owned_quantity(&"fence") == 1,
		"Undo of a pending action releases the reservation"
	)
	_check(farming.enqueue_action(second_fence), "Released unit can be queued again")
	var queued: FieldAction = farming.get_current_action()
	if queued != null:
		_check(farming.arrive_at_action(queued.id, queued.target), "Fence applies on arrival")
	_check(
		shop.owned_quantity(&"fence") == 0 and field.fence_button.disabled,
		"Successful placement consumes the last unit"
	)
	_check(farming.undo_action(), "Completed fence placement can be undone")
	_check(
		shop.owned_quantity(&"fence") == 1 and not field.fence_button.disabled,
		"Undo restores the unit and re-enables the button"
	)
	fence.target = Vector2i(-1, 0)
	_check(
		not farming.enqueue_action(fence) and shop.owned_quantity(&"fence") == 1,
		"Invalid placement preserves stock"
	)
	_check_purchased_treatments(field)
	await Fixture.drain_field_audio(field)
	field.queue_free()
	await process_frame
	if _failures.is_empty():
		print("SHOP_BAG_PASS")
		quit(0)
		return
	for failure: String in _failures:
		print("FAIL: %s" % failure)
	quit(1)


func _check_purchased_treatments(field: FieldPrototypePresenter) -> void:
	const DISEASE = SimulationEnums.DiseaseId
	const MODE = FieldPrototypePresenter.ToolMode
	var farming: FarmingController = field.farming_controller
	var shop: ShopController = farming.shop_controller
	var controller: TreatmentController = farming.treatment_controller
	_check(controller != null, "Playable field has a treatment controller")
	if controller == null:
		return
	var cases: Array[Dictionary] = [
		{"id": &"fungicide", "mode": MODE.TOOL_FUNGICIDE, "disease": DISEASE.RICE_BLAST},
		{
			"id": &"bactericide",
			"mode": MODE.TOOL_BACTERICIDE,
			"disease": DISEASE.BACTERIAL_LEAF_BLIGHT
		},
		{"id": &"insecticide", "mode": MODE.TOOL_INSECTICIDE, "disease": DISEASE.RICE_TUNGRO},
		{"id": &"enhancer", "mode": MODE.TOOL_ENHANCER, "disease": DISEASE.RICE_BLAST},
		{"id": &"protectant", "mode": MODE.TOOL_PROTECTANT, "disease": -1},
	]
	for scenario: Dictionary in cases:
		field._on_play_again_pressed()
		_check(
			(
				controller.treatment_state.effects.is_empty()
				and controller.treatment_state.cooldowns.is_empty()
			),
			"Retry clears treatment effects and cooldowns"
		)
		var item_id: StringName = scenario.id
		var target: Vector2i = _find_paddy(farming.get_grid_snapshot())
		if not farming.try_plant(target, SimulationEnums.CropType.RICE):
			_check(false, "Plant rice for %s" % item_id)
			continue
		var disease_id: int = scenario.disease
		_check(shop.purchase(item_id, 1, shop.purchase_total(item_id, 1)), "Purchase %s" % item_id)
		var button: Button = field._bag_buttons[scenario.mode]
		_check(not button.disabled, "Purchased %s is available from the bag" % item_id)
		var single_infected_crop: bool = item_id in [&"fungicide", &"bactericide", &"insecticide"]
		if single_infected_crop:
			button.pressed.emit()
			_check(
				not field.world_view._eligible.has(target),
				"Healthy rice is not highlighted for %s" % item_id
			)
			field._on_cell_clicked(target)
			_check(
				not farming.has_pending_actions() and shop.owned_quantity(item_id) == 1,
				"Incompatible %s application preserves the purchased unit" % item_id
			)
			field._enter_inspect_mode()
		if (
			disease_id >= 0
			and not farming.seed_infection(
				target,
				disease_id,
				field.turn_controller.disease_database,
				field.turn_controller.simulation_controller
			)
		):
			_check(false, "Seed the matching disease for %s" % item_id)
			continue
		var neighbor: Vector2i = target + Vector2i.DOWN
		if single_infected_crop:
			_check(
				(
					farming.try_plant(neighbor, SimulationEnums.CropType.RICE)
					and farming.seed_infection(
						neighbor,
						disease_id,
						field.turn_controller.disease_database,
						field.turn_controller.simulation_controller
					)
				),
				"Seed a second matching crop next to the selected crop"
			)
		button.pressed.emit()
		_check(
			field.world_view._eligible.has(target), "Eligible crop is highlighted for %s" % item_id
		)
		if single_infected_crop:
			_check(
				(
					field.world_view._eligible.has(neighbor)
					and not field.world_view._eligible.has(target + Vector2i.RIGHT)
				),
				"%s highlights infected crops and excludes adjacent empty plots" % item_id
			)
		field._on_cell_clicked(target)
		var pending: FieldAction = farming.get_current_action()
		_check(
			pending != null and controller.treatment_state.get_effect(target, item_id) == null,
			"%s queues without applying before arrival" % item_id
		)
		if pending == null:
			continue
		_check(farming.arrive_at_action(pending.id, target), "Apply %s on arrival" % item_id)
		_check(
			(
				controller.treatment_state.get_effect(target, item_id) != null
				and shop.owned_quantity(item_id) == 0
			),
			"%s activates and consumes one item" % item_id
		)
		if single_infected_crop:
			_check(
				controller.treatment_state.get_effect(neighbor, item_id) == null,
				"%s affects only the selected crop" % item_id
			)
		if item_id == &"insecticide":
			_check(
				(
					TreatmentResolver.vector_spread_scale(
						target, controller.treatment_state, controller.treatment_config
					)
					< 1.0
				),
				"Insecticide reduces vector spread"
			)
		else:
			var modifiers := TreatmentResolver.resolve(
				target, controller.treatment_state, controller.treatment_config
			)
			_check(
				modifiers.hazard_mult < 1.0, "%s changes the crop's treatment modifiers" % item_id
			)
		if item_id == &"fungicide":
			_check_recovery_visual(field, target)


func _check_recovery_visual(field: FieldPrototypePresenter, target: Vector2i) -> void:
	var farming: FarmingController = field.farming_controller
	var cell: FieldCellState = farming._grid.get_cell(target)
	var crop: CropData = farming.crop_database.get_crop(cell.crop_type)
	var stage: int = FieldWorldView.get_growth_stage(cell.growth_elapsed_ticks, crop.growth_ticks)
	var crop_layer: TileMapLayer = field.world_view.crop_layer
	var disease_visual: Variant = crop.get_disease_visual(cell.active_disease_id, stage)
	_check(
		disease_visual != null and crop_layer.get_cell_source_id(target) == disease_visual[0],
		"Treatment application preserves the disease sprite while the crop is infected"
	)
	CompartmentMath.set_one_hot(cell, 3)
	field.turn_controller.turn_completed.emit(field.turn_controller.turn_index)
	_check(
		(
			cell.has_active_disease
			and crop_layer.get_cell_source_id(target) == crop.growth_stage_source_ids[stage]
			and crop_layer.get_cell_atlas_coords(target) == crop.growth_stage_atlas_coords[stage]
		),
		"Turn refresh shows the healthy growth-stage sprite for a recovered crop"
	)
	CompartmentMath.set_one_hot(cell, 4)
	field.turn_controller.turn_completed.emit(field.turn_controller.turn_index)
	_check(
		disease_visual != null and crop_layer.get_cell_source_id(target) == disease_visual[0],
		"Dead crop retains its disease sprite"
	)


func _find_paddy(grid: FieldGridState) -> Vector2i:
	for y: int in range(grid.height):
		for x: int in range(grid.width):
			var coordinates := Vector2i(x, y)
			if grid.get_cell(coordinates).terrain_type == SimulationEnums.TerrainType.PADDY_MUD:
				return coordinates
	return Vector2i(-1, -1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
