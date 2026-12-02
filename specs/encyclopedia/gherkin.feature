Feature: Crop Disease Encyclopedia
  As a player
  I want to browse gameplay tutorials and look up diseases I have encountered
  So that I can recognize disease stages and choose from the options available in the game

  @AC_1_1
  Scenario: Open and close the encyclopedia during play
    Given a game is in progress
    When I activate the BookButton
    Then the encyclopedia opens in the book panel
    When I close the encyclopedia
    Then I return to the field with the same field state and turn

  @AC_2_1
  Scenario: Browse tutorials before discovering a disease
    Given I have discovered no diseases in the current game
    When I browse the encyclopedia tutorials
    Then I can learn how to plant each playable crop
    And I can learn what each tool button does and how to use it
    And I can learn how scoring works
    And I can learn the basics of disease spread

  @AC_3_1
  Scenario Outline: Unlock a dedicated disease page on its first field appearance
    Given a game configured so that "<disease>" can appear on a compatible crop
    And "<disease>" has not appeared on the field grid in this game
    Then I cannot open the profile for "<disease>"
    When "<disease>" first appears on the field grid
    Then I can open its dedicated profile from the encyclopedia without completing a tutorial

    Examples:
      | disease                               |
      | Red-Striped Soft Scale Insect (draft) |
      | Sugarcane Smut (draft)                |
      | Leaf Scald (draft)                    |
      | Rice Tungro (draft)                   |
      | Bacterial Leaf Blight (draft)         |
      | Rice Blast (playtest)                 |
      | Common Corn Rust (draft)              |
      | Philippine Downy Mildew (draft)       |
      | Ear Rot (draft)                       |

  @AC_3_2
  Scenario: Keep a discovery after the disease leaves the field
    Given I discovered a disease in the current game
    When that disease is no longer present on the field grid
    Then I can still open its profile from the encyclopedia

  @AC_3_3
  Scenario: Reset discoveries when starting a new game
    Given I discovered a disease in the previous game
    When I start a new game
    Then all disease profiles are locked
    And the tutorial pages are still available
    When that disease first appears in the new game
    Then I can open its profile again

  @AC_4_1
  Scenario: Read a discovered disease profile
    Given I have discovered a disease
    When I open its profile
    Then I can identify the affected playable crops and recognizable signs
    And I can see the treatment and management options available in the game
    And the page uses the same terms as the field or tile inspector where applicable

  @AC_4_2
  Scenario: Compare each diseased crop stage
    Given I have opened a discovered disease profile
    When I browse the image carousel
    Then I can view an image for each diseased crop stage covered by the profile
    And I can identify which stage each image shows

  @AC_4_3
  Scenario: Explain the limits of the simulation before any disease is discovered
    Given I have discovered no diseases in the current game
    When I read the tutorial on disease spread
    Then the tutorial explains that the simulation values are fictional and were chosen for gameplay
    And it explains that in-game outcomes cannot predict real crop disease outbreaks

  @AC_4_3
  Scenario Outline: Explain draft status on each discovered draft profile
    Given I have discovered "<disease>" in the current game
    When I open its profile
    Then the profile displays a visible draft label
    And it explains that the label refers to the game's representation, which is still being developed

    Examples:
      | disease |
      | Red-Striped Soft Scale Insect |
      | Sugarcane Smut |
      | Leaf Scald |
      | Rice Tungro |
      | Bacterial Leaf Blight |
      | Common Corn Rust |
      | Philippine Downy Mildew |
      | Ear Rot |

  @AC_4_3
  Scenario: Use the catalog status for Rice Blast
    Given Rice Blast is marked as playtest in the catalog
    And I have discovered Rice Blast in the current game
    When I open its profile
    Then the profile has no draft label

  @AC_5_1
  Scenario Outline: Read and navigate the book with supported controls
    Given I am playing with <controls>
    And I have discovered a disease
    And an encyclopedia page has more content than fits in the visible area
    When I open the encyclopedia
    Then I can read and navigate tutorial pages and discovered disease profiles
    And I can navigate the disease image carousel
    And I can scroll vertically to read the full content of the overflowing page
    And I can close the encyclopedia and return to the field

    Examples:
      | controls                |
      | Android touch controls  |
      | PC development controls |

  @AC_6_1
  Scenario: Load tutorial and disease content from a common JSON format
    Given tutorial and disease content is authored in standardized JSON
    When the encyclopedia loads that content
    Then tutorial content renders in the reusable tutorial layout
    And disease content renders in the reusable disease layout

  @AC_6_2
  Scenario: Customize both panels of each page
    Given a tutorial page and a disease page each have distinct content configured for their two panels
    When I open each page in the book asset
    Then each page shows its configured content in both panels

  @AC_6_3
  Scenario: Load encyclopedia content in the Android export
    Given I am playing the exported Android build
    And I have discovered a disease
    When I open a tutorial and the discovered disease profile
    Then the book and both pages render with their configured assets
    And every slide in the disease carousel displays its configured image

  @AC_6_4
  Scenario: Assign encyclopedia assets through the Inspector
    Given I am authoring the encyclopedia in the Godot editor
    When I drag book artwork and a carousel texture from the FileSystem dock into their exported Inspector fields
    Then the Inspector stores both resource assignments
    And the book displays the assigned artwork and carousel texture when I run the game
