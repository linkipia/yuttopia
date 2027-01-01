extends SceneTree
## Bake one vertex-painted draw surface per runner. The last four are costumes.
const Artist=preload("res://tools/sculpt.gd")
const FUR=["fffaf1","37d2b8","f64144","434661","fff9e9","fff5e7","fffaf5","ffe8bc","ffb338","cb774e","ffbb43","67b780","ffa8c3","fff5d9","b9784c"]
const CLOTH=["f82e46","42a0df","ff9935","ac5ff3","2869e4","ff7194","74b842","2255a2","f5654e","338f67","329445","eb464e","e74979","f9b81f","82bf38"]
const INK="281c32"
const COCOA="7d3b2a"
const CLOUD="fff5db"
const GOLD="ffba21"
const ROSE="ff8490"
const DARK="353344"
const EYES=["3d96b0","188e7d","a13c40","7f60c2","936034","a84a55","76455a","aa5834","986434","7c4e39","976032","34986a","af507d","237b94","8e5b3a"]
var head=SphereMesh.new()
var detail=SphereMesh.new()
var m
var id
var fur
var scarf
var dressed

func _initialize():
	head.radial_segments=32
	head.rings=17
	detail.radial_segments=12
	detail.rings=6
	for i in 19:
		id=i if i<15 else i-15
		dressed=i>=15
		fur=FUR[id]
		scarf=["3968ac","ffaa18","f688aa","2c7ebf"][id] if dressed else CLOTH[id]
		if dressed and id==1:fur="ffac20"
		make_piece()
		m.bake("spirit%d"%i,true)
	print("15 spirits and 4 outfits baked")
	quit()

func b(x,y,z,w,h,d,c,tilt=0.0):
	# Keep the large curves silky while concentrating small shapes into
	# the same surface. Vertex paint supplies warm bounce under the cheeks.
	var first=m.points.size()
	var span=maxf(w,maxf(h,d))
	var mesh=head if span>0.76 else detail if span<0.17 else m.ball_mesh
	m.part(mesh,Vector3(x,y,z),Vector3(w,h,d),c,Vector3(0,0,tilt))
	if span<0.21:return
	var base=Color(c)
	var shade=base.lerp(Color("7b3f66"),0.21).darkened(0.12)
	var glow=base.lerp(Color("fff0d8"),0.23)
	var inv=m.origin.basis.transposed()
	for i in range(first,m.points.size()):
		var n=inv*m.normals[i]
		var t=n.dot(Vector3(-0.31,0.78,0.26))
		m.colors[i]=base.lerp(glow,pow(t,2)) if t>=0 else base.lerp(shade,-t)

func branch(a,end,r,c):
	m.rod(a,end,r,c)
	m.ball(end,Vector3.ONE*r*2,c)

func make_piece():
	m=Artist.new()
	m.roughness=0.48
	m.specular=0.31
	m.ball_mesh.radial_segments=19
	m.ball_mesh.rings=9
	m.pad(Vector3.UP*0.074,Vector2.ONE*0.553,0.148,Color(scarf).darkened(0.31),0.553,0.055,9)
	m.pad(Vector3.UP*0.144,Vector2.ONE*0.552,0.056,"ffcf74",0.552,0.027,9)
	m.pad(Vector3.UP*0.193,Vector2.ONE*0.529,0.086,scarf,0.529,0.040,9)
	var bird=id in [2,4,7]
	var coat="75402d" if id==4 else DARK if id==6 else fur
	b(0,0.49,0,0.94,0.77,0.81,scarf if dressed else coat)
	for j in [-1,1]:
		b(j*0.242,0.325,0.366,0.316,0.292,0.337,GOLD if bird else coat if id in [3,6,11] else CLOUD)
		b(j*0.429,0.543,0.145,0.274,0.54,0.451,coat if not dressed else scarf,-j*0.37)
	b(0,0.628,0.061,1.064,0.312,0.996,scarf)
	b(0.433,0.563,0.376,0.407,0.174,0.196,scarf,0.34)
	b(0,0.543,0.531,0.218,0.214,0.176,"ffd059")
	b(-0.037,0.606,0.575,0.056,0.053,0.052,"fff7c8")
	m.origin=Transform3D(Basis(Vector3.RIGHT,-0.985),Vector3(0,1.113,-0.038))
	if id==8:
		for j in 13:
			var a=TAU*j/13
			b(0.565*sin(a),0.495*cos(a),-0.025,0.49,0.49,0.44,"bc5021" if j%2 else "d46920")
	if id==3:
		b(0,0.175,-0.19,1.39,1.13,0.93,"7537b4")
		b(0,0.17,-0.025,1.45,1.01,0.46,"99d446")
	if id==4:
		for k in 7:
			var a=k*0.44-1.32
			b(0.54*sin(a),-0.415*cos(a),-0.045,0.365,0.53,0.52,fur,a)
	var wide=1.204 if id in [8,13,14] else 1.36
	b(0,0,0,wide,1.068 if id in [3,11,12] else 1.143,1.098,fur)
	for j in [-1,1]:
		side(j)
		eye(j)
		var cheek_x=0.375 if wide>1.25 else 0.341
		var cheek_y=-0.14 if id in [6,14] else -0.096
		b(j*cheek_x,cheek_y,0.485 if id==6 else 0.448,0.186,0.095,0.067,"fba0aa" if id==6 else ROSE,-j*0.2)
	if bird:
		b(0,-0.144,0.553,0.261,0.237,0.168,"8e322b")
		b(0,-0.067,0.595,0.341,0.178,0.223,GOLD)
		b(0,-0.224,0.6,0.202,0.094,0.113,"ff8e25")
		b(-0.044,-0.021,0.675,0.087,0.039,0.028,"ffe397",0.21)
	elif id==13:
		trunk()
	else:
		if id not in [3,11,12]:
			b(0,-0.198,0.49,0.661,0.437,0.215,"fff7df")
			b(0,-0.058,0.584,0.161,0.109,0.09,"55303c")
			b(-0.026,-0.041,0.623,0.059,0.027,0.013,"c48275")
		elif id in [3,11]:b(0,-0.221,0.46,0.762,0.429,0.213,"ffe7a6")
		smile()
	match id:
		0:
			b(0,0.427,0.341,0.109,0.337,0.206,DARK)
			for j in [-1,1]:
				b(j*0.16,0.432,0.315,0.086,0.226,0.191,DARK,-j*0.27)
		1,3:
			for j in 3:b(0,0.35+j*0.096,0.424-j*0.085,0.14,0.139,0.129,"a5ec63")
		2,7:
			for j in 3:
				b((j-1)*0.149,0.595+0.067*int(j==1),0.095,0.267,0.429,0.284,GOLD if id==2 else "f3313a",0.35-0.38*j)
			if id==7:
				for j in [-1,1]:b(j*0.069,-0.303,0.419,0.203,0.258,0.179,"d72939",j*0.25)
		4:
			b(-0.052,0.523,0.102,0.231,0.401,0.224,fur,-0.56)
			b(0.123,0.506,0.08,0.194,0.307,0.217,fur,-0.81)
		5:flower(0.4,0.359,0.37)
		6:
			branch(Vector3(-0.415,-0.511,0.316),Vector3(-0.302,-0.225,0.513),0.04,"749728")
			b(-0.422,-0.235,0.551,0.269,0.134,0.092,"8ccb41",-0.48)
		8:crown()
		9:
			m.disc(Vector3(0,0.55,0.11),0.404,0.104,"277451")
			b(0,0.587,0.064,0.577,0.426,0.507,"2b9163")
			m.disc(Vector3(0,0.59,0.063),0.306,0.097,GOLD)
		10:
			for j in [-1,0,1]:b(0.156*j,0.411-0.07*abs(j),0.385,0.108,0.111,0.105,INK)
		11:
			for k in [-1,0,1]:
				b(k*0.21,0.48-abs(k)*0.048,0.161,0.173,0.343,0.241,"ffcb59",-k*0.409)
		13:
			b(0,0.414,0.343,0.684,0.124,0.148,GOLD)
			b(0,0.382,0.427,0.185,0.226,0.109,"1bc8a9")
			b(-0.017,0.415,0.473,0.051,0.068,0.035,"9ef7ee")
			b(0,-0.094,0.512,0.243,0.227,0.238,"ffe1af")
		14:
			b(0.024,0.506,0.113,0.236,0.342,0.207,fur,-0.572)
	if dressed:
		match id:
			0:
				m.disc(Vector3(0,0.462,0.072),0.717,0.081,"223451",0,0.03,12)
				m.disc(Vector3(0,0.629,0.072),0.387,0.341,"192b44",0,0.057,12)
				m.disc(Vector3(0,0.562,0.072),0.395,0.099,"4395f2")
				b(0,0.553,0.463,0.155,0.15,0.098,"ffce51")
				b(0,0.554,0.504,0.082,0.081,0.074,"fb4356")
			1:crown()
			2:flower(-0.332,0.316,0.421)
			3:
				b(0,0.523,0.156,1.048,0.465,0.696,"ffffff")
				b(0,0.402,0.326,0.972,0.166,0.554,"16406b")
				b(0,0.547,0.497,0.195,0.188,0.108,GOLD)

func eye(j):
	var x=j*(0.237 if id!=14 else 0.253)
	var y=0.044
	var z=0.544 if id in [3,6,14] else 0.513
	var r=0.205 if id!=14 else 0.31
	if id in [5,12] and j==1:
		var p=Vector3(x-0.102,y-0.013,z+0.039)
		b(p.x,p.y,p.z,0.064,0.064,0.064,INK)
		for i in range(1,7):
			var t=float(i)/6
			var q=Vector3(x-0.102+0.204*t,y-0.013+0.079*sin(t*PI),z+0.039-0.06*t)
			branch(p,q,0.031,INK)
			p=q
	else:
		if id in [3,14]:b(x,y,z-0.055,r+0.078,r*1.16+0.075,0.148,"ffebba")
		b(x,y,z,r,r*1.16,0.126,INK)
		b(x,y-0.017,z+0.027,r*0.797,r*0.926,0.101,EYES[id])
		b(x,y+0.019,z+0.043,r*0.754,r*0.822,0.107,"251d30")
		b(x-r*0.146,y+r*0.262,z+0.096,r*0.338,r*0.348,0.037,"ffffff")
		b(x+r*0.208,y-r*0.211,z+0.083,r*0.147,r*0.158,0.019,"ffedb0")
	if id in [1,4,8]:
		b(x*1.01,0.246,0.452,0.17,0.07,0.105,"bc7839" if id!=1 else "226772",0.39*j)

func smile():
	var grin=id in [1,3,11,12]
	var w=0.163 if grin else 0.132
	var h=0.179 if id not in [6,9,14] else 0.119
	var y=-0.105 if grin else -0.134
	var z=0.582 if id in [3,11,12] else 0.605
	# A continuous curved smile cutout with a rosy tongue on its lower arc.
	for row in 2:
		var steps=14
		var first=m.points.size()
		for k in steps+1:
			var t=2.0*k/steps-1.0
			var u=t*(0.654 if row else 1.0)
			var top=y-0.026*(1-u*u)
			var bottom=y-h*pow(maxf(0,1-u*u),0.794)
			var edge=y-h*pow(1-0.654*0.654,0.794)
			var tint=Color("542036")
			var lower=Color("952e42")
			if row:
				top=edge+0.086*h*(1-t*t)
				tint=Color("ff97a4")
				lower=Color("ff5270")
			var depth=z+0.007*row-0.015*u*u
			m.emit(Vector3(w*u,top,depth),Vector3.BACK,tint)
			m.emit(Vector3(w*u,bottom,depth),Vector3.BACK,lower)
			if k:
				var prev=first+2*(k-1)
				if k>1:m.tri(prev,prev+2,prev+1)
				if k<steps:m.tri(prev+1,prev+2,prev+3)
	if id in [1,10]:
		for side in [-1,1]:
			b(side*w*0.601,y-0.041,z+0.008,0.047,0.068,0.031,"fff7e8")
	elif id==11:
		for j in [-1,1]:
			b(j*0.036,y-h-0.011,z+0.017,0.068,0.133,0.04,"ff6991",j*0.41)

func trunk():
	# Sweep an ivory taper along one continuous Bézier instead of ball joints.
	var start=Vector3(0,-0.06,0.518)
	var a=Vector3(-0.057,-0.54,0.56)
	var b_end=Vector3(0.234,-0.523,0.631)
	var finish=Vector3(0.268,-0.318,0.731)
	var first=m.points.size()
	const N=16
	for i in 21:
		var t=float(i)/20
		var center=start.bezier_interpolate(a,b_end,finish,t)
		var tangent=start.bezier_derivative(a,b_end,finish,t).normalized()
		var axis=tangent.cross(Vector3.BACK).normalized()
		var perp=tangent.cross(axis)
		var r=lerpf(0.115,0.07,t)+0.014*pow(t,11)
		for k in N:
			var phi=k*TAU/N
			var out=cos(phi)*axis+sin(phi)*perp
			var c=Color("edb17e").lerp(Color("ffe8ae"),0.5+out.z*0.49)
			m.emit(center+out*r,out,c)
			if i:
				var v=first+(i-1)*N+k
				var w=first+(i-1)*N+(k+1)%N
				m.tri(v,v+N,w)
				m.tri(w,v+N,w+N)
	b(finish.x,finish.y,finish.z,0.168,0.124,0.174,"ffdca6")
	b(finish.x,finish.y+0.025,finish.z+0.06,0.083,0.071,0.046,"c87850")

func side(j):
	match id:
		0,6,8,10,14:
			var ear_color=DARK if id==6 else fur
			var x=j*(0.549 if id==14 else 0.456)
			var width=0.52 if id==14 else 0.417
			b(x,0.418 if id!=14 else 0.272,-0.023,width,width,0.331,ear_color)
			b(x,0.411 if id!=14 else 0.272,0.061,width*0.67,width*0.67,0.243,"ff9b88" if id!=6 else "463949")
			if id==0:
				for k in 2:b(j*0.553,0.135-k*0.221,0.289,0.231,0.085,0.146,DARK,-j*0.42)
			elif id==6:b(j*0.26,0.026,0.453,0.39,0.51,0.16,DARK,j*0.68)
			elif id==10:
				for k in 3:b(j*(0.46+0.098*int(k==1)),0.25-k*0.19,0.308,0.138,0.143,0.086,COCOA)
		1,9:
			var c=GOLD if id==1 else "996038"
			var v=Vector3(j*0.383,0.642,0.006)
			branch(Vector3(j*0.29,0.38,0),v,0.066,c)
			branch(v,Vector3(j*0.46,0.788,0.01),0.062,c)
			branch(v,Vector3(j*0.276,0.766,0.01),0.046,c)
			b(j*0.55,0.28,0,0.315,0.444,0.294,fur,-j*0.917)
			b(j*0.57,0.303,0.092,0.178,0.294,0.139,"aee589" if id==1 else "ffba92",-j*0.917)
		3:
			b(j*0.134,0.286,0.427,0.158,0.081,0.088,"9bdd59",j*0.448)
		5:
			for k in 5:b(j*(0.409+k*0.026),0.416+k*0.085,0,0.462-0.077*k,0.408-0.044*k,0.299,fur)
			b(j*0.46,0.548,0.094,0.209,0.317,0.168,ROSE,-j*0.238)
			for k in 2:b(j*0.48,-0.071-k*0.103,0.374,0.217,0.054,0.065,"f05c6a",j*0.41)
		11:
			b(j*0.126,-0.023,0.536,0.063,0.06,0.044,"36543d")
		12:
			for k in [-1,0,1]:
				var a=k*0.78
				b(j*(0.498+0.18*cos(a)),0.123+0.389*sin(a),-0.045,0.502,0.182,0.182,"fa4776",a*j)
				b(j*(0.53+0.254*cos(a)),0.163+0.401*sin(a),-0.009,0.225,0.112,0.086,"ff7096",a*j+0.42)
		13:
			b(j*0.55,0.095,0.016,0.57,0.852,0.362,fur,-j*0.208)
			b(j*0.586,0.117,0.102,0.419,0.647,0.288,"ff9f96",-j*0.208)

func flower(x,y,z):
	for j in 5:
		var a=TAU*j/5
		b(x+0.113*sin(a),y+0.113*cos(a),z,0.163,0.163,0.143,"fc5898")
	b(x,y,z+0.059,0.132,0.132,0.12,GOLD)

func crown():
	b(0,0.59,0.119,0.552,0.294,0.528,"df3d4d")
	var first=m.points.size()
	# Five leaf-shaped points on a single flared crown.
	const N=50
	for row in 3:
		for i in N:
			var a=TAU*i/N
			var flower=pow(maxf(0,0.5+0.5*cos(a*5)),1.7)
			var dir=Vector3(sin(a),0,cos(a))
			var base=Vector3(0,0.509,0.121)
			var h=row*0.059+(0.145*flower if row==2 else 0.0)
			var c=["e38226","ffbd32","ffe07f"][row]
			m.emit(base+Vector3.UP*h+dir*(0.279+h*0.31),dir,Color(c))
			if row>0:
				var p=first+(row-1)*N+i
				var q=first+(row-1)*N+(i+1)%N
				m.tri(p,p+N,q)
				m.tri(q,p+N,q+N)
	m.disc(Vector3(0,0.502,0.12),0.315,0.072,"f8ab29")
	for j in 5:
		var a=TAU*j/5
		b(0.354*sin(a),0.757,0.121+0.354*cos(a),0.094,0.094,0.094,"ffcf48")
	b(0,0.57,0.428,0.152,0.173,0.088,"00b59f")
	b(-0.02,0.6,0.467,0.047,0.042,0.028,"8bffe3")
