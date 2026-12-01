# Brief for farmer disease carriage

## Overview

Working diseased crops can cause the farmer to carry crop disease between plots. This adds an in-game consequence to the order in which the player works the field.

## Feature scope

- Each completed action on a diseased crop provides a new chance to pick up its disease, including repeat actions on the same plot.
- A healthy plot cannot infect a farmer who is carrying no disease.
- A farmer carrying disease can transmit it when completing an action on another plot with a susceptible crop. Both transmission and no transmission are possible.
- A successful transmission exposes the crop during the action. Infection begins on the next turn.
- Use fictional gameplay probabilities.

## Confirmed carriage rules

- The farmer can carry one disease per crop type at the same time. Only the disease carried for the target crop type can transmit to that crop.
- Carriage lasts across turns and survives successful transmission. A future cleaning action clears all carried diseases.
- A successful pickup replaces the disease carried for the same crop type.
