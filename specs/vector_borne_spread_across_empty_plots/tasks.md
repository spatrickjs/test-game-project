# Tasks

- [x] Confirm both affected entries and the maximum range in the [brief](brief.md).
- [ ] Tune the long-range jump chance through playtesting.
- [ ] Configure the approved disease resources through the Godot Inspector and check their effective neighborhood and radius (R1–R2).
- [ ] Add fence blocking and a dedicated seeded jump stream in the shared pressure calculation. Preserve the existing model implementations and restore jump RNG state on failed turns (R1, R3–R4).
- [ ] Extend `tests/simulation/epidemiology_models_test.gd` with one- and two-gap cases, passing and failing long-range rolls, range and host controls, straight and corner fence cases at both ranges, same-turn relay, and seeded repeatability. Verify the selected resources use the configured range (R1–R4).
- [ ] Verify that SIR, SEIR, and stochastic cellular automaton each receive the shared pressure and apply their existing transitions (R1, R3).
- [ ] After implementation, run the registered suite once with `python tools/run_tests.py --godot <Godot executable>`. Compare the outcomes with the [scenarios](gherkin.feature) and check the normal manual-turn path with a controlled field setup (R1–R4).
