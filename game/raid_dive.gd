extends Control
## The camera dives through two banks of clouds toward the selected rival.
const CLOUDS=[Rect2(18,879,641,367),Rect2(750,878,495,368)]
const COVERED=0.36
const REVEAL=0.68
var sparkle=PackedVector2Array([Vector2(0,-1.55),Vector2(0.22,-0.22),Vector2(1,0),Vector2(0.22,0.22),
	Vector2(0,1.55),Vector2(-0.22,0.22),Vector2(-1,0),Vector2(-0.22,-0.22)])
var sheet:Texture2D
var launch:Vector2
var launch_width:float
var hero:Texture2D
var sky:GradientTexture2D
var side=1.0
var progress=0.0:
	set(value):
		progress=value
		queue_redraw()

func _init(texture):
	sheet=texture

func setup(icon,inspector,start,width):
	name="RaidDive"
	launch=start
	launch_width=width
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hero=icon
	side=1.0 if inspector else -1.0
	sky=GradientTexture2D.new()
	sky.width=256
	sky.height=256
	sky.fill=GradientTexture2D.FILL_RADIAL
	sky.fill_from=Vector2(0.5,0.5)
	sky.fill_to=Vector2(1.0,0.5)
	sky.gradient=Gradient.new()
	sky.gradient.offsets=PackedFloat32Array([0,0.24,0.57,1])
	if inspector:
		sky.gradient.colors=PackedColorArray([Color("fffde2"),Color("7dfff3"),Color("139fdb"),Color("14458b")])
	else:
		sky.gradient.colors=PackedColorArray([Color("fffad3"),Color("ffd26a"),Color("ed6694"),Color("582798")])

# A small, non-blocking glimpse of the town before the player picks a mission.
func glimpse(seconds):
	clip_contents=true
	var tw=create_tween()
	tw.tween_property(self,"progress",1.0,seconds).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(queue_free)

func cloud(at,width,index,angle,tint):
	var src=CLOUDS[index]
	var span=src.size*(width/src.size.x)
	draw_set_transform(at,angle)
	draw_texture_rect_region(sheet,Rect2(-span/2,span),src,tint)
	draw_set_transform(Vector2.ZERO)

func _draw():
	var t=progress
	var center=size*0.5
	if not hero:
		for sign_x in [-1,1]:
			for j in 2:
				var off=Vector2(sign_x*(103+413*t+48*j),(j-0.5)*(134+104*t))
				cloud(center+off,445+103*t,j,sign_x*(t-0.5)*0.38,Color(1,1,1,1-t*t))
		return
	var cover=smoothstep(0.04,COVERED,t)*(1.0-smoothstep(REVEAL,0.91,t))
	var rise=smoothstep(0.0,0.38,t)
	var dive=smoothstep(0.5,0.755,t)
	var focus=center+Vector2(side*144,-10)*(1.0-rise)
	if cover>0:
		draw_texture_rect(sky,Rect2(Vector2.ZERO,size),false,Color(Color.WHITE,cover))
		# Speed lines accelerate away from the landing point.
		for j in 28:
			var phase=fmod(j*0.371+t*1.9,1.0)
			var ray=Vector2.from_angle(j*TAU/28+side*t*0.31)
			var start=focus+ray*(36+phase*phase*570)
			draw_line(start,start+ray*(21+phase*128),Color(1,1,1,cover*sin(PI*phase)*0.72),1+phase*4,true)
	# The two layers turn at different rates, then rush past the lens.
	var gate=1.0-smoothstep(0.02,0.31,t)
	var exit=smoothstep(0.63,1.0,t)
	for layer in 2:
		var n=10 if layer==0 else 12
		var radius=0.52+0.49*layer+gate*1.22+exit*(1.56-0.32*layer)
		var orbit=center*radius+Vector2(109 if layer==0 else 52,0)
		var tint=Color("ffcfed" if side<0 else "a1e8ff") if layer==0 else Color.WHITE
		tint.a=smoothstep(0.0,0.19,t)*(1.0-smoothstep(0.81,1.0,t))
		for j in n:
			var a=(j+layer*0.5)*TAU/n+side*t*(1.35-0.79*layer)
			var dir=Vector2.from_angle(a)
			var offset=dir*orbit+dir*16*sin(4.0*j+6.0*t)
			var width=(305+187*layer+58*(j%3))*(0.84+0.29*t+0.35*exit)
			var angle=Vector2(-dir.y*orbit.x,dir.x*orbit.y).angle()
			cloud(center+offset,width,(j+layer)%2,angle+0.18*side,tint)
	var punch=smoothstep(0.62,0.97,t)
	if punch>0 and punch<1:
		for ring in 2:
			draw_arc(center,40+punch*(670-100*ring),0,TAU,72,Color(1,0.96,0.69,(1-punch)*0.85),2+11*(1-punch),true)
	draw_hero(center,rise,dive,cover)

func draw_hero(center,rise,dive,cover):
	var t=progress
	var at=launch.lerp(center,rise)+Vector2(-side*26,-57)*sin(rise*PI*0.75)*(1-dive)
	var width=(lerpf(launch_width,353,rise)+27*sin(t*TAU))*(1-dive)
	var bank=side*(-0.37*sin(t*TAU)+dive*0.6)
	if width>1:
		draw_set_transform(at,bank)
		var rect=Rect2(-Vector2.ONE*width*0.5,Vector2.ONE*width)
		draw_texture_rect(hero,Rect2(rect.position+Vector2(0,10),rect.size),false,Color(0.19,0.07,0.34,0.27*cover))
		draw_texture_rect(hero,rect,false)
		draw_set_transform(Vector2.ZERO)
	for j in 11:
		var a=j*TAU/11+side*t*1.67
		var offset=Vector2.from_angle(a)*(149+34*(j%3)+282*dive)
		var s=(5+12*pow(sin(13*t+2*j),2))*cover
		if s<1:continue
		draw_set_transform(at+offset,a*0.17,Vector2(s,s))
		draw_colored_polygon(sparkle,Color("fff9bf"))
		draw_set_transform(Vector2.ZERO)
