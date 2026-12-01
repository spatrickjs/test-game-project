Feature: Undo queued field actions
  As a player managing the field
  I want to undo my most recent queued action while it is pending or after it finishes
  So that I can correct a mistake during the current turn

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
    And completed action history is <history>
    And Next Turn would be <availability> if the queue were empty
    When the player presses Undo
    Then Undo is <undo state>
    And Next Turn is <availability>

    Examples:
      | availability | history   | undo state |
      | available    | empty     | disabled   |
      | available    | available | enabled    |
      | unavailable  | empty     | disabled   |

  @AC_4_2
  Scenario: Undo is disabled when nothing can be undone
    Given the field HUD is open and the action queue is empty
    And no completed actions are available to undo
    Then Undo is disabled
    When the player attempts to activate Undo
    Then the action queue remains empty
    And the field and remaining action count are unchanged

  @AC_5_1
  Scenario Outline: Undo accepts the platform's HUD input
    Given the field HUD is open on <platform>
    And the only queued action has finished successfully this turn
    When the player activates Undo with <input>
    Then the finished action is reversed and its action point is refunded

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

  @AC_7_1
  Scenario: Undo reverses completed actions in reverse order
    Given the farmer finished harvesting plot A and then moving a crop from B to C this turn
    And the queue is empty
    When the player presses Undo
    Then the crop is restored to B and C is restored to its prior state
    And the harvest still counts
    And one action point is refunded
    When the player presses Undo again
    Then the harvested crop, score, and harvest totals are restored to their pre-harvest values
    And one more action point is refunded
    And Undo is disabled

  @AC_7_1
  Scenario: A successful queued commit is complete before observers are notified
    Given the field is in active play
    And one action is pending
    When the farmer successfully completes the action
    Then the first commit notification observes the field change, an empty queue, one spent action point, and one completed history entry
    When a listener requests Undo during commit notification delivery
    Then the request is rejected and the committed state remains intact
    When the player presses Undo after notification delivery
    Then the completed action is reversed and one action point is refunded

  @AC_7_1
  Scenario: A winning queued harvest scores once and disables Undo
    Given the field is in active play
    And the next successful harvest will reach the score goal
    When the farmer completes the queued harvest
    Then the first commit notification observes the harvested plot, an empty queue, one spent action point, a completed history entry, and the victory state
    And the score increases by the harvest award exactly once
    And the harvest totals count that harvest exactly once
    And the victory screen appears
    And Undo is disabled

  @AC_7_1
  Scenario: Undo restores treatment state after a later action fails
    Given a queued treatment finished successfully this turn
    And the treatment changed active effects, cooldowns, resistance usage, and the treatment resource budget
    And a later queued action failed at resolution
    And the queue is empty
    When the player presses Undo
    Then the treated plots and their active effects return to their pre-treatment state
    And the cooldowns, resistance usage, enhancer-use history, mistakes, and events match their pre-treatment values
    And the treatment resource budget is restored
    And exactly one action point is refunded

  @AC_7_1
  Scenario: A direct edit conflicting with an older action clears the whole stack
    Given the farmer finished queued actions on plots A and B in that order this turn
    And the queue is empty
    When a field edit outside the queue commits a change to plot A
    Then Undo is disabled
    And attempting Undo preserves the direct edit, the completed change to plot B, and the remaining action points

  @AC_7_1
  Scenario Outline: Unrelated and rejected direct edits preserve completed history
    Given the farmer finished a queued action on plot A this turn
    And the queue is empty
    When <edit>
    Then Undo remains enabled
    When the player presses Undo
    Then the completed action on plot A is reversed and one action point is refunded
    And plot B is unchanged by Undo

    Examples:
      | edit                                              |
      | a direct edit commits a change to plot B only     |
      | a direct edit targeting plot A is rejected        |

  @AC_4_2 @AC_7_1
  Scenario: Undo is disabled while the action cap blocks the refund
    Given the farmer finished a queued action this turn
    And the queue is empty
    And the configured action cap has been lowered to the remaining action points
    Then the Undo button is disabled
    When Undo is requested directly through the controller
    Then the reversal is rejected
    And the field, remaining action points, and completed history are unchanged
    When the action cap is raised enough to accept one more point
    Then the Undo button is enabled
    When the player presses Undo
    Then the completed action is reversed and exactly one point is refunded

  @AC_4_2
  Scenario: Pending cancellation stays available when there is no room for a refund
    Given the field is in active play
    And exactly one action is pending
    And remaining action points are at the configured cap
    Then the Undo button is enabled
    When the player presses Undo
    Then the pending action is canceled
    And the remaining action points are unchanged

  @AC_7_2
  Scenario: Successful Next Turn clears completed history before observers refresh
    Given the queue is empty and a completed action is available to undo
    When Next Turn succeeds
    Then committed-weather and turn observers see empty completed history

  @AC_7_2
  Scenario Outline: Completed history expires at the turn or session boundary
    Given the queue is empty and a completed action is available to undo
    When <event>
    Then Undo is <undo state>

    Examples:
      | event                         | undo state |
      | Next Turn succeeds            | disabled   |
      | Next Turn is rejected         | enabled    |
      | the field session is reset    | disabled   |
