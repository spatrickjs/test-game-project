# Brief for using harvest points as shop currency

[GitHub issue #17](https://github.com/spatrickjs/test-game-project/issues/17) depends on the [shop in issue #16](https://github.com/spatrickjs/test-game-project/issues/16).

## Overview

Players earn spendable harvest points by harvesting crops and spend them in the shop on items such as treatments and fences.

## Feature scope

- A harvest that awards points adds the full reward to the spendable balance.
- The shop displays the current spendable balance and each item’s price in harvest points.
- An affordable purchase makes the item available for use and deducts its displayed price exactly once.
- When the player attempts a purchase with insufficient points, the shop explains why the purchase failed and leaves the balance and owned items unchanged.

## Open questions

- What starting balance and item prices should the shop use?
- When does the spendable balance reset, and is it saved between play sessions?
- Does spending harvest points affect any harvest score or goal progress shown elsewhere in the game?
