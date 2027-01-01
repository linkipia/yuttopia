shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

// The bake stores pigment in sRGB. Keep the lacquer lighting in linear space.
uniform float height = 1.;
uniform float floor_y = 0.;
uniform bool foundation = false;
uniform bool plot = false;
varying vec3 pigment;
varying vec3 local;

void vertex() {
	local=VERTEX;
	pigment=pow(COLOR.rgb*0.9478673+0.0521327,vec3(2.4));
}

void fragment(){
	float band=clamp((local.y-floor_y)/height,0.,1.);
	vec3 tint=pigment;
	float footing=smoothstep(0.,0.14,band);
	float warm=smoothstep(0.,1.,band);
	// A little reflected sky in the shadow, glazed edges in direct light.
	vec3 shade=mix(vec3(0.67,0.73,0.84),vec3(1.03,1.01,1.),warm);
	if(foundation){
		if(local.y<0.03){
			float border=clamp(1.-abs(local.y+0.097)*12.,0.,1.);
			tint=mix(tint,vec3(0.74,0.91,1.),border*0.43);
		}
		tint*=0.89+0.115*local.y;
	} else if(plot) {
		if(local.y<0.085){
			tint=mix(tint,vec3(0.13,0.38,0.47),0.28);
		}
	} else {
		tint*=shade*mix(0.75,1.,footing);
		float bounce=smoothstep(0.,1.,0.44+local.x*0.41+local.z*0.32);
		tint*=mix(vec3(1.045,1.022,1.),vec3(0.895,0.94,1.),bounce);
	}
	ALBEDO=tint;
	ROUGHNESS=0.564;
	SPECULAR=0.278;
	float edge=pow(max(0.,1.-dot(NORMAL,VIEW)),3.0);
	EMISSION=mix(vec3(0.07,0.145,0.14),tint*0.46,0.57)*edge;
}

