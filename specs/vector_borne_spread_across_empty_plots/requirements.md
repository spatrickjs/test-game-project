# Requirements

These criteria apply to Rice Tungro and Red-Striped Soft Scale Insect, as agreed in the [brief](brief.md).

- **R1. Gap transmission.** A selected vector-borne disease can spread directly from an infectious crop to a susceptible compatible crop across one or two unplanted plots in a turn. Across two empty plots, a low-probability jump must occur before the source contributes pressure. Nearby spread is more likely under equivalent conditions. The disease model determines the resulting exposure or infection.
- **R2. Host and range boundaries.** An unplanted plot acquires no crop disease state and cannot become a source. Incompatible hosts, noninfectious sources, and sources outside the configured neighborhood contribute no pressure. The initial maximum is three tiles for selected entries. Other entries retain their configured behavior.
- **R3. Turn consistency.** Use start-of-turn state for transmission. A crop that acquires infection during the turn contributes pressure from a later turn only if it is infectious at that turn's start. Identical seeds and inputs produce identical results.

- **R4. Fence blocking.** A fence on an intervening plot blocks the selected vector-borne disease when the direct line between the centers of the source and target plots crosses or touches the fenced tile, including at a corner.

- **R5. Insecticide suppression.** Active insecticide on a vector-borne source lowers nearby transmission pressure and the chance of rare jumps. At full potency, both are halved. Existing infection progresses through the disease model. The reduction expires with the treatment and fences still fully block the route.

Scope covers spatial transmission during normal field turns. Vector entities, persistent contamination in empty plots, and new visuals are outside scope.
