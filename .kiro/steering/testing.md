---
inclusion: fileMatch
fileMatchPattern: "tests/**"
---
# Testing

- Run the registered suite via `tools/run_tests.py --godot <path>`. Runtime tests extend `SceneTree`; the runner dispatches editor tests through the gated plugin.
- Pass = prints a `*_PASS` marker and `quit(0)`. Fail = `printerr("FAIL: ...")` and `quit(1)`.
- Use `_check(condition, label)` collecting into `_failures`; report all at end.
- Async tests: `_initialize` -> `_run.call_deferred()`, `await process_frame`.
- Scene tests: `load("res://field_prototype.tscn")`, `GameplayFixture.prepare` then `.start`. Drive input via `root.push_input`. Advance farmer with `QueueDriver.finish`.
- Never save scenes or resources. Temp output only under `user://` or `res://.godot/`.
- Menu property tests: `PropertyTestRunner.run_property` (>=100 iterations), traceability tag comment above each call.
- Launch editor tests through the runner so the plugin handles setup and teardown.
- Seed all RNG. Assert determinism and rollback (state, RNG, clock) on failure paths.
- New logic needs: success, rejection-without-mutation, and boundary cases.

## Runner pass criteria

`run_tests.py` requires exit 0, a `_PASS` marker, and no `ERROR:`, `WARNING:`, or `FAIL:` diagnostics. Report any atlas errors from the current run as verification failures.

## Test execution timing

Follow the [testing guidelines](../../.agents/testing-guidelines.md) for timing, reporting, and interactive checks. Use the [Android full-field benchmark](../../docs/android-full-field-benchmark.md) for the recorded device setup and workload when verifying field performance.

## Targeted checks for debugging and failure follow-up

| Changed | Run |
|---|---|
| `src/simulation/` | `tests/simulation/*` |
| `src/logic/farming`, `turns` | `tests/logic/*` |
| `src/presentation/world`, `ui` | `tests/presentation/*`, `tests/logic/field_scene_integration.gd` |
| `src/logic/menu`, `presentation/menu` | `tests/menu/*` |
| `src/logic/grid/field_grid_queries.gd` | `tests/simulation/fence_connections_test.gd`, `tests/logic/*` |
