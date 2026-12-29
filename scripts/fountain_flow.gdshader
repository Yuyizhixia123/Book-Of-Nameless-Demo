shader_type canvas_item;

// Each small mesh is centred on a painted splash. Positive bend starts
// farther right at the lip and meets the water at the same local origin.
instance uniform float bend : hint_range(-1.0, 1.0, 1.0) = 0.0;
varying vec2 point;

void vertex() {
	point = VERTEX;
}

float spray(vec2 p, float age, float side) {
	// A short arc, with a different range on each bank.
	vec2 drop = vec2(side * (3.0 + 12.0 * age), -32.0 * age * (1.0 - age));
	vec2 delta = abs(p - drop);
	return (1.0 - step(1.6, max(delta.x, delta.y))) * (1.0 - age * age);
}

void fragment() {
	vec2 p = floor(point * 0.5) * 2.0 + 1.0;
	float time = floor(TIME * 12.0) / 12.0 + bend * 0.31;

	// Two short, broken reflections travel down the existing water column.
	float arc = max(0.0, (-p.y - 43.0) / 38.0);
	float x = p.x - bend * arc * arc * 6.0;
	float d = fract(p.y / 49.0 - time * 1.5 + 0.055 * x);
	float beam = (1.0 - step(3.3, abs(x))) * step(-79.0, p.y) * step(p.y, -3.0);
	float light = beam * (1.0 - step(0.19, d)) * 0.60;
	float dark = beam * step(0.19, d) * (1.0 - step(0.53, d)) * 0.32;

	// The front stream lands close to the near rim. Its ripples are shorter.
	float age = fract(time * 1.25);
	float radius = length(p * vec2(1.0, 3.0));
	float reach = mix(16.0, 24.0, abs(bend));
	float ring = 1.0 - smoothstep(1.2, 3.2, abs(radius - mix(5.0, reach, age)));
	ring *= step(0.18, fract(p.x / 21.0 + p.y / 14.0 + age * 0.32));
	light += ring * (1.0 - age * age) * 0.48;
	light += 0.72 * max(spray(p, fract(time * 2.0), 1.0), spray(p, fract(time * 2.0 + 0.57), -0.86));

	vec3 pale = vec3(0.89, 1.0, 0.95);
	vec3 deep = vec3(0.08, 0.28, 0.30);
	COLOR = vec4(mix(deep, pale, step(dark, light)), min(0.78, max(light, dark))) * COLOR;
}
