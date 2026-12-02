# Design for harvest points as shop currency

## State and integration

| Layer | Existing or planned owner | Design |
| --- | --- | --- |
| Logic | [GameStateManager](../../src/logic/turns/game_state_manager.gd) | Keep `total_score` as the authoritative shared total. Reuse the existing reset, harvest commit, quota check, and score notification. |
| Logic | Shop purchase and inventory logic from issue #16 | Validate the request against the catalog and current run state. Commit the debit and inventory grant together. |
| Presentation | [FieldPrototypePresenter](../../src/presentation/world/field_prototype_presenter.gd) and the shop view from issue #16 | Send purchase intents to Logic. Refresh the HUD and shop from the committed total and surface the purchase outcome. |

Harvesting continues through the existing action commit path and awards the score produced by `ScoringModel`. Keep the full fractional score in Logic. For whole-point displays, show the available whole points by rounding down consistently in the shop and quota HUD so the displayed balance agrees with affordability. Use the full total when checking the quota.

On a purchase, resolve the current price from the shop catalog. Reject requests outside an active run, unavailable items, and insufficient funds before changing state. Validate the inventory grant and debit before committing either, and emit update signals after both have committed. A failed grant preserves the total and item count. A repeated delivery of the same purchase intent must not grant or charge twice. Separate deliberate purchases each use the latest balance. Confirm the request and inventory interfaces when issue #16 supplies them.

A purchase changes the total and leaves harvest counts and crop tallies as recorded. The field action undo path currently compares the live score snapshot with the recorded post-harvest snapshot before restoring it. Preserve that protection so undo cannot restore spent points while retaining the purchased item. Shop purchases do not enter the field undo history.

New runs reuse the existing score reset. The shop reads the current total on open and receives updates after committed changes. The integration relies on the existing run lifecycle and adds no persistence.

## Verification

| Coverage | Planned evidence |
| --- | --- |
| `AC_1_1` | Use the queued harvest path in the [shop panel test](../../tests/presentation/shop_panel_test.gd) to verify that the existing harvest path adds the awarded value once, including fractional rewards. |
| `AC_1_2` | Open the shop through normal controls and compare its balance with the quota HUD. Check fertilizer and fence prices against the catalog. |
| `AC_1_3` | Exercise above-price and exact-price purchases. Check ownership, debit, and HUD updates. Check that duplicate delivery and a failed grant cannot partially commit. |
| `AC_1_4` | Attempt an unaffordable purchase. Verify the message and unchanged balance, quota progress, and item count. |
| `AC_1_5` | Buy before reaching quota, harvest until the gross rewards would have met the quota, and verify the run continues until the current total reaches or exceeds it. |
| R-6 and regression coverage | Start a new run and verify zero points. Check whole-point display near price and quota boundaries. Verify that field undo cannot refund points already spent in the shop. |

Run the registered suite after implementation and verify the shop and HUD through the normal field controls, including Android interaction where available. Follow the [testing guide](../../.agents/testing-guidelines.md).
