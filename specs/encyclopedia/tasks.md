# Encyclopedia implementation tasks

- [x] First, write and register the encyclopedia tests in `tools/run_tests.py`. Cover session discovery and reset, modal field and turn preservation, content validation, and rendering both panels. Keep the tests unrun until implementation is complete.
- [x] Confirm the book panel asset and map each playable disease to its actual stage visuals and in-game terminology. Covers AC_4_1 through AC_4_3 and AC_6_2.
- [x] Implement the versioned content loader and author the full tutorial and disease catalog using [content.example.json](content.example.json). Verify unique IDs, complete catalog coverage, and resolvable textures. Covers AC_2_1, AC_4_1 through AC_4_3, and AC_6_1.
- [x] Integrate session discoveries with committed field state and New Game. Cover initial presence, first appearance, retention after removal, rejected changes, and reset followed by rediscovery. Covers AC_3_1 through AC_3_3.
- [x] Assemble the reusable two-panel book and connect it to the field presenter. Exercise modal input, tutorial and profile navigation, locked profiles, overflow, and carousel controls. Covers AC_1_1, AC_2_1, AC_3_1, AC_5_1, and AC_6_1 through AC_6_2.
- [x] Expose typed Inspector fields for drag-and-drop assignment of all configurable encyclopedia assets.
- [ ] Verify that replacing book artwork and a carousel texture through the Inspector updates the rendered book. Covers AC_6_4.
- [x] Configure the Android export to include the production JSON and all encyclopedia assets, including dependencies loaded through JSON paths. Covers AC_5_1 and AC_6_3.
- [ ] Run the registered Godot suite once, after all implementation tasks are complete. Perform the [Gherkin acceptance checks](gherkin.feature) on PC and in the exported Android build. Verify that the field and turn are preserved across open and close, including when a farmer action is pending. Record results against the [requirements](requirements.md). If final verification fails, fix the issue and rerun affected checks in accordance with the [testing guidelines](../../.agents/testing-guidelines.md).


## Verification

Godot 4.7 stable Mono on Linux. The registered suite ran through `tools/run_tests.py`. The encyclopedia test and the all-disease introduction test passed in follow-up checks. The clean checkout reproduced failures in the same 24 existing test executables. With the Android preset present, the Mono editor also reports an `EditorSettings` error while shutting down ADB. The Inspector builder assertions passed on follow-up.

| Acceptance | Evidence |
| --- | --- |
| AC_1_1 | Desktop pointer opened and closed the book. With a removal queued, the modal preserved the active crop, farmer position, pending action ID, and turn. Removal completed after close. The registered test also exercised Escape. |
| AC_2_1 | Four tutorial pages cover planting Sugarcane, Rice, and Corn, field tools, scoring, and disease spread. The tutorials render with zero discoveries. |
| AC_3_1 | All nine deterministic automatic introductions recorded the committed identity. The presentation test checked locked and unlocked profile access, rejected seeding, and detached discovery snapshots. The authored initial field is clear. |
| AC_3_2, AC_3_3 | Removal retained the discovery. Field initialization reset the session and the same disease unlocked again after reseeding. |
| AC_4_1, AC_4_2, AC_4_3 | Compared the nine mature sprites with the healthy variants and checked the 36 texture paths against the field assets. The desktop Rice Blast carousel rendered a stage image and advanced with Next. The packed-content check rendered all four labeled stages for each profile. The files include eight draft explanations, the catalog's Rice Blast playtest status, and the fictional simulation notice. |
| AC_5_1 | Desktop checks used pointer events for Book, both dropdowns, Next, and Close, plus wheel input for independent overflow. The check selected popup entries through the selection signal. Physical Android touch and popup keyboard selection remain unverified. |
| AC_6_1, AC_6_2 | The registered test validated versioned content and rendering on both sides. Loading the Android preset's exported ZIP with Godot rendered both panels of all 13 pages. |
| AC_6_3 | The Android preset ZIP contains production JSON, both book textures, the scene, the artwork resource, and all 36 imported stage textures. APK installation and device checks remain blocked by missing Android export templates and Android and Java SDK tooling. |
| AC_6_4 | Assigning replacement resources to the exported artwork fields rendered both replacement textures in the desktop fixture. A FileSystem-dock drag through the Inspector remains unverified. |

The encyclopedia uses the BookButton icon and the supplied `assets/art/background/book_panel.png` in a reusable two-page layout. The playable scene exposes crop management tools, so the profiles describe those tools.
