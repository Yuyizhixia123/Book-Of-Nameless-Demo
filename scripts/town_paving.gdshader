shader_type canvas_item;
render_mode unshaded;
uniform vec2 extent = vec2(1200., 580.);
uniform vec3 tint : source_color = vec3(1.);
uniform float soot = 0.;
uniform float rim = .75;

float chip(vec2 cell) {
	vec3 a = fract(vec3(cell.xyx) * vec3(.1031,.1030,.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

void fragment() {
	vec2 p = floor((UV-.5) * extent / 3.) * 3.;
	float grit = chip(p);
	vec2 uv = p / (extent*.5);
	float r = length(uv);
	vec2 tile = p / vec2(49.,30.);
	tile.x += .5 * mod(floor(tile.y),2.);
	float n = chip(floor(tile));
	float wear = (grit-.5)*.035 + (chip(floor(p/12.))-.5)*.06;
	vec2 q = abs(fract(tile)-.5);
	float edge = length(max(q-vec2(.31,.25),vec2(0.))) + wear;
	float face = 1.-smoothstep(.156,.238,edge);
	float light = smoothstep(.095,.20,edge)*sign(.5-fract(tile.y));
	vec3 rock = vec3(.435,.405,.342)+(n-.5)*.126 + light*.07;
	vec3 mortar = vec3(.289,.262,.210);
	float chips = chip(floor(p/vec2(18.,10.)));
	float verge = smoothstep(.43,.91,r);
	mortar = mix(mortar,vec3(.26,.282,.164),step(.55,chips)*verge);
	vec3 color = mix(mortar,rock,face);
	float ash = 1.-smoothstep(.15,.82,r+.17*uv.x-.18*uv.y+(n-.5)*.39);
	color *= 1.-soot*(.23*chips+.32*n+.28*grit)*ash;
	float radius = r + wear*.22;
	float band = smoothstep(.70,.713,radius) - smoothstep(.79,.802,radius);
	float cuts = abs(fract(atan(uv.y,uv.x+.0001)*13.369)-.5);
	color = mix(color,mix(vec3(.52,.435,.314),mortar,smoothstep(.395,.47,cuts)),band*rim);
	color += (grit-.5)*.076;
	float a = (1.-smoothstep(.75,.965,r+wear*.6+(n-.5)*.245+(chips-.5)*.052)) * (.84+.15*n);
	COLOR = vec4(color*tint,a);
}
