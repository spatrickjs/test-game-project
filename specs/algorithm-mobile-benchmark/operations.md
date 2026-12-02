# Run the Android algorithm benchmark

Run commands from the project root. Use the same device, Godot release export preset, field configurations, and seed lists for each algorithm. The default matrix covers Spatial SIR, Spatial SEIR, and Stochastic CA-SIR on fully planted 9×9, 18×18, 36×36, and 100×100 fields. Each size has a central infection layout and a distributed layout, for 24 scenarios.

## Prepare the device and builds

1. Locate the Godot executable, Android SDK, export templates, and signing configuration. Keep signing credentials out of logs and reports.
2. Run `adb devices -l` and choose the requested device. If no physical phone is available and emulator results are acceptable, start the existing AVD and wait for `adb -s "$serial" shell getprop sys.boot_completed` to return `1`. Record the device used. Label emulator results exploratory.
3. In Godot, open `src/presentation/benchmark/mobile_benchmark.tscn`. Leave both preset slots empty for the full matrix. For a custom comparison, use equivalent starting fields and the relevant run presets. Follow the [collection instructions](collection.md).
4. Export **Android Benchmark** in release mode once in **Timing** mode and once in **Memory** mode. Use distinct APK paths outside the repository. If automating the scene configuration, set the exported properties and save the scene through Godot in a disposable project copy. Preserve the working scene and export settings.

## Collect timing and memory

Set `adb` to the platform-tools executable, `serial` to the selected device serial, and the APK variables to the verified export paths.

```sh
"$adb" -s "$serial" install -r "$timing_apk"
python3 -u tools/collect_mobile_benchmark.py --adb "$adb" --serial "$serial"
```

Check the exit status and set `session` to the timestamped folder name printed by the collector. Confirm that the summary contains a complete **TIMING** run before proceeding.

```sh
"$adb" -s "$serial" install -r "$memory_apk"
python3 -u tools/collect_mobile_benchmark.py --adb "$adb" --serial "$serial" --session "$session"
```

Wait for the collector to finish. The full memory matrix spends about twelve minutes on workloads alone. To check progress, read the tail of the benchmark's Logcat messages and count `WORKLOAD_END` events for the current run ID.

```sh
"$adb" -s "$serial" logcat -d -s godot | rg 'MOBILE_BENCHMARK'
```

The collector restarts the benchmark package and acknowledges memory baseline events over ADB. Keep one collector in control of the package during a pass. If collection fails, inspect its exit output, the session summary, and Logcat. Fix the specific failure and preserve the incomplete record when retrying. Use the runtime AVD configuration if an override is needed. The emulator can adjust the configured core count and RAM at launch.

## Optional CPU profiling pass

The existing collector records timing and memory. CPU metrics require a host-side collector extension or a separate profiler. The **Memory** APK already emits workload boundaries and completed turn counts, so a host-side CPU measurement can reuse that APK.

1. Run a separate pass with the memory APK and keep the baseline acknowledgment protocol active. Capture the process PID from `STARTUP`, then match `WORKLOAD_START` and `WORKLOAD_END` by run ID and scenario ID. Take readings live as the events arrive.
2. Verify that the device exposes cumulative CPU counters for the benchmark PID. If `/proc/<pid>/stat` is readable through ADB, use the sum of user and system CPU ticks (fields 14 and 15). Parse the fields after the closing parenthesis of the process name and verify the PID and process start time at both boundaries. Use the device's verified clock ticks per second to convert the delta to seconds. If the counters or tick rate are unavailable, use a device-supported process profiler and record the method, or report CPU measurements as unavailable.
3. Divide the CPU-time delta by the completed turn count from `WORKLOAD_END`. Record the run and scenario IDs, CPU time, turn count, CPU milliseconds per turn, and elapsed time between counter readings. Record boundary sampling delays when available. If reporting CPU utilization, state the convention. CPU time divided by elapsed time gives utilization relative to one core and can exceed 100% for a multithreaded process.
4. Save CPU results separately from the collector's three CSVs. Compare matched grid sizes and infection layouts. Process CPU time includes Godot and shared turn processing. A profiler or in-app instrumentation is needed to attribute CPU time to the algorithm itself.

## Verify and report

- For the default matrix, verify 24 matching scenario IDs across timing and memory and 100 measured turns per timing scenario. Check for one memory startup sample, one fixture baseline per scenario, and roughly 30 workload samples per scenario. Confirm that the collector marked both passes complete.
- Report median and p95 elapsed time per turn, plus peak observed workload PSS for each algorithm, field size, and infection layout. If aggregating both layouts, state how. PSS measures the whole process and can miss spikes between samples.
- Keep the generated `summary.md`, `timings.csv`, `memory.csv`, and `runs.csv` together in the session folder. Link the results and state the device, any custom presets, and any incomplete or unavailable measurements. Use the [benchmark requirements](requirements.md) to confirm the expected setup and outputs.
