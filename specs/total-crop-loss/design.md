# Design

FarmingController checks the committed field for total crop loss using the existing fraction tolerance. TurnController passes the result to GameStateManager when it records a completed turn. The presenter reads the loss cause through the existing game-ended signal and displays it in the results screen.
