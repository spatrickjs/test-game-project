Feature: Use harvest points as shop currency
  As a player
  I want to spend the points I earn from harvesting crops in the shop
  So that I can buy treatments and prevention items for my field

  # Carry these acceptance criterion IDs into requirements.md and the test mapping.
  # Scenario balances and rewards are fixtures. AC_1_2 uses the initial playtest prices.
  @AC_1_1
  Scenario: Harvesting increases the spendable balance by the crop reward
    Given I have 10 spendable harvest points
    And a crop is ready to harvest and awards 5 harvest points
    When I successfully harvest the crop
    Then my spendable balance is 15 harvest points
    And the field HUD shows 15 harvest points toward the quota

  @AC_1_2
  Scenario: The shop displays the spendable balance and item prices in harvest points
    Given I have 15 spendable harvest points
    And the field HUD shows 15 harvest points toward the quota
    And the shop offers one fertilizer application for 15 harvest points and one fence tile for 10 harvest points
    When I open the shop
    Then the shop shows an available balance of 15 harvest points
    And it shows the fertilizer price as 15 harvest points
    And it shows the fence price as 10 harvest points

  @AC_1_3
  Scenario Outline: An affordable purchase grants the item and deducts its price once from the shared total
    Given the shop shows that I have <balance> spendable harvest points
    And a fence is offered for 10 harvest points
    And I own no fences
    When I buy one fence
    Then one fence is available for me to use
    And the shop shows an updated balance of <remaining> harvest points
    And the field HUD shows <remaining> harvest points toward the quota

    Examples:
      | balance | remaining |
      |      15 |         5 |
      |      10 |         0 |

  @AC_1_4
  Scenario: A purchase with insufficient points leaves the balance, quota progress, and owned items unchanged
    Given the shop shows that I have 9 spendable harvest points
    And a fence is offered for 10 harvest points
    And I own one fence
    When I attempt to buy one more fence
    Then the shop tells me I have insufficient harvest points
    And the shop still shows a balance of 9 harvest points
    And the field HUD still shows 9 harvest points toward the quota
    And I still own exactly one fence

  @AC_1_5
  Scenario: Winning requires the current balance to reach the harvest quota
    Given the harvest quota is 1000 points
    And I have 900 harvest points
    And a fence is offered for 10 harvest points
    When I buy one fence
    And I harvest a crop that awards 100 harvest points
    Then the field HUD shows 990 harvest points toward the quota
    And the run is still in progress
    When I harvest another crop that awards 100 harvest points
    Then I win with 1090 harvest points
