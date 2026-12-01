# Brief for the farmer cleaning station

## Overview

Add a cleaning station the player can interact with to clean farm materials and equipment in a scrubbing minigame. [GitHub issue #11](https://github.com/spatrickjs/test-game-project/issues/11)

## Feature scope

- Place the station in the marked grass patch above the produce truck and to the left of the fence. The station is interactable only while the farmer carries a disease. An eligible tap sends the farmer there and opens the pop-up on arrival.
- Show the gloves, boots, and shovel one at a time. Enable Next after the current item is clean and let the player return to earlier items. Show a completion indicator once all three are clean.
- Drag directly over dirt with a finger on Android or a mouse on PC. Show a brush following the drag, fade the dirt as it is scrubbed, and show cleaning progress.
- Fully cleaned items stay clean when the player closes and reopens the station. Unfinished items start over. Retain only a clean flag per item between visits.
- Completing the full set clears the farmer's carried disease and prevents new disease pickup for at least five turns. This uses the farmer disease-carrying mechanic in [issue #9](https://github.com/spatrickjs/test-game-project/issues/9).

