# Requirements

Draft acceptance criteria based on the issue title and the confirmed straight and diagonal fence rules. Open decisions are listed in the [brief](brief.md).

- **R1. Gap transmission.** A selected vector-borne disease can spread directly from an infectious crop to a susceptible compatible crop across one or two unplanted plots in a turn. Across two empty plots, a low-probability jump must occur before the source contributes pressure. Nearby spread is more likely under equivalent conditions. The disease model determines the resulting exposure or infection.
- **R2. Host and range boundaries.** An unplanted plot acquires no crop disease state and cannot become a source. Incompatible hosts, noninfectious sources, and sources outside the configured neighborhood contribute no pressure. The initial maximum is three tiles for selected entries. Other entries retain their configured behavior.
- **R3. Turn consistency.** Use start-of-turn state for transmission. A crop that acquires infection during the turn contributes pressure from a later turn only if it is infectious at that turn's start. Identical seeds and inputs produce identical results.

- **R4. Fence blocking.** A fence on an intervening plot blocks the selected vector-borne disease when the direct line between the centers of the source and target plots crosses or touches the fenced tile, including at a corner.

Scope covers spatial transmission during normal field turns. Vector entities, persistent contamination in empty plots, new visuals, and changes to treatment behavior are outside the draft scope.
