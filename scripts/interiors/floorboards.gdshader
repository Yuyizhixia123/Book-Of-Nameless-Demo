shader_type canvas_item;
render_mode unshaded;
// Successive seam heights in landmarks.png and inn_sample/aligned.png.
const float JOINTS[11] = {265.0, 276.0, 287.0, 299.0, 311.0, 323.0, 336.0, 350.0, 365.0, 380.0, 397.0};
const float INN_JOINTS[11] = {419.0, 431.0, 442.0, 453.0, 464.0, 475.0, 485.0, 496.0, 507.0, 520.0, 532.0};
const float STATION_JOINTS[7] = {801.0, 811.0, 823.0, 835.0, 849.0, 863.0, 881.0};
uniform int timber_atlas : hint_enum("Landmarks", "Inn", "Station") = 0;
uniform float seed : hint_range(0, 250, 1) = 7.0;
uniform float variation : hint_range(0.0, 0.15) = 0.035;
// Blend the older boards toward the local wood tone without moving their seams.
uniform float grain_fade : hint_range(0.0, 0.6, 0.01) = 0.15;
uniform float board_width : hint_range(10.0, 18.0, 1.0) = 13.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

// Select a plank with integer arithmetic, independent of float contraction.
float grain(vec2 p) {
	uint k = uint(p.x) * 1973u + uint(p.y) * 9277u + 26699u;
	k = (k ^ (k >> 8u)) * 109239u;
	k = (k ^ (k >> 11u)) * 63043u;
	return float((k ^ (k >> 14u)) & 65535u) / 65536.0;
}

void fragment() {
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE);
	float row = floor(p.y / board_width);
	bool inn = timber_atlas == 1;
	bool station = timber_atlas == 2;
	vec2 source = inn ? vec2(362.0, 365.0) : vec2(122.0, 571.0);
	if (station) {
		source = vec2(205.0, 446.0);
	}
	float span = (inn ? 189.0 : 286.0) + floor(grain(vec2(row, seed)) * 105.0);
	float shift = floor(span * grain(vec2(seed, row + 17.0)));
	vec2 cell = vec2(floor((p.x + shift) / span), row + seed);
	float x = mod(p.x + shift, span);
	float y = mod(p.y, board_width);
	int strip = int(grain(cell + vec2(5.0, 37.0)) * (station ? 6.0 : 10.0));
	float course = inn ? INN_JOINTS[strip] : JOINTS[strip];
	float end = inn ? INN_JOINTS[strip + 1] : JOINTS[strip + 1];
	if (station) {
		course = STATION_JOINTS[strip];
		end = STATION_JOINTS[strip + 1];
	}
	float height = end - course;
	float u = source.x + floor(grain(cell + 93.0) * (source.y - span));
	float v = course + floor(y * height / board_width + 0.35);
	vec2 sample_at = vec2(u + x, v);
	vec3 wood = texture(TEXTURE, (sample_at + 0.5) * TEXTURE_PIXEL_SIZE).rgb;
	wood *= 1.0 + (grain(cell) * 2.0 - 1.0) * variation;
	// The atlas already includes end cuts, nails and weathering.
	if (!station) {
		wood = mix(wood, vec3(0.467, 0.286, 0.188), grain_fade);
	}
	COLOR = vec4(wood, 1.0) * tint;
}
