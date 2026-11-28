shader_type canvas_item;

uniform float sway_pixels : hint_range(0.0, 40.0) = 12.0;
uniform float sway_speed : hint_range(0.0, 4.0) = 1.2;
uniform vec4 frame_uv = vec4(0.0, 0.0, 1.0, 1.0);
uniform float anchor_height : hint_range(0.5, 1.0) = 0.9;

void vertex() {
	float height_in_frame = (UV.y - frame_uv.y) / max(frame_uv.w, 0.00001);
	float weight = clamp((anchor_height - height_in_frame) / anchor_height, 0.0, 1.0);
	vec2 world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	float phase = world_position.x * 0.003 + world_position.y * 0.001;
	VERTEX.x += sin(TIME * sway_speed + phase) * sway_pixels * weight * weight;
}
