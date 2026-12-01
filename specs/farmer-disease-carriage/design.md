# Farmer disease carriage design

- Use the queued action completion path in `FarmingController`. Inspect crop contact before a destructive action changes the plot, and resolve carriage after the action succeeds.
- Store a disease ID and pickup coordinates per crop type. Use an independent seeded random stream so carriage rolls do not change existing simulation or introduction rolls.
- Check the target crop's eligibility and reuse the existing infection staging rules. Preserve action completion and cell-change notifications.
- Replace the carriage entry for the contacted crop type after a successful pickup.
- Report successful rolls through the existing action status label.
