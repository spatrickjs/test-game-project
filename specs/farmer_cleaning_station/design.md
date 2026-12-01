# Design for the farmer cleaning station

## Overview

A tap on the station sends the farmer to a standing point beside it. Arrival opens a modal with one reusable scrubbing surface for the gloves, boots, and shovel. Completing the set applies the cleaning effect through the farming controller. [Requirements](requirements.md)

## Affected layers and files

| Layer or scene | Change and existing logic to reuse | Requirements |
| --- | --- | --- |
| Field scene and `FieldWorldView` | Place the station art on a dedicated, grid-aligned layer in the Godot Editor. Assign the station hit region and adjacent standing point through Inspector references. Reuse the existing touch and mouse tap recognition. | R-1 |
| `FieldPrototypePresenter` and `FarmerAgent` | Route a station tap to a walk request and open the panel after the corresponding arrival. Reuse the agent's walk and arrival signal and the presenter's modal input handling. | R-1 |
| Cleaning panel | Reuse the existing panel style and a single item display with arrow controls, dirt overlays, brush feedback, progress, and a completion indicator. | R-1, R-2, R-3 |
| `FarmingController` | Own the three clean flags and the pickup-protection counter. Reuse the existing disease-carriage state, field reset, and successful turn commit. | R-2, R-3 |

## Station interaction

- Place the station in the marked grass above the produce truck and left of the fence. Give the visible station a generous tap region and set the farmer's standing point beside it. Check the region in the existing confirmed-tap path before rejecting coordinates outside the crop grid. Convert through the canvas transform so the hit region stays aligned when the camera moves or zooms.
- Give a station walk its own request identifier and handle its matching arrival before forwarding farm-action arrivals to the controller. While a station walk is pending, consume repeated station taps and prevent a new farm action or End Turn from taking over movement. If the farmer already has queued field work, keep that work in progress and show that the station is available once the farmer is free. The walk uses no farm action or turn.
- Clear any held field input before opening the modal. Pause field interaction while the panel is open and return control to the field when it closes.

## Scrubbing and progress

- Reuse one work surface for all three item textures. Give each item a small set of normalized dirt positions on its silhouette and reuse the same dirt overlays. Use the supplied textures under `assets/art/cleaning_station/`: `gloves.png`, `boots.png`, `shovel.png`, `scrub_brush.png`, and the three dirt PNGs.
- Track one active pointer and move the brush with it. Use the brush head as the contact point. On each drag event, test the stroke segment against the visible dirt spots so fast strokes can register across a spot. Reduce only the contacted spots and derive the progress indicator from the dirt removed. A stationary press leaves progress unchanged.
- Enable Next once the displayed item is clean, and keep Previous available for earlier items. Keep unfinished spot progress while switching items during the same visit. When the panel closes, discard that progress and retain the fully clean flags in the controller. Reopening shows cleaned items with their checkmarks and unfinished items with fresh dirt. Reuse the nodes and textures across items and update them on input or selection events.

## Completion and protection

- Require a carried disease to start a station visit or accept an item completion. On the transition from two clean items to three, clear the farmer's carried diseases and set the pickup protection counter to five. Show the completion indicator until the player closes the panel. The station then stays inactive until the farmer picks up a disease again.
- Gate new pickup while the counter is positive. Decrement once after each successfully committed field turn, including turns on which the farmer takes no action. A failed turn leaves the counter untouched. After the fifth successful advance, normal pickup can resume. Leave previously committed field effects in place.
- Reset clean flags and protection when a new field session begins. After protection expires, the next successful disease pickup makes a completed set dirty again. A partial set retains its completed items between visits.

## Verification

| Acceptance criterion | Check |
| --- | --- |
| AC-1.1 | On PC and Android, tap the visible station before and after zooming or panning. Confirm the farmer walks to the standing point and that the panel opens once on arrival. Check that repeated taps and queued farm work preserve movement ownership. |
| AC-1.2 | Browse all three items with the arrows and confirm only the selected item occupies the scrub surface. |
| AC-2.1, AC-2.2 | Try slow and fast drags, stationary presses, and strokes clear of the dirt on both input types. Confirm that only scrubbed dirt fades and that the brush and progress stay aligned. |
| AC-2.3 | Finish the gloves, partially scrub the boots, then reopen. Confirm the gloves retain their checkmark and the boots restart at zero. |
| AC-3.1 | Extend the existing farmer disease-carriage tests to cover completion, clearing carried state, blocking pickup during protection, failed turns, and pickup becoming eligible again after five committed turns. |

Run the registered suite in the final verification phase and check the visual interaction on PC and Android. [Testing guidelines](../../.agents/testing-guidelines.md)
