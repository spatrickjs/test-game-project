# Requirements for the shop panel

## Summary

Players can spend harvest points on treatments and prevention items during play, then select purchased items from the Tools Bag. This specifies [issue #16](https://github.com/spatrickjs/test-game-project/issues/16) and uses the decisions in the [intake brief](brief.md).

## Scope

- The shop panel, catalog, quantity and total, checkout, and Tools Bag availability are in scope. Use standard Godot controls with replaceable styling and assets.
- Earning harvest points and setting the starting balance belong to [issue #17](https://github.com/spatrickjs/test-game-project/issues/17). Custom art, save persistence, and changes to treatment effects or fence rules are outside this feature.

## Current behavior

The field scene has a `HUD/ShopButton` with press feedback and a “Shop coming soon” tooltip. The presenter controls visibility and registers the button for GUI input, with no handler to open a shop. The existing Tools Bag already contains Fertilizer and Fence buttons. Field actions are queued and applied on arrival through `FarmingController`.

## Requirements

| Requirement | Acceptance criterion | Observable behavior |
| --- | --- | --- |
| R-1 Browse | AC-1.1 | The existing Shop button opens the panel during play. It displays the current harvest-point balance, all seven selectable items with name, purpose and unit price, and Purchase at bottom right with the quantity control beside it. |
| R-1 Browse | AC-1.2 | Changing quantity displays unit price × quantity without changing the balance or bag. |
| R-2 Checkout | AC-1.3 | One successful confirmation deducts the displayed total once, updates the displayed balance, and adds the selected quantity to the appropriate Tools Bag item. |
| R-2 Checkout | AC-1.4 | Insufficient funds produce an explanation and preserve the balance and bag contents. |
| R-1 Browse | AC-1.5 | Players can open, browse, select quantity, and buy using Android touch and a PC mouse. |
| R-3 Tools Bag | AC-1.6 | All seven item buttons are reachable in a three-slot bag by swiping horizontally or using a mouse wheel. The scrollbar stays hidden and the outer slots are dimmer than the centered slot. Each item shows its owned count and is disabled at zero. Fertilizer and Fence use their existing buttons. |
| R-3 Tools Bag | AC-1.7 | Successful treatment, fertilization, or fence placement consumes one unit at completion. The button disables when its count reaches zero. |
| R-3 Tools Bag | AC-1.8 | Selection, queuing, cancellation, and invalid actions preserve the owned count. |
| R-2 Checkout | AC-1.9 | The player can spend the full balance on any positive whole quantity they can afford. |

The [Gherkin scenarios](gherkin.feature) use matching acceptance IDs. Prototype prices are Fertilizer and Fence at 2, Fungicide, Bactericide, and Insecticide at 4, and Protectant Fungicide and Crop Enhancer at 6 harvest points per unit. Verify checkout with a test balance until #17 provides live balance and debit.
