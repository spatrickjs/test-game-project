# Increase the player’s action allowance as in-game days advance

[GitHub issue #26](https://github.com/spatrickjs/test-game-project/issues/26)

## Summary

Increase the player's actions per turn as in-game days advance. The growth rate is configurable.

## Expected outcome

Day 1 starts with the existing action allowance. The allowance increases by `N` actions for every `M` days elapsed since Day 1. By default, `N = 1` and `M = 1`, so the player gains one action each day starting on Day 2. The action counter shows the new allowance when the turn advances.

`allowance(day) = start + N * floor((day - 1) / M)`

`N` must be a nonnegative integer. Setting `N = 0` keeps the allowance at its Day 1 value. `M` must be a positive integer.

An optional, configurable cap limits the total actions per turn, including the starting allowance. The cap is enabled by default at 20 actions. When enabled, the cap must be at least the Day 1 allowance, and the turn allowance is the smaller of the calculated allowance and the cap.

The game rejects invalid configuration changes, displays a message identifying the invalid field, and keeps the last valid configuration.

After a successful day advance, calculate the new day's allowance and refill remaining actions to that value. A failed advance preserves the current day and remaining actions. Starting a new game restores the Day 1 allowance.

## Acceptance criteria

- [ ] Start a new game and verify that Day 1 uses the existing starting allowance.
- [ ] Set `N = 1` and `M = 1`. Verify that the allowance is one above the starting allowance on Day 2 and two above it on Day 3.
- [ ] Set `N = 1` and `M = 2`. Verify that Day 2 uses the starting allowance, Days 3 and 4 are one above it, and Day 5 is two above it.
- [ ] Set `N = 2` and `M = 1`. Verify that the allowance is two above the starting allowance on Day 2 and four above it on Day 3.
- [ ] Verify that both `N` and `M` can be changed through configuration or data without editing code.
- [ ] End a day with unused actions and verify that the next day starts with exactly its calculated allowance.
- [ ] Spend the full allowance on a later day and verify that further actions are blocked until the next turn.
- [ ] Verify that the action counter displays the correct allowance after each turn advance.
- [ ] With the default starting allowance, growth settings, and cap, verify that the counter shows `Actions: 20 / 20` at the start of Days 16 and 17. On Day 17, spend all 20 actions and verify that another otherwise valid action is blocked and the counter stays at `Actions: 0 / 20`.
- [ ] With the default starting allowance and growth settings, disable the cap and verify that Day 17 starts at `Actions: 21 / 21`.
- [ ] Set `N = 0` and verify that the allowance stays at the Day 1 value on later days.
- [ ] Try setting `M = 0` or setting `N` to a negative number. Verify that each change is rejected, the message identifies the invalid field, and the last valid configuration remains active.
- [ ] With the cap enabled, try setting it below the Day 1 allowance. Verify that the change is rejected, the message identifies the cap, and the last valid configuration remains active.
- [ ] Attempt a day advance that fails after spending actions. Verify that the day and action counter retain their previous values.
- [ ] Start a new game after reaching a later day. Verify that the day and action counter reset to their Day 1 values.
