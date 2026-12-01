Feature: Farmer disease carriage

  Scenario: Repeated work gives independent pickup chances
    Given the farmer carries no disease and a plot has an actively diseased crop
    When the farmer completes an action there and the pickup roll fails
    Then the farmer remains free of disease
    When the farmer completes another action there and the pickup roll succeeds
    Then the farmer carries that disease for the crop type

  Scenario: Working a healthy crop cannot cause pickup
    Given the farmer carries no disease
    When the farmer completes an action on a healthy crop
    Then the farmer remains free of disease

  Scenario: Transmission uses the disease carried for the target crop
    Given the farmer carries a rice disease and a sugarcane disease from other plots
    And the target plot has susceptible rice
    When the farmer completes an action there and the transmission roll succeeds
    Then the rice stays healthy for the rest of the current turn
    When the player ends the turn
    Then the rice develops the carried rice disease
    And the farmer still carries both diseases

  Scenario: Transmission can fail after a turn has passed
    Given the farmer carries a disease from a previous turn
    When the farmer completes an action on another plot with a compatible susceptible crop and the transmission roll fails
    Then the crop remains healthy
    And the farmer still carries the disease
