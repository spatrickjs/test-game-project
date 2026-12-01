# Tasks

- [ ] Confirm disease selection and tune the long-range jump chance against the [brief](brief.md).
- [ ] Configure the approved disease resources through the Godot Inspector and check their effective neighborhood and radius (R1–R2).
- [ ] Add the seeded long-range jump roll and fence blocking in the simulation pressure calculation (R1, R3–R4).
- [ ] Extend `tests/simulation/epidemiology_models_test.gd` with one- and two-gap cases, passing and failing long-range rolls, range and host controls, straight and corner fence cases at both ranges, same-turn relay, and seeded repeatability. Verify the selected resources use the configured range (R1–R4).
- [ ] After implementation, run the registered suite once with `python tools/run_tests.py --godot <Godot executable>`. Compare the outcomes with the [scenarios](gherkin.feature) and check the normal manual-turn path with a controlled field setup (R1–R4).
