# Collect mobile benchmark results

Open the benchmark scene in Godot and select **Timing** or **Memory** on its root node.
An empty field slot uses all eight default fields. An empty run slot uses all three default algorithms.
With both slots populated, the APK runs one scenario. Create or assign a `BenchmarkFieldPreset` and a `BenchmarkRunPreset` in their respective slots. Crop and disease IDs use the enum names, such as `SUGARCANE` and `SUGARCANE_SMUT`. CA-SIR needs one seed per repetition in each phase.

Export the **Android Benchmark** preset in release mode and install the APK on the target device.

Start collection from the project root. The collector restarts the installed benchmark package, listens for Logcat events, and acknowledges memory baselines over ADB.

```sh
python3 tools/collect_mobile_benchmark.py --adb "$ANDROID_HOME/platform-tools/adb"
```

Use `--serial` if multiple devices are connected. Use `--avd-config` if the collector cannot locate the AVD configuration. For physical phones, `--phone-chipset` and `--phone-ram-mib` can supply hardware values when Android properties report generic identifiers or usable RAM.

To append a second launch to the same three CSVs and summary, reinstall the APK exported with the second mode and pass the timestamped folder name to `--session`.

```sh
python3 tools/collect_mobile_benchmark.py --session DD-MM-YYYY-HH-MM-SS
```

Results are stored in `benchmarks/DD-MM-YYYY-HH-MM-SS/`. A nonzero exit means the summary records at least one incomplete check. Workload elapsed times use the host monotonic clock, starting when the startup event arrives. PSS is sampled from the benchmark process and includes Godot.
