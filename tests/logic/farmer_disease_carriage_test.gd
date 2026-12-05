extends SceneTree

const GameplayFixture = preload("res://tests/logic/gameplay_test_fixture.gd")
const QueueDriver = preload("res://tests/logic/queued_action_test_driver.gd")

var _failures: PackedStringArray = []
var _scene: FieldPrototypePresenter
var _farming: FarmingController


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_scene = (
		(load("res://field_prototype.tscn") as PackedScene).instantiate() as FieldPrototypePresenter
	)
	_scene.farming_controller.terrain_bands = [
		SimulationEnums.TerrainType.DRY_SOIL,
		SimulationEnums.TerrainType.PADDY_MUD,
		SimulationEnums.TerrainType.GRASS
	]
	GameplayFixture.prepare(_scene, true)
	root.add_child(_scene)
	GameplayFixture.start(_scene)
	_scene.world_view.farmer_agent.set_process(false)
	_farming = _scene.farming_controller
	_test_disease_carriage()
	_test_cleaning_protection()
	await GameplayFixture.drain_field_audio(_scene)
	_scene.free()
	await process_frame
	for failure: String in _failures:
		printerr("FAIL: " + failure)
	if _failures.is_empty():
		print("FARMER_DISEASE_CARRIAGE_PASS")
	quit(0 if _failures.is_empty() else 1)


func _test_disease_carriage() -> void:
	var corn_source := Vector2i(0, 0)
	var corn_target := Vector2i(1, 0)
	var rice_target := Vector2i(3, 0)
	var corn: SimulationEnums.CropType = SimulationEnums.CropType.CORN
	var rust: SimulationEnums.DiseaseId = SimulationEnums.DiseaseId.COMMON_CORN_RUST
	var diseases: DiseaseDatabase = _scene.turn_controller.disease_database
	var simulation: SimulationController = _scene.turn_controller.simulation_controller
	_check(_farming.initialize_field(), "Carriage fixture starts with a fresh field")
	var farmer: FarmerAgent = _scene.world_view.farmer_agent
	_check(
		not farmer.has_node("DiseaseCarryParticles"),
		"Clean farmer does not allocate a carriage emitter"
	)
	_check(_farming.try_plant(corn_source, corn), "Plant disease source")
	_check(_farming.try_plant(corn_target, corn), "Plant susceptible corn")
	_check(
		_farming.try_plant(rice_target, SimulationEnums.CropType.RICE), "Plant incompatible rice"
	)
	_complete_soil_action(corn_target)
	_check(
		_farming.last_carriage_summary.is_empty(),
		"Healthy crop cannot give an unladen farmer disease"
	)
	_check(_farming.seed_infection(corn_source, rust, diseases, simulation), "Seed carriage source")

	var saw_pickup_miss: bool = false
	var picked_up: bool = false
	for attempt: int in range(40):
		_complete_soil_action(corn_source)
		if not _farming.last_carriage_summary.is_empty():
			picked_up = true
		else:
			saw_pickup_miss = true
		if picked_up and saw_pickup_miss:
			break
	_check(picked_up and saw_pickup_miss, "Repeated work shows both pickup and no pickup")
	var particles := farmer.get_node_or_null("DiseaseCarryParticles") as CPUParticles2D
	_check(
		particles != null and particles.emitting and particles.local_coords,
		"Pickup starts particles that follow the farmer"
	)
	_complete_soil_action(rice_target)
	_check(
		not _farming.get_grid_snapshot().get_cell(rice_target).has_active_disease,
		"Carried corn disease cannot infect rice"
	)
	_check(
		_farming.clear_crop(corn_source) and _farming.clear_crop(corn_target),
		"Remove corn before the turn"
	)
	_check(_scene.turn_controller.advance_turn(), "Advance the turn while carrying disease")
	_check(_farming.try_plant(corn_target, corn), "Plant susceptible corn after the turn")

	var saw_transmission_miss: bool = false
	var transmissions: int = 0
	for attempt: int in range(40):
		_complete_soil_action(corn_target)
		_check(
			not _farming.get_grid_snapshot().get_cell(corn_target).has_active_disease,
			"Crop remains healthy until End Turn"
		)
		if not _farming.last_carriage_summary.is_empty():
			_check_infection_next_turn(corn_target, rust)
			transmissions += 1
			_check(
				_farming.clear_crop(corn_target) and _farming.try_plant(corn_target, corn),
				"Replace infected target with susceptible crop"
			)
		else:
			saw_transmission_miss = true
		if saw_transmission_miss and transmissions >= 2:
			break
	_check(
		saw_transmission_miss and transmissions >= 2,
		"Transmission can fail and does not consume carriage"
	)
	_check(_work_until_carriage_event(corn_target), "Expose a crop before replacing it")
	_check(
		_farming.clear_crop(corn_target) and _farming.try_plant(corn_target, corn),
		"Replace the exposed crop before End Turn"
	)
	_check(_scene.turn_controller.advance_turn(), "End Turn after replacing an exposed crop")
	_check(
		not _farming.get_grid_snapshot().get_cell(corn_target).has_active_disease,
		"The exposure is discarded with the removed crop"
	)
	_check_multiple_crop_types(corn_source, corn_target, rice_target, diseases, simulation)
	_check(
		(
			particles != null
			and particles.emitting
			and farmer.get_node_or_null("DiseaseCarryParticles") == particles
		),
		"Carriage reuses the emitter across turns and transmissions"
	)
	_check(_farming.initialize_field(), "Reset field after carriage")
	_check(
		particles != null and not particles.emitting and not particles.visible,
		"Field reset stops and hides the carriage particles"
	)


func _check_multiple_crop_types(
	corn_source: Vector2i,
	corn_target: Vector2i,
	rice_target: Vector2i,
	diseases: DiseaseDatabase,
	simulation: SimulationController
) -> void:
	var corn: SimulationEnums.CropType = SimulationEnums.CropType.CORN
	var rice: SimulationEnums.CropType = SimulationEnums.CropType.RICE
	var rice_source := Vector2i(4, 0)
	var blast: SimulationEnums.DiseaseId = SimulationEnums.DiseaseId.RICE_BLAST
	var ear_rot: SimulationEnums.DiseaseId = SimulationEnums.DiseaseId.EAR_ROT
	_check(_farming.try_plant(rice_source, rice), "Plant rice pickup source")
	_check(_farming.seed_infection(rice_source, blast, diseases, simulation), "Seed rice blast")
	_check(
		_work_until_carriage_event(rice_source), "Pick up rice disease while carrying corn disease"
	)
	_check(
		_farming.clear_crop(rice_source),
		"Remove rice source to isolate carriage from natural spread"
	)
	_check(
		_work_until_carriage_event(corn_target), "Corn disease remains available after rice pickup"
	)
	_check_infection_next_turn(corn_target, SimulationEnums.DiseaseId.COMMON_CORN_RUST)
	_check(
		_farming.clear_crop(corn_target) and _farming.try_plant(corn_target, corn),
		"Replace corn transmission target"
	)
	_check(_farming.try_plant(corn_source, corn), "Plant replacement corn pickup source")
	_check(
		_farming.seed_infection(corn_source, ear_rot, diseases, simulation),
		"Seed a different corn disease"
	)
	_check(_work_until_carriage_event(corn_source), "Pick up replacement corn disease")
	_check(
		_farming.clear_crop(corn_source),
		"Remove corn source to isolate carriage from natural spread"
	)
	_check(_work_until_carriage_event(corn_target), "Spread replacement corn disease")
	_check_infection_next_turn(corn_target, ear_rot)
	_check(
		_work_until_carriage_event(rice_target),
		"Rice disease remains available after replacing corn disease"
	)
	_check_infection_next_turn(rice_target, blast)


## AC-3.1 and AC-2.3: full-set completion, committed turns, and repeat visits.
func _test_cleaning_protection() -> void:
	var source := Vector2i.ZERO
	var diseases: DiseaseDatabase = _scene.turn_controller.disease_database
	var gloves := FarmingController.CleaningItem.GLOVES
	var boots := FarmingController.CleaningItem.BOOTS
	var shovel := FarmingController.CleaningItem.SHOVEL
	_check(
		not _farming.complete_equipment_cleaning(gloves),
		"Disease-free farmer cannot clean equipment"
	)
	_check(
		not _farming.is_equipment_clean(gloves) and _farming.get_pickup_protection_turns() == 0,
		"Rejected cleaning leaves equipment and protection unchanged"
	)
	_check(_plant_infected_corn(source), "Prepare a disease pickup source for cleaning")
	_check(
		_work_until_carriage_event(source) and _farming.is_carrying_disease(),
		"Farmer carries disease before cleaning"
	)
	_check(_farming.complete_equipment_cleaning(gloves), "Gloves can be marked clean once")
	_check(
		not _farming.complete_equipment_cleaning(gloves),
		"Repeated completion of the same item is ignored"
	)
	_check(_farming.complete_equipment_cleaning(boots), "Boots can be marked clean separately")
	_check(
		_farming.is_equipment_clean(gloves) and _farming.is_equipment_clean(boots),
		"Clean items remain available between visits"
	)
	_check(
		(
			not _farming.is_cleaning_set_complete()
			and _farming.is_carrying_disease()
			and _farming.get_pickup_protection_turns() == 0
		),
		"Partial cleaning leaves farmer carriage unchanged"
	)
	_check(
		_farming.complete_equipment_cleaning(shovel) and _farming.is_cleaning_set_complete(),
		"Finishing the shovel completes the set"
	)
	_check(
		not _farming.is_carrying_disease() and _farming.get_pickup_protection_turns() == 5,
		"Full set clears carriage and starts five turns of protection"
	)
	_check(not _farming.advance_simulated_turn(null, diseases), "Invalid turn does not commit")
	_check(_farming.get_pickup_protection_turns() == 5, "Rejected turn preserves protection")

	for remaining: int in range(5, 0, -1):
		for attempt: int in range(12):
			_complete_soil_action(source)
		_check(
			not _farming.is_carrying_disease(),
			"Disease pickup is blocked with %d protected turns remaining" % remaining
		)
		_check(
			_farming.is_cleaning_set_complete(), "Protected contacts leave the cleaned set intact"
		)
		_check(
			_farming.clear_crop(source) and _scene.turn_controller.advance_turn(),
			"Commit the next turn without a disease source"
		)
		_check(
			_farming.get_pickup_protection_turns() == remaining - 1,
			"A committed turn consumes one turn of protection"
		)
		_check(
			not _farming.complete_equipment_cleaning(shovel),
			"Revisiting a completed item cannot refresh protection"
		)
		_check(
			_plant_infected_corn(source), "Restore the infected source for the next boundary check"
		)

	_check(
		_work_until_carriage_event(source) and _farming.is_carrying_disease(),
		"Normal pickup resumes after the fifth committed turn"
	)
	_check(_farming.undo_action(), "Undo the first post-protection pickup")
	_check(
		_farming.is_cleaning_set_complete() and not _farming.is_carrying_disease(),
		"Undo restores the clean set and prior carriage"
	)
	_check(
		_work_until_carriage_event(source) and _farming.is_carrying_disease(),
		"Repeating the action produces the same pickup"
	)
	for item: FarmingController.CleaningItem in [gloves, boots, shovel]:
		_check(
			not _farming.is_equipment_clean(item),
			"The next pickup dirties the previously completed set"
		)
		_check(
			_farming.complete_equipment_cleaning(item),
			"Each item can be cleaned again after pickup"
		)
	_check(
		(
			_farming.is_cleaning_set_complete()
			and not _farming.is_carrying_disease()
			and _farming.get_pickup_protection_turns() == 5
		),
		"A new full cleaning cycle starts fresh protection"
	)
	_check(_farming.initialize_field(), "Reset the field after the cleaning cycle")
	_check(
		not _farming.is_cleaning_set_complete() and _farming.get_pickup_protection_turns() == 0,
		"New field clears cleaning state and protection"
	)


func _plant_infected_corn(source: Vector2i) -> bool:
	return (
		_farming.try_plant(source, SimulationEnums.CropType.CORN)
		and _farming.seed_infection(
			source,
			SimulationEnums.DiseaseId.COMMON_CORN_RUST,
			_scene.turn_controller.disease_database,
			_scene.turn_controller.simulation_controller
		)
	)


func _check_infection_next_turn(
	coordinates: Vector2i, disease_id: SimulationEnums.DiseaseId
) -> void:
	_check(
		not _farming.get_grid_snapshot().get_cell(coordinates).has_active_disease,
		"Exposure leaves the crop healthy this turn"
	)
	_check(_scene.turn_controller.advance_turn(), "End Turn commits the pending infection")
	var cell: FieldCellState = _farming.get_grid_snapshot().get_cell(coordinates)
	_check(
		cell.has_active_disease and cell.active_disease_id == disease_id,
		"Next turn shows the carried disease"
	)


func _work_until_carriage_event(coordinates: Vector2i) -> bool:
	for attempt: int in range(40):
		_complete_soil_action(coordinates)
		if not _farming.last_carriage_summary.is_empty():
			return true
	return false


func _complete_soil_action(coordinates: Vector2i) -> void:
	_farming.reset_actions_remaining()
	var action: FieldAction = FieldAction.new()
	action.kind = SimulationEnums.FieldActionKind.WATER_SOIL
	action.target = coordinates
	_check(_farming.enqueue_action(action), "Queue soil action for carriage")
	_check(QueueDriver.finish(_scene), "Complete carriage action through the walker")
	var summary: String = _farming.last_carriage_summary
	if not summary.is_empty():
		_check(_scene.status_label.text.contains(summary), "Action HUD reports the carriage event")


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
