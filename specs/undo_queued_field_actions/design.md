# Design for undoing queued field actions

See [repository findings](repo-findings.md) for current queue resolution, state ownership, scene wiring, and test entry points.

## Queue cancellation

Add a Logic-layer Undo entry point and a read-only availability query. If the queue has a pending entry, pop its tail, clear `last_error`, and emit `action_queue_changed` once after mutation. If the queue is empty, try the completed history described below. With no eligible entry, return false through the existing `last_error` convention and emit no change. Keep action IDs monotonic so a stale arrival also fails when a replacement is queued for the same plot. Leave field state, revisions, action counts, RNG, and the turn clock untouched. Reservations and queued treatment counts reflect the shortened queue through existing queries.

The queue listener continues to drive the farmer from the head. Canceling a tail behind the head preserves progress toward the current stop. Canceling the sole entry stops the farmer and clears its work progress. For a move canceled after source visit, the queue refresh clears the carry visual and restores the source crop rendering from authoritative field state.

## Completed action reversal

Keep successful queued commits on a current-turn stack in Logic. Capture detached pre-action values at resolution, immediately before the commit. For a move, capture both plots at delivery. For a harvest, capture the associated score and harvest totals through GameStateManager. For treatment, capture the separate resource budget and treatment bookkeeping, including effects across the configured area, cooldowns, resistance usage, enhancer-use history, mistakes, and events. Current treatment commits write treatment state while reading the grid. Capture detached effect objects and nested usage arrays. The existing serialization-based copy omits events and shares nested usage arrays, so the undo snapshot must handle both explicitly. Have Logic own harvest accounting and its reversal, including detached per-crop tallies and whether the crop key existed. Wire the same GameStateManager used by TurnController into the queued harvest commit and remove the presenter’s accounting call. Preserve the existing victory transition when a harvest reaches the score goal. The presenter consumes the committed result for display.

Stage and validate the latest entry before applying the reversal. Restore only its affected state, refund one action point, advance affected plot revisions, and remove the history entry on success. Validate that the refund fits the configured budget before applying the reversal because the existing budget helper clamps at the maximum. Repeated reversals on the same plot must still work as revisions advance. Publish plot, budget, and relevant gameplay updates after all restored state is consistent. Use the queue refresh path to update Undo and Next Turn even though the queue is already empty. Refresh the treatment panel after treatment reversal through a shared refresh path. Leave the history entry and authoritative state intact if reversal fails. Where an out-of-band field edit conflicts with history, invalidate that history when the edit commits so reversal cannot overwrite the edit. Distinguish direct edits from queued commits because both call shared mutators. Include whole-grid mutators in the invalidation audit. Failed actions and intermediate move stops create no completed entry.

Clear history at successful turn commit or field reinitialization before observers refresh. Use the successful turn boundary because the farming turn index can change during an attempt. Preserve it on rejected turn advances and keep the simulation clock and RNG outside the undo transaction.

## HUD wiring

Add an exported `undo_button: Button` reference on the presenter, validate it with the field HUD references, and connect its `pressed` signal through `_connect_once`. Enable it for a running, playable field with either pending actions or eligible completed history. Synchronize its state at HUD initialization, setup failure, play-state transitions, and queue or history changes. Exhausting action points can still leave completed actions available for Undo. Register the button with `FieldWorldView.register_ui_input_root()` and route its `pressed` signal to the controller. Keep it outside the drag-tool dispatch and include it in the tile inspector’s HUD obstacle list. Continue evaluating Next Turn through its existing rules.

Author the button in [field_prototype.tscn](../../field_prototype.tscn) through the Godot editor. Set the default position with centered HUD anchors and wire the exported reference in the Inspector. Use the Button node's Inspector-exposed `icon` property for icon customization. Set the default label in the scene and allow scene edits to control placement, text, icon, and styling.

See [tasks](tasks.md) for acceptance coverage and verification.
