extends SceneTree
## Bake one vertex-painted draw surface per runner. The last four are costumes.
const Artist=preload("res://tools/sculpt.gd")
const FUR=["faf7f0","34d5c4","ff493a","454457","fffcf2","fff4e4","fff8ec","fff1cc","ffb335","cf7241","ffb832","72bc70","ffa5bc","fff6dc","bd7642"]
const CLOTH=["f82e46","42a0df","ff9935","ac5ff3","2869e4","ff7194","74b842","2255a2","f5654e","338f67","329445","eb464e","e74979","f9b81f","82bf38"]
const INK="38202b"
const COCOA="7d3b2a"
const CLOUD="fff5db"
const GOLD="ffba21"
const ROSE="ff7880"
const DARK="353344"
var m
var id
var fur
var scarf
var dressed

func _initialize():
	for i in 19:
		id=i if i<15 else i-15
		dressed=i>=15
		fur=FUR[id]
		scarf=["3968ac","ffaa18","f688aa","2c7ebf"][id] if dressed else CLOTH[id]
		if dressed and id==1:fur="ffac20"
		make_piece()
		m.bake("spirit%d"%i)
	print("15 spirits and 4 outfits baked")
	quit()

func b(x,y,z,w,h,d,c,tilt=0.0):
	m.ball(Vector3(x,y,z),Vector3(w,h,d),c,Vector3(0,0,tilt))

func branch(a,end,r,c):
	m.rod(a,end,r,c)
	m.ball(end,Vector3.ONE*r*2,c)

func make_piece():
	m=Artist.new()
	m.ball_mesh.radial_segments=14
	m.ball_mesh.rings=7
	m.disc(Vector3.UP*0.08,0.52,0.16,"c16d25",0,0.055)
	m.disc(Vector3.UP*0.148,0.527,0.097,GOLD,0,0.043)
	m.disc(Vector3.UP*0.201,0.49,0.093,scarf,0,0.039)
	var bird=id in [2,4,7]
	var coat="75402d" if id==4 else DARK if id==6 else fur
	b(0,0.49,0,0.94,0.77,0.81,scarf if dressed else coat)
	for j in [-1,1]:
		b(j*0.235,0.325,0.343,0.32,0.28,0.34,GOLD if bird else coat if id in [3,6,11] else CLOUD)
		b(j*0.42,0.52,0.1,0.255,0.48,0.44,coat if not dressed else scarf,-j*0.36)
	b(0,0.647,0,1.03,0.29,0.93,scarf)
	b(0,0.563,0.462,0.196,0.197,0.128,GOLD)
	m.origin=Transform3D(Basis(Vector3.RIGHT,-0.87),Vector3.UP*1.01)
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
	var wide=1.19 if id in [8,13,14] else 1.34
	b(0,0,0,wide,1.04 if id in [3,11,12] else 1.145,1.089,fur)
	for j in [-1,1]:
		side(j)
		# Dark pupils, bright catchlights and a soft cheek that reads on a phone.
		var eye=0.175 if id not in [14,3] else 0.306 if id==14 else 0.195
		var ex=j*(0.222 if id!=14 else 0.256)
		if id in [3,14]:b(ex,0.058,0.477,eye+0.074,eye+0.104,0.136,"ffe9a5")
		var z=0.536 if id in [3,14,6] else 0.511
		b(ex,0.063,z,eye,eye*1.19,0.119,INK)
		b(ex-0.026,0.108,z+0.055,0.052,0.055,0.028,"ffffff")
		if id!=6:b(j*(0.366 if wide>1.2 else 0.337),-0.087,0.445,0.175,0.092,0.055,ROSE)
	if bird:
		b(0,-0.142,0.554,0.246,0.241,0.168,"d14633")
		b(0,-0.056,0.596,0.313,0.177,0.219,GOLD)
		b(0,-0.198,0.643,0.185,0.102,0.071,"ff8d21")
	elif id==13:
		for j in 6:
			b(0.009*j*j,-0.095-0.118*j+0.011*j*j,0.541+j*0.018,0.21-j*0.009,0.184,0.178,"ffe1a9")
		b(0.235,-0.402,0.666,0.105,0.087,0.048,"de9658")
	else:
		if id not in [3,11,12]:
			b(0,-0.19,0.482,0.66,0.459,0.224,CLOUD)
			b(0,-0.071,0.596,0.167,0.113,0.077,INK)
		b(0,-0.206,0.589,0.202,0.176,0.059,"672033")
		b(0,-0.245,0.618,0.143,0.083,0.031,"ff6480")
	match id:
		0:
			b(0,0.448,0.327,0.108,0.346,0.192,DARK)
			b(0,0.394,0.38,0.431,0.087,0.114,DARK)
		1,3:
			for j in 3:b(0,0.35+j*0.096,0.424-j*0.085,0.14,0.139,0.129,"a5ec63")
		2,7:
			for j in 3:
				b((j-1)*0.149,0.595+0.067*int(j==1),0.095,0.267,0.429,0.284,GOLD if id==2 else "f3313a",0.35-0.38*j)
			if id==7:
				for j in [-1,1]:b(j*0.069,-0.303,0.419,0.203,0.258,0.179,"d72939",j*0.25)
		4:b(0,0.508,0.081,0.24,0.399,0.217,fur,-0.73)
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
			b(0,0.363,0.252,0.26,0.478,0.21,"509b57")
		13:
			b(0,0.451,0.329,0.551,0.143,0.145,GOLD)
			b(0,0.435,0.41,0.138,0.168,0.09,"1bc8a9")
	if dressed:
		match id:
			0:
				m.disc(Vector3(0,0.462,0.072),0.717,0.081,"223451")
				m.disc(Vector3(0,0.601,0.072),0.395,0.315,"192b44")
				m.disc(Vector3(0,0.535,0.072),0.405,0.065,"4395f2")
			1:crown()
			2:flower(-0.332,0.316,0.421)
			3:
				b(0,0.523,0.156,1.048,0.465,0.696,"ffffff")
				b(0,0.402,0.326,0.972,0.166,0.554,"16406b")
				b(0,0.547,0.497,0.195,0.188,0.108,GOLD)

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
	m.disc(Vector3(0,0.552,0.12),0.31,0.175,GOLD)
	for j in [-1,0,1]:
		var tip=Vector3(j*0.292,0.769-0.052*abs(j),0.094)
		branch(Vector3(j*0.169,0.559,0.11),tip,0.079,GOLD)
		m.ball(tip,Vector3.ONE*0.112,"ff3f54")
	b(0,0.563,0.407,0.147,0.146,0.081,"00caa4")
