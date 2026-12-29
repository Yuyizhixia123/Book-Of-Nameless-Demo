shader_type canvas_item;
render_mode blend_add;

// Left, top, right, bottom in world space. Adjacent bays overlap inside
// the timber posts so moving a lantern across the hall leaves no seam.
uniform vec4 bays[6];
varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float inside = 0.0;
	for (int i = 0; i < 6; i++) {
		vec2 edge = min(world_position - bays[i].xy, bays[i].zw - world_position);
		inside = max(inside, min(edge.x, edge.y));
	}
	COLOR.a *= smoothstep(0.0, 8.0, inside);
}
