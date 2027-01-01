shader_type canvas_item;
render_mode unshaded;

// All distances use logical screen units. The same profile scales down to a chip.
uniform vec2 extent;
uniform float radius;
uniform float relief;
uniform vec4 light_color : source_color;
uniform vec4 deep_color : source_color;

float rounded(vec2 point, vec2 half_size, float r) {
	vec2 q = abs(point) - half_size + vec2(r);
	return min(max(q.x, q.y), 0.0) + length(max(q, vec2(0.0))) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * extent;
	vec2 half_size = extent * 0.5;
	float bevel = clamp(relief * 0.24, 0.0, 2.6);
	float edge = rounded(p,half_size,radius);
	float upper = rounded(p+vec2(0.0,relief*0.5), half_size-vec2(0.0,relief*0.5), min(radius,half_size.y-relief*0.5));
	float aa = max(0.6, fwidth(edge)*0.65);
	float y = clamp(UV.y * extent.y / (extent.y - relief),0.0,1.0);
	vec4 paint = mix(light_color,deep_color,smoothstep(0.0,1.0,y));
	vec3 base = mix(deep_color.rgb * vec3(0.79,0.70,0.83),deep_color.rgb,0.16);
	float glint = (1.0 - smoothstep(0.0,bevel+aa,abs(upper+bevel))) * (1.0-y);
	paint.rgb = mix(paint.rgb, vec3(1.0),glint * min(0.52,relief*0.09));
	paint.rgb = mix(paint.rgb,base,smoothstep(-aa,aa,upper) * min(1.0,relief));
	paint.a *= 1.0-smoothstep(-aa,aa,edge+0.55);
	COLOR *= paint;
}
