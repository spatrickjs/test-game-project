# Implementation plan for harvest points as shop currency

## Dependencies

```mermaid
flowchart TD
    Shop["Issue #16 provides shop and inventory interfaces"]
    T1["T1 Add shared-total purchase handling"]
    T2["T2 Connect shop and quota displays"]
    T3["T3 Add acceptance and regression coverage"]
    T4["T4 Verify completed implementation"]
    Shop --> T1 --> T2 --> T3 --> T4
```

## Tasks

- [x] **T1. Add shared-total purchase handling.** After issue #16 supplies the shop and inventory interfaces, connect purchases to `GameStateManager.total_score`. Validate affordability and commit the debit and item grant together. Preserve harvest scoring, quota checks, reset, and field undo safeguards. Covers R-1 and R-3 through R-6.
- [x] **T2. Connect shop and quota displays.** Show the shared balance and catalog prices, refresh the HUD after a committed purchase, and show insufficient-points feedback. Configure the initial fertilizer and fence prices. Covers R-2 through R-4.
- [x] **T3. Add acceptance and regression coverage.** Use the existing scoring and gameplay fixtures for harvest, purchase, failure, quota, restart, and undo cases in [design.md](design.md). Register any new executable tests in `tools/run_tests.py`. Covers `AC_1_1` through `AC_1_5` and R-6.
- [ ] **T4. Verify the completed implementation.** Run the registered Godot suite in the final verification phase and exercise the shop and HUD through normal field controls. Record evidence for each criterion and any gaps.

## Verification status

The registered shop panel and checkout tests passed on Windows with Godot 4.7.2. The shop panel test passed headless and in a rendered Windows window with mouse and simulated screen-touch input. The simulated touch flow opened the shop, selected items, changed quantity, purchased once, rejected an unaffordable purchase, and closed the modal without queuing a field action. An Android device or emulator was unavailable, so on-device interaction remains unverified.

The full registered run reported 26 passes and 25 failures. Two save-related checks passed on retry with access to Godot's user directories. Both editor checks still failed, including diagnostics from the unchanged action-bar test's parse errors. Other failures included field input, disease and treatment tests, fence tests, and three timeouts. T4 remains open because the full suite did not pass.

| Coverage | Verification evidence |
| --- | --- |
| `AC_1_1` | The queued harvest credited 99.5 points once. |
| `AC_1_2` | The shop and HUD both displayed 99 points. The shop displayed fertilizer at 15 and fence at 10. |
| `AC_1_3` | A fence purchase granted one unit and deducted 10 points once. An exact-balance fertilizer purchase left zero. The checkout test rejected reentrant confirmation. |
| `AC_1_4` | Insufficient funds produced feedback and preserved the balance, HUD, and inventory. |
| `AC_1_5` | The run stayed active when gross harvests met the quota but the balance fell short. It ended in victory when the balance crossed the quota. |
| R-6 and undo | Retry reset the balance and bag. Field undo could not reverse a harvest after its points were spent. |
