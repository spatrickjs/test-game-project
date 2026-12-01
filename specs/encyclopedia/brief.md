# Brief for the Crop Disease Encyclopedia

## Overview

Give players an in-game reference for learning the basics and looking up crop diseases they encounter on the field grid. Players can compare diseased crop stages with what they see in play and review available treatment and management options.

## Feature scope

- Open the encyclopedia with the in-game `BookButton` during active gameplay. Browse tutorial pages and independently look up discovered diseases.
- Learn how to plant each crop, what each tool button does and how to use it, how scoring works, and the basics of disease spread.
- Provide a dedicated page for each of the nine entries in the current [playable disease catalog](../../docs/DISEASE_FINALIZATION.md). Unlock each disease page the first time that disease appears on the field grid. Reset all disease discoveries when the player starts a new game.
- Show affected crops, recognizable signs, in-game treatment and management options, and an image carousel covering each diseased crop stage. Use the same terms the player sees on the field or in the tile inspector where applicable.
- Explain that simulation values are fictional and identify entries whose in-game representation is still a draft.
- Close the encyclopedia to return to the field with the same field state and turn.
- Make tutorial pages, disease profiles, and carousels readable and navigable with Android touch and PC development controls. Let players scroll vertically when page content exceeds the visible area.

## Requirements

- Store encyclopedia content in standardized JSON.
- Use a modular design with reusable layouts for tutorial and disease pages.
- Use the book asset as the encyclopedia panel. Provide two customizable panels for each page in the book asset.
- Include the production JSON and all encyclopedia assets in the Android export.
- Let authors assign all encyclopedia assets by dragging them from Godot’s FileSystem dock into Inspector fields.
