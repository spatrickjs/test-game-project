@tool
extends SceneTree
## Run from the headless Godot editor to author the built-in benchmark presets.

const FieldPreset = preload("res://src/data/benchmark/benchmark_field_preset.gd")
const RunPreset = preload("res://src/data/benchmark/benchmark_run_preset.gd")
const DIRECTORY := "res://src/data/benchmark/presets/"


func _initialize() -> void:
	var result: Error = DirAccess.make_dir_recursive_absolute(DIRECTORY)
	if result != OK:
		quit(result)
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 731
	for size: int in [9, 18, 36, 100]:
		for layout: String in ["center", "distributed"]:
			var field := FieldPreset.new()
			field.dimensions = Vector2i(size, size)
			field.planted_plot_count = size * size
			if layout == "center":
				var center: int = floori(size / 2.0)
				field.infection_coordinates.append(Vector2i(center, center))
			else:
				while field.infection_coordinates.size() < roundi(field.planted_plot_count * 0.05):
					var index: int = rng.randi_range(0, field.planted_plot_count - 1)
					var coordinate := Vector2i(index % size, floori(float(index) / size))
					if coordinate not in field.infection_coordinates:
						field.infection_coordinates.append(coordinate)
			result = ResourceSaver.save(field, DIRECTORY.path_join("%d_%s.tres" % [size, layout]))
			if result != OK:
				quit(result)
				return

	for model: int in SimulationEnums.SimulationAlgorithm.values():
		var run := RunPreset.new()
		run.model = model as SimulationEnums.SimulationAlgorithm
		if model == SimulationEnums.SimulationAlgorithm.STOCHASTIC_CA_SIR:
			run.warmup_seeds.assign(range(1000, 1010))
			run.timed_seeds.assign(range(2000, 2100))
		result = ResourceSaver.save(
			run,
			DIRECTORY.path_join(
				"%s.tres" % SimulationEnums.SimulationAlgorithm.find_key(model).to_lower()
			)
		)
		if result != OK:
			quit(result)
			return
	quit()
