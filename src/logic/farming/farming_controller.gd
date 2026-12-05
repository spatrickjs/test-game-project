class_name FarmingController  # gdlint: ignore=max-public-methods
extends Node
## Owns mutable field state. Presentation receives detached snapshots only.

signal field_initialized
signal discoveries_changed
signal cell_changed(coordinates: Vector2i)
signal planting_rejected(coordinates: Vector2i, reason: String)
signal action_queue_changed
signal treatment_reversed
signal action_finished(action_id: int, success: bool, reason: String)
signal queued_harvest_completed(result: HarvestResult)
signal actions_remaining_changed(remaining: int, max: int)
signal max_actions_changed(new_max: int)

enum CleaningItem { GLOVES, BOOTS, SHOVEL }

const FUNGICIDE = SimulationEnums.FieldActionKind.APPLY_FUNGICIDE
const BACTERICIDE = SimulationEnums.FieldActionKind.APPLY_BACTERICIDE
const PROTECTANT = SimulationEnums.FieldActionKind.APPLY_PROTECTANT
const ENHANCER = SimulationEnums.FieldActionKind.APPLY_ENHANCER
const INSECTICIDE = SimulationEnums.FieldActionKind.APPLY_INSECTICIDE

const DEFAULT_MAX_ACTIONS: int = 5
const DEFAULT_ACTION_CAP: int = 20
const MAX_ACTION_ALLOWANCE: int = 9223372036854775807

const DISEASE_PICKUP_CHANCE: float = 0.25
const DISEASE_TRANSMISSION_CHANCE: float = 0.25
const DISEASE_CARRIAGE_SEED: int = 9026
const CLEANING_PROTECTION_TURNS: int = 5

@export var game_state_manager: GameStateManager:
	set(value):
		if game_state_manager == value:
			return
		if is_instance_valid(game_state_manager):
			game_state_manager.harvest_totals_edited.disconnect(_on_shared_state_edited)
		game_state_manager = value
		if game_state_manager != null:
			game_state_manager.harvest_totals_edited.connect(_on_shared_state_edited)
		_on_shared_state_edited()
@export var crop_database: CropDatabase
@export var terrain_database: TerrainDatabase
@export var initial_soil: SoilState
@export var initial_abiotic: AbioticState
@export var field_size: Vector2i = Vector2i(9, 6)
@export var terrain_bands: Array[SimulationEnums.TerrainType] = [
	SimulationEnums.TerrainType.DRY_SOIL,
	SimulationEnums.TerrainType.PADDY_MUD,
	SimulationEnums.TerrainType.GRASS,
]

@export_group("Action Allowance")
@export var extra_actions: int = 1
@export var growth_interval: int = 1
@export var action_cap_enabled: bool = true
@export var action_cap: int = DEFAULT_ACTION_CAP
@export_group("")

var last_error: String = ""
var shop_controller: ShopController
var last_carriage_summary: String = ""
var last_turn_introduction: DiseaseActivationRequest
## Treatment system: set by the playable scene or tests. Null = treatments disabled.
var treatment_controller: TreatmentController:
	set(value):
		if treatment_controller == value:
			return
		if treatment_controller != null:
			treatment_controller.treatment_edited.disconnect(_on_shared_state_edited)
		treatment_controller = value
		if treatment_controller != null:
			treatment_controller.treatment_edited.connect(_on_shared_state_edited)
		_on_shared_state_edited()

var _carried_diseases: Dictionary[SimulationEnums.CropType, DiseaseActivationRequest] = {}
var _pending_carriage_infections: Dictionary[Vector2i, SimulationEnums.DiseaseId] = {}
var _carriage_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _clean_equipment: Dictionary[CleaningItem, bool] = {}
var _pickup_protection_turns: int = 0
var _grid: FieldGridState = null
var _actions: Array[FieldAction] = []


class CompletedAction:
	var consumed_item: StringName
	var cells: Array[FieldCellState] = []
	var carried_before: Dictionary[SimulationEnums.CropType, DiseaseActivationRequest]
	var clean_equipment_before: Dictionary[CleaningItem, bool]
	var exposure_before: Dictionary[Vector2i, Variant] = {}
	var carriage_rng_before: int
	var carriage_summary_before: String
	var treatment_owner: TreatmentController
	var treatment_before: TreatmentState
	var treatment_after: TreatmentState
	var resources_before: int
	var resources_after: int
	var harvest_owner: GameStateManager
	var harvest_before: Dictionary = {}
	var harvest_after: Dictionary = {}


var _completed: Array[CompletedAction] = []
var _committing_action: bool = false
var _publishing_action: bool = false
var _committed_cells: Array[Vector2i] = []
var _next_action_id: int = 1
var _revisions: Dictionary[Vector2i, int] = {}
## Updated by advance_simulated_turn; used by treatment commit for turn-based logic.
var _current_turn_index: int = 0
var _session_extra_actions: int = 1
var _session_growth_interval: int = 1
var _session_action_cap_enabled: bool = true
var _session_action_cap: int = DEFAULT_ACTION_CAP
var _max_actions: int = DEFAULT_MAX_ACTIONS
var _actions_remaining: int = DEFAULT_MAX_ACTIONS

var _discovered_diseases: Array[SimulationEnums.DiseaseId] = []


func get_discovered_diseases() -> Array[SimulationEnums.DiseaseId]:
	return _discovered_diseases.duplicate()


func _observe_committed_diseases() -> void:
	for y: int in range(_grid.height):
		for x: int in range(_grid.width):
			_record_disease(_grid.get_cell(Vector2i(x, y)))


func _record_disease(cell: FieldCellState) -> void:
	if (
		cell.has_crop
		and cell.has_active_disease
		and SimulationEnums.DiseaseId.values().has(cell.active_disease_id)
	):
		if not _discovered_diseases.has(cell.active_disease_id):
			_discovered_diseases.append(cell.active_disease_id)


func is_initialized() -> bool:
	return _grid != null


func is_carrying_disease() -> bool:
	return not _carried_diseases.is_empty()


func is_equipment_clean(item: CleaningItem) -> bool:
	return _clean_equipment.has(item)


func is_cleaning_set_complete() -> bool:
	return _clean_equipment.size() == CleaningItem.size()


func get_pickup_protection_turns() -> int:
	return _pickup_protection_turns


func complete_equipment_cleaning(item: CleaningItem) -> bool:
	if _grid == null or _committing_action or _publishing_action or has_pending_actions():
		return false
	if not is_carrying_disease() or not CleaningItem.values().has(item) or is_equipment_clean(item):
		return false
	_clean_equipment[item] = true
	if is_cleaning_set_complete():
		_carried_diseases.clear()
		last_carriage_summary = ""
		_pickup_protection_turns = CLEANING_PROTECTION_TURNS
	# Cleaning changes state that a completed field action would restore.
	if not _completed.is_empty():
		_completed.clear()
		action_queue_changed.emit()
	return true


func get_max_actions() -> int:
	return _max_actions


func get_actions_remaining() -> int:
	return _actions_remaining


func validate_max_actions(n: int) -> PackedStringArray:
	var errors := PackedStringArray()
	if n <= 0:
		errors.append("Maximum actions must be positive.")
	return errors


func try_set_max_actions(n: int) -> bool:
	var errors: PackedStringArray = validate_max_actions(n)
	if not errors.is_empty():
		last_error = errors[0]
		return false
	_max_actions = n
	# Clamp remaining to new maximum
	_actions_remaining = mini(_actions_remaining, _max_actions)
	last_error = ""
	max_actions_changed.emit(_max_actions)
	actions_remaining_changed.emit(_actions_remaining, _max_actions)
	return true


func adjust_actions_remaining(delta: int) -> void:
	var old_value: int = _actions_remaining
	_actions_remaining += clampi(delta, -_actions_remaining, _max_actions - _actions_remaining)
	if _actions_remaining != old_value:
		actions_remaining_changed.emit(_actions_remaining, _max_actions)


func reset_actions_remaining() -> void:
	var old_value: int = _actions_remaining
	_actions_remaining = _max_actions
	if _actions_remaining != old_value:
		actions_remaining_changed.emit(_actions_remaining, _max_actions)


func validate_action_progression() -> PackedStringArray:
	var errors := PackedStringArray()
	if extra_actions < 0:
		errors.append("Extra Actions must be nonnegative.")
	if growth_interval < 1:
		errors.append("Growth Interval must be positive.")
	if action_cap_enabled and action_cap < DEFAULT_MAX_ACTIONS:
		errors.append("Action Cap must be at least %d." % DEFAULT_MAX_ACTIONS)
	return errors


## Capture the Inspector settings as a unit and refill the Day 1 budget.
## Return a field-specific message when the previous valid settings are used.
func start_action_budget() -> String:
	var configuration_error: String = _capture_action_progression()
	refill_action_budget(0)
	last_error = configuration_error
	return configuration_error


func _capture_action_progression() -> String:
	var errors: PackedStringArray = validate_action_progression()
	if not errors.is_empty():
		return "\n".join(errors)
	_session_extra_actions = extra_actions
	_session_growth_interval = growth_interval
	_session_action_cap_enabled = action_cap_enabled
	_session_action_cap = action_cap
	return ""


func refill_action_budget(elapsed_days: int) -> void:
	var previous_maximum: int = _max_actions
	var previous_remaining: int = _actions_remaining
	_max_actions = _allowance_for_elapsed_days(elapsed_days)
	_actions_remaining = _max_actions
	if _max_actions != previous_maximum:
		max_actions_changed.emit(_max_actions)
	if _max_actions != previous_maximum or _actions_remaining != previous_remaining:
		actions_remaining_changed.emit(_actions_remaining, _max_actions)


func _allowance_for_elapsed_days(elapsed_days: int) -> int:
	if _session_extra_actions == 0:
		return DEFAULT_MAX_ACTIONS
	var limit: int = _session_action_cap if _session_action_cap_enabled else MAX_ACTION_ALLOWANCE
	@warning_ignore("integer_division")
	var growth_steps: int = elapsed_days / _session_growth_interval
	@warning_ignore("integer_division")
	var steps_to_limit: int = (limit - DEFAULT_MAX_ACTIONS) / _session_extra_actions
	if growth_steps > steps_to_limit:
		return limit
	return DEFAULT_MAX_ACTIONS + growth_steps * _session_extra_actions


func initialize_field() -> bool:
	last_error = ""
	if crop_database == null or terrain_database == null:
		return _fail("Assign both crop_database and terrain_database.")
	if initial_soil == null or initial_abiotic == null:
		return _fail("Assign initial_soil and initial_abiotic.")
	if field_size.x < 1 or field_size.y < 1 or terrain_bands.is_empty():
		return _fail("Field dimensions must be positive and terrain_bands nonempty.")
	var errors: PackedStringArray = crop_database.validate()
	errors.append_array(terrain_database.validate())
	errors.append_array(initial_soil.validate())
	errors.append_array(initial_abiotic.validate())
	if not errors.is_empty():
		return _fail("\n".join(errors))
	for terrain_type: SimulationEnums.TerrainType in terrain_bands:
		if not terrain_database.has_terrain(terrain_type):
			return _fail("A terrain band has no registered terrain definition.")
	var candidate: FieldGridState = FieldGridState.new()
	if not candidate.initialize(field_size.x, field_size.y, initial_abiotic):
		return _fail("Could not initialize the field grid.")
	for y: int in range(field_size.y):
		for x: int in range(field_size.x):
			var band: int = mini(
				floori(float(x) * float(terrain_bands.size()) / float(field_size.x)),
				terrain_bands.size() - 1
			)
			var cell: FieldCellState = candidate.get_cell(Vector2i(x, y))
			cell.terrain_type = terrain_bands[band]
			var terrain: TerrainData = terrain_database.get_terrain(cell.terrain_type)
			if terrain.is_plantable:
				cell.soil = initial_soil.copy()
	errors = FieldGridQueries.validate_terrain_assignments(
		candidate, crop_database, terrain_database
	)
	if not errors.is_empty():
		return _fail("\n".join(errors))
	_grid = candidate
	_discovered_diseases.clear()
	_actions.clear()
	_completed.clear()
	_carried_diseases.clear()
	_clean_equipment.clear()
	_pickup_protection_turns = 0
	_pending_carriage_infections.clear()
	_carriage_rng.seed = DISEASE_CARRIAGE_SEED
	last_carriage_summary = ""
	last_turn_introduction = null
	_revisions.clear()
	_current_turn_index = 0
	var configuration_error: String = _capture_action_progression()
	_max_actions = DEFAULT_MAX_ACTIONS
	_actions_remaining = _max_actions
	_observe_committed_diseases()
	discoveries_changed.emit()
	action_queue_changed.emit()
	field_initialized.emit()
	last_error = configuration_error
	return true  # gdlint: ignore=max-returns


func try_plant(coordinates: Vector2i, crop_type: SimulationEnums.CropType) -> bool:
	var reason: String = _planting_error(coordinates, crop_type)
	if not reason.is_empty():
		last_error = reason
		planting_rejected.emit(coordinates, reason)
		return false
	var cell: FieldCellState = _grid.get_cell(coordinates)
	cell.has_crop = true
	cell.crop_type = crop_type
	cell.reset_crop_state()
	last_error = ""
	_emit_cell_changed(coordinates)
	return true


## One discrete healthy-growth step. Validate before mutation to avoid partial turns.
## Batch rendering is triggered by TurnController after completion.
func advance_growth() -> bool:
	if has_pending_actions():
		return _fail("Wait for the farmer to finish queued actions before advancing time.")
	if _grid == null:
		return _fail("Initialize the field before advancing turns.")
	var candidate: FieldGridState = _grid.copy()
	var reason: String = _stage_growth(candidate)
	if not reason.is_empty():
		return _fail(reason)
	var invalidated: bool = _invalidate_bulk_edit(_grid, candidate)
	_grid = candidate
	last_error = ""
	if invalidated:
		action_queue_changed.emit()
	return true


func _stage_growth(candidate: FieldGridState) -> String:
	var errors: PackedStringArray = FieldGridQueries.validate_terrain_assignments(
		candidate, crop_database, terrain_database
	)
	if not errors.is_empty():
		return "\n".join(errors)
	var has_treatments: bool = (
		treatment_controller != null
		and treatment_controller.treatment_state != null
		and treatment_controller.treatment_config != null
	)
	for y: int in range(candidate.height):
		for x: int in range(candidate.width):
			var cell: FieldCellState = candidate.get_cell(Vector2i(x, y))
			if not cell.has_crop:
				continue
			var crop: CropData = crop_database.get_crop(cell.crop_type)
			var vitality_loss_mult: float = 1.0
			if has_treatments:
				var mods: TreatmentModifiers = TreatmentResolver.resolve(
					cell.coordinates,
					treatment_controller.treatment_state,
					treatment_controller.treatment_config
				)
				vitality_loss_mult = mods.vitality_loss_mult
			var result: CropGrowthModel.Result = CropGrowthModel.evaluate(
				cell, crop, vitality_loss_mult
			)
			if not result.errors.is_empty():
				return "\n".join(result.errors)
			cell.growth_elapsed_ticks = result.growth_elapsed_ticks
			cell.growth_remainder = result.growth_remainder
			cell.vitality = result.vitality
			cell.yield_quality_loss = result.yield_quality_loss
	return "\n".join(candidate.validate())


## State clearing only, without harvesting/reward mechanics.
func clear_crop(coordinates: Vector2i) -> bool:
	if _grid == null:
		return _fail("Initialize the field before clearing crops.")
	var cell: FieldCellState = _grid.get_cell(coordinates)
	if cell == null:
		return _fail("Choose a tile inside the field.")
	var before: FieldCellState = cell.copy()
	cell.has_crop = false
	cell.reset_crop_state()
	_pending_carriage_infections.erase(coordinates)
	last_error = ""
	_emit_cell_changed(coordinates, _crop_values(before) != _crop_values(cell))
	return true


## Player-facing roguing rejects empty targets; clear_crop remains idempotent.
func remove_crop(coordinates: Vector2i) -> bool:
	if _grid == null:
		return _fail("Initialize the field before removing crops.")
	var cell: FieldCellState = _grid.get_cell(coordinates)
	if cell == null or not cell.has_crop:
		return _fail("Choose a tile containing a crop to remove.")
	return clear_crop(coordinates)


## Atomic payload move. Soil, terrain and coordinates belong to the location.
## Actions do not advance the clock or alter any crop/disease fractions.
func transfer_crop(source: Vector2i, destination: Vector2i) -> bool:
	if _grid == null:
		return _fail("Initialize the field before moving crops.")
	if source == destination:
		return _fail("Choose a different destination tile.")
	var origin: FieldCellState = _grid.get_cell(source)
	if origin == null or not origin.has_crop:
		return _fail("Choose a source tile containing a crop.")
	var reason: String = _planting_error(destination, origin.crop_type)
	if not reason.is_empty():
		return _fail(reason)
	var candidate: FieldGridState = _grid.copy()
	var target: FieldCellState = candidate.get_cell(destination)
	var moved: FieldCellState = origin.copy()
	moved.coordinates = destination
	moved.terrain_type = target.terrain_type
	moved.soil = target.soil
	if not candidate.set_cell(moved):
		return _fail("The source crop state is invalid; transfer was cancelled.")
	var cleared: FieldCellState = candidate.get_cell(source)
	cleared.has_crop = false
	cleared.reset_crop_state()
	var errors: PackedStringArray = FieldGridQueries.validate_terrain_assignments(
		candidate, crop_database, terrain_database
	)
	if not errors.is_empty():
		return _fail("\n".join(errors))
	_grid = candidate
	if _pending_carriage_infections.has(source):
		_pending_carriage_infections[destination] = _pending_carriage_infections[source]
		_pending_carriage_infections.erase(source)
	last_error = ""
	# Both cells are already committed before any observer receives a signal.
	_emit_cell_changed(source)
	_emit_cell_changed(destination)
	return true  # gdlint: ignore=max-returns


## Logic-only bridge; no authoritative grid escapes to Presentation.
func process_simulation(simulation: SimulationController, diseases: DiseaseDatabase) -> bool:
	simulation.crop_database = crop_database
	var before: FieldGridState = (
		_grid.copy() if _grid != null and not _completed.is_empty() else null
	)
	if not simulation.process_turn(_grid, diseases):
		return false
	if before != null and _invalidate_bulk_edit(before, _grid):
		action_queue_changed.emit()
	return true


## Transaction boundary: no growth or epidemic state survives a failed turn.
func advance_simulated_turn(
	simulation: SimulationController,
	diseases: DiseaseDatabase,
	weather: WeatherManager = null,
	turn_index: int = 0,
	activation: DiseaseActivationController = null,
	allow_introduction: bool = true
) -> bool:
	last_turn_introduction = null
	if has_pending_actions():
		return _fail("Wait for the farmer to finish queued actions before advancing time.")
	if simulation == null:
		return _fail("Assign a simulation controller.")
	_current_turn_index = turn_index
	simulation.crop_database = crop_database
	# Enable treatment modifiers in the simulation if treatments are configured.
	if treatment_controller != null:
		simulation.treatment_state = treatment_controller.treatment_state
		simulation.treatment_config = treatment_controller.treatment_config
	else:
		simulation.treatment_state = null
		simulation.treatment_config = null
	var errors: PackedStringArray = simulation.validate_turn(_grid, diseases)
	if not errors.is_empty():
		return _fail("\n".join(errors))
	var before: FieldGridState = _grid
	var candidate: FieldGridState = _grid.copy()
	var rng_before: int = simulation.rng.state
	var jump_turn_before: int = simulation.jump_turn_index
	var caps_before: Vector3i = Vector3i(
		simulation.weather_cap_count, simulation.beta_cap_count, simulation.hazard_cap_count
	)
	var reason: String = ""
	if weather != null and not weather.apply_to_grid(candidate, turn_index):
		reason = weather.last_error
	if reason.is_empty():
		reason = _stage_growth(candidate)
	if reason.is_empty() and not simulation.process_turn(candidate, diseases):
		reason = simulation.last_error
	if reason.is_empty():
		for coordinates: Vector2i in _pending_carriage_infections:
			var exposed: FieldCellState = candidate.get_cell(coordinates)
			var disease: DiseaseData = diseases.get_disease(
				_pending_carriage_infections[coordinates]
			)
			if DiseaseActivationController.is_eligible(exposed, disease):
				_initialize_infection(exposed, disease, simulation)
	var proposal: DiseaseActivationController.Result
	if reason.is_empty() and activation != null:
		proposal = activation.evaluate(
			candidate,
			diseases,
			turn_index + 1,
			simulation.active_disease_filter,
			allow_introduction
		)
		reason = "\n".join(proposal.errors)
		if reason.is_empty() and proposal.request != null:
			reason = _stage_infection(
				candidate,
				proposal.request.coordinates,
				proposal.request.disease_id,
				diseases,
				simulation
			)
	if reason.is_empty():
		reason = "\n".join(simulation.validate_turn(candidate, diseases))
	if not reason.is_empty():
		simulation.rng.state = rng_before
		simulation.jump_turn_index = jump_turn_before
		simulation.weather_cap_count = caps_before.x
		simulation.beta_cap_count = caps_before.y
		simulation.hazard_cap_count = caps_before.z
		return _fail(reason)
	_grid = candidate
	_completed.clear()
	_pending_carriage_infections.clear()
	_pickup_protection_turns = maxi(0, _pickup_protection_turns - 1)
	if treatment_controller != null:
		treatment_controller.advance_turn(turn_index + 1)
	if proposal != null:
		activation.commit_state(proposal.next_state)
		last_turn_introduction = proposal.request
		if proposal.request != null:
			var coordinates: Vector2i = proposal.request.coordinates
			_revisions[coordinates] = _revisions.get(coordinates, 0) + 1
	last_error = ""
	if weather != null:
		weather.report_committed_moisture(before, _grid, turn_index + 1)
	var previous_count: int = _discovered_diseases.size()
	_observe_committed_diseases()
	if previous_count != _discovered_diseases.size():
		discoveries_changed.emit()
	return true


## Debug action; never changes growth, soil, or turn count.
func seed_infection(
	coordinates: Vector2i,
	disease_id: SimulationEnums.DiseaseId,
	diseases: DiseaseDatabase,
	simulation: SimulationController
) -> bool:
	if _grid == null or diseases == null or simulation == null:
		return _fail("Initialize the field and assign simulation/catalog first.")
	var candidate: FieldGridState = _grid.copy()
	var reason: String = _stage_infection(candidate, coordinates, disease_id, diseases, simulation)
	if not reason.is_empty():
		return _fail(reason)
	_grid = candidate
	var disease: DiseaseData = diseases.get_disease(disease_id)
	var disease_name: String = disease.display_name if disease != null else str(disease_id)
	print("Patient zero seeded: %s at %s." % [disease_name, coordinates])
	last_error = ""
	var previous_count: int = _discovered_diseases.size()
	_record_disease(_grid.get_cell(coordinates))
	if previous_count != _discovered_diseases.size():
		discoveries_changed.emit()
	_emit_cell_changed(coordinates)
	return true


## Shared by manual debug seeding and automatic staged game introductions.
func _stage_infection(
	candidate: FieldGridState,
	coordinates: Vector2i,
	disease_id: SimulationEnums.DiseaseId,
	diseases: DiseaseDatabase,
	simulation: SimulationController
) -> String:
	var disease: DiseaseData = diseases.get_disease(disease_id)
	var seeded: FieldCellState = candidate.get_cell(coordinates)
	if not DiseaseActivationController.is_eligible(seeded, disease):
		return "Choose a clean, fully susceptible compatible crop with a registered disease."
	_initialize_infection(seeded, disease, simulation)
	simulation.crop_database = crop_database
	return "\n".join(simulation.validate_turn(candidate, diseases))


func _initialize_infection(
	seeded: FieldCellState, disease: DiseaseData, simulation: SimulationController
) -> void:
	seeded.has_active_disease = true
	seeded.active_disease_id = disease.disease_id
	seeded.sir_state = SimulationEnums.SIRState.I
	seeded.removed_outcome = SimulationEnums.RemovedOutcome.NONE
	var algorithm: int = (
		disease.default_algorithm
		if simulation.algorithm_override == -1
		else simulation.algorithm_override
	)
	seeded.infected_fraction = (
		1.0 if algorithm == SimulationEnums.SimulationAlgorithm.STOCHASTIC_CA_SIR else 0.2
	)
	seeded.susceptible_fraction = 1.0 - seeded.infected_fraction


## Empty tiles do not participate in the crop-loss condition.
func has_lost_all_crops() -> bool:
	if _grid == null:
		return false
	var has_dead_crop: bool = false
	for y: int in range(_grid.height):
		for x: int in range(_grid.width):
			var cell: FieldCellState = _grid.get_cell(Vector2i(x, y))
			if not cell.has_crop:
				continue
			if 1.0 - cell.dead_fraction > FieldCellState.FRACTION_SUM_TOLERANCE:
				return false
			has_dead_crop = true
	return has_dead_crop


func get_grid_snapshot() -> FieldGridState:
	if _grid == null:
		return null
	return _grid.copy()


func _planting_error(coordinates: Vector2i, crop_type: SimulationEnums.CropType) -> String:
	if _grid == null:
		return "The field is not initialized."
	if crop_database == null or terrain_database == null:
		return "Catalog configuration is missing."
	var cell: FieldCellState = _grid.get_cell(coordinates)
	if cell == null:
		return "Choose a tile inside the field."
	if cell.has_fence:
		return "This tile is fenced."
	if cell.has_crop:
		return "This tile already contains a crop."
	var crop: CropData = crop_database.get_crop(crop_type)
	if crop == null:
		return "The selected crop is not registered."
	var terrain: TerrainData = terrain_database.get_terrain(cell.terrain_type)
	if terrain == null:
		return "This terrain is not registered."
	if not terrain.is_plantable:
		return "%s cannot be planted." % terrain.display_name
	if not terrain.allowed_crops.has(crop_type):
		return "%s cannot grow on %s." % [crop.display_name, terrain.display_name]
	if not FieldGridQueries.can_plant(
		_grid, coordinates, crop_type, crop_database, terrain_database
	):
		return "The tile or crop configuration is invalid; check soil and catalog values."
	return ""  # gdlint: ignore=max-returns


func _fail(message: String) -> bool:
	last_error = message
	return false


func _emit_cell_changed(coordinates: Vector2i, changed: bool = true) -> void:
	_revisions[coordinates] = _revisions.get(coordinates, 0) + 1
	if _committing_action:
		_committed_cells.append(coordinates)
		return
	var had_history: bool = not _completed.is_empty()
	if changed:
		for entry: CompletedAction in _completed:
			if entry.exposure_before.has(coordinates):
				_completed.clear()
				break
			for cell: FieldCellState in entry.cells:
				if cell.coordinates == coordinates:
					_completed.clear()
					break
			if _completed.is_empty():
				break
	cell_changed.emit(coordinates)
	if had_history and _completed.is_empty():
		action_queue_changed.emit()


## Growth and the simulation bridge only edit these crop fields.
func _crop_values(cell: FieldCellState) -> Array:
	return [
		cell.has_crop,
		cell.crop_type,
		cell.growth_elapsed_ticks,
		cell.growth_remainder,
		cell.vitality,
		cell.yield_quality_loss,
		cell.sir_state,
		cell.removed_outcome,
		cell.has_active_disease,
		cell.active_disease_id,
		cell.susceptible_fraction,
		cell.exposed_fraction,
		cell.infected_fraction,
		cell.recovered_immune_fraction,
		cell.dead_fraction,
	]


func _invalidate_bulk_edit(before: FieldGridState, after: FieldGridState) -> bool:
	for entry: CompletedAction in _completed:
		for cell: FieldCellState in entry.cells:
			var plot: Vector2i = cell.coordinates
			if _crop_values(before.get_cell(plot)) != _crop_values(after.get_cell(plot)):
				_completed.clear()
				return true
	return false


func _on_shared_state_edited() -> void:
	if _history_conflicts():
		_completed.clear()
		action_queue_changed.emit()


func _history_conflicts() -> bool:
	var check_treatment: bool = true
	var check_harvest: bool = true
	for index: int in range(_completed.size() - 1, -1, -1):
		var entry: CompletedAction = _completed[index]
		if check_treatment and entry.treatment_after != null:
			check_treatment = false
			if (
				treatment_controller != entry.treatment_owner
				or treatment_controller.treatment_state == null
			):
				return true
			var live: TreatmentState = treatment_controller.treatment_state
			if (
				treatment_controller.resource_budget != entry.resources_after
				or live.to_dict() != entry.treatment_after.to_dict()
				or live.events != entry.treatment_after.events
			):
				return true
		if check_harvest and not entry.harvest_after.is_empty():
			check_harvest = false
			if (
				game_state_manager != entry.harvest_owner
				or game_state_manager.capture_harvest_totals() != entry.harvest_after
			):
				return true
	return false


func can_undo_action() -> bool:
	if game_state_manager != null and not game_state_manager.is_playing():
		return false
	return (
		has_pending_actions()
		or (
			not _completed.is_empty()
			and _actions_remaining < _max_actions
			and not _history_conflicts()
			and _can_restore_item(_completed.back())
		)
	)


func _can_restore_item(entry: CompletedAction) -> bool:
	return (
		entry.consumed_item.is_empty()
		or (
			shop_controller != null
			and shop_controller.owned_quantity(entry.consumed_item) < ShopController.MAX_AMOUNT
		)
	)


func undo_action() -> bool:
	if _publishing_action or _committing_action:
		return false
	if game_state_manager != null and not game_state_manager.is_playing():
		return _fail("Undo is only available during active play.")
	if has_pending_actions():
		_actions.pop_back()
		last_error = ""
		action_queue_changed.emit()
		return true
	if _history_conflicts():
		_completed.clear()
		last_error = "Completed actions conflict with newer changes."
		action_queue_changed.emit()
		return false
	if _completed.is_empty():
		return _fail("There is no field action to undo.")
	if _actions_remaining >= _max_actions:
		return _fail("There is no room to refund an action point.")
	var entry: CompletedAction = _completed.back()
	if not _can_restore_item(entry):
		return _fail("The Tools Bag has no room to restore the used item.")
	if not entry.cells.is_empty():
		var candidate: FieldGridState = _grid.copy()
		for cell: FieldCellState in entry.cells:
			if not candidate.set_cell(cell.copy()):
				return _fail("Undo could not restore a plot.")
		var errors: PackedStringArray = FieldGridQueries.validate_terrain_assignments(
			candidate, crop_database, terrain_database
		)
		if not errors.is_empty():
			return _fail("\n".join(errors))
		_grid = candidate
	for cell: FieldCellState in entry.cells:
		var plot: Vector2i = cell.coordinates
		_revisions[plot] = _revisions.get(plot, 0) + 1
	if entry.treatment_before != null:
		treatment_controller.restore_treatment(entry.treatment_before, entry.resources_before)
	if not entry.harvest_before.is_empty():
		game_state_manager.restore_harvest_totals(entry.harvest_before)
	_carried_diseases = entry.carried_before
	_clean_equipment = entry.clean_equipment_before
	_carriage_rng.state = entry.carriage_rng_before
	last_carriage_summary = entry.carriage_summary_before
	for plot: Vector2i in entry.exposure_before:
		var disease: Variant = entry.exposure_before[plot]
		if disease == null:
			_pending_carriage_infections.erase(plot)
		else:
			_pending_carriage_infections[plot] = disease
	if not entry.consumed_item.is_empty():
		shop_controller.restore_unit(entry.consumed_item)
	_completed.pop_back()
	_actions_remaining += 1
	last_error = ""
	_publishing_action = true
	for cell: FieldCellState in entry.cells:
		cell_changed.emit(cell.coordinates)
	if entry.treatment_before != null:
		treatment_reversed.emit()
	if not entry.harvest_before.is_empty():
		game_state_manager.publish_harvest(game_state_manager.current_state)
	actions_remaining_changed.emit(_actions_remaining, _max_actions)
	action_queue_changed.emit()
	_publishing_action = false
	return true  # gdlint: ignore=max-returns


func has_pending_actions() -> bool:
	return not _actions.is_empty()


## Counts only treatment-type actions currently queued (for the per-turn cap).
func count_queued_treatments() -> int:
	var count: int = 0
	for action: FieldAction in _actions:
		match action.kind:
			FUNGICIDE, BACTERICIDE, PROTECTANT, ENHANCER, INSECTICIDE:
				count += 1
	return count


func get_current_action() -> FieldAction:
	return null if _actions.is_empty() else _actions[0].copy()


func get_queued_coordinates() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for action: FieldAction in _actions:
		result.append(action.target)
		if action.kind == SimulationEnums.FieldActionKind.MOVE_CROP:
			result.append(action.source)
	return result


## Shared read-only validation for indicators, enqueue and arrival.
func action_error(action: FieldAction, check_reservations: bool = true) -> String:
	if action == null or _grid == null:
		return "Initialize the field before selecting an action."
	if _actions_remaining <= 0:
		return "Insufficient actions remaining."
	if check_reservations and _actions.size() >= _actions_remaining:
		return "All remaining actions are already queued."
	if shop_controller != null:
		var item: ShopItemData = shop_controller.item_for_action(action.kind)
		if item != null:
			var available: int = shop_controller.owned_quantity(item.item_id)
			if check_reservations:
				for queued: FieldAction in _actions:
					if queued.kind == action.kind:
						available -= 1
			if available <= 0:
				return "No %s available in the Tools Bag." % item.display_name
	var cell: FieldCellState = _grid.get_cell(action.target)
	if cell == null:
		return "Choose a tile inside the field."
	if check_reservations:
		var reserved: Array[Vector2i] = get_queued_coordinates()
		if (
			reserved.has(action.target)
			or (
				action.kind == SimulationEnums.FieldActionKind.MOVE_CROP
				and reserved.has(action.source)
			)
		):
			return "This plot already has a queued action."
	match action.kind:
		SimulationEnums.FieldActionKind.REMOVE_CROP:
			return "Choose a crop to remove." if not cell.has_crop else ""
		SimulationEnums.FieldActionKind.DIG_GRASS:
			if (
				cell.has_fence
				or cell.has_crop
				or cell.terrain_type != SimulationEnums.TerrainType.GRASS
			):
				return "Hoe requires empty grass."
			if initial_soil == null or not initial_soil.validate().is_empty():
				return "Configure valid initial soil before digging."
			return _conversion_catalog_error(SimulationEnums.TerrainType.DRY_SOIL)
		SimulationEnums.FieldActionKind.MAKE_PADDY:
			if cell.has_crop or cell.terrain_type != SimulationEnums.TerrainType.DRY_SOIL:
				return "Water Bucket requires empty dry soil. Dig grass first."
			return _conversion_catalog_error(SimulationEnums.TerrainType.PADDY_MUD)
		SimulationEnums.FieldActionKind.PLANT:
			return _planting_error(action.target, action.crop_type)
		SimulationEnums.FieldActionKind.MOVE_CROP:
			var origin: FieldCellState = _grid.get_cell(action.source)
			if origin == null or not origin.has_crop or action.source == action.target:
				return "Choose a crop and a different compatible empty plot."
			return _planting_error(action.target, origin.crop_type)
		SimulationEnums.FieldActionKind.HARVEST:
			return (
				"Choose a mature crop."
				if not cell.is_mature(crop_database.get_crop(cell.crop_type))
				else ""
			)
		SimulationEnums.FieldActionKind.WATER_SOIL, SimulationEnums.FieldActionKind.FERTILIZE:
			if cell.soil == null:
				return "Choose a tile with soil."
			var amount: Vector3 = action.additions
			if (
				not amount.is_finite()
				or amount.x < 0.0
				or amount.y < 0.0
				or amount.z < 0.0
				or amount.x > 1.0
				or amount.y > 1.0
				or amount.z > 1.0
			):
				return "Soil additions must be finite and in [0, 1]."
			return ""
		FUNGICIDE, BACTERICIDE, PROTECTANT, ENHANCER, INSECTICIDE:
			if treatment_controller == null:
				return "Treatments are not configured."
			return treatment_controller.action_error(action, _grid)
		SimulationEnums.FieldActionKind.FENCE:
			if cell.has_crop:
				return "Remove or harvest the crop before placing a fence."
			return "This tile is already fenced." if cell.has_fence else ""
		SimulationEnums.FieldActionKind.REMOVE_FENCE:
			return "Choose a fence to remove." if not cell.has_fence else ""
	return "Unknown action."  # gdlint: ignore=max-returns


func _conversion_catalog_error(terrain_type: SimulationEnums.TerrainType) -> String:
	var terrain: TerrainData = (
		terrain_database.get_terrain(terrain_type) if terrain_database != null else null
	)
	return (
		"Conversion requires a valid plantable terrain definition."
		if terrain == null or not terrain.is_plantable or not terrain.validate().is_empty()
		else ""
	)


## Enqueue a copied intent. Reserving coordinates never changes field state.
func enqueue_action(request: FieldAction) -> bool:
	var reason: String = action_error(request)
	if not reason.is_empty():
		return _fail(reason)
	var action: FieldAction = request.copy()
	action.id = _next_action_id
	_next_action_id += 1
	action.source_visited = false
	action.target_revision = _revisions.get(action.target, 0)
	action.source_revision = _revisions.get(action.source, 0)
	_actions.append(action)
	last_error = ""
	action_queue_changed.emit()
	return true


## Presentation reports only a completed stop, never edits a cell.
## Move pickup is a visit, not a destructive removal: commit both ends at delivery.
func arrive_at_action(action_id: int, stop: Vector2i, diseases: DiseaseDatabase = null) -> bool:
	if _publishing_action or _committing_action:
		return false
	if _actions.is_empty() or _actions[0].id != action_id or _actions[0].stop_coordinates() != stop:
		return _fail("Ignored an outdated arrival.")
	var action: FieldAction = _actions[0]
	var reason: String = action_error(action, false)
	if (
		action.target_revision != _revisions.get(action.target, 0)
		or (
			action.kind == SimulationEnums.FieldActionKind.MOVE_CROP
			and action.source_revision != _revisions.get(action.source, 0)
		)
	):
		reason = "The plot changed while the farmer was walking; action cancelled."
	if not reason.is_empty():
		_actions.pop_front()
		last_error = reason
		action_finished.emit(action.id, false, reason)
		action_queue_changed.emit()
		return false
	if action.kind == SimulationEnums.FieldActionKind.MOVE_CROP and not action.source_visited:
		action.source_visited = true
		action_queue_changed.emit()
		return true
	if _history_conflicts():
		_completed.clear()
	var entry: CompletedAction = CompletedAction.new()
	entry.carried_before = _carried_diseases.duplicate()
	entry.clean_equipment_before = _clean_equipment.duplicate()
	entry.carriage_rng_before = _carriage_rng.state
	entry.carriage_summary_before = last_carriage_summary
	var exposure_before: Dictionary[Vector2i, Variant] = {
		action.target: _pending_carriage_infections.get(action.target),
	}
	if action.kind == SimulationEnums.FieldActionKind.MOVE_CROP:
		exposure_before[action.source] = _pending_carriage_infections.get(action.source)
	if TreatmentController.kind_to_treatment_id(action.kind) != &"":
		if treatment_controller != null:
			entry.treatment_owner = treatment_controller
			entry.treatment_before = treatment_controller.treatment_state.copy()
			entry.resources_before = treatment_controller.resource_budget
	else:
		entry.cells.append(_grid.get_cell(action.target).copy())
		if action.kind == SimulationEnums.FieldActionKind.MOVE_CROP:
			entry.cells.append(_grid.get_cell(action.source).copy())
	_committing_action = true
	var success: bool = false
	var harvest: HarvestResult = null
	var contact_coordinates: Vector2i = (
		action.source if action.kind == SimulationEnums.FieldActionKind.MOVE_CROP else action.target
	)
	var contact: FieldCellState = _grid.get_cell(contact_coordinates)
	var pickup: DiseaseData = null
	if diseases != null and contact != null and contact.has_crop and contact.has_active_disease:
		pickup = diseases.get_disease(contact.active_disease_id)
	match action.kind:
		SimulationEnums.FieldActionKind.REMOVE_CROP:
			success = remove_crop(action.target)
		SimulationEnums.FieldActionKind.DIG_GRASS, SimulationEnums.FieldActionKind.MAKE_PADDY:
			success = _convert_terrain(action)
		SimulationEnums.FieldActionKind.PLANT:
			success = try_plant(action.target, action.crop_type)
		SimulationEnums.FieldActionKind.MOVE_CROP:
			success = transfer_crop(action.source, action.target)
		SimulationEnums.FieldActionKind.HARVEST:
			harvest = harvest_crop(action.target)
			success = harvest.success
		SimulationEnums.FieldActionKind.WATER_SOIL, SimulationEnums.FieldActionKind.FERTILIZE:
			success = apply_soil_additions(action.target, action.additions)
		FUNGICIDE, BACTERICIDE, PROTECTANT, ENHANCER, INSECTICIDE:
			if treatment_controller != null:
				success = treatment_controller.commit_treatment(
					action, _grid, _current_turn_index, false
				)
				last_error = treatment_controller.last_error
			else:
				success = _fail("Treatments are not configured.")
		SimulationEnums.FieldActionKind.FENCE:
			success = _apply_fence(action)
		SimulationEnums.FieldActionKind.REMOVE_FENCE:
			success = _remove_fence(action)
	_committing_action = false
	_actions.pop_front()
	var previous_state: GameStateManager.State
	if success:
		if shop_controller != null:
			var item: ShopItemData = shop_controller.item_for_action(action.kind)
			if item != null:
				shop_controller.consume_unit(item.item_id)
				entry.consumed_item = item.item_id
		last_carriage_summary = ""
		if diseases != null:
			_resolve_disease_carriage(action.target, contact_coordinates, pickup, diseases)
		for plot: Vector2i in exposure_before:
			if exposure_before[plot] != _pending_carriage_infections.get(plot):
				entry.exposure_before[plot] = exposure_before[plot]
		_actions_remaining -= 1
		if entry.treatment_before != null:
			entry.treatment_after = treatment_controller.treatment_state.copy()
			entry.resources_after = treatment_controller.resource_budget
		if harvest != null and game_state_manager != null and game_state_manager.is_playing():
			previous_state = game_state_manager.current_state
			entry.harvest_owner = game_state_manager
			entry.harvest_before = game_state_manager.capture_harvest_totals()
			game_state_manager.commit_harvest(harvest)
			entry.harvest_after = game_state_manager.capture_harvest_totals()
		_completed.append(entry)
	var changed_cells: Array[Vector2i] = _committed_cells
	_committed_cells = []
	_publishing_action = true
	for plot: Vector2i in changed_cells:
		cell_changed.emit(plot)
	if success:
		actions_remaining_changed.emit(_actions_remaining, _max_actions)
	if not entry.harvest_before.is_empty():
		game_state_manager.publish_harvest(previous_state)
	action_finished.emit(action.id, success, last_error)
	if harvest != null:
		queued_harvest_completed.emit(harvest)
	action_queue_changed.emit()
	_publishing_action = false
	return success


func _resolve_disease_carriage(
	target: Vector2i, contact: Vector2i, pickup: DiseaseData, diseases: DiseaseDatabase
) -> void:
	if (
		pickup != null
		and _pickup_protection_turns == 0
		and _carriage_rng.randf() < DISEASE_PICKUP_CHANCE
	):
		if is_cleaning_set_complete():
			_clean_equipment.clear()
		var pickup_record: DiseaseActivationRequest = DiseaseActivationRequest.new()
		pickup_record.disease_id = pickup.disease_id
		pickup_record.coordinates = contact
		_carried_diseases[pickup.target_crop] = pickup_record
		last_carriage_summary = "Farmer picked up %s." % pickup.display_name

	var cell: FieldCellState = _grid.get_cell(target)
	if cell == null or not cell.has_crop or _pending_carriage_infections.has(target):
		return
	var carried: DiseaseActivationRequest = _carried_diseases.get(cell.crop_type)
	if carried == null or carried.coordinates == target:
		return
	var disease: DiseaseData = diseases.get_disease(carried.disease_id)
	if not DiseaseActivationController.is_eligible(cell, disease):
		return
	if _carriage_rng.randf() >= DISEASE_TRANSMISSION_CHANCE:
		return
	_pending_carriage_infections[target] = carried.disease_id
	last_carriage_summary = "Crop exposed to %s. Infection starts next turn." % disease.display_name


func cancel_actions() -> void:
	_actions.clear()
	action_queue_changed.emit()


func _convert_terrain(action: FieldAction) -> bool:
	var candidate: FieldGridState = _grid.copy()
	var cell: FieldCellState = candidate.get_cell(action.target)
	if action.kind == SimulationEnums.FieldActionKind.DIG_GRASS:
		cell.terrain_type = SimulationEnums.TerrainType.DRY_SOIL
		cell.soil = initial_soil.copy()
	else:
		cell.terrain_type = SimulationEnums.TerrainType.PADDY_MUD
	var errors: PackedStringArray = FieldGridQueries.validate_terrain_assignments(
		candidate, crop_database, terrain_database
	)
	if not errors.is_empty():
		return _fail("\n".join(errors))
	_grid = candidate
	last_error = ""
	_emit_cell_changed(action.target)
	return true


## Fencing is an atomic, time-free commit. The cell becomes grass with no soil and
## any crop/disease is cleared. Built on the same copy–validate–commit pattern.
func _apply_fence(action: FieldAction) -> bool:
	var candidate: FieldGridState = _grid.copy()
	var cell: FieldCellState = candidate.get_cell(action.target)
	cell.has_crop = false
	cell.reset_crop_state()
	cell.terrain_type = SimulationEnums.TerrainType.GRASS
	cell.soil = null
	cell.has_fence = true
	var errors: PackedStringArray = FieldGridQueries.validate_terrain_assignments(
		candidate, crop_database, terrain_database
	)
	if not errors.is_empty():
		return _fail("\n".join(errors))
	_grid = candidate
	last_error = ""
	_emit_cell_changed(action.target)
	return true


## Destroying a fence leaves grass with null soil. The tile can then be dug.
func _remove_fence(action: FieldAction) -> bool:
	var candidate: FieldGridState = _grid.copy()
	var cell: FieldCellState = candidate.get_cell(action.target)
	cell.has_fence = false
	var errors: PackedStringArray = FieldGridQueries.validate_terrain_assignments(
		candidate, crop_database, terrain_database
	)
	if not errors.is_empty():
		return _fail("\n".join(errors))
	_grid = candidate
	last_error = ""
	_emit_cell_changed(action.target)
	return true


## Mature-only collection. Commit the clearing before observers receive a signal.
func harvest_crop(coordinates: Vector2i) -> HarvestResult:
	var result: HarvestResult = HarvestResult.new()
	result.coordinates = coordinates
	if _grid == null or crop_database == null or terrain_database == null:
		result.reason = "Initialize the field before harvesting."
	else:
		var cell: FieldCellState = _grid.get_cell(coordinates)
		if cell == null or not cell.has_crop:
			result.reason = "Choose a crop to harvest."
		else:
			var crop: CropData = crop_database.get_crop(cell.crop_type)
			if crop == null or not cell.is_mature(crop):
				result.reason = "This crop is not mature yet."
			else:
				var errors: PackedStringArray = FieldGridQueries.validate_terrain_assignments(
					_grid, crop_database, terrain_database
				)
				if not errors.is_empty():
					result.reason = "\n".join(errors)
				else:
					result.crop_type = cell.crop_type
					result.quality_multiplier = 1.0 - cell.yield_quality_loss
					var scoring: ScoringModel.Result = ScoringModel.evaluate(result, crop)
					result.base_score = scoring.base_score
					result.score = scoring.score
					var candidate: FieldGridState = _grid.copy()
					var cleared: FieldCellState = candidate.get_cell(coordinates)
					cleared.has_crop = false
					cleared.reset_crop_state()
					_grid = candidate
					result.success = true
	last_error = result.reason
	if result.success:
		_pending_carriage_infections.erase(coordinates)
		_emit_cell_changed(coordinates)
	return result


## Atomic local soil edit. Vector components are moisture, nitrogen, potassium.
func apply_soil_additions(coordinates: Vector2i, additions: Vector3) -> bool:
	if _grid == null:
		return _fail("Initialize the field before using soil tools.")
	if (
		not additions.is_finite()
		or additions.x < 0.0
		or additions.y < 0.0
		or additions.z < 0.0
		or additions.x > 1.0
		or additions.y > 1.0
		or additions.z > 1.0
	):
		return _fail("Soil additions must be finite and in [0, 1].")
	var errors: PackedStringArray = FieldGridQueries.validate_terrain_assignments(
		_grid, crop_database, terrain_database
	)
	if not errors.is_empty():
		return _fail("\n".join(errors))
	var cell: FieldCellState = _grid.get_cell(coordinates)
	if cell == null or cell.soil == null:
		return _fail("Choose a tile with soil.")
	var candidate: FieldGridState = _grid.copy()
	var soil: SoilState = candidate.get_cell(coordinates).soil
	soil.moisture = minf(1.0, soil.moisture + additions.x)
	soil.nitrogen = minf(1.0, soil.nitrogen + additions.y)
	soil.potassium = minf(1.0, soil.potassium + additions.z)
	if (
		soil.moisture == cell.soil.moisture
		and soil.nitrogen == cell.soil.nitrogen
		and soil.potassium == cell.soil.potassium
	):
		last_error = ""
		return true
	_grid = candidate
	last_error = ""
	_emit_cell_changed(coordinates)
	return true
# gdlint: ignore=max-file-lines
