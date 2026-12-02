Feature: Shop for crop treatments and prevention items
  As a player managing crop disease
  I want to browse items and buy the quantities I need
  So that I can use them later on my farm

  @AC_1_1
  Scenario: Open the shop from the gameplay HUD
    Given I am playing on the farm with 20 spendable harvest points
    When I activate the existing Shop button
    Then the shop panel opens and shows a current balance of 20 harvest points
    And it lists selectable items named Fungicide, Bactericide, Protectant Fungicide, Crop Enhancer, Insecticide, Fertilizer, and Fence
    And I can see each item's name, purpose, and unit price in harvest points
    And Fertilizer costs 15 and Fence costs 10 harvest points
    And Fungicide, Bactericide, and Insecticide each cost 50 harvest points
    And Protectant Fungicide costs 60 and Crop Enhancer costs 65 harvest points
    And the quantity control is beside the Purchase button at the bottom right

  @AC_1_2
  Scenario: Update the total when the quantity changes
    Given I have selected a shop item priced at 50 harvest points per unit
    When I change the quantity to 3
    Then the displayed purchase total is 150 harvest points
    And my spendable balance and Tools Bag contents remain unchanged

  @AC_1_3
  Scenario Outline: Buy an item and find it in the Tools Bag
    Given I have 120 spendable harvest points and no units of <item> in my Tools Bag
    And I select <item> priced at <price> harvest points per unit with a quantity of 2
    When I activate Purchase once
    Then the displayed balance updates to <balance> harvest points
    And my Tools Bag contains 2 units of <item>
    And the Tools Bag has a selectable button for <item>

    Examples:
      | item      | price | balance |
      | Fungicide | 50    | 20      |
      | Fence     | 10    | 100     |

  @AC_1_4
  Scenario: Reject a purchase that exceeds the balance
    Given I have 99 spendable harvest points and 1 unit of the selected item in my Tools Bag
    And I select 2 units with a displayed total of 100 harvest points
    When I activate Purchase
    Then the shop explains that I have insufficient funds
    And the displayed balance remains 99 harvest points
    And my Tools Bag still contains 1 unit of the item

  @AC_1_5
  Scenario Outline: Browse and purchase using the platform's input
    Given I am playing on <platform> and have enough funds for the items I select
    When I open the shop, select an item, change its quantity, and purchase it using <input>
    Then the selected quantity is added to my Tools Bag
    And the shop shows the updated balance

    Examples:
      | platform | input   |
      | Android  | touch   |
      | PC       | a mouse |

  @AC_1_6
  Scenario: Show item buttons and their availability in the Tools Bag
    Given I own no shop items
    When I open the Tools Bag
    Then I can swipe horizontally through all seven shop item buttons in the three-slot bag
    And the centered slot is brighter than the outer slots and no scrollbar is visible
    And each button shows a count of 0 and is disabled
    And Fertilizer and Fence use their existing buttons
    When I buy 2 units of Fence and open the Tools Bag again
    Then the existing Fence button shows a count of 2 and is enabled

  @AC_1_7
  Scenario Outline: Consume the last unit only when an action completes
    Given my Tools Bag contains 1 unit of <item>
    When I select <item> and queue <action>
    Then the Tools Bag still contains 1 unit of <item>
    When <action> completes successfully
    Then the Tools Bag shows 0 units of <item> and disables its button

    Examples:
      | item       | action            |
      | Fungicide  | a treatment       |
      | Fertilizer | a fertilization   |
      | Fence      | a fence placement |

  @AC_1_8
  Scenario Outline: Keep the item when the action does not complete
    Given my Tools Bag contains 1 unit of Fence
    When I <attempt>
    Then the Tools Bag still contains 1 unit of Fence and its button stays enabled

    Examples:
      | attempt                         |
      | attempt an invalid placement    |
      | cancel a queued fence placement |

  @AC_1_9
  Scenario: Buy as many units as the balance allows
    Given I have 40 spendable harvest points and no Fence in my Tools Bag
    When I buy 4 units of Fence at 10 harvest points per unit
    Then the displayed balance updates to 0 harvest points
    And my Tools Bag contains 4 units of Fence
