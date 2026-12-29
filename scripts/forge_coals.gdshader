shader_type canvas_item;

// Only the inset in the street-facing arch is drawn twice. Coordinates are in
// the original facade texture, so the coals follow the building in the editor.
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE - vec2(1200.0, 940.0);
	vec2 cell = floor(p / 4.0);
	float t = floor(TIME * 12.0) / 12.0;
	float draft = sin(t * 5.1) * 0.6 + sin(t * 8.3) * 0.4;
	float heat = 1.0 - smoothstep(0.4, 1.0, length(p / vec2(120.0, 78.0)));
	// Stay below the reveal mask for a visitor against the rear wall.
	heat *= smoothstep(-56.0, -42.0, p.y);

	// The tips lift independently. Keep the dark chunks at the front still.
	float waft = sin(cell.x * 0.81 + t * 9.0 + cell.y * 0.22);
	float flicker = 0.63 * waft + 0.37 * sin(t * 6.2 - cell.x * 0.63);
	float tip = smoothstep(-5.0, 27.0, -p.y) * heat;
	vec2 drift = tip * vec2(6.0 * sin(cell.y * 0.37 + t * 6.0), 18.0 * flicker + draft * 6.0 + 4.0);
	vec3 flame = texture(TEXTURE, UV + round(drift / 4.0) * 4.0 * TEXTURE_PIXEL_SIZE).rgb;
	flame *= 1.0 + 0.11 * draft + 0.09 * flicker;
	float glow = 0.042 + 0.031 * draft;
	flame += vec3(1.0, 0.46, 0.08) * glow;

	// An occasional cinder cools before it reaches the lintel.
	float age = mod(t, 1.75);
	float start = 6.0 * sin(floor(t / 1.75) * 2.1);
	vec2 mote = floor(vec2(start + 1.5 * sin(age * 8.0), -7.0 - age * 17.0));
	if (age < 0.57 && all(equal(cell, mote))) {
		flame = mix(vec3(1.0, 0.81, 0.31), vec3(0.95, 0.40, 0.12), age * 1.7);
	}
	COLOR = vec4(flame, COLOR.a * heat);
}
