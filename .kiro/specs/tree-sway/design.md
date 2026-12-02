# Design

Attach tree_sway.gd to Trees using the editor setup harness. On ready, retain
the authored TileSet and create isolated copies for single-frame still/sway.
Only atlas tiles painted in Trees receive the sway material. A vertex shader
weights horizontal displacement toward the crown, with a fixed lower portion.
There is no per-frame GDScript. Shader parameters are updated by Inspector setters.

Select World/Trees > Tree Motion and run to preview. Remote Inspector permits
live mode comparison; save desired settings in the Local scene Inspector.
Original sprite sheets remain loaded to permit comparison; memory reduction
requires a later approved static-asset conversion.
