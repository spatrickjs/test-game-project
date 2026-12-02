# Mobile algorithm benchmark design

The benchmark has three parts. A dedicated Godot scene runs the experiment. Two editable Godot resources describe the field and the run. A Python script on the host collects results and measures Android process memory.

## APK startup and configuration (R1, R2)

Add a benchmark Android export preset with its own package ID and the custom feature tag `mobile_benchmark`. Add a `run/main_scene.mobile_benchmark` override in `project.godot` pointing to the benchmark scene. Confirm that this works in the exported release APK. Include the ABI used by the target emulator (`x86_64` or `arm64-v8a`). See [Godot feature tags](https://docs.godotengine.org/en/latest/tutorials/export/feature_tags.html).

The benchmark scene exposes a Timing or Memory setting and two optional preset slots in the Inspector. The researcher edits these settings before exporting the APK. An empty slot uses the built-in choices for that slot. Selecting one custom field runs it with all three default model presets. Selecting one custom run preset runs it with all eight default fields. Selecting both runs one scenario.

| Resource | Fields |
|---|---|
| Field preset | Grid dimensions (`Vector2i`), planted plot count (`int`), crop and disease IDs (`StringName`), and initial infection coordinates (`Array[Vector2i]`). |
| Run preset | Model from the existing simulation algorithm enum, warm-up and timed repetition counts (`int`), and one seed list (`Array[int]`) per phase. |

Use the Godot Editor to author the scene and presets. Keep the benchmark runner separate from gameplay and use existing Data and Simulation APIs. The benchmark needs no new autoload.

## Build and validate the field (R2, R3)

- Build one in-memory `FieldGridState` per scenario. Plant plots in row order, from left to right and top to bottom, on compatible terrain with valid soil. Convert preset ID names to the existing crop and disease enums before looking them up. Supply the selected disease in the disease database and supply its compatible crop definition through the crop database. Use the same definitions and starting conditions across models.
- For the default single-infection layouts, use zero-based coordinates (4, 4), (9, 9), and (18, 18). For the 5% layouts, use a fixed fixture seed to choose 4, 16, and 65 unique planted coordinates respectively. Save the coordinate lists in the built-in field presets. Derive the initial infected count from the list.
- Reject settings that fail to load, nonpositive dimensions, planted counts outside the grid capacity, unknown or incompatible crop and disease IDs, and duplicate, out-of-bounds, or unplanted infection coordinates. Allow zero warm-up turns and require at least one timed turn. Require exactly one CA-SIR seed per repetition in each phase. Validate the built field before measuring.
- Set the model through `algorithm_override` and turn off per-infection logging on the benchmark controller. If the controller returns failure, log its error and mark the run incomplete.

## Measure timing (R3)

For each warm-up and measured turn, copy the starting field and set the CA-SIR seed before calling the controller. Set the timer immediately before the measured call to `process_turn()` and stop it immediately afterward using `Time.get_ticks_usec()`. The measurement includes the controller's internal validation and snapshot copy. Buffer timing rows and write them outside the measured calls. Use the middle value for an odd sample count and the average of the two middle values for an even sample count. For p95, sort times and use the value at rank `ceil(0.95 × sample count)`, counting from one.

## Measure memory and collect results (R4, R5)

- In Memory mode, the APK announces startup, fixture readiness, and the workload window through Logcat. The runner waits for the host to acknowledge each baseline sample before advancing. Use an acknowledgment file in the app-specific external files directory that the host writes through ADB. Check read and write access on the target release APK during the export proof.
- The Python collector samples the benchmark process by PID using `adb shell dumpsys meminfo <pid>`. During each 30-second workload, schedule samples about once per second and record their actual elapsed times with a monotonic host clock. The workload repeats turns from fresh fixture copies. Use the warm-up seed list cyclically for CA-SIR and use the first measured seed if the warm-up list is empty.
- The APK stages timing CSV output in its app-specific external files directory. It reports the output location and completion status in Logcat. The host retrieves the completed file using `adb pull`, writes the run metadata and memory CSVs, and saves the three CSVs and `summary.md` under the session folder. The collector can group separate timing and memory launches in the same session. Report failed collection or sampling clearly and preserve available results as incomplete.
- Assign a new run ID to each launch. Build the scenario ID from the model and a stable representation of the fixture, including dimensions, planted layout, crop and disease IDs, and sorted infection coordinates. Use the same ID for that scenario in both modes. Leave the scenario ID blank on startup baseline samples and the seed blank on deterministic timing rows.

See the [Android PSS sampling documentation](https://developer.android.com/tools/dumpsys).

## Review disease behavior (R6)

Use a small fixture with one fully infectious plot and susceptible neighbors. Observe the compartments over enough turns to check the SIR and SEIR transitions. Compare CA-SIR outcomes from fixed seeds and repeat one seed to verify replay. Record which settings were used, what happened, and what experts concluded about in-game plausibility.
