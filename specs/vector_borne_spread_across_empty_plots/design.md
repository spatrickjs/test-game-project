# Design

## Current behavior

[SimulationController](../../src/simulation/simulation_controller.gd) gets candidates by disease neighborhood and `dispersal_radius`, then sums pressure from compatible infectious crops using distance decay. Geometry does not inspect intervening cells. The [epidemiology suite](../../tests/simulation/epidemiology_models_test.gd) already verifies dispersal over a grass tile with a radius of two. [DiseaseData](../../src/data/resources/disease_data.gd) defaults to radius one, and the two currently flagged vector-borne resources inherit that default.

## Proposed change

Use the existing `dispersal_radius` property on the selected disease resources and configure it to three through the Godot Inspector. Reuse the existing neighborhood, host checks, distance decay, and model updates. Use the configured neighborhood's distance metric to identify candidates in the outermost ring, which require a low-probability roll per eligible source and target per turn. Use the seeded simulation RNG for the roll. This gives continuous models occasional turns with a long-range contribution as well as turns with zero contribution. Tune the chance during playtesting and use controlled outcomes in automated tests.

For R4, read fence state from the start-of-turn snapshot. At any eligible distance, check intervening tiles touched by the direct line between the plot centers, including tiles touched only at a corner. Reject a blocked contribution before making any long-range roll for it.
