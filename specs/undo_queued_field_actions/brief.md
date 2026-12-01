# Brief for undoing queued field actions

Source [GitHub issue #6](https://github.com/spatrickjs/test-game-project/issues/6)

## Overview

Add an **Undo** button to the field HUD so players can correct their most recent queued action before it affects the field or spends an action.

## Feature scope

- Each press cancels the newest pending action, including actions queued by dragging across plots. The remaining actions execute in their original order, and completed actions stay applied.
- Canceling the only pending action while the farmer is walking stops the farmer and frees the plot. A late arrival for the canceled action has no effect.
- Canceling a crop move after the farmer visits the source but before delivery leaves the crop at the source and frees both reserved plots.
- Use the existing `FarmingController` queue and `action_queue_changed` flow to refresh plot reservations, highlights, farmer movement, and Next Turn availability. Next Turn becomes available after the final pending action is canceled if the game otherwise allows it.
- Undo is disabled when the queue is empty. The button responds to a mouse click in the editor and a tap on Android.
- Place Undo in the middle of the field HUD by default. Allow designers to move and customize the button directly in the Godot editor without editing a script. Undo button icon should be an exported property.

## Open questions

None identified.
