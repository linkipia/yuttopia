shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

uniform float roundness;
uniform float half_size;
uniform bool board;
uniform bool stick;
uniform float air=0.0;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
	float r=stick?0.277:roundness;
	vec2 edge=abs(p)-(stick?vec2(0.29,1.536):vec2(half_size))+r;
	float d=length(max(edge,0.0))+min(max(edge.x,edge.y),0.0)-r;
	float umbra=1.-smoothstep(-0.13,0.21,d);
	float penumbra=1.-smoothstep(-0.28,board?0.37:0.82,d);
	ALBEDO=vec3(0.016,0.084,0.16);
	ALPHA=stick?(1.-smoothstep(-0.166,0.318+air*0.18,d))*(0.51-0.42*air):0.17*umbra+0.21*penumbra;
}

