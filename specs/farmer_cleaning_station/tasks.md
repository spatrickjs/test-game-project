# Implementation plan for the farmer cleaning station

[Requirements](requirements.md) · [Design](design.md) · [Gherkin scenarios](gherkin.feature)

## Task dependency graph

```mermaid
flowchart TD
    T1["T1 Place the station"]
    T2["T2 Connect taps and farmer arrival"]
    T3["T3 Implement cleaning state and protection"]
    T4["T4 Build the scrubbing panel"]
    T5["T5 Author acceptance checks"]
    T6["T6 Verify the complete feature"]
    T1 --> T2
    T2 --> T4
    T3 --> T4
    T4 --> T5
    T5 --> T6
```

## Tasks

- [x] **T1 Place the station** (AC-1.1)
  - In the Godot Editor, place the station above the produce truck and left of the fence. Set its tap region and adjacent standing point.
- [x] **T2 Connect taps and farmer arrival** (AC-1.1, depends on T1)
  - Reuse confirmed taps in `FieldWorldView` and movement in `FarmerAgent`. In `FieldPrototypePresenter`, open the modal on the matching arrival and guard against duplicate taps and conflicts with queued field work.
- [x] **T3 Implement cleaning state and pickup protection** (AC-2.3, AC-3.1)
  - In `FarmingController`, keep the clean flags and clear carried disease on full-set completion. Block new pickup for five committed turns and reset the state on a new field session.
  - A successful disease pickup after protection expires makes a completed set dirty again.
- [x] **T4 Build the scrubbing panel** (AC-1.2, AC-2.1 through AC-2.3, AC-3.1, depends on T2 and T3)
  - Use one work surface for gloves, boots, and shovel. Add arrow navigation, mouse and touch scrubbing, brush and dirt feedback, progress, and completion checks. Reset unfinished progress on close.
- [x] **T5 Author acceptance checks** (AC-1.1 through AC-3.1, depends on T4)
  - `tests/logic/farmer_disease_carriage_test.gd` covers clearing carried disease, the protection boundary, failed turns, and repeat completion. `tests/presentation/cleaning_station_test.gd` is registered in `tools/run_tests.py` and covers station arrival, mouse and touch input, browsing, and clean flags across visits. Use the [design verification table](design.md#verification) for the PC and Android playthrough.
- [ ] **T6 Verify the complete feature** (all acceptance criteria, depends on T5)
  - Run the registered suite in the final verification phase, play through the feature on PC and Android, and record evidence below. [Testing guidelines](../../.agents/testing-guidelines.md)

## Verification results

| Acceptance criterion | Evidence | Outcome or gap |
| --- | --- | --- |
| AC-1.1 | Registered presentation test and Windows playthrough at two zoom levels | Passed on Windows with the farmer standing beside the station. Simulated touch passed. Android device check pending. |
| AC-1.2 | Windows playthrough and registered presentation test | Gloves, boots, and shovel browse correctly. Android device check pending. |
| AC-1.3 | Registered presentation and farmer disease-carriage tests | Passed. Mouse and simulated touch taps do nothing while the farmer is disease-free. A rejected cleaning attempt grants no protection. |
| AC-2.1 | Windows mouse playthrough and registered mouse and simulated touch drags | Contacted dirt fades and progress updates. Android device check pending. |
| AC-2.2 | Registered presentation test | Stationary presses and drags away from dirt leave progress unchanged. |
| AC-2.3 | Windows close and reopen, plus registered presentation test | Unfinished progress resets. The registered test also confirms clean items retain their checkmark. |
| AC-3.1 | Registered presentation and farmer disease-carriage tests | Full-set indicator, clearance, failed-turn handling, five-turn protection, and repeat cleaning passed. |

The registered suite ran with Godot 4.7.2 using `tools/run_tests.py --godot <Godot executable>`. After targeted follow-ups, 25 of 48 checks passed. All 23 remaining failing tests also failed on pre-feature commit `a57c5a3`. The three timeout cases reported runtime script errors on both versions. The Windows playthrough exposed overlapping station art and farmer placement, so the standing point moved onto clear grass and the presentation test passed again.

T6 remains open for the Android device playthrough. No connected Android device or usable Android SDK was available in this environment.
