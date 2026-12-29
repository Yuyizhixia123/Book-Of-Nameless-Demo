shader_type canvas_item;
render_mode unshaded;

varying vec2 local;
varying vec2 world;

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy;
}

float hash(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031, .1030, .0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

// The two sizes sit on different, staggered rows. Snap the drawing to the
// ground, so neither the camera nor a stretched patch stretches a leaf.
vec4 litter(vec2 p, vec2 pitch, float scale, float density) {
	p.x += floor(31. * hash(vec2(7., floor(p.y / pitch.y))));
	vec2 cell = floor(p / pitch);
	float seed = hash(cell);
	float pattern = hash(cell + 3.);
	if (seed > density) {
		return vec4(0.);
	}
	vec2 center = floor(.5 * pitch + (fract(pattern * vec2(113., 37.)) - .5) * (pitch - scale * vec2(6., 5.)));
	vec2 d = mod(p, pitch) - center;
	float tilt = (fract(77. * pattern) - .5) * 2.1;
	vec2 axis = normalize(vec2(1. - abs(tilt) * .75, tilt));
	float x = dot(d, axis) / scale;
	float y = dot(d, vec2(-axis.y, axis.x)) / scale;
	float curl = fract(233. * seed);
	float tip = abs(x) / (2.55 + 1.65 * curl);
	float vein = y + .5 * tip * tip;
	float side = abs(vein) + (1.35 + .65 * curl) * tip * tip;
	float width = 1.12 + .81 * fract(47. * seed);
	if (side < width && tip < 1.) {
		float dye = hash(cell + 13.);
		vec3 tint = mix(vec3(.40, .282, .16), vec3(.72, .56, .29), dye * dye);
		if (dye < .32) {
			tint = mix(vec3(.27, .29, .123), vec3(.51, .49, .206), 3. * dye);
		}
		float ridge = 1. - smoothstep(.12, .5, abs(vein + .2));
		return vec4(tint * (1.03 - .20 * step(.1, vein) + .1 * ridge), .84);
	}
	// Contact shadow below the folded edge.
	if (vein > 0. && side < width + 1. && tip < 1.1) {
		return vec4(.09, .064, .035, .40);
	}
	return vec4(0.);
}

void fragment() {
	vec2 p = floor(world / 1.8);
	vec2 bank = local / vec2(274., 82.);
	bank.y += .18 * sin(bank.x * 7. + .6);
	float patch = 1. - smoothstep(.16, 1.09, length(bank));
	float clump = hash(floor(p / vec2(25., 16.)));
	float amount = patch * (.35 + .90 * clump);
	vec4 leaf = litter(p, vec2(14., 11.), 1.17, amount);
	if (leaf.a < .5) {
		vec4 bits = litter(p + vec2(41., 9.), vec2(9., 7.), .69, amount * .63);
		if (bits.a > leaf.a) {
			leaf = bits;
		}
	}
	if (leaf.a == 0.) {
		leaf = vec4(.16, .115, .048, .13 * patch);
	}
	COLOR = leaf;
}
