# Design

Presentation only: a CanvasLayer at layer 0 overlays the world but stays below
the HUD (layer 1). A full-rect ColorRect ignores input and uses an unshaded
canvas shader with normalized UV coordinates. Each overlay owns its own
ShaderMaterial. No screen texture, timers, or gameplay state.

FieldPrototypePresenter creates the overlay at runtime and forwards its exported
Vignette settings. No authored scene/resource changes are required.

Tune field_prototype.tscn > FieldPrototype > Inspector > Vignette.
Strength controls opacity; radius controls the clear center; softness controls
the fade width; tint controls color; center uses normalized coordinates.
Run the scene to preview; Remote Inspector changes update the live effect.
