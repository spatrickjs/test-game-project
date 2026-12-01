# Brief for vector-borne disease spread across empty plots

## Overview

A player who leaves an unplanted plot between crops can still see a vector-borne disease spread to the crop on the far side. This is a fictional field mechanic for GitHub issue [#19](https://github.com/spatrickjs/test-game-project/issues/19). This draft uses the issue title and repository behavior.

## Feature scope

- Allow spread across one empty plot and occasional direct spread across two empty plots in a single turn. Nearby spread should be more likely when other conditions match.
- Keep the gap free of crop disease state and use the existing manual turn and disease progression.
- A fence between the source and receiving crop stops transmission from that source.
- A diagonal line that touches the corner of an intervening fenced tile counts as blocked.

## Open questions

- Confirm which vector-borne diseases receive the extended range. The draft proposes both currently flagged entries, Rice Tungro and Red Striped Soft Scale Insect.
- Tune the long-range chance for playability. The first draft caps direct spread at three tiles, enough to cross two empty plots in a straight row.
