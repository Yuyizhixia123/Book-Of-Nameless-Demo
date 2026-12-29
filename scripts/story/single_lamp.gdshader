shader_type canvas_item;
render_mode unshaded;

// In the unoccupied house the repaired lamp is the only warm source.
uniform vec2 flame;
uniform float settle;
uniform float wick;

void fragment() {
	vec2 v = (UV - flame) / TEXTURE_PIXEL_SIZE;
	float dist = length(v * vec2(0.96, 1.15));
	float glow = 1.0 - smoothstep(24.0, 180.0 + settle * 340.0, dist);
	float spill = 1.0 - smoothstep(0.0, 790.0, dist);
	vec3 room = vec3(0.44, 0.50, 0.70) + vec3(0.24, 0.18, 0.08) * spill * settle;
	vec3 warm = vec3(1.24, 1.09, 0.96);
	COLOR.rgb *= mix(room, warm, glow * wick);
}
