shader_type canvas_item;

uniform float pulse_period : hint_range(1.0, 12.0) = 5.0;
uniform float pulse_scale : hint_range(0.0, 0.1) = 0.035;
uniform float shine_period : hint_range(2.0, 15.0) = 7.0;
uniform float shine_strength : hint_range(0.0, 1.0) = 0.32;
uniform vec2 title_center = vec2(310.0, 150.0);

varying float shine_position;

void vertex() {
	float pulse = 0.5 - 0.5 * cos(TAU * TIME / pulse_period);
	VERTEX += (VERTEX - title_center) * (pulse_scale * pulse);
	// Sweep for part of the cycle, then stay outside the image.
	shine_position = mix(-0.5, 1.5, min(fract(TIME / shine_period) * 3.0, 1.0));
}

void fragment() {
	float distance_to_shine = abs(UV.x + (UV.y - 0.5) * 0.35 - shine_position);
	float shine = 1.0 - smoothstep(0.0, 0.1, distance_to_shine);
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.96, 0.82), shine * shine_strength);
}
