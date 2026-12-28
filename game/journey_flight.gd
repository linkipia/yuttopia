extends Control
## The map changes behind the cloud layer. All positions are in the game's 720-wide canvas.
const PLANE=Rect2(8,4,1236,846)
const CLOUDS=[Rect2(18,879,641,367),Rect2(750,878,495,368)]
const COVERED=0.32
const REVEAL=0.64
var sheet=load("res://art/flight.png")
var sky=GradientTexture2D.new()
var progress=0.0:
	set(value):
		progress=value
		queue_redraw()

func setup():
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sky.gradient=Gradient.new()
	sky.gradient.offsets=PackedFloat32Array([0.0,0.62,1.0])
	sky.gradient.colors=PackedColorArray([Color("4da7f6"),Color("94dffc"),Color("fff7db")])
	sky.width=2
	sky.height=128
	sky.fill_to=Vector2.DOWN

func cloud(at,width,index,opacity=1.0):
	var src=CLOUDS[index]
	var span=src.size*(width/src.size.x)
	draw_texture_rect_region(sheet,Rect2(at-span/2,span),src,Color(Color.WHITE,opacity))

func _draw():
	var t=progress
	var center=size/2
	var cover=smoothstep(0.0,COVERED,t)*(1.0-smoothstep(REVEAL,1.0,t))
	var mist=smoothstep(0.32,1.0,cover)
	var drift=150*(t-0.5)
	if mist>0:
		draw_texture_rect(sky,Rect2(Vector2.ZERO,size),false,Color(Color.WHITE,mist))
		for j in 6:
			var spot=Vector2(((j*307+93)%850)-425-drift,(-0.32+0.118*j)*size.y)
			cloud(center+spot,170+(j%3)*52,j%2,0.70*mist)

	# Uneven banks converge from all four sides, then part around the wings.
	var opening=1.0-cover
	var gap=110*smoothstep(0.28,0.53,t)
	for sign_x in [-1,1]:
		for j in 5:
			var width=560+((j+sign_x+2)%3)*113
			var x=lerpf(300+gap+48*sin(4.2*j),center.x+width*0.59,opening)
			var y=(j-2)*size.y*0.236+sign_x*67
			cloud(center+Vector2(sign_x*x-drift*cover,y),width,(j+sign_x+1)%2)
		for j in 3:
			var x=(j-1)*370+sign_x*89
			var y=lerpf(center.y*0.78+gap*0.48+62*sin(j*3.6),center.y+400,opening)
			cloud(center+Vector2(x-1.4*drift*cover,sign_x*y),800+j*64,j%2)
	plane(center,t)

func path(u):
	# Slow down near the pilot's closest pass and bank up into the departure.
	return Vector2(u*(460+320*u*u),-148*u-116*u*u*u+28*sin(u*PI*1.6))

func plane(center,t):
	var u=(t-0.495)/0.37
	if absf(u)>1.38:return
	var width=512-280*minf(1.0,u*u)
	var at=center+path(u)
	var bank=-0.15-0.36*u*u+0.1*cos(5*u)
	var opacity=smoothstep(0.08,0.23,t)*(1.0-smoothstep(0.77,0.94,t))
	var tail=at+Vector2(-0.36,-0.03).rotated(bank)*width
	for side in [-1,1]:
		var last=tail
		for i in range(1,19):
			var f=i/18.0
			var next=tail+path(u-f*0.63)-path(u)+Vector2(-162*f,side*32*f+12*sin(f*6-t*12))
			draw_line(last,next,Color(1,1,1,0.8*opacity*(1-f)),(1-f)*10+1,true)
			last=next
	draw_set_transform(at,bank,Vector2.ONE*(width/PLANE.size.x))
	draw_texture_rect_region(sheet,Rect2(-PLANE.size/2,PLANE.size),PLANE,Color(Color.WHITE,opacity))
	# Highlights rotate around the toy's propeller hub.
	draw_set_transform(at+Vector2(428,84).rotated(bank)*width/PLANE.size.x,bank+0.14,Vector2(0.56,1.0)*width/PLANE.size.x)
	for i in 3:
		var angle=t*TAU*8+i*TAU/3
		draw_arc(Vector2.ZERO,194,angle,angle+1.15,17,Color(1,1,1,0.8*opacity),9,true)
	draw_set_transform(Vector2.ZERO)

