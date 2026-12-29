shader_type canvas_item;
render_mode unshaded;

// Local coordinates keep the mullions steady while the camera follows the actor.
uniform vec4 daylight : source_color = vec4(0.79, 0.87, 0.98, 0.22);
uniform vec4 shade : source_color = vec4(0.10, 0.055, 0.09, 0.16);
uniform float skew : hint_range(-1.5, 1.5) = -0.35;
uniform float spread : hint_range(0.0, 0.6) = 0.18;
uniform float flutter : hint_range(0.0, 0.12) = 0.0;
uniform float rows : hint_range(1.0, 5.0) = 3.0;
uniform float columns : hint_range(1.0, 6.0) = 2.0;

uniform vec2 size = vec2(128.0, 192.0);
varying vec2 panel_uv;

void vertex() {
	panel_uv = VERTEX / size + vec2(0.5, 0.0);
}

void fragment() {
	vec2 p = panel_uv;
	float y = p.y;
	float sway = (sin(TIME * 3.4) * 0.7 + sin(TIME * 7.3) * 0.3) * flutter;
	float x = (p.x - 0.5 - (skew + sway) * (y - 0.5)) / (0.58 + spread * y) + 0.5;
	float edge = 0.008 + 0.023 * y;
	float mask = smoothstep(0.0, edge, min(x, 1.0 - x));
	mask *= smoothstep(0.0, 0.09, y) * (1.0 - smoothstep(0.44, 1.0, y));
	vec2 bar = abs(fract(vec2(x * columns, y * rows) + 0.5) - 0.5);
	float framed = smoothstep(0.024, 0.048 + edge, min(bar.x, bar.y));
	vec4 pane = mix(shade, daylight, framed);
	COLOR = vec4(pane.rgb, pane.a * mask * (1.0 - y * 0.43));
}
