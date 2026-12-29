shader_type canvas_item;
render_mode unshaded;
varying vec2 world;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;
}

float hash(vec2 u){
	vec3 v=fract(u.xyx*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

float cloud(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}

void fragment(){
	vec2 p=floor(world/3.)*3.;
	float n=hash(p);
	float m=cloud(p/vec2(387.,249.))*.61+cloud(p/vec2(88.,60.))*.26+cloud(p/vec2(27.,18.))*.13;
	float bank=smoothstep(.46,.82,m);
	vec3 field=mix(vec3(.076,.112,.071),vec3(.54,.468,.209),bank);
	float alpha=.04+.28*abs(m-.47)*2.;
	vec2 cell=floor(p/vec2(27.,18.));
	vec2 s=mod(p,vec2(27.,18.))/3.;
	float h=hash(cell);
	float nest=cloud(cell*.25);
	// Broken seed heads and V-shaped blades, grouped in drifts.
	s.x-=floor(h*3.);
	s.y-=floor(fract(h*29.)*2.);
	float blade=min(abs(s.x-1.-s.y),abs(s.x-5.+s.y));
	if (nest>.57&&h>.65&&blade<.6&&s.y<=2.&&s.y>=0.){
		field=mix(vec3(.52,.552,.233),vec3(.135,.176,.072),s.y*.5);
		alpha=.46+.22*h;
	}
	if(h>.845&&nest>.68&&s.x==2.&&s.y==0.){field=vec3(.858,.72,.385);alpha=.79;}
	COLOR=vec4(field+(n-.5)*.125,alpha);
}
