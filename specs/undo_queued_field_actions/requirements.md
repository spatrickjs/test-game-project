# Requirements for undoing queued field actions

The [brief](brief.md) defines scope. The [Gherkin scenarios](gherkin.feature) use the acceptance IDs below. [Repository findings](repo-findings.md) document the current behavior and implementation constraints.

| Acceptance ID | Required behavior |
| --- | --- |
| AC_1_1 | Each Undo press removes exactly the newest pending action, including actions queued by dragging. Release that action's reservations and queued highlights immediately. Canceling spends no action and applies no field changes. |
| AC_1_2 | Execute surviving actions in enqueue order. Preserve previously completed changes and their spent actions during pending cancellation. |
| AC_2_1 | Canceling the only pending action stops the farmer and frees the plot. A late arrival for the canceled action cannot apply it or spend an action. |
| AC_3_1 | Canceling a crop move between source visit and delivery leaves the crop at its source and the destination intact. Release both reservations and queued highlights, clear the carried-crop visual, and spend no action. |
| AC_4_1 | After the final cancellation, keep Undo enabled if completed history is available. Restore Next Turn availability according to its existing eligibility rules. |
| AC_4_2 | Disable Undo when the queue is empty and either completed history is empty or the action cap prevents a full refund. Reevaluate availability when the remaining action points or cap changes. Pending cancellation remains available during active play regardless of refund capacity. Attempted activation of a disabled button leaves the queue, field, action count, and history intact. |
| AC_5_1 | The field HUD button accepts a mouse click in the editor and a tap on Android. |
| AC_6_1 | Place Undo in the middle of the default field HUD. Designers can reposition and style it in the Godot editor, set its icon through an exported property, and use the edited button without changing scripts. |
| AC_7_1 | With an empty queue, each Undo press reverses the most recent successful queued action in the current turn. Restore its field changes and gameplay side effects, including both plots of a crop move, harvest totals and score, and treatment state where applicable. Treatment reversal restores effects across all affected cells, cooldowns, resistance usage, enhancer-use history, mistakes, events, and any resources spent. Refund exactly one action point and refresh the field and HUD. Failed actions create no history entry. |
| AC_7_2 | Clear completed history after a successful turn advance or field reset. A rejected turn advance preserves eligible history. Undo never rewinds the turn clock. |

Undo prioritizes pending entries, including the active action when it is the newest. Undo is available during active field play. Each successful queued harvest in the playable scene contributes to the score and harvest totals exactly once. A harvest that triggers the victory screen ends active play and disables Undo. Completed history is session-local. Redo and cross-turn undo are outside feature scope.

If the configured action cap prevents refunding a full point, reject direct requests for completed reversal and preserve the entry for retry when room is available. A rejected Undo preserves the queue, completed history, field, and action budget. A committed edit outside the queue clears the entire completed Undo stack if it changes state any entry would restore, including plot state, shared treatment bookkeeping and resources, or harvest accounting. Unrelated and rejected edits preserve completed history. A surviving queue head keeps its movement or work progress when a later entry is canceled. Activating Undo over the HUD performs one operation and issues no field intent.
