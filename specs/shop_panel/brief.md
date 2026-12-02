# Brief for the shop panel

## Overview

[Issue #16](https://github.com/spatrickjs/test-game-project/issues/16) adds an in-game shop where players can spend their balance on crop treatments and prevention items for later use on the farm. The field HUD already has a Shop button with press feedback and no shop-opening handler.

## Feature scope

- Open the panel during play using the existing Shop button. Use standard Godot panels and buttons so the visual assets can be replaced later.
- Show selectable item buttons for Fungicide, Bactericide, Protectant Fungicide, Crop Enhancer, Insecticide, Fertilizer, and Fence. Show each item's name, purpose, and unit price in harvest points.
- Show the player's current spendable harvest points. [Issue #17](https://github.com/spatrickjs/test-game-project/issues/17) will add the harvest-point currency and starting balance in a follow-up.
- Place Purchase at the bottom right with a quantity control beside it. Update the displayed total when the quantity changes.
- On a successful purchase, deduct the displayed total once, update the balance, and add the purchased quantity to the Tools Bag. On insufficient funds, explain the failure and preserve the balance and bag contents.
- Support browsing and purchasing with touch on Android and a mouse on PC.

## Decisions

- Use tunable prototype unit prices in harvest points. Fertilizer and Fence cost 2 each. Fungicide, Bactericide, and Insecticide cost 4 each. Protectant Fungicide and Crop Enhancer cost 6 each. Revisit these values after issue #17 sets the harvest payout, with a target of roughly two routine purchases per typical harvest. Scenario balances are test fixtures.
- Allow any positive whole-number purchase quantity the player can afford. Larger requests fail with the insufficient-funds message and leave the balance and bag unchanged.
- Keep all seven item buttons in a compact, horizontally scrollable Tools Bag with their owned quantities. Reuse the existing Fertilizer and Fence buttons. An item button is disabled at zero, becomes selectable after a purchase, and is disabled again when the last unit is used.
- Consume one unit when its treatment, fertilization, or placement successfully completes. Selecting or queuing an action, canceling it, or attempting an invalid action preserves the quantity.
- Build and verify the shop against a test balance while issue #17 is pending. Live checkout uses the balance and debit supplied by issue #17 once connected.
