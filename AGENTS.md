# Codex entry point

Turn-based isometric crop-disease education prototype for Android, with PC development controls. Preserve existing project decisions; gameplay parameters are fictional, not calibrated agricultural predictions.

## Load context on demand

- Before implementation: read [.agents/spec-driven-workflow.md](.agents/spec-driven-workflow.md).
- When preparing a GitHub issue or local ticket, read [.agents/issue-creation.md](.agents/issue-creation.md).
- For code, scene, or resource changes: read [.agents/architecture.md](.agents/architecture.md).
- When planning verification, changing tests, or finishing implementation: read [.agents/testing-guidelines.md](.agents/testing-guidelines.md).
- For entry points, reusable modules, and known documentation drift: consult [repo-findings.md](repo-findings.md); read only relevant sections.
- For Android field-performance work, consult the [on-device full-field benchmark](docs/android-full-field-benchmark.md) for the test setup, measurements, and their limits.

Search symbols and open relevant functions rather than loading entire large files. Keep changes within the requested scope. Preserve authored assets and existing scene wiring. If requirements conflict with implementation, report the discrepancy rather than inventing intended behavior.

Keep this file an index. Put constraints in architecture, verification rules in testing, process in workflow, and verified discoveries in findings; update only the owning file when facts change.
