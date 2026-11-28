Feature: Adjustable field vignette
  Scenario: World edges are shaded without blocking play
    Given the field scene is running
    Then a soft vignette shades the viewport edges below the HUD
    And pointer input passes through the vignette
    And the vignette covers the viewport after resizing

  Scenario: Author adjusts the effect
    Given the author selects FieldPrototype in the field scene
    When they edit the Vignette Inspector group
    Then strength, radius, softness, tint and center control the effect
    And strength zero makes the vignette transparent
