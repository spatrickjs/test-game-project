# Tasks

- [x] Add adjustable vignette shader and runtime overlay.
- [x] Expose settings on FieldPrototype without modifying the authored scene.
- [x] Verify viewport coverage and input pass-through with vignette_test.gd.
- [x] Finish registered suite and record results (suite failed; see below).
- [x] Verify appearance interactively (Windows Mobile renderer, 1280x720).

Android device rendering/touch has not been tested. The authored field scene
is unchanged by this feature. Existing terrain atlas/import errors occur during
scene loading; editor checks also fail outside the sandbox.

Verification command: `python -u tools/run_tests.py --godot <Godot 4.7.2 executable>`.
Vignette and field prototype smoke checks passed. Full output is in
`.godot/vignette_suite.txt`; the two editor checks were retried outside the
sandbox in `.godot/vignette_editor_recheck.txt` and still failed. Other failures
include disease/session expectations, camera expectations, missing terrain
imports/atlas tiles, and a null-reference timeout in fence containment.
