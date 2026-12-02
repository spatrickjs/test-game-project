Feature: Action allowance increases as days pass
  As a player managing the field
  I want more actions on later days
  So that I can do more work each turn

  @AC_1_1 @AC_1_2
  Scenario: The default allowance grows by one action each day
    Given the game uses the shipped defaults
    When the player starts a new game
    Then the action counter shows "Actions: 5 / 5" on Day 1
    When the player advances to Day 2
    Then the action counter shows "Actions: 6 / 6"
    When the player advances to Day 3
    Then the action counter shows "Actions: 7 / 7"

  @AC_1_3 @AC_1_4 @AC_1_5 @AC_1_8
  Scenario Outline: The action counter shows the allowance for the configured growth rate
    Given the game starts with 5 actions
    And a designer uses the game settings to add <extra actions> actions every <days> days
    When the player starts a new game and advances one day at a time to Day 5
    Then the action counter shows <day 2> when Day 2 starts
    And the action counter shows <day 3> when Day 3 starts
    And the action counter shows <day 4> when Day 4 starts
    And the action counter shows <day 5> when Day 5 starts

    Examples:
      | extra actions | days | day 2 | day 3 | day 4 | day 5 |
      | 1             | 2    | 5     | 6     | 6     | 7     |
      | 2             | 1    | 7     | 9     | 11    | 13    |

  Scenario: Zero growth keeps the starting allowance on later days
    Given the game starts with 5 actions
    And a designer sets the extra actions to 0 and the growth interval to 1 day
    When the player starts a new game and advances to Day 3
    Then the action counter shows "Actions: 5 / 5" at the start of Days 2 and 3

  Scenario Outline: Invalid growth settings preserve the last valid configuration
    Given the game starts with 5 actions and adds one action every day
    When a designer tries to set <field> to <value>
    Then the change is rejected with a message identifying <field>
    And the game settings still add one action every day

    Examples:
      | field           | value |
      | growth interval | 0     |
      | growth interval | 1.5   |
      | extra actions   | -1    |
      | extra actions   | 1.5   |

  @AC_1_6
  Scenario: Unused actions expire at the end of the day
    Given the player started Day 1 with 5 actions and has 2 actions left
    And the game adds one action each day
    When the player advances to Day 2
    Then the action counter shows 6

  @AC_1_11
  Scenario: A failed day advance preserves the current day and remaining actions
    Given the player is on Day 2 with the shipped defaults
    And the action counter shows "Actions: 4 / 6"
    When the player attempts to advance the day and the advance fails
    Then the game still shows Day 2
    And the action counter still shows "Actions: 4 / 6"

  @AC_1_12
  Scenario: Starting a new game restores the Day 1 allowance
    Given the player has reached Day 3 with the shipped defaults
    And the action counter shows "Actions: 4 / 7"
    When the player starts a new game
    Then the game shows Day 1
    And the action counter shows "Actions: 5 / 5"

  @AC_1_7
  Scenario: The player must wait until the next day for more actions
    Given the player has spent all 6 actions on Day 2
    And the game adds one action each day
    When the player tries to perform another otherwise valid action
    Then the action is blocked and the counter stays at 0
    When the player advances to Day 3
    Then the action counter shows 7
    And the player can perform a valid action

  @AC_1_9
  Scenario: The default cap limits each day to 20 actions
    Given the game starts with 5 actions and uses the default growth settings and cap
    When the player reaches Day 16
    Then the action counter shows "Actions: 20 / 20"
    When the player advances to Day 17
    Then the action counter shows "Actions: 20 / 20"
    When the player spends all 20 actions and tries to perform another otherwise valid action
    Then the action is blocked and the counter stays at "Actions: 0 / 20"

  @AC_1_10
  Scenario: The allowance can grow beyond 20 when the cap is disabled
    Given the game starts with 5 actions and adds one action each day
    And a designer disables the cap in the game settings
    When the player reaches Day 17
    Then the action counter shows "Actions: 21 / 21"

  Scenario: A custom cap can match the starting allowance
    Given the game starts with 5 actions and adds one action each day
    And a designer sets the cap to 5 actions
    When the player starts a new game and advances to Day 2
    Then the action counter shows 5

  Scenario: A cap below the starting allowance is invalid
    Given the game starts with 5 actions and has an enabled cap of 20 actions
    When a designer tries to configure a cap of 2 actions
    Then the change is rejected with a message identifying the cap
    And the cap remains enabled at 20 actions
