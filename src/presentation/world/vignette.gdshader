shader_type canvas_item;
render_mode unshaded;

// Normalized viewport coordinates keep the effect independent of the camera.
uniform float strength : hint_range(0.0, 1.0) = 0.35;
uniform float radius : hint_range(0.0, 1.5) = 0.55;
uniform float softness : hint_range(0.01, 1.0) = 0.65;
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec2 center = vec2(0.5, 0.5);

void fragment() {
	float distance_from_center = length((UV - center) * 2.0);
	float edge = smoothstep(radius, radius + max(softness, 0.001), distance_from_center);
	COLOR = vec4(tint.rgb, tint.a * strength * edge);
}
