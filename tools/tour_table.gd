extends SceneTree
## Rebuild the board, property marker and yut. Distances in Track.spot units.
## godot --headless --path . --script res://tools/tour_table.gd
const Artist=preload("res://tools/sculpt.gd")
const Track=preload("res://game/track.gd")
const U=Vector3.UP
const ICE="cddfeb"
const PEARL="f7f4ec"
const GOLD="ffbe51"
const CORNERS=["fc6866","ffb239","549dea","a574e0"]
const LANES=["f96e7e","ff995b","4cbaf1","9774ea","f280ac","30bf9c","658ae7","ffc04b"]
var m

func _initialize():
	board()
	deed()
	stick()
	quit()

func board():
	m=Artist.new()
	m.roughness=0.45
	m.specular=0.36
	# An inset blue lacquer foot under a gently rolled porcelain rim.
	m.pad(-U*0.416,Vector2.ONE*5.047,0.341,"1a5377",0.564,0.129,10)
	m.pad(-U*0.259,Vector2.ONE*5.114,0.289,"2295ae",0.617,0.100,10)
	m.pad(-U*0.152,Vector2.ONE*5.117,0.071,"ffcd7a",0.604,0.035,10)
	m.pad(-U*0.036,Vector2.ONE*5.161,0.217,"effcfc",0.636,0.096,10)
	m.pad(U*0.071,Vector2.ONE*5.041,0.074,"87bdcd",0.539,0.037,10)
	m.inlay(U*0.072,Vector2.ONE*5.077,0.547,0.044,0.013,"bde3e3",10)
	# Continuous shortcuts with a narrow gilded centreline and capsule ends.
	for angle in [PI/4,-PI/4]:
		m.origin=Transform3D(Basis(U,angle),Vector3.ZERO)
		m.pad(U*0.165,Vector2(0.229,5.366),0.133,"579dae",0.228,0.039)
		m.pad(U*0.231,Vector2(0.203,5.323),0.071,"ffefd1",0.20,0.031)
		for j in [-1,1]:
			for k in 3:
				var z=j*(1.02+k*1.956)
				m.pad(Vector3(0,0.275,z),Vector2(0.052,0.132),0.024,"edb359",0.052,0.011,4)
	m.origin=Transform3D.IDENTITY
	for i in 20:
		m.origin=Transform3D(Basis(U,(i/5)*PI/2),Track.spot(i))
		if i%5==0:corner(i/5)
		else:tile(Track.district(i))
	m.origin=Transform3D.IDENTITY
	for i in range(20,29):
		if i==22:medallion()
		else:stop(Track.spot(i))
	m.bake("board",true)

func tile(district):
	# Track.inland is local -X. A coloured cartouche leaves room for both
	# the deed at +0.525 and the reward at -0.178.
	var hue=Color(LANES[district])
	m.pad(U*0.211,Vector2.ONE*0.795,0.210,ICE,0.184,0.063,5)
	var first=m.points.size()
	m.pad(U*0.329,Vector2.ONE*0.791,0.246,PEARL,0.178,0.073,6)
	contact(Vector3(-0.178,0.454,0),0.471,PEARL)
	glaze(first,m.origin.origin)
	m.pad(Vector3(0.571,0.447,0),Vector2(0.149,0.685),0.042,hue,0.097,0.033,5)
	m.pad(Vector3(0.676,0.468,0),Vector2(0.011,0.571),0.009,hue.lightened(0.30),0.011,0.004,3)

func corner(i):
	var hue=Color(CORNERS[i])
	m.pad(U*0.194,Vector2.ONE*0.813,0.208,hue.darkened(0.19),0.259,0.065,7)
	m.pad(U*0.321,Vector2.ONE*0.805,0.249,hue,0.243,0.087,7)
	m.inlay(U*0.446,Vector2.ONE*0.686,0.149,0.029,0.008,hue.lightened(0.47),5)
	# Milky enamel lens behind each of the four gateway icons.
	m.pad(U*0.445,Vector2.ONE*0.564,0.031,hue.lightened(0.80),0.492,0.013,7)
	contact(U*0.463,0.418,hue.lightened(0.80))

func stop(p):
	var r=0.572
	m.pad(p+U*0.24,Vector2.ONE*r,0.213,"528f9e",r,0.071)
	m.pad(p+U*0.367,Vector2.ONE*r,0.15,"9ddedb",r,0.061)
	var first=m.points.size()
	m.pad(p+U*0.421,Vector2.ONE*0.523,0.077,PEARL,0.523,0.037)
	contact(p+U*0.462,0.417,PEARL)
	glaze(first,p)

# Cool diffuse light on the shaded side gives the pearl rim a crisp edge.
func glaze(first,center):
	for i in range(first,m.points.size()):
		if m.normals[i].y<0.99:continue
		var p=m.points[i]-center
		var fill=clampf(0.19+0.29*p.z+0.12*p.x,0.0,0.53)
		m.colors[i]=m.colors[i].lerp(Color("acd0ed"),fill)

func medallion():
	# The gold seal is the one crossing shared by both diagonal routes.
	m.pad(U*0.204,Vector2.ONE*0.873,0.245,"bd6123",0.873,0.083,12)
	m.pad(U*0.317,Vector2.ONE*0.897,0.155,GOLD,0.897,0.067,12)
	m.pad(U*0.397,Vector2.ONE*0.799,0.104,"ff9338",0.799,0.047,12)
	m.pad(U*0.423,Vector2.ONE*0.691,0.067,"ffe798",0.691,0.031,12)
	contact(U*0.459,0.586,"ffe798")
	m.inlay(U*0.418,Vector2.ONE*0.853,0.853,0.076,0.027,"ffe48c",12)
	for j in 16:
		var a=j*TAU/16
		var ray=Vector3(cos(a),0,sin(a))
		m.ball(ray*0.743+U*0.452,Vector3(0.063,0.042,0.063),"fff4c2")

# Bake contact shadows in vertex colours rather than layering 29 decals.
func contact(point,radius,face):
	var center=point+m.origin.basis.inverse()*Vector3(0.032,0,0.05)
	var first=m.points.size()
	var tint=Color(face)
	var shade=Color("674869")
	var weights=[0.29,0.265,0.177,0.067,0.0]
	var radii=[0.0,0.45,0.72,0.875,1.0]
	const N=20
	m.emit(center,U,tint.lerp(shade,weights[0]))
	for k in range(1,5):
		for i in N:
			var angle=i*TAU/N
			var v=Vector3(cos(angle),0,sin(angle))
			var p=center+v*radius*radii[k]
			m.emit(p,U,tint.lerp(shade,weights[k]))
			var a=first+1+(k-1)*N+i
			var b=first+1+(k-1)*N+(i+1)%N
			if k==1:m.tri(first,a,b)
			else:
				m.tri(a-N,a,b)
				m.tri(a-N,b,b-N)

func deed():
	m=Artist.new()
	m.roughness=0.49
	m.specular=0.37
	m.pad(U*0.008,Vector2(0.169,0.130),0.038,"ffc867",0.050,0.018,4)
	m.pad(U*0.103,Vector2(0.142,0.104),0.168,"fff5cf",0.021,0.018,3)
	# A triangular gable closes the gap above the front door.
	var start=m.points.size()
	for p in [Vector3(-0.142,0.176,0.104),Vector3(0,0.282,0.104),Vector3(0.142,0.176,0.104)]:
		m.emit(p,Vector3.BACK,Color("fff5cf"))
	m.tri(start,start+1,start+2)
	m.pad(Vector3(0,0.086,0.11),Vector2(0.047,0.018),0.127,"98502f",0.012,0.009,3)
	for s in [-1,1]:
		m.origin=Transform3D(Basis(Vector3.BACK,-0.560*s),Vector3(0.087*s,0.244,0))
		m.pad(Vector3.ZERO,Vector2(0.123,0.149),0.068,"155291",0.034,0.021,3)
		m.pad(U*0.024,Vector2(0.124,0.145),0.046,"318fdf",0.033,0.017,3)
	m.origin=Transform3D.IDENTITY
	m.pad(Vector3(0.1,0.273,-0.054),Vector2(0.034,0.034),0.119,"fb6645",0.011,0.009,3)
	m.pad(Vector3(0.1,0.332,-0.054),Vector2(0.041,0.041),0.027,"fff0c5",0.012,0.008,3)
	# Keep the projected roof on the colour stripe, clear of the reward.
	for i in m.points.size():m.points[i].z+=0.116
	m.bake("deed")

func stick():
	m=Artist.new()
	m.roughness=0.43
	m.specular=0.31
	# A split billet, not a cylinder. The scored face is +Y and the back is
	# a convex arc. A few narrow painted growth rings follow the length.
	var outline=[]
	for i in 13:
		outline.append([Vector2(0.282-0.047*i,0.119),Vector2.DOWN])
	for j in 25:
		var a=PI+PI*j/24
		outline.append([Vector2(0.332*cos(a),0.073+0.375*sin(a)),Vector2(cos(a),sin(a))])
	var n=outline.size()
	var rings=[]
	for i in range(-1,2,2):
		for pair in [[1.583,0.80,0.985],[1.563,0.921,0.63],[1.522,1.0,0.0]]:
			rings.append([i*pair[0],pair[1],i*pair[2]])
	for i in range(-15,16):rings.append([i*0.1,1.0,0.0])
	rings.sort_custom(func(a,b):return a[0]<b[0])
	for ring in rings:
		var z=ring[0]
		var k=0
		for section in outline:
			var v=section[0]
			var normal=section[1]
			var back=k>12
			var c=Color("e59846") if back else Color("ffda93")
			var phase=k*1.91+z*0.61+0.5*sin(k*0.83+z*2.7)
			var grain=sin(phase)*0.52+cos(k*3.9+z*1.15)*0.48
			c=c.lerp(Color("b24e24") if back else Color("e5923b"),0.13+0.124*grain)
			if back:
				c=c.lerp(Color("b45229"),0.52*pow(absf(normal.x),2.23))
				c=c.lerp(Color("ffda8f"),0.38*maxf(0,1.0-pow((normal.x-0.29)*1.96,2)))
			elif k in [0,12]:c=c.darkened(0.115)
			if absf(z)>1.522:c=c.lerp(Color("f5b25a"),0.47)
			var p=Vector3(v.x*ring[1],v.y*ring[1],z)
			var norm=Vector3(normal.x,normal.y,0).lerp(Vector3.BACK*signf(z),absf(ring[2]))
			m.emit(p,norm,c)
			k+=1
	for j in rings.size()-1:
		for i in n:
			var a=j*n+i
			var next=j*n+(i+1)%n
			m.tri(a,a+n,next)
			m.tri(next,a+n,next+n)
	for side in [-1,1]:
		var center=m.points.size()
		m.emit(Vector3(0,0,side*1.583),Vector3.BACK*side,Color("c37733"))
		for i in n:
			if side<0:m.tri(center,i,(i+1)%n)
			else:
				var start=(rings.size()-1)*n
				m.tri(center,start+(i+1)%n,start+i)
		# Inlaid lacquer bands follow the half-round back as well as the flat face.
		for band in [[1.340,0.067,"b7472f"],[1.422,0.017,"ffd05d"],[1.253,0.017,"ffcb62"]]:
			var start=m.points.size()
			for step in [-1,1]:
				for section in outline:
					var v=section[0]+section[1]*0.006
					var normal=section[1]
					m.emit(Vector3(v.x,v.y,side*band[0]+step*band[1]),Vector3(normal.x,normal.y,0),Color(band[2]))
			for i in n:
				var a=start+i
				var next=start+(i+1)%n
				m.tri(a,a+n,next)
				m.tri(next,a+n,next+n)
	for z in [-0.809,0,0.809]:
		for side in [-1,1]:
			m.origin=Transform3D(Basis(U,side*0.70),Vector3(0,0.119+side*0.002,z))
			m.pad(Vector3.ZERO,Vector2(0.060,0.354),0.025,"713025",0.056,0.012,5)
	m.bake("stick")
