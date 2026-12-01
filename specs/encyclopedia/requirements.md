# Encyclopedia requirements

The [brief](brief.md) defines scope. The [Gherkin scenarios](gherkin.feature) define player-facing acceptance.

| Acceptance | Requirement |
| --- | --- |
| AC_1_1 | Open the book from the in-game BookButton. Closing it returns the player to the same field state and turn. |
| AC_2_1 | Always offer tutorials covering planting each playable crop, using each tool button, scoring, and disease spread. |
| AC_3_1 | Provide one profile per entry in the nine-disease catalog. Unlock each profile on its first committed appearance on the field, independently of tutorial progress. |
| AC_3_2 | Keep discoveries available after the disease leaves the field. |
| AC_3_3 | Clear previous discoveries on New Game. Discoveries earned on the new field unlock profiles normally. |
| AC_4_1 | Show affected crops, recognizable signs, and the treatment and management options available in play. Match field and inspector terminology where applicable. |
| AC_4_2 | Show a labeled carousel image for every diseased crop stage represented by the profile. |
| AC_4_3 | Explain in the disease-spread tutorial that values are fictional and game outcomes cannot predict real outbreaks. Label the eight draft profiles and explain that draft refers to their in-game representation. Rice Blast retains its playtest status. |
| AC_5_1 | Support opening, navigation, vertical scrolling, carousel controls, and closing on Android touch and PC development controls. |
| AC_6_1 | Load tutorial and profile content from a common versioned JSON format and render it in reusable layouts. |
| AC_6_2 | Render independently configured content in both panels of the book asset. |
| AC_6_3 | Include production encyclopedia JSON and every encyclopedia asset and dependency in the Android export, including assets referenced only by JSON paths. |
| AC_6_4 | Let authors assign or replace every configurable encyclopedia asset, including book art and carousel images, by dragging it from Godot’s FileSystem dock into a compatible exported Inspector field. |

Write and register the tests as the first implementation task. Run the registered suite once after implementation is complete, during final verification. Follow the [testing guidelines](../../.agents/testing-guidelines.md) for failure follow-up.

The feature scope covers the current game session and current playable catalog. Save restoration, simulation tuning, and new treatment mechanics are outside this specification.
