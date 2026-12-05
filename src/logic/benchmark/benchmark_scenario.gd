class_name BenchmarkScenario
extends RefCounted

const TERRAINS := preload("res://src/data/databases/terrain_database.tres")
const CROPS := preload("res://src/data/databases/crop_database.tres")
const DISEASES := preload("res://src/data/databases/default_disease_database.tres")

var field: FieldGridState
var run: BenchmarkRunPreset
var controller: SimulationController = SimulationController.new()
var diseases: DiseaseDatabase = DiseaseDatabase.new()
var id: String
var model_name: String
var planted_count: int
var infected_count: int
var last_error: String
var timing_rows: Array[PackedStringArray] = []
var durations: Array[int] = []


static func validate_presets(
	preset: BenchmarkFieldPreset, settings: BenchmarkRunPreset
) -> PackedStringArray:
	var errors: PackedStringArray = settings.validate()
	var size: Vector2i = preset.dimensions
	var capacity: int = size.x * size.y
	if size.x <= 0 or size.y <= 0 or capacity > 2147483647:
		errors.append("Grid dimensions must be positive and fit in a FieldGridState.")
	if preset.planted_plot_count < 0 or preset.planted_plot_count > capacity:
		errors.append("Planted plot count is outside grid capacity.")
	var crop_type: int = SimulationEnums.CropType.get(preset.crop_id, -1)
	var disease_id: int = SimulationEnums.DiseaseId.get(preset.disease_id, -1)
	var crop: CropData = CROPS.get_crop(crop_type as SimulationEnums.CropType)
	var disease: DiseaseData = DISEASES.get_disease(disease_id as SimulationEnums.DiseaseId)
	if crop == null:
		errors.append("Unknown crop ID %s." % preset.crop_id)
	if disease == null:
		errors.append("Unknown disease ID %s." % preset.disease_id)
	elif disease.target_crop != crop_type:
		errors.append(
			"Disease %s is incompatible with crop %s." % [preset.disease_id, preset.crop_id]
		)

	var infections: Dictionary[Vector2i, bool] = {}
	for coordinate: Vector2i in preset.infection_coordinates:
		if coordinate.x < 0 or coordinate.y < 0 or coordinate.x >= size.x or coordinate.y >= size.y:
			errors.append("Infection coordinate %s is outside the grid." % coordinate)
		elif coordinate.y * size.x + coordinate.x >= preset.planted_plot_count:
			errors.append("Infection coordinate %s is on an unplanted plot." % coordinate)
		if infections.has(coordinate):
			errors.append("Duplicate infection coordinate %s." % coordinate)
		infections[coordinate] = true
	return errors


func configure(preset: BenchmarkFieldPreset, settings: BenchmarkRunPreset) -> PackedStringArray:
	var errors: PackedStringArray = validate_presets(preset, settings)
	if not errors.is_empty():
		return errors
	var size: Vector2i = preset.dimensions
	var crop: CropData = CROPS.get_crop(SimulationEnums.CropType[preset.crop_id])
	var disease: DiseaseData = DISEASES.get_disease(SimulationEnums.DiseaseId[preset.disease_id])
	var infections: Dictionary[Vector2i, bool] = {}
	for coordinate: Vector2i in preset.infection_coordinates:
		infections[coordinate] = true
	field = FieldGridState.new()
	if not field.initialize(size.x, size.y, AbioticState.new()):
		return PackedStringArray(["Could not initialize the field."])
	var terrain: SimulationEnums.TerrainType = SimulationEnums.TerrainType.DRY_SOIL
	if crop.crop_type == SimulationEnums.CropType.RICE:
		terrain = SimulationEnums.TerrainType.PADDY_MUD
	for index: int in range(preset.planted_plot_count):
		var coordinate := Vector2i(index % size.x, floori(float(index) / size.x))
		var cell: FieldCellState = field.get_cell(coordinate)
		cell.terrain_type = terrain
		cell.soil = SoilState.new()
		cell.has_crop = true
		cell.crop_type = crop.crop_type
		cell.reset_crop_state()
		if infections.has(coordinate):
			cell.susceptible_fraction = 0.0
			cell.infected_fraction = 1.0
			cell.sir_state = SimulationEnums.SIRState.I
			cell.has_active_disease = true
			cell.active_disease_id = disease.disease_id

	run = settings
	planted_count = preset.planted_plot_count
	infected_count = infections.size()
	model_name = SimulationEnums.SimulationAlgorithm.find_key(run.model)
	var sorted_coordinates: Array[Vector2i] = preset.infection_coordinates.duplicate()
	sorted_coordinates.sort()
	id = (
		JSON
		. stringify(
			[
				model_name,
				size.x,
				size.y,
				planted_count,
				preset.crop_id,
				preset.disease_id,
				sorted_coordinates
			]
		)
		. sha256_text()
	)
	controller.algorithm_override = run.model
	controller.debug_infections = false
	controller.crop_database = CropDatabase.new()
	controller.crop_database.crops = [crop]
	diseases.diseases = [disease]
	errors = FieldGridQueries.validate_terrain_assignments(
		field, controller.crop_database, TERRAINS
	)
	if not errors.is_empty():
		return errors
	return controller.validate_turn(field, diseases)


func collect_timings(run_id: String) -> bool:
	timing_rows.clear()
	durations.clear()
	for repetition: int in range(run.warmup_count):
		if not workload_turn(repetition):
			return false
	for repetition: int in range(run.timed_count):
		var copy: FieldGridState = field.copy()
		var seed_text: String = ""
		if run.model == SimulationEnums.SimulationAlgorithm.STOCHASTIC_CA_SIR:
			controller.rng.seed = run.timed_seeds[repetition]
			seed_text = str(run.timed_seeds[repetition])
		var start: int = Time.get_ticks_usec()
		var successful: bool = controller.process_turn(copy, diseases)
		var elapsed: int = Time.get_ticks_usec() - start
		if not successful:
			last_error = controller.last_error
			return false
		durations.append(elapsed)
		timing_rows.append(
			PackedStringArray(
				[
					run_id,
					id,
					model_name,
					str(field.width),
					str(field.height),
					str(planted_count),
					str(infected_count),
					seed_text,
					str(repetition + 1),
					str(elapsed)
				]
			)
		)
	return true


func workload_turn(repetition: int) -> bool:
	var copy: FieldGridState = field.copy()
	if run.model == SimulationEnums.SimulationAlgorithm.STOCHASTIC_CA_SIR:
		controller.rng.seed = (
			run.timed_seeds[0]
			if run.warmup_seeds.is_empty()
			else (run.warmup_seeds[repetition % run.warmup_seeds.size()])
		)
	var successful: bool = controller.process_turn(copy, diseases)
	last_error = controller.last_error
	return successful


static func statistics(samples: Array[int]) -> Vector2:
	var sorted: Array[int] = samples.duplicate()
	sorted.sort()
	var middle: int = floori(sorted.size() / 2.0)
	var median: float = sorted[middle]
	if sorted.size() % 2 == 0:
		median = (float(sorted[middle - 1]) + median) / 2.0
	return Vector2(median, sorted[ceili(sorted.size() * 0.95) - 1])
