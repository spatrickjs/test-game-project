# Encyclopedia implementation tasks

- [ ] Confirm the book panel asset and map each playable disease to its actual stage visuals and in-game terminology. Covers AC_4_1 through AC_4_3 and AC_6_2.
- [ ] Implement the versioned content loader and author the full tutorial and disease catalog using [content.example.json](content.example.json). Verify unique IDs, complete catalog coverage, and resolvable textures. Covers AC_2_1, AC_4_1 through AC_4_3, and AC_6_1.
- [ ] Integrate session discoveries with committed field state and New Game. Cover initial presence, first appearance, retention after removal, rejected changes, and reset followed by rediscovery. Covers AC_3_1 through AC_3_3.
- [ ] Assemble the reusable two-panel book and connect it to the field presenter. Exercise modal input, tutorial and profile navigation, locked profiles, overflow, and carousel controls. Covers AC_1_1, AC_2_1, AC_3_1, AC_5_1, and AC_6_1 through AC_6_2.
- [ ] Run the registered Godot suite after implementation and perform the [Gherkin acceptance checks](gherkin.feature), including Android touch and PC interaction. Verify that the field and turn are preserved across open and close, including when a farmer action is pending. Record results against the [requirements](requirements.md).
