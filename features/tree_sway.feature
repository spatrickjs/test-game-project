Feature: Compare tree motion
  Scenario: Sway replaces atlas animation
    Given the authored Trees TileMapLayer
    When the scene starts in Sway mode
    Then trees display their first frame with crown sway and anchored bases
    And other scenery keeps its original animations
    And painted positions and source artwork remain unchanged

  Scenario: Compare original motion
    When Tree Motion is switched to Original Frames
    Then the authored tree animation is restored
    When Tree Motion is switched to Still
    Then trees display a stationary first frame
