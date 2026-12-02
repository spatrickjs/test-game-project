# Brief for vector-borne disease spread across empty plots

## Overview

A player who leaves an unplanted plot between crops can still see a vector-borne disease spread to the crop on the far side. This is a fictional field mechanic for GitHub issue [#19](https://github.com/spatrickjs/test-game-project/issues/19). This draft uses the issue title and repository behavior.

## Feature scope

- Allow spread across one empty plot and occasional direct spread across two empty plots in a single turn. Nearby spread should be more likely when other conditions match.
- Keep the gap free of crop disease state and use the existing manual turn and disease progression.
- A fence between the source and receiving crop stops transmission from that source.
- A diagonal line that touches the corner of an intervening fenced tile counts as blocked.

## Decisions

- Rice Tungro and Red-Striped Soft Scale Insect both get the rare jump.
- Spread can jump across up to two empty plots in a row. Playtesting will determine how often that happens.
