# Brief for undoing queued field actions

Original pending-action scope [GitHub issue #6](https://github.com/spatrickjs/test-game-project/issues/6)

## Overview

Add an **Undo** button to the field HUD so players can correct their most recent queued action while it is pending or after it finishes.

## Feature scope

- Each press cancels the newest pending action if one exists, including actions queued by dragging. The remaining actions execute in their original order. With an empty queue, each press reverses the latest successful queued action from the current turn during active field play and refunds its action point.
- Canceling the only pending action while the farmer is walking stops the farmer and frees the plot. A late arrival for the canceled action has no effect.
- Canceling a crop move after the farmer visits the source but before delivery leaves the crop at the source and frees both reserved plots.
- Use the existing `FarmingController` queue and `action_queue_changed` flow to refresh plot reservations, highlights, farmer movement, and Next Turn availability. Next Turn becomes available after the final pending action is canceled if the game otherwise allows it.
- Undo is disabled when there are neither pending actions nor completed actions available to undo. With an empty queue, Undo is also disabled while the action cap prevents a full refund. The button becomes available again when there is room to refund the point. A successful Next Turn or field reset clears completed-action history. The button responds to a mouse click in the editor and a tap on Android.
- A committed edit outside the queue clears completed Undo history if it overlaps state any entry would restore. Unrelated or rejected edits preserve history.
- Place Undo in the middle of the field HUD by default. Allow designers to move and customize the button directly in the Godot editor without editing a script. Undo button icon should be an exported property.

## Open questions

None identified.
