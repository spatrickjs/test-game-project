Feature: Use harvest points as shop currency
  As a player
  I want to spend the points I earn from harvesting crops in the shop
  So that I can buy treatments and prevention items for my field

  # Carry these acceptance criterion IDs into requirements.md and the test mapping.
  # The balances, rewards, and prices below are scenario data.
  @AC_1_1
  Scenario: Harvesting increases the spendable balance by the crop reward
    Given I have 10 spendable harvest points
    And a crop is ready to harvest and awards 5 harvest points
    When I successfully harvest the crop
    Then my spendable balance is 15 harvest points

  @AC_1_2
  Scenario: The shop displays the spendable balance and item prices in harvest points
    Given I have 15 spendable harvest points
    And the shop offers a treatment for 8 harvest points and a fence for 10 harvest points
    When I open the shop
    Then the shop shows an available balance of 15 harvest points
    And it shows the treatment price as 8 harvest points
    And it shows the fence price as 10 harvest points

  @AC_1_3
  Scenario Outline: An affordable purchase grants the item and deducts its price once
    Given the shop shows that I have <balance> spendable harvest points
    And a fence is offered for 10 harvest points
    And I own no fences
    When I buy one fence
    Then one fence is available for me to use
    And the shop shows an updated balance of <remaining> harvest points

    Examples:
      | balance | remaining |
      |      15 |         5 |
      |      10 |         0 |

  @AC_1_4
  Scenario: A purchase with insufficient points leaves the balance and owned items unchanged
    Given the shop shows that I have 9 spendable harvest points
    And a fence is offered for 10 harvest points
    And I own one fence
    When I attempt to buy one more fence
    Then the shop tells me I have insufficient harvest points
    And the shop still shows a balance of 9 harvest points
    And I still own exactly one fence
