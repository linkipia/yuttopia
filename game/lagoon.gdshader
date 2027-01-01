shader_type canvas_item;
render_mode unshaded;

// Small glints and moving shoreline light, fading out behind the action labels.
uniform float aspect = 1.45;
uniform float horizon = 0.08;
uniform float tide = 1.0;
float rnd(vec2 p) {
	vec3 s = fract(vec3(p.xyx) * vec3(0.127,0.115,0.133));
	s += dot(s,s.yzx+31.83);
	return fract((s.x+s.y)*s.z);
}
void fragment() {
	vec2 p = UV * vec2(1.0,aspect);
	float t = TIME * 0.36;
	float center = 1.0 - smoothstep(0.0,0.50,abs(p.x-0.5));
	float fog = smoothstep(0.18,0.83,UV.y) * center;
	float y = p.y * 11.0 + sin(p.x*5.3+t+0.6)*0.74 + 0.23*cos(p.x*9.4-0.7*t);
	float foam = smoothstep(0.78,1.0,sin(y-0.43*t));
	float waves = smoothstep(0.35,0.45,cos(1.38*y + sin(p.x*8.0-t)));
	vec2 grid = p*vec2(7.0,27.0);
	float seed = rnd(floor(grid));
	vec2 q = (fract(grid)-0.5) * vec2(3.4,1.0);
	q.x += sin(t+seed*40.0)*0.32;
	float gleam = (1.0-smoothstep(0.08,0.13,length(vec2(q.x*0.14,q.y))))*step(0.79,seed);
	float opal = 0.06*waves+foam*0.10+gleam*(0.26+0.21*sin(seed*31.0+t*4.0));
	float alpha = (opal * (1.0-fog*0.85) * tide + 0.26*fog)*smoothstep(horizon-0.05,horizon+0.16,UV.y);
	COLOR=vec4(0.90,1.0,1.0,alpha);
}
