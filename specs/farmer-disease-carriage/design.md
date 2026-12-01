# Farmer disease carriage design

- Use the queued action completion path in `FarmingController`. Inspect crop contact before a destructive action changes the plot, and resolve carriage after the action succeeds.
- Store a disease ID and pickup coordinates per crop type. Use an independent seeded random stream so carriage rolls do not change existing simulation or introduction rolls.
- Record successful transmission as pending exposure on the target crop. Apply it after normal spread in the next successful turn transaction, using the existing eligibility and infection initialization rules. Move or discard exposure alongside its crop.
- Replace the carriage entry for the contacted crop type after a successful pickup.
- Report successful rolls through the existing action status label.
