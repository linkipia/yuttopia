shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;

// Local coordinates keep the hand-painted landscape attached to the turning town.
uniform vec3 grass: source_color;
uniform vec3 stream: source_color;
uniform vec3 lane: source_color;
uniform vec3 lots[5]; // x, z, planted radius; zero for boats
uniform float half_size;
uniform float roundness;
uniform bool coast;
uniform bool pier;
uniform bool board;
varying vec2 ground;

void vertex() { ground = VERTEX.xz; }

float inset(vec2 p, vec2 half_extents, float corner) {
	vec2 q=abs(p)-half_extents+corner;
	return length(max(q,0.0))+min(max(q.x,q.y),0.0)-corner;
}

float cover(float d) {return 1.0-smoothstep(-0.014,0.014,d);}

float ripple(vec2 p) {
	// Wide irregular glints, broad enough to stay legible on phones.
	float t=TIME*0.85;
	vec2 uv=vec2(p.x*0.81,(p.y+0.07*sin(p.x*3.4-t))*2.85+t*0.18);
	vec2 cell=floor(uv);
	float seed=fract(52.982*fract(dot(cell,vec2(0.06711,0.00584))));
	vec2 q=fract(uv)-vec2(0.36+seed*0.29,0.44);
	float cloud=cos(t+seed*45.0)*0.5+0.5;
	return (1.0-smoothstep(0.065,0.13,length(q*vec2(0.47,1.5))))*cloud*cloud;
}

vec3 boulevard(vec2 p, vec3 base) {
	// Stone edging, satin asphalt and an oval island in the pedestrian square.
	vec2 center=p-vec2(0.0,0.79);
	float plaza=length(center*vec2(1.0,1.14));
	float side=min(inset(p-vec2(0.0,2.47),vec2(2.88,0.34),0.25),
		inset(p+vec2(0.0,0.52),vec2(3.12,0.34),0.25));
	float avenue=inset(p-vec2(0.0,1.10),vec2(0.54,3.77),0.29);
	float road=min(min(avenue,side),plaza-1.01);
	vec3 curb=vec3(1.,0.88,0.66);
	vec3 result=mix(base,vec3(0.28,0.39,0.19),cover(road-0.17)*0.30);
	result=mix(result,curb,cover(road-0.136));
	result=mix(result,lane*(1.0+0.045*sin(p.y)),cover(road));
	float stripe=cover(abs(p.x)-0.023)*cover(abs(fract(p.y*2.19)-0.5)-0.244);
	float crossing=cover(abs(fract(p.x*6.)-0.5)-0.26)*cover(abs(p.x)-0.47);
	crossing*=cover(min(abs(p.y-3.15),abs(p.y+1.15))-0.115);
	float mark=mix(stripe,0.,cover(plaza-1.07)+cover(side-0.12));
	mark=max(mark*(1.-cover(abs(abs(p.y-1.)-2.14)-0.26)),crossing);
	result=mix(result,curb,clamp(mark,0.,1.)*0.91*cover(avenue));
	result=mix(result,vec3(1.,0.96,0.8),cover(plaza-0.614));
	return result;
}

void fragment() {
	vec2 p=ground;
	float border=inset(p,vec2(half_size),roundness);
	if (border>0.0){discard;}
	float position_scale=board?0.64:1.0;
	float soil=22.0;
	float contact=1.;
	for (int i=0;i<5;++i){
		vec3 site=lots[i];
		vec2 reach=p-site.xy;
		float d=length(reach);
		if(board && site.z>0.){
			// Let the little islands extend under each park's trees.
			vec2 across=(i==0||i==2)?vec2(1.,0.):vec2(0.,1.);
			float offset=i==0||i==3?1.:-1.;
			float stretch=clamp(dot(reach,across)*offset,-0.82,0.13);
			d=length(reach-across*stretch*offset);
		}
		soil=min(soil,d-site.z+(site.z==0.?10.:0.));
		contact=min(contact,smoothstep(position_scale*0.46,position_scale*1.49,d));
	}
	float terrace=coast && pier ? inset(p-vec2(0.,-1.74),vec2(4.40,2.06),0.66):16.;
	if(pier && lots[4].z==0.0 && lots[4].y< -2.0) {
		terrace=max(terrace,-inset(p+vec2(0.,3.11),vec2(1.61,1.72),0.52));
	}
	float cloud=sin(p.y*2.1+p.x)*sin(p.x*2.5)*0.018;
	float top=1.0+cloud-0.033*p.y-0.048*p.x;
	vec3 land=grass*top;
	vec3 tint=land;
	if(coast){
		float wave=ripple(p);
		float shore=min(terrace,soil);
		float shoal=1.-smoothstep(0.,0.84,shore);
		vec3 deep=mix(stream,vec3(0.135,0.86,0.79),shoal*0.64);
		deep=mix(deep,vec3(0.72,1.,0.98),wave*0.59);
		vec3 foam=vec3(0.68,0.97,0.87);
		deep=mix(deep,foam,cover(shore-0.046)*0.66);
		deep=mix(deep,foam,cover(abs(shore-0.132-0.034*sin(p.x*5.0+p.y*2.0+TIME))-0.014)*0.58);
		vec3 sand=vec3(1.0,0.77,0.36);
		tint=mix(deep*top,sand,cover(shore));
		tint=mix(tint,land,cover(soil+0.115));
		if (pier) {
			vec3 quay=vec3(0.93,0.80,0.57);
			float pavement=inset(p+vec2(0.,0.75),vec2(4.0,0.40),0.28);
			quay=mix(quay,vec3(1.,0.97,0.85),cover(pavement-0.1));
			quay=mix(quay,lane,cover(pavement));
			float stripes=cover(abs(fract(p.x*1.85)-0.5)-0.25);
			quay=mix(quay,vec3(1.,0.95,0.74),stripes*cover(abs(p.y+0.75)-0.028));
			float blocks=cover(abs(fract(p.x*2.32)-0.5)-0.45);
			quay=mix(quay,vec3(1.,0.98,0.79),blocks*cover(abs(p.y-0.07)-0.123));
			tint=mix(tint,quay*top,cover(terrace+0.05)*(1.-cover(soil+0.048)));
		}
	} else if(!board) {
		tint=boulevard(p,land);
	} else {
		float radius=length(p);
		float pavement=abs(radius-2.41);
		tint=mix(tint,vec3(0.98,0.90,0.61),cover(pavement-0.22)*0.89);
		tint=mix(tint,vec3(0.91,0.68,0.4),cover(pavement-0.167)*0.75);
		float stones=abs(fract(atan(p.y,p.x)*8.91268)-0.5);
		tint=mix(tint,vec3(0.995,0.89,0.67),cover(pavement-0.108)*cover(stones-0.429));
	}
	if(board){
		float diagonal=abs(abs(p.x)-abs(p.y));
		float edge=1.-smoothstep(0.06,0.52,-border);
		tint*=1.-0.28*max(edge,1.-smoothstep(0.31,0.66,diagonal));
		// Lacquered raised tiles cast an extra contact shadow near the rails.
		tint*=1.0-0.35*(1.-smoothstep(0.67,0.84,length(abs(p)-1.383)));
	}
	// Contact shade fits the footprint, including in indirect light.
	tint*=mix(vec3(0.48,0.56,0.68),vec3(1.0),contact);
	tint*=1.-0.055*cover(abs(border)-0.10);
	ALBEDO=tint;
	ROUGHNESS=coast?0.55:0.9;
	SPECULAR=coast?0.30:0.12;
}

