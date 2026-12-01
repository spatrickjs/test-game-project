Feature: Farmer cleaning station
  As a player
  I want to scrub my equipment at the cleaning station
  So that the farmer can stop carrying crop disease for a few turns

  @AC_1_1
  Scenario: Open the station on arrival
    Given the farmer is carrying a disease and is away from the cleaning station above the produce truck
    When the player taps the station
    Then the farmer walks to the station
    And the cleaning panel stays closed while the farmer is walking
    And the panel opens when the farmer arrives

  @AC_1_3
  Scenario: Tap the station while disease-free
    Given the farmer is not carrying a disease
    When the player taps the station
    Then the farmer does not walk to the station
    And the cleaning panel stays closed

  @AC_1_2
  Scenario: Unlock the next item
    Given the cleaning panel shows a dirty item with another item after it
    Then the Next arrow is disabled
    When the player finishes cleaning the item
    Then the Next arrow is enabled
    And the Previous arrow can return to earlier items

  @AC_2_1
  Scenario Outline: Scrub dirt off the selected item
    Given a dirty item is displayed in the cleaning panel
    When the player drags across its dirt with <input>
    Then the brush follows the drag
    And the dirt under the brush fades as cleaning progress increases
    And the selected item is marked clean once all its dirt is removed

    Examples:
      | input               |
      | a finger on Android |
      | a mouse on PC       |

  @AC_2_2
  Scenario: Drag clear of the dirt
    Given a dirty item is displayed in the cleaning panel
    When the player drags across a clean part of the item without touching dirt
    Then cleaning progress stays the same

  @AC_2_3
  Scenario: Reopen the station before completing the set
    Given the player has fully cleaned the gloves and partially scrubbed the boots
    When they close and reopen the cleaning panel
    Then the gloves are still marked clean
    And the boots are unclean with zero scrubbing progress

  @AC_3_1
  Scenario: Finish cleaning the set
    Given the farmer is carrying crop disease
    And two of the three items are clean
    When the player finishes scrubbing the last item
    Then the panel shows the full-set completion indicator
    And the farmer's carried disease is cleared
    And the farmer cannot pick up another disease for at least five turns
