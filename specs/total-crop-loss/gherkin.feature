Feature: Total crop loss

  Scenario: The last planted crop dies
    Given the game is in progress and the field contains planted crops
    When a completed turn leaves every planted crop dead
    Then the Game Over screen says all crops were lost
    And further turns are blocked until the player starts a new run

  Scenario: The field is empty
    Given the game is in progress and the field contains no planted crops
    When a turn completes
    Then the crop loss condition does not end the run

  Scenario: A crop survives
    Given the game is in progress
    When a turn completes with at least one crop still alive
    Then the crop loss condition does not end the run
