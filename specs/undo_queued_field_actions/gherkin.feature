Feature: Undo queued field actions
  As a player managing the field
  I want to cancel my most recent pending action
  So that I can correct a mistake before it changes the field or spends an action

  @AC_1_1
  Scenario Outline: Undo cancels one pending action per press
    Given the player has queued actions for plots A, B, and C in that order by <input>
    And all three actions are pending
    When the player presses Undo
    Then only the actions for plots A and B remain queued in that order
    And plot C is no longer reserved or highlighted as queued
    When the player presses Undo again
    Then only the action for plot A remains queued
    And plot B is no longer reserved or highlighted as queued
    And neither canceled action changes the field or spends an action

    Examples:
      | input                        |
      | selecting each plot in turn |
      | dragging across the plots   |

  @AC_1_2
  Scenario: Remaining actions execute in their original order
    Given a completed action has changed plot D and spent one action
    And the player has pending actions for plots A, B, and C in that order
    When the player presses Undo and lets the farmer finish the remaining actions
    Then the action for plot A completes before the action for plot B
    And the action for plot C never takes effect or spends an action
    And the completed change to plot D and its spent action are preserved

  @AC_2_1
  Scenario: Canceling the only pending action stops the farmer
    Given the farmer is walking to plot A for the only pending action
    When the player presses Undo
    Then the farmer stops walking
    And plot A is no longer reserved or highlighted as queued
    And the action queue is empty
    When a late arrival notification is received for the canceled action
    Then plot A remains unchanged
    And the canceled action spends no action

  @AC_3_1
  Scenario: Canceling a crop move after the source visit leaves the crop at its source
    Given the farmer has visited the source plot for a queued crop move
    And the farmer has yet to deliver the crop to the destination plot
    When the player presses Undo to cancel the crop move
    Then the crop remains at the source plot
    And the destination plot remains unchanged
    And both plots are free of the move's reservations and queued-action highlights
    And the canceled move spends no action

  @AC_4_1
  Scenario Outline: Canceling the final action refreshes the HUD
    Given exactly one action is pending
    And Next Turn would be <availability> if the queue were empty
    When the player presses Undo
    Then Undo is disabled
    And Next Turn is <availability>

    Examples:
      | availability |
      | available    |
      | unavailable  |

  @AC_4_2
  Scenario: Undo is disabled when no actions are pending
    Given the field HUD is open and the action queue is empty
    Then Undo is disabled
    When the player attempts to activate Undo
    Then the action queue remains empty
    And the field and remaining action count are unchanged

  @AC_5_1
  Scenario Outline: Undo accepts the platform's HUD input
    Given the field HUD is open on <platform>
    And there is a pending action
    When the player activates Undo with <input>
    Then the pending action is canceled

    Examples:
      | platform         | input        |
      | the Godot editor | a mouse click |
      | Android          | a tap         |

  @AC_6_1
  Scenario: Designers can move and customize Undo in the Godot editor
    Given the default field HUD scene is open in the Godot editor
    Then the Undo button is positioned in the middle of the HUD
    When a designer moves the button and changes its appearance using the scene editor
    And runs the edited scene without changing a script
    Then the Undo button appears at the edited position with the edited appearance
    And pressing it still cancels the newest pending action when one is queued
