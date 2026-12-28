extends SceneTree
const Artist=preload("res://tools/sculpt.gd")
const T=preload("res://game/track.gd")
const V=preload("res://game/voyage.gd")
const U=Vector3.UP
const GOLD="ffc044"
const LIGHT="fff0ad"
const PINK="ff85a5"
const INK="381833"
var m
var seedgen=RandomNumberGenerator.new()

func _initialize():
	seedgen.seed=8
	for i in 4:
		animal(i)
		garden(i,false)
		garden(i,true)
	for i in 5:
		for step in range(1,6):
			m=Artist.new()
			house(Vector3.ZERO,0.79+0.07*step,i,step)
			m.bake("house%d_%d"%[i,step])
	board()
	stick()
	print("Model bake complete")
	quit()

func animal(i):
	m=Artist.new()
	# Characters are larger in close-ups. Keep their rounded silhouettes.
	m.ball_mesh.radial_segments=16
	m.ball_mesh.rings=8
	var fur=["ff981e","fff7ef","ff591e","9f5531"][i]
	var scarf=["00c9b4","ff6396","ffbb34","3888fc"][i]
	m.disc(U*0.077,0.54,0.154,scarf,0,0.08)
	m.ball(U*0.445,Vector3(0.87,0.76,0.807),fur)
	m.ball(U*0.626,Vector3(1.037,0.326,0.931),scarf)
	for j in [-1,1]:
		m.ball(Vector3(j*0.26,0.3,0.317),Vector3(0.34,0.32,0.32),"fff0d4")
	m.origin=Transform3D(Basis(Vector3.RIGHT,-0.824),U*1.01)
	m.ball(Vector3.ZERO,Vector3(1.367,1.177,1.122),fur)
	for j in [-1,1]:
		var ear=Vector3(0.47*j,0.43,0)
		if i==1:
			m.ball(ear,Vector3(0.392,0.885,0.32),fur,Vector3(0,0,-0.21*j))
			m.ball(ear+Vector3(0,0.12,0.1),Vector3(0.22,0.57,0.16),"ffb5ba",Vector3(0,0,-0.21*j))
		elif i==2:
			for l in 5:m.ball(ear+Vector3(0.012*j*l,l*0.067,0),Vector3.ONE*(0.507-0.063*l),fur)
			m.ball(ear+Vector3(0,0.075,0.149),Vector3(0.238,0.34,0.135),"ffcb91")
		else:
			m.ball(ear,Vector3(0.48,0.48,0.31),fur)
			m.ball(ear+Vector3(0,0,0.084),Vector3(0.32,0.32,0.21),"ffd397")
		m.ball(Vector3(j*0.243,0.064,0.517),Vector3(0.129,0.151,0.088),"321c21")
		if i==0:
			m.ball(Vector3(j*0.125,0.432,0.352),Vector3(0.125,0.302,0.163),"903c1c",Vector3(0.56,0,0.06))
			for y in [0,-0.13]:
				m.ball(Vector3(j*0.607,y,0.237),Vector3(0.123,0.096,0.29),"903c1c",Vector3(0,-0.512*j,0))
		else:m.ball(Vector3(j*0.414,-0.068,0.446),Vector3(0.18,0.145,0.074),PINK)
	m.ball(Vector3(0,-0.205,0.493),Vector3(0.741,0.523,0.221),"fff0c7" if i!=1 else "fff5f5")
	m.ball(Vector3(0,-0.145,0.6),Vector3(0.205,0.184,0.061),"632335")
	m.ball(Vector3(0,-0.185,0.628),Vector3(0.137,0.083,0.027),"ff6887")
	m.bake("hero%d"%i)

func tree(p:Vector3,s:float,season:int):
	var tone=["ff8db6","ffae29","2ac78d","ebf9ff"][season]
	m.rod(p,p+U*s*1.08,s*0.135,"ac6340")
	m.ball(p+U*1.24*s,Vector3(1.17,1.19,1.1)*s,tone)
	for j in [-1,1]:
		m.ball(p+Vector3(0.434*j,1.021,0.007)*s,Vector3(0.925,0.895,0.957)*s,tone)
	m.ball(p+Vector3(0,0.974,0.28)*s,Vector3(0.935,0.828,0.796)*s,tone)

func stone(p,r):
	m.ball(p,Vector3(1,0.7,0.89)*r,"7bb4ae")
	m.ball(p+U*0.2*r,Vector3(0.81,0.42,0.7)*r,"c5e2cc")

func lantern(p,s):
	m.rod(p,p+s*U,0.048*s,"8c3436")
	m.ball(p+U*s*0.86,Vector3(0.44,0.59,0.44)*s,"ff3744")
	m.disc(p+U*s*1.15,0.16*s,0.098*s,GOLD,0,0.02,4)
	m.disc(p+U*s*0.6,0.164*s,0.09*s,GOLD,0,0.02,4)
	m.ball(p+Vector3(-0.06,0.935,0.176)*s,Vector3(0.083,0.24,0.06)*s,"ffb75b")

func house(pos,s,kind,stage):
	m.origin=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*s),pos)
	var tile=["17407b","068782","d44046","25559e","324379"][kind]
	var edge=["3963ab","16af96","ff7047","397bb9","4565bb"][kind]
	var wall=["fce3a4","fff2be","ffbf49","fda657","fff2d0"][kind]
	m.disc(U*0.124,0.99,0.248,"be8465",0.75,0.06)
	m.disc(U*0.245,0.947,0.12,"ffdf9e",0.8)
	var floors=1+int(stage>=4)+int(kind==4 and stage==5)
	for f in floors:
		var ratio=pow(0.81,f)
		m.origin=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*s*ratio),pos+U*s*(0.26+f*1.13))
		m.box(U*0.423,Vector3(1.48,0.82,1.18),wall)
		for x in [-0.75,-0.28,0.28,0.75]:
			for z in [-0.604,0.604]:
				m.rod(Vector3(x,0,z),Vector3(x,0.86,z),0.068,"bf3931")
				m.disc(Vector3(x,0.11,z),0.079,0.069,GOLD,0,0.02,3)
		m.box(Vector3(0,0.347,0.619),Vector3(0.42,0.66,0.061),"9e5435")
		m.box(U*0.784,Vector3(1.847,0.165,1.489),"128879")
		m.box(U*0.855,Vector3(1.928,0.067,1.605),GOLD)
		for j in range(-7,8):
			var x=j*0.142
			var lift=0.194*pow(abs(x),4)
			for side in [-1,1]:
				var a=Vector3(x,1.344+lift*0.35,0)
				var b=Vector3(x,0.981+lift,0.894*side)
				m.box((a+b)*0.5,Vector3(0.163,0.12,(a-b).length()),tile,Vector3(atan((a.y-b.y)/b.z),0,0))
				if j%3==0:m.rod(a+U*0.047,b+U*0.047,0.049,edge)
				if abs(j)==7:m.ball(b,Vector3.ONE*0.156,edge)
		m.rod(Vector3(-1.09,1.427,0),Vector3(1.09,1.427,0),0.088,tile)
		for side in [-1,1]:
			m.ball(Vector3(side*1.08,1.471,0),Vector3.ONE*0.205,GOLD)
			if stage>=2:lantern(Vector3(side*0.767,0.18,0.805),0.555)
	if stage>=3:
		m.disc(U*1.545,0.17,0.146,GOLD,0.55)
		m.ball(U*1.69,Vector3.ONE*0.19,"fc4653")
	m.origin=Transform3D.IDENTITY

func garden(season,village):
	m=Artist.new()
	var grass=["80c948","7fbd56","74d45b","e5f8ff"][season]
	var soil=Vector3.DOWN*0.08
	if village:
		for layer in [[-0.65,4.98,0.52,"136388"],[-0.487,5.01,0.16,"00a7b4"],[-0.28,4.99,0.39,"9b6948"],[-0.147,5.036,0.148,"f9bc63"],[-0.028,5,0.197,grass]]:
			m.disc(U*layer[0],layer[1],layer[2],layer[3],0.42,0.117,12)
		for i in 21:
			var a=i*TAU/21
			var p=Vector3(sin(a)*4.376,0,cos(a)*4.386)
			if abs(p.x)<1.15 and p.z>0:continue
			if i%3==0:stone(p,0.9)
			else:tree(p,seedgen.randf_range(0.6,1.136),season)
		m.box(U*0.073,Vector3(1.252,0.04,8.37),"ffca78")
		for j in 2:
			m.box(Vector3(0,0.081,-1.14+j*2.939),Vector3(7.31,0.03,0.763),"ffd583")
		for i in 14:
			m.disc(Vector3(0,0.099,4.42-i*0.551),0.255,0.04,"ffefb1",0.56,0.018,3)
		for i in [-1,1]:
			for z in [-2.163,0.86,3.263]:
				lantern(Vector3(i*0.89,0,z),0.89)
			tree(Vector3(i*3.69,0,0.31),0.93,season)
		m.bake("island%d"%season)
	else:
		m.disc(soil,3.438,0.19,["abdc84","85ccd0","bde57a","c7f2fa"][season],0.871)
		for i in 4:
			var a=i*PI/2
			var b=Basis(Vector3.UP,a)
			tree(b*Vector3(-0.86,0,-2.63),0.565,season)
			m.ball(b*Vector3(-1.258,0.055,-2.979),Vector3(0.641,0.513,0.672),"57ba61")
			m.ball(b*Vector3(-0.931,0.039,-2.99),Vector3(0.448,0.353,0.472),"83d74f")
			house(b*Vector3(0.398,0,-2.408),0.655,(i+season)%5,1)
		m.bake("garden%d"%season)

func board():
	m=Artist.new()
	for layer in [[-0.428,5.104,0.413,"183d68"],[-0.29,5.149,0.298,"148bc2"],[-0.109,5.145,0.23,"6cdbe5"],[-0.049,5.119,0.182,"effff6"],[0.024,5.043,0.141,"45aeb6"]]:
		m.disc(U*layer[0],layer[1],layer[2],layer[3],0.887,0.09,8)
	for a in [-PI/4,PI/4]:
		m.box(U*0.171,Vector3(0.529,0.091,10.278),"53b192",Vector3(0,a,0))
		m.box(U*0.209,Vector3(0.412,0.054,10.278),"fff8d0",Vector3(0,a,0))
	for i in 29:
		var p=T.spot(i)
		var flag=i in [0,5,10,15,22]
		var r=0.791 if i<20 else (0.846 if i==22 else 0.652)
		var top="fff8e4"
		if flag:top=["ff5266","ffac21","5086ff","cb63f8","ffcc31"][min(4,i/5)]
		var shape=0.794 if i<20 else 0.0
		m.disc(p+U*0.188,r,0.211,"d4baa0" if i<20 else "569d80",shape,0.048)
		m.disc(p+U*0.33,r,0.249,top,shape,0.065)
		if i>=20:
			m.disc(p+U*0.454,r-0.07,0.042,"fff8ed" if i!=22 else "ff9b1b",0,0.03)
		if T.district(i)>=0:
			var a=T.inland(i)
			var q=p-a*0.541+U*0.455
			m.origin=Transform3D(Basis(Vector3.UP,i/5*PI/2),q)
			var hue=T.STRIPES[T.district(i)]
			m.origin.basis=m.origin.basis.scaled_local(Vector3(0.255,1,1))
			m.disc(Vector3.ZERO,0.758,0.057,hue,0.84,0.028)
			m.origin=Transform3D.IDENTITY
	m.bake("board")
	m=Artist.new()
	m.box(Vector3(0,0.086,0),Vector3(0.275,0.174,0.231),"fffbe9")
	for side in [-1,1]:
		m.box(Vector3(side*0.088,0.211,0),Vector3(0.23,0.087,0.296),"10616e",Vector3(0,0,-0.556*side))
	m.bake("deed")

func stick():
	m=Artist.new()
	for i in range(-8,9):
		var x=i*0.039
		var height=0.135+sqrt(max(0,0.107-x*x))*0.655
		m.box(Vector3(x,(0.091-height)*0.5,0),Vector3(0.042,height+0.091,3.163),"f2a147" if i%3 else "e89844")
	m.box(Vector3(0,0.094,0),Vector3(0.637,0.026,3.143),"ffdb8e")
	for z in [-1.45,1.45]:
		m.box(Vector3(0,0.111,z),Vector3(0.645,0.012,0.052),"af4b24")
	for z in [-0.91,0,0.91]:
		for a in [-0.669,0.669]:
			m.box(Vector3(0,0.115,z),Vector3(0.094,0.032,0.65),"8e2c25",Vector3(0,a,0))
	m.bake("stick")
