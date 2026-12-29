shader_type canvas_item;
render_mode unshaded;

// UVs carry floor coordinates. A doorway or an offset wall never restarts the bond.
uniform vec2 slab_size = vec2(56.0, 34.0);
uniform vec3 base_tint : source_color = vec3(0.90, 0.94, 1.0);

float grain(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

void fragment() {
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE * 0.8) * 1.25;
	float row = floor(p.y / slab_size.y);
	vec2 grid = p / slab_size;
	grid.x += mod(row, 2.0) * 0.5 + grain(vec2(row)) * 0.42;
	vec2 cell = floor(grid);
	vec2 f = fract(grid);
	float n = grain(cell);
	float noise = grain(p);
	vec2 chipped = vec2(noise, grain(floor(p / 4.0))) - 0.5;
	vec2 q = abs(f - 0.5) * slab_size + chipped * 1.25;
	float edge = length(max(q - (slab_size * 0.5 - 6.0), vec2(0.0)));
	float lip = smoothstep(3.8, 5.7, edge);
	vec2 patch = vec2(326.0, 750.0) + vec2(n * 173.0, grain(cell.yx) * 90.0);
	vec3 quarry = texture(TEXTURE, (floor(patch + f * 0.58 * slab_size) + 0.5) * TEXTURE_PIXEL_SIZE).rgb;
	vec3 face = mix(vec3(0.32, 0.292, 0.30), quarry, 0.40) * (0.78 + 0.26 * n);
	face += lip * (f.y < 0.5 ? 0.087 : -0.061) + 0.04 * chipped.x + 0.04 * chipped.y;
	vec3 grout = vec3(0.155, 0.120, 0.136) + chipped.x * 0.045;
	COLOR = vec4(mix(face, grout, smoothstep(4.82, 5.82, edge)) * base_tint, 1.0);
}
