# Tasks
- [x] Implement isolated static-frame sway and reversible mode controls.
- [x] Attach script through editor and inspect scene diff (only script reference and attachment).
- [x] Verify isolation, mode switching, shared textures, and authored positions.
- [x] Visually inspect sway in game; runtime log has no tree-sway/shader errors.
- [x] Finish registered suite (failed on other project checks; log: .godot/tree_sway_suite.txt).

Targeted tree_sway_test.gd passed after limiting copies to painted sources and
sharing textures. Windows preview checked; Android performance is unmeasured.
Original atlas frames remain authored and are restored by Original Frames mode.
Full-suite command: `python -u tools/run_tests.py --godot <Godot 4.7.2 executable>`.
The suite includes existing terrain atlas, disease, camera and fence failures;
the affected tree-sway test was rerun and passed after the copy fix.
