# language: en
Feature: Vector-borne disease spread across empty plots
  Scenario: A compatible crop can receive transmission across one empty plot
    Given an infectious vector-borne disease source and a susceptible compatible crop two tiles apart in a row
    And the intervening plot is unplanted
    And the disease has a configured radius of three and the fixture makes transmission observable
    When the player advances the turn
    Then the receiving crop shows the exposure or infection transition of its configured model
    And the empty plot retains its unplanted state and has no active crop disease

  Scenario Outline: An occasional jump can cross two empty plots
    Given an infectious source and a compatible susceptible crop three tiles apart in a row
    And both intervening plots are unplanted and unfenced
    And the fixture makes transmission observable if the jump succeeds
    When the player advances the turn and the controlled jump roll <roll>
    Then the source <result> transmission pressure to the receiving crop
    And both empty plots retain their unplanted state and have no active crop disease

    Examples:
      | roll     | result              |
      | succeeds | contributes         |
      | fails    | does not contribute |

  Scenario Outline: A gap provides no new transmission when a source or target condition fails
    Given two crops separated by an unplanted plot
    And <condition>
    When the player advances the turn
    Then the source contributes no transmission to the receiving crop

    Examples:
      | condition                                               |
      | the receiving crop is outside the configured radius      |
      | the receiving crop is an incompatible host               |
      | the source is not infectious                             |
      | the disease is a non-vector control with radius one      |

  Scenario: A fence blocks transmission across an empty plot
    Given an infectious source and a compatible susceptible crop two tiles apart in a row
    And transmission would occur across the intervening unplanted plot in the same fixture without a fence
    And a fence stands on the intervening plot
    When the player advances the turn
    Then the fence stops transmission from that source to the receiving crop

  Scenario: A fence corner blocks diagonal transmission
    Given an infectious source and a compatible susceptible crop within diagonal reach
    And their direct line only touches the corner of an intervening fenced plot
    When the player advances the turn
    Then the fence stops transmission from that source to the receiving crop

  Scenario: A fence blocks a jump across two empty plots
    Given an infectious source and a compatible susceptible crop three tiles apart in a row
    And a controlled jump would succeed across the two unplanted plots without a fence
    And either intervening plot is fenced
    When the player advances the turn
    Then the fence stops transmission from that source to the receiving crop

  Scenario: A newly infected crop cannot relay transmission in the same turn
    Given a row containing a source, an empty plot, a susceptible host, an empty plot, and another susceptible host
    And the final host is outside the original source's radius but inside the middle host's radius
    And the test model can infect the middle host this turn
    When the player advances the turn
    Then the middle host becomes infected
    And the final host receives no transmission that turn
