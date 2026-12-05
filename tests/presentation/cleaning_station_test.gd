extends SceneTree

const GameplayFixture = preload("res://tests/logic/gameplay_test_fixture.gd")
const QueueDriver = preload("res://tests/logic/queued_action_test_driver.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var field := (
		(load("res://field_prototype.tscn") as PackedScene).instantiate() as FieldPrototypePresenter
	)
	GameplayFixture.prepare(field)
	root.add_child(field)
	GameplayFixture.start(field)
	field.world_view.farmer_agent.set_process(false)
	await process_frame
	var region: CollisionShape2D = field.world_view.cleaning_station_tap_shape
	if region != null:
		field.world_view.camera.global_position = region.global_position
		field.world_view.camera.force_update_scroll()
		await _check_station(field, region)
	else:
		_check(false, "Field scene must assign the station tap region")
	paused = false
	field.free()
	await process_frame
	for failure: String in _failures:
		printerr("FAIL: " + failure)
	if _failures.is_empty():
		print("CLEANING_STATION_PASS")
	quit(0 if _failures.is_empty() else 1)


## AC-1.1
func _check_station(field: FieldPrototypePresenter, region: CollisionShape2D) -> void:
	var position: Vector2 = region.get_global_transform_with_canvas().origin
	var farm: FarmingController = field.farming_controller
	var alerts: Node2D = field.world_view._infection_alerts
	_check(
		not alerts._cleaning_station_alert_visible,
		"Station warning stays hidden while the farmer is disease-free"
	)
	_tap(position, false)
	_tap(position, true)
	_check(
		not field._walking_to_station and field._station_panel == null and not paused,
		"Disease-free farmer cannot interact with the station"
	)
	_check(_pick_up_disease(field), "Farmer picks up disease before visiting the station")
	_check(
		alerts._cleaning_station_alert_visible,
		"Picking up disease shows the cleaning station warning"
	)
	alerts._process(30.0)
	_check(
		alerts._cleaning_station_alert_visible,
		"Crop flash timing does not hide the steady station warning"
	)
	field._on_undo_pressed()
	_check(
		not farm.is_carrying_disease() and not alerts._cleaning_station_alert_visible,
		"Undoing pickup hides the station warning"
	)
	_check(
		_work_diseased_plot_until_pickup(field),
		"Repeating the undone action can restore disease carriage"
	)
	farm.reset_actions_remaining()
	var queued := FieldAction.new()
	queued.kind = SimulationEnums.FieldActionKind.WATER_SOIL
	queued.target = Vector2i.ZERO
	_check(farm.enqueue_action(queued), "Queue ordinary field work before tapping the station")
	_tap(position, false)
	_check(
		not field._walking_to_station and farm.has_pending_actions(),
		"Station tap does not interrupt existing field work"
	)
	_check(QueueDriver.finish(field), "Finish queued work before visiting")
	var actions_before: int = farm.get_actions_remaining()
	var turn_before: int = field.turn_controller.turn_index

	_tap(position, false)
	_check(
		field._walking_to_station and not paused and field._station_panel == null,
		"Mouse tap starts walking without opening the panel"
	)
	_check(field.undo_button.disabled, "Undo waits for the station visit to finish")
	if not field._walking_to_station:
		return
	var visit_id: int = field._station_visit_id
	_tap(position, false)
	_check(field._station_visit_id == visit_id, "Repeat tap does not restart the walk")
	field.world_view.farmer_agent.arrived.emit(visit_id - 1, field._station_stop)
	_check(field._walking_to_station and not paused, "An unrelated arrival cannot open the panel")
	field._on_next_turn_pressed()
	_check(
		field.turn_controller.turn_index == turn_before, "End Turn waits for the farmer to arrive"
	)
	_finish_station_walk(field)
	await process_frame
	var panel: CleaningStationPanel = field._station_panel
	_check(
		panel != null and panel.visible and paused,
		"Matching arrival opens the modal and pauses the field"
	)
	if panel == null or not panel.visible:
		return
	_check(
		field.world_view.farmer_agent.global_position.is_equal_approx(
			field.cleaning_station_standing_point.global_position
		),
		"Farmer arrives at the authored standing point"
	)
	_check(
		(
			farm.get_actions_remaining() == actions_before
			and field.turn_controller.turn_index == turn_before
		),
		"A station visit spends no action or turn"
	)
	_check_scrubbing(panel, farm)

	_click_control(panel._close_button)
	_check(not panel.visible and not paused, "Close returns control to the field")
	_tap(position, true)
	_finish_station_walk(field)
	await process_frame
	_check(panel.visible and paused, "Touch tap reopens the panel on arrival")
	if not panel.visible:
		return
	_check(
		panel._progress.value == 1.0 and panel._item_label.text.contains("✓"),
		"Reopening retains the gloves' checkmark"
	)
	_click_control(panel._next_button)
	_check(
		(
			panel._progress.value == 0.0
			and not farm.is_equipment_clean(FarmingController.CleaningItem.BOOTS)
		),
		"Unfinished boots restart at zero after reopening"
	)
	_finish_scrubbing_item(panel, true)
	_click_control(panel._next_button)
	_check(panel._item_label.text.begins_with("Shovel"), "Next arrow shows the shovel")
	_finish_scrubbing_item(panel, false)
	_check(
		farm.is_cleaning_set_complete() and panel._set_label.text.contains("All equipment clean"),
		"Full set triggers controller completion and displays the check"
	)
	_check(
		not alerts._cleaning_station_alert_visible, "Finishing the set clears the station warning"
	)
	_check(
		not farm.can_undo_action(), "Cleaning prevents Undo from restoring pre-cleaning carriage"
	)
	panel.close()
	_tap(position, false)
	_check(
		not field._walking_to_station and not panel.visible and not paused,
		"Cleaning the set makes the station inactive again"
	)


func _pick_up_disease(field: FieldPrototypePresenter) -> bool:
	var farm: FarmingController = field.farming_controller
	var turns: TurnController = field.turn_controller
	var source := Vector2i.ZERO
	if not farm.try_plant(source, SimulationEnums.CropType.CORN):
		return false
	if not farm.seed_infection(
		source,
		SimulationEnums.DiseaseId.COMMON_CORN_RUST,
		turns.disease_database,
		turns.simulation_controller
	):
		return false
	return _work_diseased_plot_until_pickup(field)


func _work_diseased_plot_until_pickup(field: FieldPrototypePresenter) -> bool:
	var farm: FarmingController = field.farming_controller
	for attempt: int in range(40):
		farm.reset_actions_remaining()
		var action := FieldAction.new()
		action.kind = SimulationEnums.FieldActionKind.WATER_SOIL
		action.target = Vector2i.ZERO
		if not farm.enqueue_action(action) or not QueueDriver.finish(field):
			return false
		if farm.is_carrying_disease():
			return true
	return false


## AC-1.2 and AC-2.1 through AC-2.3
func _check_scrubbing(panel: CleaningStationPanel, farm: FarmingController) -> void:
	_check(panel._next_button.disabled, "Next is disabled while the displayed item is dirty")
	_click_control(panel._next_button)
	_check(panel._item_label.text == "Gloves", "Clicking disabled Next cannot skip the gloves")
	var surface_transform: Transform2D = panel._work_surface.get_global_transform_with_canvas()
	var clear_start: Vector2 = surface_transform * Vector2(10, 12)
	var clear_end: Vector2 = surface_transform * Vector2(38, 12)
	_tap(_dirt_center(panel, 0), false)
	_stroke(clear_start, clear_end, false)
	_check(
		panel._progress.value == 0.0,
		"An unmoving press and a drag clear of the dirt earn no progress"
	)
	var center: Vector2 = _dirt_center(panel, 0)
	_stroke(center - Vector2(8, 0), center + Vector2(8, 0), false)
	_check(
		panel._progress.value > 0.0 and panel._progress.value < 1.0,
		"Mouse scrub gradually removes dirt"
	)
	_check(
		panel._dirt[0].modulate.a < 1.0 and panel._dirt[1].modulate.a == 1.0,
		"Only the contacted spot fades"
	)
	_finish_scrubbing_item(panel, false)
	_check(
		farm.is_equipment_clean(FarmingController.CleaningItem.GLOVES),
		"Completing the gloves updates the controller"
	)
	_check(not panel._next_button.disabled, "Completing the gloves unlocks Next")
	_click_control(panel._next_button)
	_check(panel._item_label.text == "Boots", "Next shows boots")
	center = _dirt_center(panel, 0)
	_stroke(center - Vector2(8, 0), center + Vector2(8, 0), true)
	var partial_progress: float = panel._progress.value
	_check(
		partial_progress > 0.0 and partial_progress < 1.0,
		"Native touch drags advance scrub progress"
	)
	_check(panel._next_button.disabled, "Partial scrubbing leaves Next disabled")
	_click_control(panel._previous_button)
	_check(panel._item_label.text.begins_with("Gloves"), "Previous shows gloves")
	_click_control(panel._next_button)
	_check(
		is_equal_approx(panel._progress.value, partial_progress),
		"Partial progress survives browsing within the visit"
	)


func _finish_station_walk(field: FieldPrototypePresenter) -> void:
	for step: int in range(600):
		if not field._walking_to_station:
			return
		field.world_view.farmer_agent._process(1.0 / 60.0)


func _finish_scrubbing_item(panel: CleaningStationPanel, touch: bool) -> void:
	for index: int in range(panel._dirt.size()):
		var center: Vector2 = _dirt_center(panel, index)
		for stroke: int in range(4):
			_stroke(center - Vector2(28, 0), center + Vector2(28, 0), touch)


func _dirt_center(panel: CleaningStationPanel, index: int) -> Vector2:
	var dirt: TextureRect = panel._dirt[index]
	return dirt.get_global_transform_with_canvas() * (dirt.size * 0.5)


func _click_control(control: Control) -> void:
	_tap(control.get_global_transform_with_canvas() * (control.size * 0.5), false)


func _tap(position: Vector2, touch: bool) -> void:
	_press(position, true, touch)
	_press(position, false, touch)


func _stroke(from: Vector2, to: Vector2, touch: bool) -> void:
	_press(from, true, touch)
	if touch:
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = to
		drag.relative = to - from
		root.push_input(drag, true)
	else:
		var motion := InputEventMouseMotion.new()
		motion.position = to
		motion.relative = to - from
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(motion, true)
	_press(to, false, touch)


func _press(position: Vector2, pressed: bool, touch: bool) -> void:
	if touch:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = position
		event.pressed = pressed
		root.push_input(event, true)
	else:
		var event := InputEventMouseButton.new()
		event.position = position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event, true)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
