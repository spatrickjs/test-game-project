extends SceneTree

const GameplayFixture = preload("res://tests/logic/gameplay_test_fixture.gd")

var failures: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var scene: FieldPrototypePresenter = (
		(load("res://field_prototype.tscn") as PackedScene).instantiate() as FieldPrototypePresenter
	)
	scene.farming_controller.terrain_bands = [SimulationEnums.TerrainType.PADDY_MUD]
	scene.turn_controller.weather_manager.debug_moisture_updates = false
	scene.turn_controller.disease_activation_controller = null
	root.add_child(scene)
	await process_frame
	# Total crop loss (R1–R4) uses the playable scene and the existing results overlay.
	scene._on_start_pressed()
	var disease: DiseaseData = (
		(load("res://src/data/resources/diseases/rice_blast.tres") as DiseaseData).copy()
	)
	disease.beta = 0.0
	disease.gamma = 1000.0
	disease.mortality_probability = 1.0
	var catalog: DiseaseDatabase = DiseaseDatabase.new()
	catalog.diseases = [disease]
	scene.turn_controller.disease_database = catalog
	check(
		scene.turn_controller.try_set_algorithm_override(
			SimulationEnums.SimulationAlgorithm.STOCHASTIC_CA_SIR
		),
		"Select categorical model for crop loss"
	)
	check(
		scene.turn_controller.advance_turn() and scene.game_state_manager.is_playing(),
		"Empty field remains playable"
	)
	var first: Vector2i = Vector2i.ZERO
	var second: Vector2i = Vector2i.RIGHT
	check(
		scene.farming_controller.try_plant(first, SimulationEnums.CropType.RICE), "Plant first crop"
	)
	check(
		scene.farming_controller.try_plant(second, SimulationEnums.CropType.RICE),
		"Plant second crop"
	)
	var simulation: SimulationController = scene.turn_controller.simulation_controller
	check(
		scene.farming_controller.seed_infection(first, disease.disease_id, catalog, simulation),
		"Infect first crop"
	)
	check(
		scene.turn_controller.advance_turn() and scene.game_state_manager.is_playing(),
		"A surviving crop keeps the game playable"
	)
	check(
		scene.farming_controller.get_grid_snapshot().get_cell(first).dead_fraction == 1.0,
		"First crop died"
	)
	check(
		scene.farming_controller.seed_infection(second, disease.disease_id, catalog, simulation),
		"Infect last crop"
	)
	await process_frame
	_click(scene.next_turn_button)
	check(scene.turn_controller.turn_index == 3, "Final crop death commits the turn")
	check(
		(
			scene.game_state_manager.current_state == GameStateManager.State.GAME_OVER
			and scene.game_state_manager.lost_all_crops
		),
		"All dead crops end the game with unlimited turns"
	)
	check(
		(
			scene._end_overlay.visible
			and scene._end_overlay_details.text == "All crops were lost after 3 turns."
		),
		"Results overlay displays crop loss"
	)
	check(
		not scene.turn_controller.advance_turn() and scene.turn_controller.turn_index == 3,
		"Crop loss blocks further turns"
	)
	await process_frame
	_click(scene._end_overlay_button)
	check(
		(
			scene.game_state_manager.is_playing()
			and not scene.game_state_manager.lost_all_crops
			and scene.turn_controller.turn_index == 0
			and not scene._end_overlay.visible
		),
		"Play Again clears crop loss"
	)
	await GameplayFixture.drain_field_audio(scene)
	scene.queue_free()
	await process_frame
	if failures.is_empty():
		print("CROP_LOSS_PASS")
	quit(0 if failures.is_empty() else 1)


func _click(button: Button) -> void:
	var point: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event)


func check(value: bool, label: String) -> void:
	if not value:
		failures.append(label)
		printerr("FAIL: " + label)
