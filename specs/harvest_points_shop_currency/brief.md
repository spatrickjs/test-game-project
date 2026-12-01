# Brief for using harvest points as shop currency

[GitHub issue #17](https://github.com/spatrickjs/test-game-project/issues/17) depends on the [shop in issue #16](https://github.com/spatrickjs/test-game-project/issues/16).

## Overview

Players earn harvest points by harvesting crops. They use the same total to buy treatments and prevention items, such as fences, and to make progress toward the existing win quota.

## Feature scope

- A harvest that awards points adds the full reward to the shared harvest-point total.
- The shop displays the current spendable balance and each item’s price in harvest points.
- An affordable purchase makes the item available for use and deducts its displayed price exactly once from the shared total, reducing the quota progress shown on the HUD.
- When the player attempts a purchase with insufficient points, the shop explains why the purchase failed. The balance, quota progress, and owned items stay the same.
- The existing win condition uses the current harvest-point total after any spending.
- A new run starts at zero harvest points. Closing the game discards the current run's points because the game does not save runs between sessions.

## Initial playtest values

- Keep the existing full-quality harvest rewards of 100 for rice, 120 for corn, and 150 for sugarcane. The existing yield-quality multiplier still applies.
- Start playtesting at 15 harvest points per fertilizer application and 10 harvest points per fence tile.
- Use 25 harvest points per fungicide or bactericide application as a provisional price once those treatments are available through the normal field flow.
- Track infection-based harvest penalties separately. Revisit treatment and prevention prices once the effect of infection on harvest rewards can be playtested.
