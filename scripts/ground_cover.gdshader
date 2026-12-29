shader_type canvas_item;

// Keep a blade cluster on the same grid as its surroundings, even when
// the atlas sprite is much smaller than the source art. No screen-space noise.
uniform float world_pixel : hint_range(1.0, 4.0, 0.1) = 1.9;
varying vec2 pitch;
varying vec4 tint;

void vertex() {
	tint = COLOR;
	vec2 scale = vec2(length(MODEL_MATRIX[0].xy), length(MODEL_MATRIX[1].xy));
	pitch = TEXTURE_PIXEL_SIZE * world_pixel / max(scale, vec2(0.001));
}

vec4 weighted(vec4 sample_color) {
	return vec4(sample_color.rgb * sample_color.a, sample_color.a);
}

void fragment() {
	// Sprite2D flipping changes the sign of a region's extent, not its origin.
	vec2 lo = REGION_RECT.xy;
	vec2 hi = lo + abs(REGION_RECT.zw);
	vec2 cell = lo + (floor((UV - lo) / pitch) + 0.5) * pitch;
	lo += 0.5 * TEXTURE_PIXEL_SIZE;
	hi -= 0.5 * TEXTURE_PIXEL_SIZE;
	vec2 d = pitch * 0.25;
	vec4 total = weighted(texture(TEXTURE, clamp(cell - d, lo, hi)))
		+ weighted(texture(TEXTURE, clamp(cell + d, lo, hi)))
		+ weighted(texture(TEXTURE, clamp(cell + vec2(-d.x, d.y), lo, hi)))
		+ weighted(texture(TEXTURE, clamp(cell + vec2(d.x, -d.y), lo, hi)));
	vec3 color = total.rgb / max(total.a, 0.001);
	COLOR = vec4(color, smoothstep(0.23, 2.4, total.a)) * tint;
}
