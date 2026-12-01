---
inclusion: auto
name: game-acceptance-criteria
description: Use when analyzing, designing, implementing, or testing game features. Ensures implementation follows the Gherkin acceptance criteria.
---

# Game Acceptance Criteria

The project uses Gherkin feature files to define expected game behavior.

## Rules

For new features, start with `.kiro/specs/<feature>/brief.md`. Use the [brief template](../specs/templates/brief.md) to capture the feature overview, player-facing scope, and open questions before drafting Gherkin scenarios.

1. Always consult the relevant Gherkin feature file before implementing a feature.
2. Treat Gherkin scenarios as acceptance criteria.
3. Do not introduce functionality that contradicts existing scenarios.
4. Identify missing, ambiguous, or conflicting requirements before implementation.
5. Trace each in-scope scenario to implementation and verification. Report any scenario that remains unverified.
6. Update Gherkin when approved requirements change.

## Feature References

Find the relevant scenarios in `features/` and check the matching spec under `.kiro/specs/` for any feature-local scenarios.

Main menu
#[[file:features/main_menu.feature]]
