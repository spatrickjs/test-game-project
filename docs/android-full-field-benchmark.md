# Android full-field benchmark

On the tested Android 14 phone (model CPH2669, Adreno 610 GPU), all 81 crops matured by month 12. The full field ran near 30 FPS during the warning test, with occasional slower frames. Advancing the month took 135–216 ms.

## Test setup

The benchmark ran on the physical phone using a Godot 4.7.2 debug build, the Vulkan Mobile renderer, and a 60 FPS cap.

1. Fill the 9×9 field with 27 rice, 27 corn, and 27 sugarcane on compatible terrain. The fixture plants directly during setup. The gameplay action limit stays at five.
2. Restore favorable soil conditions before each turn so that every crop can reach maturity. Measure the elapsed time of each End Turn call, advancing one frame between turns.
3. Once all 81 crops mature, set soil moisture to zero across the field and refresh the crop indicators.
4. Measure 400 consecutive game-frame intervals while dry-soil warnings are enabled. The warnings flashed visibly on 104 of those frames.

## Measurements

| Measurement | On-device result |
|---|---:|
| Mature crops after 12 turns | 81 of 81 |
| Median frame interval during warning test | 30.47 ms |
| 95th-percentile frame interval | 41.62 ms |
| Longest frame interval | 79.58 ms |
| End Turn processing time across 12 turns | 134.83–215.56 ms |

End Turn times in milliseconds, from month 1 through month 12:

```text
153.46  163.70  215.56  155.60  151.26  160.40
161.53  184.15  147.50  139.27  139.88  134.83
```

## Interpretation

A 30 FPS target allows 33.33 ms per frame. The median frame fit that budget, while the slowest 5% took about 41.62 ms or longer. Each End Turn call took at least four 30 FPS frame budgets, making monthly processing the clearest place to investigate a visible pause.

These timings describe one short debug-build run on one phone. The warning-phase measurements cover the whole scene, including the frames between flashes. A second run with warnings disabled would be needed to isolate their cost. Release-build and sustained-play performance remain unmeasured.
