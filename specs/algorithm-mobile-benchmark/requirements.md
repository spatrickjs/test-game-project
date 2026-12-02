# Mobile algorithm benchmark requirements

This benchmark supports SOP 2. It compares the time and memory used by the game's spatial SIR, spatial SEIR, and stochastic CA-SIR models. See the [brief](brief.md) and [acceptance scenarios](gherkin.feature).

## R1. Open the correct APK

- The normal Android APK opens the game. The benchmark APK opens the benchmark scene and starts automatically. The researcher selects an export preset in Godot without switching the project's default main scene between builds.
- The benchmark runs without loading the gameplay scene, gameplay animations, or gameplay UI. It reports progress, failures, and a short result summary in Logcat.

## R2. Choose what to run

- With its default settings, the APK runs the full timing experiment. It tests three models, four fully planted grid sizes (9×9, 18×18, 36×36, and 100×100), and two infection layouts per size. This gives 24 scenarios.
- One layout starts with one fully infectious plot near the center. The other starts with 5% of the plots fully infectious, rounded to the nearest whole plot. All other planted plots start susceptible. Each model uses the same crop, disease, and starting field for each size and layout.
- The researcher can select a custom field preset and a custom run preset independently in Godot before export. The field preset defines the starting field. The run preset defines the model, repetition counts, and seed lists. The researcher also chooses Timing or Memory mode before export.
- Invalid settings stop the run before measurement and produce a Logcat error that identifies the problem.

## R3. Measure one simulation turn

- For each default timing scenario, run 10 warm-up turns and 100 timed turns. Start each turn from a fresh copy of the same starting field. Run the game's existing `SimulationController.process_turn()` once per repetition.
- Keep fixture creation, the harness's field copy, seed setup, logging, and file writes outside the timed interval. Record each successful timed call in microseconds. Report the median and 95th percentile per scenario.
- Use CA-SIR seeds 1000–1009 for default warm-up turns and 2000–2099 for default timed turns. Replaying a CA-SIR turn with the same starting state and seed must produce the same resulting field.

## R4. Measure memory separately

- Record proportional set size (PSS) after startup, after preparing each field, and roughly once per second during 30 seconds of repeated turns for each selected scenario.
- Record the actual sample times and report the actual sampling cadence and highest observed PSS. PSS measures the whole benchmark process, including Godot. Brief memory spikes can occur between samples.

## R5. Collect and report results

- Collect the APK's output on the host under `benchmarks/DD-MM-YYYY-HH-MM-SS/` relative to the project root. Use the exact headers in [runs.csv](templates/runs.csv), [timings.csv](templates/timings.csv), and [memory.csv](templates/memory.csv). Leave fields blank where they do not apply.
- Write one metadata row per run ID, one timing row per timed turn, and one memory row per sample. Use a consistent scenario ID to match equivalent configurations across timing and memory runs. Include a readable summary with timing statistics and observed memory results.
- Verify the release benchmark APK on an Android Studio emulator on Linux. Record the Android version, CPU architecture, Godot version, AVD profile, Linux host CPU and RAM, and AVD core count and RAM. Label emulator results exploratory. If a physical phone becomes available, record its model, chipset, and RAM and leave emulator fields blank. Report RAM in MiB.

## R6. Review model behavior

- Check that SIR can infect nearby plots on turn one and that the initial infectious fraction falls when removal is enabled.
- Check that SEIR exposes nearby plots before some of their exposed fraction becomes infectious on a later turn.
- Check that CA-SIR uses whole-plot states, reproduces results with the same seed, and provides outcomes for comparison across different seeds.
- Record expert feedback on local spread, transitions, and removal separately from performance results. Use fictional gameplay parameters for the checks. Gameplay responsiveness under SOP 3 is covered by the [existing Android full-field benchmark](../../docs/android-full-field-benchmark.md).
