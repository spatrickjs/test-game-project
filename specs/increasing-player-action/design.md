# Design for increasing the player's action allowance

## Prior behavior

[FarmingController](../../src/logic/farming/farming_controller.gd) owns the remaining points and current maximum, which defaults to 5. Its existing maximum setter clamps the remaining points and notifies budget observers. Queue admission and Undo refunds use the current budget. [TurnController](../../src/logic/turns/turn_controller.gd) begins at index 0 and, after the field simulation succeeds, increments the index and refills the existing maximum before emitting `turn_completed`. [FieldPrototypePresenter](../../src/presentation/world/field_prototype_presenter.gd) and [ActionBarView](../../src/presentation/ui/action_bar_view.gd) already display both budget values.

## Implementation

- Use the existing Day 1 baseline of 5 separately from the current maximum. Define authorable growth settings with defaults of 1 extra action every 1 day, a cap enabled flag, and a total cap of 20. Expose those values in the FarmingController Inspector under Action Allowance.
- Validate the proposed configuration as a unit before adopting it. Use integer Inspector properties for the numeric settings. Check the enabled cap against the baseline. Return field-specific validation errors through the existing `PackedStringArray` and `last_error` conventions and display rejected fields in the field status when starting a game. Use the last valid settings to initialize the new session.
- Derive the new daily maximum from the destination turn index, which is the number of elapsed days. Bound the number of growth steps before multiplication. With the cap disabled, saturate at the largest representable action count.
- Apply the daily maximum and refill the remaining points together after a successful field advance and before budget and turn-completion notifications. Keep both values intact when the advance fails. Use the same budget update at new-game initialization with elapsed days set to zero. Check the UI and Undo/queue subscribers against the committed counts, including when the cap leaves the maximum unchanged.
- Reuse the existing maximum and remaining-point notifications and counter. Keep the existing setter as an immediate current-day override. Valid Inspector changes wait for new-game startup. Script defaults supply the settings in existing scenes. The playable scene wires ActionBarView to the counter beside the score through its exported references.
