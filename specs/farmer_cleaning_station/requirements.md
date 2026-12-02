# Requirements for the farmer cleaning station

## Summary

The player visits the cleaning station and scrubs the farmer's gloves, boots, and shovel. Completing the set clears carried disease and temporarily protects the farmer from picking it up again. [Feature brief](brief.md) · [GitHub issue #11](https://github.com/spatrickjs/test-game-project/issues/11)

## Scope

The feature covers the field station, farmer arrival, the equipment panel, mouse and touch scrubbing, clean status between visits, and the effect on farmer disease pickup. It uses the existing farmer disease-carrying mechanic. [GitHub issue #9](https://github.com/spatrickjs/test-game-project/issues/9)

## Current behavior

- The field view maps viewport taps to field cells and filters out coordinates outside the crop grid. The presenter already handles farmer arrivals for queued field actions. [Field view](../../src/presentation/world/field_world_view.gd#L837) · [Field presenter](../../src/presentation/world/field_prototype_presenter.gd#L965)
- The farming controller tracks carried diseases and uses them during field actions. [Farming controller](../../src/logic/farming/farming_controller.gd#L624)

## Requirements

### R-1 Visit the station and browse equipment

- **AC-1.1** When the player taps the station in the grass above the produce truck and left of the fence, the farmer walks there. The cleaning panel opens on arrival.
- **AC-1.2** The panel shows the gloves, boots, and shovel one at a time. Next unlocks once the current item is clean. Previous returns to earlier items.
- **AC-1.3** If the farmer carries no disease, tapping the station has no effect. Cleaning cannot grant pickup protection before the farmer has carried a disease.

### R-2 Scrub equipment and retain completed items

- **AC-2.1** The player scrubs by dragging over dirt with a finger on Android or a mouse on PC. The brush follows the drag, contacted dirt fades, and the displayed progress increases. The panel marks the item clean when all its dirt is removed.
- **AC-2.2** Dragging without contacting dirt leaves progress unchanged.
- **AC-2.3** When the player closes and reopens the panel, fully cleaned items remain clean and unfinished items restart at zero progress. Remember clean status without any continuous processing while the panel is closed.

### R-3 Complete the set and protect the farmer

- **AC-3.1** Cleaning the last of the three items shows a full-set completion indicator, clears the farmer's carried disease, and prevents new disease pickup for at least five turns.

[Gherkin scenarios](gherkin.feature) use the same acceptance criterion IDs.
