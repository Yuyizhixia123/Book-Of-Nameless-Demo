shader_type canvas_item;
render_mode unshaded;

// Vary the incandescent core only. The masonry and hearth lip stay fixed.
void fragment() {
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 fire = (p - vec2(204.0, 649.0)) / vec2(43.0, 38.0);
	float core = 1.0 - smoothstep(0.54, 1.0, length(fire));
	float t = floor(TIME * 14.0) / 14.0;
	float hot = sin(t * 10.3 + floor(p.x * 0.16)) + 0.5 * sin(t * 16.1 + p.x * 0.24);
	vec2 drift = floor(core * vec2(1.35 * sin(t * 7.7 + p.y * 0.08), 3.8 * hot) + 0.5);
	vec3 coal = texture(TEXTURE, UV + drift * TEXTURE_PIXEL_SIZE).rgb;
	COLOR.rgb = coal * (1.0 + core * (0.095 * hot + 0.086 * sin(t * 4.2)));
}
