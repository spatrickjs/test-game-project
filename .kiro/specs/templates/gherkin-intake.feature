# Copy to features/<feature>.feature. Replace placeholders and keep only applicable scenarios.
Feature: FEATURE_NAME
  As a PLAYER_ROLE
  I want PLAYER_CAPABILITY
  So that PLAYER_OUTCOME

  # Use the same acceptance criterion ID in requirements.md and the test mapping.
  @AC_1_1
  Scenario: SUCCESS_CASE
    Given STARTING_GAME_STATE
    When PLAYER_ACTION
    Then OBSERVABLE_OUTCOME

  @AC_1_2
  Scenario: REJECTION_CASE
    Given STATE_THAT_PREVENTS_THE_ACTION
    When PLAYER_ACTION
    Then OBSERVABLE_REJECTION
    And AFFECTED_STATE_IS_UNCHANGED
