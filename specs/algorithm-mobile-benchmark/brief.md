# Brief for the mobile algorithm benchmark

## Overview

Add a standalone Godot benchmark for SOP 2 to measure the computational cost of the game's spatial SIR, spatial SEIR, and stochastic CA-SIR models. The benchmark will compare execution time, memory use, and scaling on Android. Expert validation and checks against expected disease dynamics will assess epidemiological suitability alongside the performance results.

## Feature scope

- Export a benchmark APK that opens a dedicated scene and runs automatically. The scene calls the game's existing `SimulationController.process_turn()` without loading the gameplay scene, animations, or UI.
- Provide a dedicated benchmark export preset alongside the normal Android preset. Select the desired preset to switch between normal game and benchmark builds without editing the project's main scene.
- Build the starting `FieldGridState` at runtime from a field preset before timing. Supply matching disease and crop databases to the simulation and use the same definitions across models. Transmission can use crop data, and enabled nutrient modifiers require the disease's target crop to be registered.
- Verify APK startup, the repeat loop, and Logcat output using the Android Studio Emulator on Linux. With no physical devices currently available, use a release-mode APK for exploratory measurements and report the Linux host and Android virtual device configuration. Assess performance on representative phones if physical devices become available.
- Use the results for SOP 2. The [existing full-field benchmark](../../docs/android-full-field-benchmark.md) provides separate context for gameplay responsiveness under SOP 3.

## Proposed expert validation scenarios

- **Spatial SIR.** Start with one infectious plot surrounded by susceptible plots. Check that nearby plots can become infectious on the first turn and that the initial infectious fraction declines when removal is enabled.
- **Spatial SEIR.** Use the same starting layout. Check that newly affected neighbors enter the exposed compartment first and that some of that fraction becomes infectious on a later turn.
- **Stochastic CA-SIR.** Start with one fully infectious plot and use whole-plot states. Replay a fixed seed to check reproducibility and compare spread across different seeds under probabilistic transmission.
- Ask reviewers to assess whether the transition sequence, local spread, and recovery or removal behavior are plausible for the in-game disease each model represents. Use fictional gameplay parameters for the checks and document reviewer feedback separately from timing results.

## Benchmark configuration

- Use two typed Godot resources with editable `.tres` presets. The field preset stores grid dimensions (`Vector2i`), planted plot count (`int`), crop and disease IDs (`StringName`), and initial infection coordinates (`Array[Vector2i]`). Derive the initial infection count from the coordinates.
- The run preset stores the simulation model using the existing algorithm enum, warm-up and timed simulation seed lists (`Array[int]` each), and warm-up and timed repetition counts (`int` each). The presets can be selected independently. Use deterministic plot placement so the same field preset produces the same starting layout across simulation seeds. Validate that the planted count fits the grid and each infection coordinate refers to a planted plot.
- Use built-in field and run presets when no custom presets are selected. Their defaults follow the benchmark protocol below. Select a custom starting field through a typed field `.tres` preset. Validate the preset and resulting grid before timing. If the preset cannot be loaded or validation fails, report the problem in Logcat and stop the run.
- Keep the mutable `FieldGridState` in memory. Build it once per scenario and copy it before each warm-up or timed turn, outside the measured interval.

## Proposed benchmark protocol

- Use fully planted 9×9, 18×18, 36×36, and 100×100 grids with one compatible crop and disease per run. Hold the field conditions constant across models. Run two initial infection levels with the center plot fully infectious in the first and 5% of plots fully infectious in the second, rounded to the nearest whole plot and placed using a fixed layout.
- For each model, grid size, and infection level, run 10 warm-up turns followed by 100 timed single-turn repetitions. Restore the original field before every turn, outside the timed interval. For CA-SIR, use seeds 1000–1009 for warm-up and 2000–2099 for measured repetitions, setting each seed before timing. Report median and 95th-percentile turn times.
- Measure memory in a separate run so sampling stays outside the timing experiment. Record process proportional set size (PSS) after startup and after fixture setup, then sample about once per second during a 30-second repeated-turn run for each configuration. Report the actual sampling cadence and highest observed PSS, which includes the Godot runtime and may miss short-lived peaks.

## Benchmark output

- Store each completed benchmark session in `./benchmarks/DD-MM-YYYY-HH-MM-SS/` relative to the project root on the host. The APK stages its output in Android-writable storage. The host collection step retrieves it, records host and virtual device settings, and saves the CSVs in the project folder. Keep CSV writes outside timed intervals and show progress and a short summary in Logcat.
- **Run metadata** has one row per run ID. Record device type, device model or AVD profile, Android version, CPU architecture, and Godot version. For emulator runs, include the Linux host CPU model and RAM and the AVD's allocated cores and RAM. For physical runs, record the phone chipset and RAM. Report RAM in MiB. [`runs.csv` template](templates/runs.csv)
- **Timing results** have one row per timed repetition. Record the run ID, scenario ID, model, grid width and height, planted plot count, initial infection count, simulation seed where applicable, repetition number, and elapsed time in microseconds. [`timings.csv` template](templates/timings.csv)
- **Memory results** have one row per sample. Record the run ID, scenario ID where applicable, sampling phase, elapsed time in milliseconds, and process PSS in KiB. Use the run ID to join hardware metadata and the scenario ID to match memory and timing configurations. [`memory.csv` template](templates/memory.csv)
- Use the template headers as written and leave fields blank when they do not apply to the run or sample.
