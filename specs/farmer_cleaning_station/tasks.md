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

- [ ] **T1 Place the station** (AC-1.1)
  - In the Godot Editor, place the station above the produce truck and left of the fence. Set its tap region and adjacent standing point.
- [ ] **T2 Connect taps and farmer arrival** (AC-1.1, depends on T1)
  - Reuse confirmed taps in `FieldWorldView` and movement in `FarmerAgent`. In `FieldPrototypePresenter`, open the modal on the matching arrival and guard against duplicate taps and conflicts with queued field work.
- [ ] **T3 Implement cleaning state and pickup protection** (AC-2.3, AC-3.1)
  - In `FarmingController`, keep the clean flags and clear carried disease on full-set completion. Block new pickup for five committed turns and reset the state on a new field session.
  - Resolve the proposed repeat-cleaning rule in the design before wiring what makes previously cleaned equipment dirty again.
- [ ] **T4 Build the scrubbing panel** (AC-1.2, AC-2.1 through AC-2.3, AC-3.1, depends on T2 and T3)
  - Use one work surface for gloves, boots, and shovel. Add arrow navigation, mouse and touch scrubbing, brush and dirt feedback, progress, and completion checks. Reset unfinished progress on close.
- [ ] **T5 Author acceptance checks** (AC-1.1 through AC-3.1, depends on T4)
  - Extend `tests/logic/farmer_disease_carriage_test.gd` for clearing carried disease, the protection boundary, failed turns, and repeat completion. Cover clean flags across visits and prepare the PC and Android playthrough for station and scrub input. Register any new executable in `tools/run_tests.py`.
- [ ] **T6 Verify the complete feature** (all acceptance criteria, depends on T5)
  - Run the registered suite in the final verification phase, play through the feature on PC and Android, and record evidence below. [Testing guidelines](../../.agents/testing-guidelines.md)

## Verification results

| Acceptance criterion | Planned evidence | Outcome or gap |
| --- | --- | --- |
| AC-1.1 | PC and Android tap, path, and arrival checks | Pending |
| AC-1.2 | Browse all three items | Pending |
| AC-2.1 | Mouse and touch drags remove dirt and update progress | Pending |
| AC-2.2 | Drag clear of the dirt | Pending |
| AC-2.3 | Reopen after completing one item and partially scrubbing another | Pending |
| AC-3.1 | Carriage tests and full-set completion indicator | Pending |
