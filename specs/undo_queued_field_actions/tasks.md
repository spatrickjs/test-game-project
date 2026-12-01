# Tasks for undoing queued field actions

Use the [repository findings](repo-findings.md) for source locations, state ownership, and existing test helpers.

## Task dependency graph

Each arrow points from a prerequisite to its dependent task.

```mermaid
flowchart TD
    T1["T1 · Add controller cancellation"]
    T2["T2 · Connect Undo to the presenter"]
    T3["T3 · Wire the playable scene"]
    T4["T4 · Add queue regression coverage"]
    T5["T5 · Add HUD integration coverage"]
    T6["T6 · Verify implementation"]
    T7["T7 · Track and reverse completed actions"]
    T8["T8 · Add completed-action regression coverage"]

    T1 --> T7
    T7 --> T2
    T7 --> T8
    T8 --> T6
    T1 --> T4
    T2 --> T3
    T3 --> T5
    T4 --> T6
    T5 --> T6
```

## Implementation and verification

- [ ] **T1 — Add controller cancellation.** Remove one tail entry, keep surviving actions in order, and publish the queue change after success. Preserve completed history, remaining budget, head progress, and monotonic IDs. Use the existing reservation and treatment-count queries. Covers AC_1_1, AC_1_2, AC_2_1, AC_3_1, AC_4_2.
- [ ] **T2 — Connect Undo to the presenter.** Add the exported button reference, validation, signal connection, and enabled-state refresh for pending and completed actions. Reuse queue-driven markers, carry visuals, farmer behavior, and Next Turn rules. Register Undo as a HUD input root, include it in the inspector obstacle list, and refresh it on startup, failure, play-state changes, queue/history updates, and changes to the remaining action points or cap. Disable completed Undo when there is no room for the refund and keep pending cancellation available during active play. Covers AC_1_1, AC_2_1, AC_3_1, AC_4_1, AC_4_2, AC_5_1.
- [ ] **T3 — Wire the playable scene.** Place the Undo button in the middle of the default field HUD in the Godot editor. Wire the presenter reference and assign the same GameStateManager instance to FarmingController and TurnController through the Inspector. Verify the placement and icon are editable in the Inspector. Covers AC_5_1, AC_6_1, AC_7_1.
- [ ] **T4 — Add queue regression coverage.** Extend [queued field action tests](../../tests/logic/queued_field_actions_test.gd) with repeated tail cancellation, survivor execution and budget checks, empty cancellation, stale arrival after cancel and requeue, and crop move cancellation after source visit. Reuse the gameplay fixture and queued-action driver. Covers AC_1_1, AC_1_2, AC_2_1, AC_3_1, AC_4_2.
- [ ] **T5 — Add HUD integration coverage.** Exercise actual button input via `root.push_input` with the field scene. Cover drag-enqueued actions, reservation highlight refresh, continued head movement, farmer stop, carry visual cleanup, and Undo and Next Turn state with an empty queue under the applicable game states. Verify the button disables when the cap blocks a refund, re-enables after the cap is raised, and remains available for pending cancellation at the cap. Use the existing click helper in [field_scene_integration.gd](../../tests/logic/field_scene_integration.gd). Exercise an Undo click after the only action has successfully completed and assert one operation with no field intent. Verify a queued harvest in the playable scene contributes to score and harvest totals exactly once and that a winning harvest disables Undo. Covers AC_1_1, AC_2_1, AC_3_1, AC_4_1, AC_4_2, AC_7_1, and the mouse input in AC_5_1.
- [ ] **T7 — Track and reverse completed actions.** Record detached state at final resolution and stage restoration of affected cells, treatment state and resource budget, harvest score and tallies, and one action point. Move queued harvest accounting into Logic using an optional exported GameStateManager reference on FarmingController. Preserve victory in the playable scene and harvest resolution for standalone callers without a manager. Capture treatment events and detach nested usage arrays explicitly. Publish queued commit notifications after field or treatment changes, queue removal, point debit, history insertion, and any harvest score and victory are committed. Reject reentrant Undo during those notifications. Publish reversals with fresh revisions, refresh the treatment panel, clear the whole completed stack when a committed direct edit overlaps any entry, including shared treatment or harvest state, and clear history at successful turn and reset boundaries before observers refresh, including committed-weather listeners. Covers AC_4_1, AC_4_2, AC_7_1, AC_7_2.
- [ ] **T8 — Add completed-action regression coverage.** Verify pending priority, reverse commit order including repeated edits to one plot, exact refunds, direct controller rejection at the action cap without mutation, successful retry after raising the cap, both move plots, harvest score and tally restoration, consistent state at the first notification for ordinary and winning commits, reentrant Undo rejection and normal Undo afterward during active play, victory behavior, treatment effects and resources, failed commits, whole-stack invalidation for conflicts below the top entry or in shared treatment or harvest state, history retention after unrelated or rejected edits, and history retention or expiry at each turn/reset boundary, including expiry before committed-weather and turn notifications. Covers AC_7_1 and AC_7_2.
- [ ] **T6 — Verify implementation.** After implementation and test authoring, run the registered suite once with `python tools/run_tests.py --godot <path-to-godot>` under the [testing guidelines](../../.agents/testing-guidelines.md). Check mouse click and Inspector edits in the Godot editor and tap on an Android device, including after drag enqueue and after an action finishes. Verify the layout, marker cleanup, and crop move visuals during play. Record outcomes against all acceptance IDs and identify any checks that could not be run.
