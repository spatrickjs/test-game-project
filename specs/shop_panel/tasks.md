# Implementation plan for the shop panel

## Task dependency graph

```mermaid
flowchart TD
    T1["T1 Catalog and checkout logic"] --> T2["T2 Tool Bag and field action integration"]
    T1 --> T3["T3 Shop panel and HUD wiring"]
    T2 --> T4["T4 Acceptance checks and final verification"]
    T3 --> T4
    T1 --> T5["T5 Connect live harvest points after issue 17"]
    T4 --> T5
```

## Tasks

- [x] **T1 Catalog and checkout logic.** Define the seven items and prototype prices, add session-owned bag quantities, and implement validated purchase and debit with a test balance dependency. Covers R-1 and R-2, AC-1.1 through AC-1.4, and AC-1.9. Checkout tests are registered for T4.
- [x] **T2 Tools Bag and field action integration.** Wire all seven buttons with count and availability, reuse Fertilizer and Fence, and connect Insecticide to the existing action path. Integrate reservation, arrival-time consumption, release, and undo restoration. Depends on T1. Covers R-3 and AC-1.6 through AC-1.8. Bag integration tests are registered for T4.
- [x] **T3 Shop panel and HUD wiring.** Author replaceable Godot controls in the editor. Open from the existing Shop button, show prices and balance, place quantity and Purchase at bottom right, and display checkout feedback. Depends on T1. Covers R-1 and R-2, AC-1.1 through AC-1.5, and AC-1.9. The panel test is registered for T4.
- [ ] **T4 Acceptance checks and final verification.** Write focused logic and presentation checks alongside implementation, register new test executables in `tools/run_tests.py`, then run the registered suite in the final verification phase. Check layout and input on PC and Android. Depends on T2 and T3 for execution. Covers all acceptance criteria with a test balance.
- [ ] **T5 Connect and verify live harvest points.** Connect the interface to the balance and debit provided by issue #17. Verify purchases against the real starting and earned balance when the integration lands. Depends on T4 and issue #17. Covers live integration for AC-1.1, AC-1.3, AC-1.4, AC-1.5, and AC-1.9.

## Verification results

| Acceptance criteria | Evidence | Status |
| --- | --- | --- |
| AC-1.1 through AC-1.4 and AC-1.9 | `shop_panel_test.gd` and `shop_checkout_test.gd` with a test balance | Passed. |
| AC-1.5, PC | Windows debug game and `shop_panel_test.gd` | Open, browse, change quantity, and close verified with a mouse. The automated mouse test purchased with a test balance and checked insufficient funds. |
| AC-1.5, Android | On-device touch check | Pending. No Android SDK or connected device was available for verification. |
| AC-1.6 through AC-1.8 | `shop_bag_test.gd` and Windows debug game | Verified the three-slot layout in Windows. Automated checks cover stock, action use, simulated touch swipes and taps, and mouse-wheel scrolling. Physical Android verification remains pending. |
| Registered suite | `python tools/run_tests.py --godot <Godot executable>` | All three shop tests passed. The suite exited 1 with failures outside the shop tests, including existing script parse errors, editor and save-directory access errors, and gameplay assertions. |
| Live harvest-point checkout | Integrated gameplay with the balance from issue #17 | Pending issue #17 |
