# Requirements for increasing the player's action allowance

The [brief](brief.md) defines the feature. The [Gherkin scenarios](gherkin.feature) cover the acceptance criteria below. The four untagged behaviors are identified by scenario name in the table.

| Acceptance ID | Required behavior |
| --- | --- |
| AC_1_1–AC_1_2 | Start Day 1 at the existing starting allowance (5 with shipped defaults). With default growth, start Days 2 and 3 at 6 and 7. |
| AC_1_3–AC_1_5, AC_1_8 | Let designers configure the growth increment and interval without editing code. For visible day `d`, calculate `start + N × floor((d − 1) / M)`. With a start of 5, Days 2–5 show 5, 6, 6, 7 for N=1 and M=2, and 7, 9, 11, 13 for N=2 and M=1. |
| AC_1_6–AC_1_7 | On a successful advance, replace any unused points with exactly the new day's allowance. Once the budget is exhausted, block otherwise valid actions until the next successful advance. |
| AC_1_9–AC_1_10 | Enable a cap of 20 total actions by default. With shipped defaults, show `Actions: 20 / 20` on Days 16 and 17 and `Actions: 0 / 20` after spending 20 on Day 17. With the cap disabled, show `Actions: 21 / 21` at the start of Day 17. |
| AC_1_11–AC_1_12 | Preserve the displayed day, remaining points, and allowance when advancing fails. Starting a new game restores Day 1 and its full starting allowance. |
| Zero growth keeps the starting allowance on later days | Accept N=0 and keep the Day 1 allowance on subsequent days. |
| Invalid growth settings preserve the last valid configuration | Accept integer N ≥ 0 and integer M ≥ 1. Reject invalid values, including fractional inputs, identify the offending field, and retain the last valid configuration. |
| A custom cap can match the starting allowance | With the cap enabled, use the lower of the calculated allowance and the configured total cap. A cap equal to the starting allowance is valid. |
| A cap below the starting allowance is invalid | Reject an enabled cap below the starting allowance, identify the cap in the message, and retain the last valid configuration. |

The existing counter displays remaining points over the current day's allowance. Existing turn limits, spent-action rules, and queued action behavior remain in scope only for regression checks. Changes to scoring, the treatment resource budget, and save-game restoration are outside the feature.

## Configuration and current-day overrides

Designers edit the Action Allowance group on FarmingController in the Godot Inspector. The session adopts valid settings when a new game starts. When adoption fails, the field status displays the invalid field names and the new session uses the last valid settings available on that controller, or the shipped defaults.

`try_set_max_actions()` immediately overrides the current day's maximum and preserves its existing clamp behavior. The next successful advance replaces the override with the scheduled maximum. A rejected advance preserves it. New games restore the starting allowance.
