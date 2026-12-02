Feature: Game audio
  Scenario: The farmer completes a queued command
    When I queue a field action
    Then I hear queue confirmation
    And I hear the action effect when the farmer commits the action

  Scenario: A turn resolves
    When I end a turn successfully
    Then I hear turn confirmation during play
    And any new outbreak or visible recovery gets one cue

  Scenario: Sound preferences are saved
    Given I saved my sound settings
    When I enter the field
    Then the mix respects Master, Music, and SFX volume
