# Design for the shop panel

## Affected layers and files

| Layer | Location | Proposed change | Requirements |
| --- | --- | --- | --- |
| Data | `src/data/` | Define an Inspector-tunable catalog with stable item IDs, display names, purposes, unit prices, and existing field action mappings. | R-1, R-2 |
| Logic | `src/logic/` and `src/logic/farming/farming_controller.gd` | Own session bag quantities and purchase validation. Integrate stock checks with action queuing, arrival, and undo. Accept a session-level harvest-point balance and debit dependency. | R-2, R-3 |
| Presentation | `field_prototype.tscn`, `src/presentation/world/field_prototype_presenter.gd`, and shop/Tools Bag controls | Connect the existing Shop button, display detached state, and route purchase and item selection intents. Preserve Fertilizer and Fence controls and add any missing item buttons. | R-1, R-2, R-3 |

## Behavior and state

- Author the shop in the Godot Editor with standard panel, label, and button controls. Wire references through the Inspector. Register the shop as HUD input so interacting with it cannot trigger a field action. Provide a close control and close the panel when leaving gameplay. Render the current balance, selection, unit price, quantity, and total from the relevant state. Default the quantity to one when selecting an item.
- Use a single buy handler for mouse and touch. Validate the catalog ID, positive whole quantity, available funds, and representable totals and counts before debiting. On an accepted debit, commit the staged bag addition and refresh both views after the complete transaction. A failed debit leaves the bag unchanged. If the currency provider is unavailable before #17, show that checkout is unavailable. Inject a test provider for verification.
- Start each field session with zero owned units. Derive bag labels and button availability from authoritative quantities. Reuse the existing action kinds and treatment mappings. The current presenter has routes for four treatments, while Insecticide already has a Logic action kind and treatment mapping and needs a presentation route.
- Put the Tools Bag row in a three-slot `ScrollContainer` with its scrollbar hidden. Swipes snap to the nearest tool on release, and the mouse wheel advances one slot. The center item stays bright while outer items fade. Clipped controls stay outside world input hit tests.
- Reserve one available unit per accepted queued action to prevent multiple actions from claiming the same stock. Reservation leaves the displayed owned count intact. Release reservations on cancellation or failed arrival. On successful arrival, commit the field action and inventory decrement before publishing updates. If existing undo reverses a completed item action, restore its unit with that reversal. Leave existing treatment and placement validation in force.

## Verification

| Acceptance criteria | Verification |
| --- | --- |
| AC-1.1, AC-1.2, AC-1.5 | Check panel layout, catalog, total updates, and input using a PC mouse and Android touch. Confirm shop input does not trigger field actions. |
| AC-1.3, AC-1.4, AC-1.9 | Exercise successful, rejected, and full-balance checkout with an injected balance. Check a single debit per confirmation, bag additions, and unchanged state on rejection. |
| AC-1.6, AC-1.7, AC-1.8 | Verify bag buttons and counts, then exercise successful arrival, cancellation, invalid actions, competing queued uses, and completed-action undo with the existing gameplay fixture. |

Run the registered suite during final implementation verification. Track live harvest-point checkout separately until #17 is connected.
