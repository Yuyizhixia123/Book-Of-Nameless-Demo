shader_type canvas_item;
render_mode unshaded;
uniform vec2 size = vec2(260.,100.);
uniform float seed = 0.;
instance uniform vec2 impact = vec2(.5);
instance uniform float age = 1.;
// Previous contact UV and its age when the current step landed.
instance uniform vec3 previous_step = vec3(0.5, 0.5, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(17.13,71.87))+seed)*15462.47);
}

// Small and large puddles share a shader. Choose a fresh landing point
// for each drop. The centre and wavefront stay fixed across the whole quad.
varying flat vec4 drops[7];

int drop_count() {
	return int(clamp(ceil(size.x * size.y / 8800.0), 1.0, 7.0));
}

void vertex() {
	int count = drop_count();
	for (int i = 0; i < count; i++) {
		float slot = float(i);
		float rate = mix(0.72, 1.14, hash(vec2(slot, 3.7)));
		float clock = TIME * rate + hash(vec2(slot, 8.9));
		float t = fract(clock);
		vec2 key = vec2(slot, floor(clock));
		// Stagger impacts along the long axis so the small rings read separately.
		float x = ((slot + hash(key)) / float(count) - 0.5) * 1.44;
		float y = (hash(key + 1.7) - 0.5) * sqrt(1.44 - 2.2*x*x);
		vec2 center = size * (vec2(x, y) * 0.5 + 0.5);
		float radius = 2.0 + mix(19.0, 31.0, hash(key + 7.4)) * t * (1.7 - 0.7*t);
		float intensity = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.05, 0.93, t));
		drops[i] = vec4(center, radius, intensity);
	}
}

float rainfall(vec2 p) {
	float shine = 0.0;
	for (int i = 0; i < drop_count(); i++) {
		vec4 drop = drops[i];
		vec2 offset = (p - drop.xy) * vec2(1.0, 2.1);
		float d = length(offset) - drop.z;
		float crest = 1.0 - smoothstep(0.6, 3.9, abs(d));
		float hollow = 1.0 - smoothstep(0.5, 4.2, abs(d + 4.0));
		float light = 0.72 + 0.28 * clamp(-offset.y / drop.z, -1.0, 1.0);
		shine += (crest * light - 0.24 * hollow) * drop.w;
	}
	return clamp(shine, -0.3, 1.0);
}

float foot_wave(vec2 p, vec2 origin, float t) {
	if (t >= 1.0) {
		return 0.0;
	}
	float dist = length((p - origin * size) * vec2(1.0, 2.15));
	float front = 5.0 + t * (116.0 - t * 36.0);
	float wave = 1.0 - smoothstep(1.0, 5.0, abs(dist - front));
	wave -= 0.42 * (1.0 - smoothstep(1.0, 6.0, abs(dist - front + 5.0)));
	wave += 0.45 * (1.0 - smoothstep(1.0, 4.0, abs(dist - front + 17.0)));
	return wave * (1.0 - t) * (1.0 - smoothstep(0.65, 1.0, t));
}

void fragment() {
	vec2 px = floor(UV*size/3.)*3.;
	vec2 q = px/size * 2.-1.;
	float bank = length(q)+.09*sin(q.x*8.+seed)+.067*sin(q.y*11.+q.x*4.)+.13*hash(floor(px/12.));
	float depth = 1.-smoothstep(.62,.90,bank);
	vec3 c = mix(vec3(.16,.14,.11),vec3(.32,.39,.436),depth);
	c += .043*hash(floor(px/vec2(26.,4.)))+.058*q.y;
	// Both fronts advance against one clock and stop at the same broken bank.
	float wake = foot_wave(px, impact, age);
	wake += foot_wave(px, previous_step.xy, age + previous_step.z);
	c += depth * clamp(wake, -0.5, 1.0) * vec3(.51, .64, .65);
	c += depth * rainfall(px) * vec3(.28, .37, .40);
	c += (1.-smoothstep(.01,.068,abs(bank-.84))) * max(0.,q.y)*.23;
	COLOR = vec4(c,.71*(1.-smoothstep(.86,1.,bank)));
}
