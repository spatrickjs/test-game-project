---
inclusion: always
---
# Workflow (context-efficient)

1. Identify layer. Read only that layer's steering file and the target file.
2. Prefer `rg` and symbol searches. Open the relevant line ranges.
3. Large files (`field_world_view.gd`, `farming_controller.gd`, `field_prototype_presenter.gd`): read the needed function only.
4. Do not re-read files already in context.
5. Plan multi-file edits in up to five bullets. Keep all five new feature files (`brief.md`, `gherkin.feature`, `requirements.md`, `design.md`, and `tasks.md`) together in `specs/<feature_name>/`. Follow the [spec-driven workflow](../../.agents/spec-driven-workflow.md) for requirements, scope, and cross-layer approval. An explicit instruction to implement a supplied specification already provides approval for that scope.
6. Smallest diff. No refactors, renames, or reformatting outside the task.
7. Follow the [testing guidelines](../../.agents/testing-guidelines.md) for verification. Run the registered suite in one final phase after implementation. Review links and content for documentation-only changes.
8. Report: files changed, tests run, result. No restating code.
9. Ask one question when blocked; do not guess at scene/resource wiring.
10. Keep steering files short. Move detail into fileMatch files, not `always` ones.

## Art and visual mappings

When a task requires mapping art tiles to code (e.g. connection mask → atlas coords), ask the user rather than pixel-analysing the PNG. Isometric art fails pixel analysis because the central post/base occupies all quadrants.
