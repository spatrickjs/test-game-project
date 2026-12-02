class_name BenchmarkRunPreset
extends Resource

@export var model: SimulationEnums.SimulationAlgorithm
@export var warmup_count: int = 10
@export var timed_count: int = 100
@export var warmup_seeds: Array[int] = []
@export var timed_seeds: Array[int] = []


func validate() -> PackedStringArray:
	var errors: PackedStringArray = []
	if not SimulationEnums.SimulationAlgorithm.values().has(model):
		errors.append("Unknown simulation model.")
	if warmup_count < 0 or timed_count < 1:
		errors.append("Warm-up count must be nonnegative and timed count must be positive.")
	if model == SimulationEnums.SimulationAlgorithm.STOCHASTIC_CA_SIR:
		if warmup_seeds.size() != warmup_count or timed_seeds.size() != timed_count:
			errors.append("CA-SIR requires one seed per repetition in each phase.")
	return errors
