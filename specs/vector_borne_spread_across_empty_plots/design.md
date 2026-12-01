# Design

## Current behavior

[SimulationController](../../src/simulation/simulation_controller.gd) gets candidates by disease neighborhood and `dispersal_radius`, then sums pressure from compatible infectious crops using distance decay. Geometry does not inspect intervening cells. The [epidemiology suite](../../tests/simulation/epidemiology_models_test.gd) already verifies dispersal over a grass tile with a radius of two. [DiseaseData](../../src/data/resources/disease_data.gd) defaults to radius one, and the two currently flagged vector-borne resources inherit that default.

## Proposed change

Keep fence checks and long-distance jumps in the shared transmission pressure calculation. Pass the resulting pressure to the selected model through the existing interface. Preserve the SIR, SEIR, and stochastic cellular automaton implementations so the final model can be selected independently of this feature.

Use the existing `dispersal_radius` property on the selected disease resources and configure it to three through the Godot Inspector. Reuse the existing neighborhood, host checks, and distance decay. Candidates in the outermost ring require a low-probability roll per eligible source and target per turn. Use a dedicated seeded stream for jump rolls to preserve the cellular automaton's random draw sequence. Restore that stream to its prior state if turn evaluation fails. Tune the chance during playtesting and use controlled outcomes in automated tests.

For R4, read fence state from the start-of-turn snapshot. At any eligible distance, check intervening tiles touched by the direct line between the plot centers, including tiles touched only at a corner. Reject a blocked contribution before making any long-range roll for it.

For R5, use active insecticide on the source to scale nearby pressure or the long-range jump chance. Apply the reduction once per route and keep the existing treatment duration and model transitions.
