extends RefCounted
## A reusable studio backdrop for collectables. Distances are in local UI units,
## so the light, contact shadow and corner radius stay crisp at any screen size.
static var shader:Shader

static func stage(ui,p,x,y,w,h,tint,r=30,foot=0.0,center=0.5,glints=false):
	if shader==null:
		shader=Shader.new()
		shader.code="""
shader_type canvas_item;
render_mode unshaded;
uniform vec4 tint : source_color;
uniform vec2 bounds;
uniform float radius;
uniform float foot;
uniform float center;
uniform float glints;

float shine(vec2 p, float scale) {
	vec2 q=sqrt(abs(p)/scale);
	return 1.0-smoothstep(0.89,1.0,q.x+q.y);
}
void fragment() {
	vec2 pt=UV*bounds;
	vec2 edge=abs(pt-bounds*0.5)-bounds*0.5+radius;
	float dist=length(max(edge,vec2(0.0)))+min(0.0,max(edge.x,edge.y))-radius;
	float alpha=1.0-smoothstep(-1.2,0.0,dist);
	vec2 axis=UV-vec2(center,0.47);
	float light=1.0-smoothstep(0.0,0.67,length(axis*vec2(1.2,0.9)));
	vec3 base=mix(tint.rgb, vec3(1.0), 0.14+0.32*light+0.16*(1.0-UV.y));
	if(foot>0.0) {
		vec2 local=pt-vec2(center*bounds.x,foot);
		float scale=min(bounds.x,foot);
		float shadow=length(local/(scale*vec2(0.39,0.057)));
		base=mix(base, tint.rgb*vec3(0.4,0.49,0.66), 0.42*(1.0-smoothstep(0.0,1.0,shadow)));
		if(glints>0.0) {
			vec2 q=local/scale;
			float stars=shine(q-vec2(0.46,-0.56),0.065)+shine(q-vec2(-0.48,-0.34),0.044)+shine(q-vec2(0.39,-0.68),0.028);
			base=mix(base,vec3(1.0),stars);
		}
	}
	COLOR=vec4(base,alpha*tint.a)*COLOR;
}
"""
	var mat=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("tint",Color(tint))
	mat.set_shader_parameter("bounds",Vector2(w,h))
	mat.set_shader_parameter("radius",minf(r,minf(w,h)*0.5))
	mat.set_shader_parameter("foot",foot)
	mat.set_shader_parameter("center",center)
	mat.set_shader_parameter("glints",1.0 if glints else 0.0)
	var backdrop=ui.place(p,ColorRect.new(),x,y,w,h)
	backdrop.material=mat
	return backdrop

static func portrait(ui,p,id,x,y,size,bobbing=false,phase=0):
	var sprite=ui.icon(p,id,x-size*0.5,y-size*0.5,size)
	if bobbing:ui.bob(sprite,phase)
	return sprite

static func selector(ui,p,titles,current,x,y,w,h,select):
	var segment=w/float(titles.size())
	ui.panel(p,x,y+h-4,w,3,"dde7e6",2)
	for i in titles.size():
		var active=i==current
		var q=ui.group(p,x+i*segment,y,segment,h)
		ui.label(q,titles[i],5,0,segment-10,h-8,30 if active else 27,"007f76" if active else "56708a")
		if active:ui.panel(q,segment*0.12,h-7,segment*0.76,7,"00af9a",4)
		ui.hit(q,0,0,segment,h,select.bind(i),q).accessibility_name=titles[i]

static func text_button(ui,p,txt,x,y,w,h,callback,color="13716e",fs=28):
	var q=ui.group(p,x,y,w,h)
	ui.label(q,txt,2,0,w-4,h,fs,color)
	ui.hit(q,0,0,w,h,callback,q).accessibility_name=txt
	return q
