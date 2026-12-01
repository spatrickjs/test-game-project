# Mobile algorithm benchmark tasks

The [requirements](requirements.md) define acceptance. The [design](design.md) describes the build and measurement flow. Complete tasks in this order.

- [x] **1. Prove Android startup and file access (R1, R4, R5).** Create a minimal benchmark scene and dedicated Android preset. On the target AVD, verify that the normal APK opens the game and the release benchmark APK opens the benchmark scene. Check that the host can pull a sample file from the benchmark app's external files directory and write a sample acknowledgment there. Resolve any startup or storage problem before building the runner.
- [ ] **2. Create the presets and field builder (R2, R3).** Add the two typed resources, author the six default fields and three default run presets, and expose both preset slots and the measurement mode in the Inspector. Validate the settings and field before measurement. Cover deterministic placement, invalid inputs, and independent preset selection.
- [ ] **3. Implement the timing runner (R1, R3).** Run the default matrix or the selected custom scenarios. Restore the fixture and set the seed before each turn. Measure the controller call, buffer CSV rows, and log each scenario's result. Cover repetition counts, seed replay, failed turns, and timing statistics.
- [ ] **4. Implement the memory runner and host collector (R4, R5).** Add the baseline acknowledgment and 30-second workload. Collect PSS through ADB. Save the three CSVs and a summary in the timestamped project folder. Check the template headers, joins, missing samples, and incomplete-run reporting.
- [ ] **5. Verify the completed benchmark and record evidence (R1–R6).** Run the registered Godot suite in the final verification phase. Check the release APK on the Linux AVD, including the default matrix, a custom configuration, an invalid configuration, the memory phases, and host collection. Expect 1,800 raw timing rows from the complete default timing run. Review the model behavior and record expert feedback when available. Report the test environment and any checks still pending, including physical-phone measurements if a device is unavailable.

## Task 1 startup proof

Export release APKs from the `Android` and `Android Benchmark` presets. Install both on the target AVD. Open the game and confirm that the main menu appears. Start `adb logcat -s godot` before opening the benchmark. Look for `MOBILE_BENCHMARK STARTUP` followed by `STORAGE_READY`, which reports the sample and acknowledgment paths in the app-specific external files directory. Within two minutes, copy the sample back unchanged using the reported paths.

```sh
adb pull "$sample_path" startup-sample.txt
adb push startup-sample.txt "$ack_path"
```

Confirm that Logcat reports `MOBILE_BENCHMARK STORAGE_ACKNOWLEDGED`. Record the AVD and both APK results before checking off task 1.

- Benchmark APK (`benchmark.apk`): The user observed `STORAGE_READY` and confirmed `STORAGE_ACKNOWLEDGED` after pulling and pushing the sample with ADB on the Linux emulator.
- Game APK (`runnable.apk`): The user confirmed that the game reached the main menu on the same AVD.
- AVD profile: Medium Phone API 37.0 (`Medium_Phone_API_37.0`), Google Play `x86_64` system image, 8 CPU cores, and 2,048 MiB RAM.
