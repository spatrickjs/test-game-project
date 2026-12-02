# Requirements for harvest points as shop currency

Players spend the same harvest points they need to win. Buying supplies reduces quota progress in exchange for tools to manage the field.

## Current behavior

[GameStateManager](../../src/logic/turns/game_state_manager.gd) starts a run at zero, adds awarded harvest points, and checks the existing quota and turn limit. The [harvest path](../../src/logic/farming/farming_controller.gd) uses [ScoringModel](../../src/simulation/models/scoring_model.gd) to multiply the crop's base reward by yield quality. The [field presenter](../../src/presentation/world/field_prototype_presenter.gd) displays progress. Purchases depend on the shop in issue #16.

## Requirements

| ID | Requirement | Gherkin |
| --- | --- | --- |
| R-1 | A successful harvest adds the full awarded reward once to the shared total. The shop balance and field HUD reflect that total. | `AC_1_1` |
| R-2 | The shop shows the available balance and each item's price in harvest points. | `AC_1_2` |
| R-3 | A purchase the player can afford grants one purchased unit for use and deducts the displayed price once. A purchase with exactly enough points succeeds and leaves zero. | `AC_1_3` |
| R-4 | An unaffordable purchase shows an insufficient-points message. The available balance, quota progress, and owned items stay the same. | `AC_1_4` |
| R-5 | The current total after spending determines quota progress and whether the player wins. Reaching or exceeding the quota through a harvest wins under the existing run rules. | `AC_1_5` |
| R-6 | A new run starts at zero. Closing the game discards the run's points. | Run lifecycle check |

The [Gherkin scenarios](gherkin.feature) define the player-visible acceptance criteria. The [brief](brief.md) records the first playtest prices of 15 per fertilizer application and 10 per fence tile. Current full-quality harvest rewards remain 100 for rice, 120 for corn, and 150 for sugarcane, with the existing yield-quality multiplier.

## Scope boundaries

Issue #16 supplies the shop interface, item catalog, and owned-item behavior. Save and resume, infection-based harvest penalties, and making additional treatments available in the field are separate work. The 25-point fungicide and bactericide prices are provisional until those treatments are available through normal gameplay.
