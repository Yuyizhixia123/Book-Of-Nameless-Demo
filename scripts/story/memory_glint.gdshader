shader_type canvas_item;

// One patch of wet grass. The light can leave without taking the dew with it.
instance uniform bool held = false;
instance uniform bool spent = false;
instance uniform bool focus = false;
instance uniform float elapsed = 0.0;
varying vec2 local;

void vertex() {
	local = VERTEX;
}

float pool(vec2 p, vec2 r) {
	float f = max(1.0 - length(p / r), 0.0);
	return f * f;
}

void fragment() {
	vec2 p = floor(local / 2.0) * 2.0 + 1.0;
	float beat = 0.5 - 0.5 * cos(elapsed * 3.1);
	float strength = held ? 0.74 + 0.26 * beat : 0.20 + 0.17 * beat;
	vec2 light = held ? vec2(2.0 * sin(elapsed * 1.9), -17.0 - 5.0 * beat) : vec2(0.0, 2.0);
	vec2 q = p - light;
	vec3 cool = vec3(0.57, 0.87, 0.81);
	vec3 milk = vec3(1.0, 0.98, 0.81);
	vec4 ink = vec4(0.0);
	if (!spent) {
		float near = pool(q, vec2(30.0, 26.0));
		float aura = pool(q, vec2(60.0));
		float bounce = pool(p - vec2(0.0, 11.0), vec2(54.0, 17.0));
		ink = vec4(mix(cool, milk, near), strength * (0.55 * near + 0.38 * aura + 0.50 * bounce));
		if (held) {
			for (int i = 0; i < 3; i++) {
				float n = float(i);
				float t = fract(elapsed * 0.32 + 0.32 * n);
				vec2 spark = vec2((n - 1.) * 14. + 3.0 * cos(9.0 * t + n), 12.0 - t * 49.0);
				if (distance(p, spark) < 1.9) {
					ink = vec4(cool, 0.82 * sin(t * PI));
				}
			}
		}
		float size = held ? 6.0 + beat : 3.5;
		float core = length(q * vec2(1.1, 0.84));
		if (core < size) {
			ink = vec4(mix(milk, cool, smoothstep(1.0, size, core)), min(1.0, strength + 0.42));
		}
	}
	// Pinpoint reflections on the three grass tips stay after the event.
	float dew = min(distance(p, vec2(-15., 9.)), min(distance(p, vec2(11., 5.)), distance(p, vec2(19., 13.))));
	if (dew < 3.0) {
		ink = vec4(focus ? milk : cool, dew < 1.0 ? 1.0 : 0.68);
	}
	COLOR = ink;
}
