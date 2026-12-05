extends CanvasLayer
## Screen-space presentation only; intentionally below the HUD canvas.
var _edges: ColorRect


func _init() -> void:
	name = "Vignette"
	layer = 0
	_edges = ColorRect.new()
	_edges.name = "Edges"
	_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edges.focus_mode = Control.FOCUS_NONE
	var effect: ShaderMaterial = ShaderMaterial.new()
	effect.shader = preload("res://src/presentation/world/vignette.gdshader")
	_edges.material = effect
	add_child(_edges)
	_edges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func configure(
	strength: float, radius: float, softness: float, tint: Color, center: Vector2
) -> void:
	_edges.visible = strength > 0.0 and tint.a > 0.0
	var effect: ShaderMaterial = _edges.material as ShaderMaterial
	effect.set_shader_parameter("strength", strength)
	effect.set_shader_parameter("radius", radius)
	effect.set_shader_parameter("softness", softness)
	effect.set_shader_parameter("tint", tint)
	effect.set_shader_parameter("center", center)
