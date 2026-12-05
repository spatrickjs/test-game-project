extends SceneTree

const Benchmark = preload("res://src/presentation/benchmark/mobile_benchmark.gd")

var failures: int = 0


class RejectingController:
	extends SimulationController

	var calls: int = 0
	var reject_at: int = 0

	func process_turn(grid: FieldGridState, diseases: DiseaseDatabase) -> bool:
		calls += 1
		if calls == reject_at:
			last_error = "Deliberate rejection"
			return false
		return super.process_turn(grid, diseases)


func _initialize() -> void:
	var runner := Benchmark.new()
	check(
		runner.selected_fields().size() == 8 and runner.selected_runs().size() == 3,
		"Empty slots select the full matrix"
	)
	var expected: Array[int] = [1, 4, 1, 16, 1, 65, 1, 500]
	var sizes: Array[int] = [9, 9, 18, 18, 36, 36, 100, 100]
	for index: int in range(expected.size()):
		var preset: BenchmarkFieldPreset = runner.selected_fields()[index]
		check(preset.dimensions == Vector2i(sizes[index], sizes[index]), "Default grid dimensions")
		check(preset.infection_coordinates.size() == expected[index], "Default infection count")
		check(
			preset.planted_plot_count == preset.dimensions.x * preset.dimensions.y,
			"Default full planting"
		)
		for settings: BenchmarkRunPreset in runner.selected_runs():
			check(
				BenchmarkScenario.new().configure(preset, settings).is_empty(),
				"Default scenario validates"
			)

	var field := BenchmarkFieldPreset.new()
	field.dimensions = Vector2i(3, 2)
	field.planted_plot_count = 4
	field.infection_coordinates = [Vector2i(1, 0), Vector2i(0, 1)]
	var run := BenchmarkRunPreset.new()
	run.model = SimulationEnums.SimulationAlgorithm.STOCHASTIC_CA_SIR
	run.warmup_count = 2
	run.timed_count = 3
	run.warmup_seeds = [11, 12]
	run.timed_seeds = [21, 22, 23]
	runner.field_preset = field
	check(
		runner.selected_fields() == [field] and runner.selected_runs().size() == 3,
		"Custom field only"
	)
	runner.field_preset = null
	runner.run_preset = run
	check(
		runner.selected_fields().size() == 8 and runner.selected_runs() == [run], "Custom run only"
	)
	runner.field_preset = field
	check(
		runner.selected_fields() == [field] and runner.selected_runs() == [run], "Both custom slots"
	)
	runner.free()

	var scenario := BenchmarkScenario.new()
	var controller := RejectingController.new()
	scenario.controller = controller
	check(scenario.configure(field, run).is_empty(), "Custom scenario validates")
	check(
		(
			scenario.field.get_cell(Vector2i(0, 1)).infected_fraction == 1.0
			and not scenario.field.get_cell(Vector2i(1, 1)).has_crop
		),
		"Row-major planting and infection"
	)
	var equivalent := BenchmarkScenario.new()
	field.infection_coordinates.reverse()
	check(
		equivalent.configure(field, run).is_empty() and equivalent.id == scenario.id,
		"Infection ordering does not change scenario join"
	)
	check(scenario.collect_timings("test") and controller.calls == 5, "Warm-up and timed counts")
	check(
		(
			scenario.timing_rows.size() == 3
			and scenario.timing_rows[0][7] == "21"
			and scenario.timing_rows[2][8] == "3"
		),
		"Timed seed and repetition columns"
	)
	controller.reject_at = 9
	check(
		(
			not scenario.collect_timings("failure")
			and scenario.timing_rows.size() == 1
			and scenario.last_error == "Deliberate rejection"
		),
		"Failed timing retains successful turns"
	)

	var first: FieldGridState = scenario.field.copy()
	var replay: FieldGridState = equivalent.field.copy()
	scenario.controller.rng.seed = 2000
	equivalent.controller.rng.seed = 2000
	check(
		(
			scenario.controller.process_turn(first, scenario.diseases)
			and equivalent.controller.process_turn(replay, equivalent.diseases)
		),
		"CA replay turns"
	)
	for y: int in range(first.height):
		for x: int in range(first.width):
			var coord := Vector2i(x, y)
			check(
				(
					CompartmentMath.fractions(first.get_cell(coord))
					== CompartmentMath.fractions(replay.get_cell(coord))
				),
				"CA seed replay yields identical fractions"
			)

	field.planted_plot_count = 7
	check(
		not BenchmarkScenario.validate_presets(field, run).is_empty(), "Reject excessive planting"
	)
	field.planted_plot_count = 3
	check(
		not BenchmarkScenario.validate_presets(field, run).is_empty(),
		"Reject infection on empty plot"
	)
	field.planted_plot_count = 4
	field.infection_coordinates.append(field.infection_coordinates[0])
	check(
		not BenchmarkScenario.validate_presets(field, run).is_empty(), "Reject duplicate infections"
	)
	run.timed_seeds.clear()
	check(not run.validate().is_empty(), "Reject missing stochastic seeds")
	check(
		BenchmarkScenario.statistics([20, 10, 40, 30]) == Vector2(25, 40),
		"Even median and nearest-rank p95"
	)
	check(
		BenchmarkScenario.statistics([9, 3, 6]) == Vector2(6, 9), "Odd median and nearest-rank p95"
	)
	if failures == 0:
		print("MOBILE_BENCHMARK_PASS")
	quit(0 if failures == 0 else 1)


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		print("FAIL: ", message)
