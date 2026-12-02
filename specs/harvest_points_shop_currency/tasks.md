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
- [ ] **T3. Add acceptance and regression coverage.** Use the existing scoring and gameplay fixtures for harvest, purchase, failure, quota, restart, and undo cases in [design.md](design.md). Register any new executable tests in `tools/run_tests.py`. Covers `AC_1_1` through `AC_1_5` and R-6.
- [ ] **T4. Verify the completed implementation.** Run the registered Godot suite in the final verification phase and exercise the shop and HUD through normal field controls. Record evidence for each criterion and any gaps.

## Verification status

T1 and T2 are implemented. Acceptance test authoring and final gameplay verification are pending.
