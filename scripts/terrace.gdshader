shader_type canvas_item;
render_mode unshaded;

// Local coordinates follow the editable terrace root. Heights are in world pixels.
uniform float span = 600.;
uniform float rise = 108.;
uniform float salt = 0.;
uniform bool reverse = false;
uniform bool stairs = false;
varying vec2 local;

void vertex(){
	local = VERTEX;
}

float hash(vec2 v){
	vec3 p = fract(vec3(v.xyx)*vec3(.1031,.103,.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

float patches(vec2 v){
	vec2 f=fract(v);
	f=f*f*(3.-2.*f);
	vec2 i=floor(v);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}

void fragment(){
	vec2 p = floor(local/3.)*3.;
	float x = reverse ? span-p.x : p.x;
	vec2 v=p+vec2(salt*71.,salt*13.);
	float grain=hash(v);
	float lichen=patches(v/vec2(20.,13.));
	float shade=patches(v/vec2(120.,55.));
	vec3 stone=vec3(.44,.397,.325);
	vec3 dark=vec3(.133,.11,.09);
	vec3 moss=mix(vec3(.165,.19,.11), vec3(.433,.45,.216),lichen);
	vec3 c;
	float alpha = 1.;
	if(stairs){
		float side=min(p.x,span-p.x);
		bool rail=side<31.;
		float steps=rail?4.:8.;
		float height=rise/steps;
		float row=floor(p.y/height);
		float yy=fract(p.y/height);
		vec2 q=vec2((p.x+row*79.)/98.,row);
		float joint=min(fract(q.x),1.-fract(q.x));
		float n=hash(floor(q));
		float chamfer=step(.69,yy);
		c=stone+vec3(.045+.094*(n-.5)-.184*chamfer);
		if(joint<.029&&!rail)c*=.56;
		if(yy<.14)c+=.109;
		if(rail){
			c=stone+vec3(.086-.25*step(.60,yy));
			if(side>24.||side<4.||yy>.9)c*=.57;
			if(yy<.105)c+=.125;
		}else{
			c*=.64+.36*smoothstep(30.,63.,side);
		}
		float plant=step(.69,lichen+.13*grain)*step(side,51.);
		c=mix(c,moss,plant*.74);
		if(p.y<0.||p.y>=rise){
			c=dark;
			alpha=.55*(1.-smoothstep(0.,20.,max(-p.y,p.y-rise)));
		}
	}else{
		// Let the outer shoulder run down into the turf.
		float taper=smoothstep(-18.,min(176.,span*.53),x);
		float crown=patches(vec2(v.x/110.,salt));
		float rough=patches(vec2(v.x/28.,salt));
		float top=(1.-taper)*rise*.48+floor((crown-.52)*6.)*3.+floor((rough-.5)*2.)*3.;
		float h=max(21.,rise*taper*(.86+.19*shade));
		float y=p.y-top;
		float base=h+floor((lichen-.45)*5.)*3.;
		float course=30.;
		float warp=y+floor((shade-.5)*3.)*3.+(grain-.5)*2.;
		float row=floor(warp/course);
		float u=(p.x+row*41.+23.*patches(v/87.))/(77.+hash(vec2(row,salt))*31.);
		float r=hash(vec2(floor(u),row+salt));
		vec2 d=abs(vec2(fract(u),fract(warp/course))-.5);
		float cut=max(d.x*1.07,max(d.y*1.08,(d.x+d.y)*.641));
		float line=smoothstep(.457,.54,cut+.067*(grain-.5));
		c=stone+vec3((r-.5)*.14+(shade-.5)*.15+(lichen-.5)*.101);
		c+=.116*step(.33,cut)*sign(.5-fract(warp/course));
		c=mix(c,dark,line*.89);
		c*=.60+.40*smoothstep(-2.,23.,y);
		c*=1.-.30*smoothstep(.48,1.,y/h);
		float tuft=lichen*.52+shade*.35+grain*.17;
		float lip=10.+rough*16.+grain*6.;
		if(y<lip){
			c=mix(vec3(.21,.217,.117),moss*1.36,smoothstep(.08,.85,tuft));
			c*=y<lip-6.?1.:.58;
		}
		float ivy=step(.63,tuft+.22*line)*step(y,lip+rough*rough*52.);
		c=mix(c,moss*(.85+grain*.32),ivy*.87);
		c=mix(c,moss*.76,step(base-16.,y)*step(.46,tuft));
		alpha=smoothstep(-25.,4.,y+12.*(grain-.5));
		if(y>base){
			c=vec3(.072,.061,.034);
			alpha=.69*(1.-smoothstep(0.,40.,y-base));
		}
		alpha*=smoothstep(0.,58.,x+(grain-.5)*18.);
	}
	COLOR=vec4(c+vec3((grain-.5)*.072),alpha);
}
