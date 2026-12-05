extends SceneTree

const Fixture = preload("res://tests/logic/gameplay_test_fixture.gd")
const Driver = preload("res://tests/logic/queued_action_test_driver.gd")

var _failures: PackedStringArray = []


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _run() -> void:
	var field: FieldPrototypePresenter = load("res://field_prototype.tscn").instantiate()
	Fixture.prepare(field)
	root.add_child(field)
	Fixture.start(field)
	var farm: FarmingController = field.farming_controller
	var turns: TurnController = field.turn_controller
	var book: EncyclopediaBook = field.encyclopedia
	var rice := Vector2i(floori(farm.field_size.x / 2.0), 0)
	var disease := SimulationEnums.DiseaseId.RICE_BLAST
	var catalog: DiseaseDatabase = turns.disease_database
	var simulation: SimulationController = turns.simulation_controller
	_check(
		book.validate_configuration().is_empty(),
		"Production content and textures must validate. " + str(book.validate_configuration())
	)
	var loader := EncyclopediaContent.new()
	_check(
		not loader.validate({"schema_version": 2}, catalog, book.artwork).is_empty(),
		"Reject unknown schema version."
	)
	_check(
		not loader.validate({"schema_version": 1, "pages": []}, catalog, book.artwork).is_empty(),
		"Reject incomplete catalog."
	)
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(book.content_path))
	content.pages[1].id = content.pages[0].id
	content.pages[4].panels.right[0].slides[0].image = "res://missing-stage.png"
	var errors: String = "\n".join(loader.validate(content, catalog, book.artwork))
	_check(
		errors.contains("duplicated") and errors.contains("missing-stage.png"),
		"Report duplicated IDs and unassigned image paths."
	)
	_check(
		not farm.seed_infection(rice, disease, catalog, simulation), "Reject seeding an empty tile."
	)
	_check(farm.get_discovered_diseases().is_empty(), "Rejected changes must not unlock profiles.")
	_check(farm.try_plant(rice, SimulationEnums.CropType.RICE), "Plant test rice.")
	await process_frame
	var button: Button = field._book_button
	var click_position: Vector2 = button.get_global_transform_with_canvas() * (button.size / 2.0)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = click_position
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		root.push_input(click, true)
	var layer := book.get_parent() as CanvasLayer
	_check(
		paused and book.is_visible_in_tree() and layer.visible,
		"Clicking BookButton displays the encyclopedia and pauses gameplay."
	)
	_check(
		book.left_page.get_child_count() > 0 and book.right_page.get_child_count() > 0,
		"Tutorial renders both panels."
	)
	_check(not book.select_page("rice-blast"), "An undiscovered profile is locked.")
	book.close()
	_check(
		farm.seed_infection(rice, disease, catalog, simulation),
		"Seed Rice Blast on a planted tile."
	)
	_check(farm.get_discovered_diseases().has(disease), "Committed infection unlocks profile.")
	var action := FieldAction.new()
	action.kind = SimulationEnums.FieldActionKind.REMOVE_CROP
	action.target = rice
	_check(farm.enqueue_action(action), "Queue removal before opening.")
	var pending: FieldAction = farm.get_current_action()
	var turn_index: int = turns.turn_index
	var farmer: FarmerAgent = field.world_view.farmer_agent
	var farmer_position: Vector2 = farmer.position
	field._book_button.pressed.emit()
	_check(book.select_page("rice-blast"), "Discovered profile can be opened.")
	_check(
		book.left_page.get_child_count() > 0 and book.right_page.get_child_count() > 0,
		"Profile renders both panels."
	)
	if book.right_page.get_child_count() > 0:
		var carousel: EncyclopediaCarousel = book.right_page.get_child(0).get_child(1)
		for stage: int in range(4):
			_check(
				(
					carousel._image.texture != null
					and carousel._label.text.begins_with("Stage %d" % stage)
				),
				"Carousel renders each labeled stage."
			)
			carousel.get_child(1).get_child(2).pressed.emit()
	await create_timer(0.4).timeout
	_check(
		farmer.position == farmer_position and not farmer.can_process(),
		"The modal suspends farmer processing."
	)
	_check(
		farm.get_grid_snapshot().get_cell(rice).has_active_disease,
		"Field stays infected during modal."
	)
	_check(
		(
			farm.get_current_action() != null
			and farm.get_current_action().id == pending.id
			and turns.turn_index == turn_index
		),
		"Pending action and turn stay unchanged."
	)
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	root.push_input(escape)
	_check(not paused, "Closing restores field processing.")
	_check(
		Driver.finish(field) and not farm.get_grid_snapshot().get_cell(rice).has_crop,
		"Pending removal completes after closing."
	)
	_check(farm.get_discovered_diseases().has(disease), "Removal retains the discovery.")
	_check(
		farm.initialize_field() and farm.get_discovered_diseases().is_empty(),
		"New field clears discoveries."
	)
	_check(
		(
			farm.try_plant(rice, SimulationEnums.CropType.RICE)
			and farm.seed_infection(rice, disease, catalog, simulation)
		),
		"Seed infection in the new field."
	)
	_check(farm.get_discovered_diseases().has(disease), "New session can rediscover disease.")
	var detached: Array[SimulationEnums.DiseaseId] = farm.get_discovered_diseases()
	detached.clear()
	_check(farm.get_discovered_diseases().has(disease), "Discovery snapshots are detached.")
	await Fixture.drain_field_audio(field)
	field.queue_free()
	await process_frame
	for failure: String in _failures:
		print("FAIL: ", failure)
	if _failures.is_empty():
		print("ENCYCLOPEDIA_PASS")
	quit(0 if _failures.is_empty() else 1)
