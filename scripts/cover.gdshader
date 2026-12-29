shader_type canvas_item;

// World coordinates keep the opening aligned across atlas regions, split
// porches and window panes, independent of zoom and camera smoothing.
uniform vec2 feet;
uniform bool upper_body_only = false;
// Layered objects need a fainter reveal per layer to keep the actor legible.
uniform float reveal_strength : hint_range(0.0, 1.0) = 0.78;
// Radius in character sprite pixels. Small signs only need a face-sized opening.
uniform float reveal_radius : hint_range(14.0, 60.0) = 50.0;
uniform float pixel_scale = 3.0;
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

uniform vec4 outline_color : source_color = vec4(0.96, 0.78, 0.32, 1.0);
uniform float outline_size = 0.0;

void fragment() {
	if (outline_size > 0.0 && COLOR.a <= 0.08) {
		vec2 offset = TEXTURE_PIXEL_SIZE * outline_size;
		float edge_alpha = COLOR.a;
		edge_alpha = max(edge_alpha, texture(TEXTURE, UV + vec2(offset.x, 0.0)).a);
		edge_alpha = max(edge_alpha, texture(TEXTURE, UV - vec2(offset.x, 0.0)).a);
		edge_alpha = max(edge_alpha, texture(TEXTURE, UV + vec2(0.0, offset.y)).a);
		edge_alpha = max(edge_alpha, texture(TEXTURE, UV - vec2(0.0, offset.y)).a);
		edge_alpha = max(edge_alpha, texture(TEXTURE, UV + vec2(offset.x, offset.y)).a);
		edge_alpha = max(edge_alpha, texture(TEXTURE, UV + vec2(offset.x, -offset.y)).a);
		edge_alpha = max(edge_alpha, texture(TEXTURE, UV + vec2(-offset.x, offset.y)).a);
		edge_alpha = max(edge_alpha, texture(TEXTURE, UV - vec2(offset.x, offset.y)).a);
		if (edge_alpha > 0.35) {
			COLOR = outline_color;
		}
	}
	vec2 p = (world_position - feet) / pixel_scale;
	float height = -p.y;
	p.y -= clamp(p.y, -35.0, -10.0);
	float mask = 1.0 - smoothstep(min(16.0, 0.5 * reveal_radius), reveal_radius, length(p));
	if (upper_body_only) {
		mask *= smoothstep(10.0, 30.0, height);
	}
	COLOR.a *= 1.0 - reveal_strength * mask * reveal;
}
