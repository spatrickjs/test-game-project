# Mobile algorithm benchmark tasks

The [requirements](requirements.md) define acceptance. The [design](design.md) describes the build and measurement flow. Complete tasks in this order.

- [x] **1. Prove Android startup and file access (R1, R4, R5).** Create a minimal benchmark scene and dedicated Android preset. On the target AVD, verify that the normal APK opens the game and the release benchmark APK opens the benchmark scene. Check that the host can pull a sample file from the benchmark app's external files directory and write a sample acknowledgment there. Resolve any startup or storage problem before building the runner.
- [x] **2. Create the presets and field builder (R2, R3).** Add the two typed resources, author the eight default fields and three default run presets, and expose both preset slots and the measurement mode in the Inspector. Validate the settings and field before measurement. Cover deterministic placement, invalid inputs, and independent preset selection.
- [x] **3. Implement the timing runner (R1, R3).** Run the default matrix or the selected custom scenarios. Restore the fixture and set the seed before each turn. Measure the controller call, buffer CSV rows, and log each scenario's result. Cover repetition counts, seed replay, failed turns, and timing statistics.
- [x] **4. Implement the memory runner and host collector (R4, R5).** Add the baseline acknowledgment and 30-second workload. Collect PSS through ADB. Save the three CSVs and a summary in the timestamped project folder. Check the template headers, joins, missing samples, and incomplete-run reporting.
- [x] **5. Verify the completed benchmark and record evidence (R1–R6).** Run the registered Godot suite in the final verification phase. Check the release APK on the Linux AVD, including the default matrix, a custom configuration, an invalid configuration, the memory phases, and host collection. Expect 2,400 raw timing rows from the complete default timing run. Review the model behavior and record expert feedback when available. Report the test environment and any checks still pending, including physical-phone measurements if a device is unavailable.

## Task 1 startup proof

The temporary storage probe used the procedure below. The completed benchmark uses the [host collector](collection.md) for storage access.

Export release APKs from the `Android` and `Android Benchmark` presets. Install both on the target AVD. Open the game and confirm that the main menu appears. Start `adb logcat -s godot` before opening the benchmark. Look for `MOBILE_BENCHMARK STARTUP` followed by `STORAGE_READY`, which reports the sample and acknowledgment paths in the app-specific external files directory. Within two minutes, copy the sample back unchanged using the reported paths.

```sh
adb pull "$sample_path" startup-sample.txt
adb push startup-sample.txt "$ack_path"
```

Confirm that Logcat reports `MOBILE_BENCHMARK STORAGE_ACKNOWLEDGED`. Record the AVD and both APK results before checking off task 1.

- Benchmark APK (`benchmark.apk`): The user observed `STORAGE_READY` and confirmed `STORAGE_ACKNOWLEDGED` after pulling and pushing the sample with ADB on the Linux emulator.
- Game APK (`runnable.apk`): The user confirmed that the game reached the main menu on the same AVD.
- AVD profile: Medium Phone API 37.0 (`Medium_Phone_API_37.0`), Google Play `x86_64` system image, 8 CPU cores, and 2,048 MiB RAM.

## Release verification on Linux AVD

On 2026-12-02, the installed normal release APK displayed the main menu and the rebuilt benchmark release APK started its dedicated runner. The AVD was `Medium_Phone_API_37.0`, running Android 17 (API 37) on `x86_64` with Godot 4.7 stable Mono. The Linux host used an AMD Ryzen 7 5800U and reported 14,314 MiB RAM. The emulator assigned 6 cores and 4,096 MiB RAM for this session. Timings are exploratory and the host also ran verification tests during collection.

- The default timing matrix produced 1,800 rows across 18 scenarios. The custom 9×9 CA-SIR case produced five rows. The same scenario ID linked both timing launches to memory, and the three CSVs matched their template headers. [Collected results](../../benchmarks/02-12-2026-04-37-31/summary.md)
- The custom memory case completed 884 turns in 30 seconds. ADB collected startup and fixture baselines and 30 workload samples. Workload intervals averaged 1,001 ms and ranged from 961 to 1,037 ms. The highest observed process PSS was 167,779 KiB overall and 155,434 KiB during the workload. [Memory samples](../../benchmarks/02-12-2026-04-37-31/memory.csv)
- A preset with 82 planted plots on a 9×9 grid was rejected before measurement. In a separate headless check, a missing preset resource produced a named dependency error and no timing output. [Invalid release run](../../benchmarks/02-12-2026-04-40-33/summary.md)
- Interrupting collection recovered 1,000 completed timing rows and recorded the missing completion and repetitions. [Interrupted run](../../benchmarks/02-12-2026-04-36-57/summary.md)
- A separate full-matrix memory pass collected 540 workload samples and 18 fixture baselines. The summary reports peak observed workload PSS by algorithm and grid size. [Full-matrix results](../../benchmarks/02-12-2026-05-40-40/summary.md)

## Model behavior review

The review used a 3×3 fully planted sugarcane field with a fully infectious center, the repository’s fictional sugarcane smut draft parameters (`beta = 0.35`, `gamma = 0.1`, `sigma = 0.3`), and one controller turn per step.

- SIR made the adjacent plot at (1, 0) 0.2953 infectious on turn one. The center’s infectious fraction fell from 1.0 to 0.9048.
- SEIR left the same neighbor at 0.2953 exposed and 0.0 infectious on turn one. Its infectious fraction reached 0.0765 on turn two.
- CA-SIR kept whole-plot states. Seeds 2000, 2001, 2002, and 2003 ended with six, three, one, and two infectious plots respectively. Replaying seed 2000 reproduced the same six coordinates.

Expert feedback on local spread, transitions, and removal is pending. Physical-phone measurements are pending because only the AVD was available.

## Automated verification

- The registered Godot suite reported 24 passes and 24 failures. The new benchmark test passed. A baseline run at `ba644e2` reported 23 passes and the same 24 failing tests, with identical pass/fail results for all 47 shared tests.
- Both Python collector tests passed with `python3 -m unittest discover -s tests -p mobile_benchmark_collector_test.py`.

## 100×100 matrix verification

- The expanded Android 17 emulator run completed both modes with 24 matching scenario IDs. It recorded 2,400 timing rows and 745 memory rows, including 30 workload samples for each scenario. The 18 existing scenarios retained their IDs. [Expanded benchmark results](../../benchmarks/02-12-2026-12-28-20/summary.md)
- The updated benchmark test passed. The full Godot suite reported 24 passes and the same 24 failures as the recorded baseline.
