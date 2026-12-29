shader_type canvas_item;
render_mode unshaded;
varying vec2 world;
uniform bool damp = false;
uniform bool ballast = false;
uniform float fade_ends = 0.01;
uniform float paving = 1.0;
uniform float worn_end = 0.;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy;
}

float hash(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031, .1030, .0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float noise(vec2 p) {
	vec2 a = floor(p);
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+1.),f.x),f.y);
}

void fragment() {
	vec2 p = floor(world / 3.) * 3.;
	float grain = hash(p);
	float patch = noise(p/68.);
	float grit = noise(p/14.);
	float edge = abs(UV.y*2.-1.) + (patch-.5)*.31 + (grit-.5)*.17 + (grain-.5)*.105;
	vec3 soil = mix(vec3(.25,.215,.152),vec3(.54,.435,.297),.32*grain+.34*grit+.34*patch);
	// Break the verge along individual flagstones, not a translucent band.
	vec2 cell = p / vec2(49.,30.);
	cell.x += .5 * mod(floor(cell.y),2.) + .087 * (patch-.5);
	cell += .047*(grit-.5);
	float h = hash(floor(cell));
	float chip = hash(floor(p/8.));
	vec2 q = abs(fract(cell)-.5);
	float d = length(max(q-vec2(.30,.22),vec2(0.))) + (chip-.5)*.04;
	float face = 1.-smoothstep(.166,.228,d);
	float intact = paving - worn_end * smoothstep(.765,.963,UV.x);
	float score = h*.48+patch*.36+intact*.7-edge*.49;
	float stone = smoothstep(.385,.567,score)*smoothstep(.1,.58,intact);
	vec3 slab = vec3(.414,.38,.318)+(h-.5)*.136+(grain-.5)*.075;
	slab += smoothstep(.115,.21,d)*sign(.5-fract(cell.y))*.083;
	vec3 seam=mix(vec3(.236,.21,.164),vec3(.285,.31,.155),smoothstep(.52,.74,grit));
	float taper = smoothstep(0.,fade_ends,min(UV.x,1.-UV.x));
	float verge = edge + (chip-.5)*.07;
	vec3 ground = mix(soil,mix(seam,slab,face),stone);
	float alpha = 1.-smoothstep(.59,1.,verge);
	alpha=max(alpha,stone*face*(1.-smoothstep(.83,.99,edge)));
	// Worn wheel ruts, damp hollows and chips embedded at the edge.
	float furrow = 1.-smoothstep(.006,.088,abs(abs(UV.y*2.-1.)-.342+(patch-.5)*.081));
	ground *= 1.-.12*furrow*(1.-stone);
	float gravel = hash(floor(p/vec2(9.,6.)));
	float fleck = step(.966,gravel)*step(.21,grain);
	ground += (1.-stone)*fleck*(.05+grain*.139);
	if (damp) {
		ground *= vec3(.81,.86,.89);
		float glaze = noise(p/vec2(62.,13.))*.54+patch*.29+grit*.17;
		float wet = smoothstep(.49,.79,glaze+.09*furrow);
		ground = mix(ground, vec3(.265,.301,.306)+grain*.045,wet*.59);
		ground += vec3(.074,.099,.12)*smoothstep(.61,.89,glaze)*step(.49,grain);
	}
	if (ballast) {
		gravel = noise(p/8.)*.37 + grain*.39 + patch*.24;
		ground = mix(vec3(.14,.13,.106),vec3(.52,.468,.407),gravel);
		ground *= .72 + .25*smoothstep(.31,.68,edge);
	}
	COLOR = vec4(ground,taper*alpha);
}
