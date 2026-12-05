extends Node

enum MeasurementMode { TIMING, MEMORY }

const LOG_PREFIX := "MOBILE_BENCHMARK"
const ACK_TIMEOUT_MS := 120000
const WORKLOAD_MS := 30000
const TIMINGS_HEADER := (
	"run_id,scenario_id,model,grid_width,grid_height,planted_plot_count,"
	+ "initial_infected_plot_count,simulation_seed,repetition_number,elapsed_us"
)
const DEFAULT_FIELDS := [
	preload("res://src/data/benchmark/presets/9_center.tres"),
	preload("res://src/data/benchmark/presets/9_distributed.tres"),
	preload("res://src/data/benchmark/presets/18_center.tres"),
	preload("res://src/data/benchmark/presets/18_distributed.tres"),
	preload("res://src/data/benchmark/presets/36_center.tres"),
	preload("res://src/data/benchmark/presets/36_distributed.tres"),
	preload("res://src/data/benchmark/presets/100_center.tres"),
	preload("res://src/data/benchmark/presets/100_distributed.tres"),
]
const DEFAULT_RUNS := [
	preload("res://src/data/benchmark/presets/spatial_sir.tres"),
	preload("res://src/data/benchmark/presets/spatial_seir.tres"),
	preload("res://src/data/benchmark/presets/stochastic_ca_sir.tres"),
]

@export var measurement_mode: MeasurementMode = MeasurementMode.TIMING
@export var field_preset: BenchmarkFieldPreset
@export var run_preset: BenchmarkRunPreset

var _run_id: String
var _output_dir: String
var _timings_path: String
var _started_ms: int


func _ready() -> void:
	_started_ms = Time.get_ticks_msec()
	_run_id = Crypto.new().generate_random_bytes(16).hex_encode()
	_output_dir = _get_external_files_directory() if OS.has_feature("android") else "user://"
	_event(
		"STARTUP",
		{
			"pid": OS.get_process_id(),
			"godot_version": Engine.get_version_info().string,
			"mode": MeasurementMode.find_key(measurement_mode),
		}
	)
	if _output_dir.is_empty():
		_finish("Android app-specific external files directory is unavailable.")
		return
	for dependency: String in ResourceLoader.get_dependencies(scene_file_path):
		var path: String = dependency.get_slice("::", dependency.get_slice_count("::") - 1)
		if ResourceLoader.load(path) == null:
			_finish("Could not load scene dependency %s." % path)
			return
	if not MeasurementMode.values().has(measurement_mode):
		_finish("Invalid measurement mode.")
		return

	var fields: Array[BenchmarkFieldPreset] = selected_fields()
	var runs: Array[BenchmarkRunPreset] = selected_runs()
	# Validate the whole selection before starting either experiment.
	for preset: BenchmarkFieldPreset in fields:
		for settings: BenchmarkRunPreset in runs:
			var errors: PackedStringArray = BenchmarkScenario.validate_presets(preset, settings)
			if errors.is_empty() and measurement_mode == MeasurementMode.TIMING:
				errors = BenchmarkScenario.new().configure(preset, settings)
			if not errors.is_empty():
				_finish("; ".join(errors))
				return

	var timings: FileAccess
	if measurement_mode == MeasurementMode.MEMORY:
		if not await _baseline("startup", ""):
			_finish("Startup baseline acknowledgment timed out.")
			return
	else:
		var path: String = _output_dir.path_join("%s-timings.csv" % _run_id)
		timings = FileAccess.open(path, FileAccess.WRITE)
		if timings == null:
			_finish("Could not open timing CSV: %s" % error_string(FileAccess.get_open_error()))
			return
		_timings_path = path
		if not timings.store_line(TIMINGS_HEADER):
			timings.close()
			_finish("Could not write the timing CSV header.")
			return  # gdlint: ignore=max-returns
		timings.flush()
		_event("TIMINGS_READY", {"timings_path": _timings_path})

	var failure: String = ""
	for preset: BenchmarkFieldPreset in fields:
		for settings: BenchmarkRunPreset in runs:
			var scenario: BenchmarkScenario = BenchmarkScenario.new()
			var errors: PackedStringArray = scenario.configure(preset, settings)
			if not errors.is_empty():
				failure = "; ".join(errors)
				break
			_event(
				"SCENARIO",
				{
					"scenario_id": scenario.id,
					"model": scenario.model_name,
					"width": scenario.field.width,
					"height": scenario.field.height,
					"planted": scenario.planted_count,
					"infected": scenario.infected_count,
					"warmup_count": settings.warmup_count,
					"timed_count": settings.timed_count
				}
			)
			if measurement_mode == MeasurementMode.TIMING:
				failure = _run_timing(scenario, timings)
			else:
				failure = await _run_memory(scenario)
			if not failure.is_empty():
				break
			await get_tree().process_frame
		if not failure.is_empty():
			break
	if timings != null:
		timings.close()
	_finish(failure)


func selected_fields() -> Array[BenchmarkFieldPreset]:
	var fields: Array[BenchmarkFieldPreset] = []
	fields.assign(DEFAULT_FIELDS if field_preset == null else [field_preset])
	return fields


func selected_runs() -> Array[BenchmarkRunPreset]:
	var runs: Array[BenchmarkRunPreset] = []
	runs.assign(DEFAULT_RUNS if run_preset == null else [run_preset])
	return runs


func _run_timing(scenario: BenchmarkScenario, timings: FileAccess) -> String:
	var successful: bool = scenario.collect_timings(_run_id)
	for row: PackedStringArray in scenario.timing_rows:
		if not timings.store_csv_line(row):
			return "Could not write timing CSV."
	timings.flush()
	if not successful:
		return "Turn failed for %s: %s" % [scenario.id, scenario.last_error]
	var stats: Vector2 = BenchmarkScenario.statistics(scenario.durations)
	_event(
		"TIMING_RESULT",
		{
			"scenario_id": scenario.id,
			"count": scenario.durations.size(),
			"median_us": stats.x,
			"p95_us": stats.y
		}
	)
	return ""


func _run_memory(scenario: BenchmarkScenario) -> String:
	if not await _baseline("fixture", scenario.id):
		return "Fixture baseline acknowledgment timed out for %s." % scenario.id
	_event("WORKLOAD_START", {"scenario_id": scenario.id, "duration_ms": WORKLOAD_MS})
	var deadline: int = Time.get_ticks_msec() + WORKLOAD_MS
	var turns: int = 0
	while Time.get_ticks_msec() < deadline:
		if not scenario.workload_turn(turns):
			return "Turn failed for %s: %s" % [scenario.id, scenario.last_error]
		turns += 1
		await get_tree().process_frame
	_event("WORKLOAD_END", {"scenario_id": scenario.id, "turns": turns})
	return ""


func _baseline(phase: String, scenario_id: String) -> bool:
	var token: String = "%s-%s-%s" % [_run_id, phase, scenario_id]
	var path: String = _output_dir.path_join("%s.ack" % _run_id)
	_event(
		"BASELINE", {"phase": phase, "scenario_id": scenario_id, "ack_path": path, "token": token}
	)
	var deadline: int = Time.get_ticks_msec() + ACK_TIMEOUT_MS
	while Time.get_ticks_msec() < deadline:
		await get_tree().create_timer(0.1).timeout
		if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path) == token:
			DirAccess.remove_absolute(path)
			return true
	return false


func _finish(failure: String) -> void:
	if not failure.is_empty():
		push_error("%s %s" % [LOG_PREFIX, failure])
	_event(
		"COMPLETE",
		{
			"status": "complete" if failure.is_empty() else "incomplete",
			"error": failure,
			"timings_path": _timings_path
		}
	)


func _event(name: String, payload: Dictionary) -> void:
	payload["run_id"] = _run_id
	payload["elapsed_ms"] = Time.get_ticks_msec() - _started_ms
	print("%s %s %s" % [LOG_PREFIX, name, JSON.stringify(payload)])


func _get_external_files_directory() -> String:
	if not Engine.has_singleton("AndroidRuntime"):
		return ""
	var android_runtime: Object = Engine.get_singleton("AndroidRuntime")
	var activity: Object = android_runtime.getActivity()
	if activity == null:
		return ""
	# The Android Java bridge requires a string for this argument.
	var external_directory: Object = activity.getExternalFilesDir("benchmark")
	if external_directory == null:
		return ""
	return external_directory.getAbsolutePath()
