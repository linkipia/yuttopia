extends Node3D
## Sculpted streets, gardens and shores shared across all 96 destinations.
## The decorative instances are batched by shape; no nodes per leaf or per lamp.
const R=preload("res://game/regions.gd")
const Ground=preload("res://game/terraces.gdshader")
const Shadow=preload("res://game/terrace_shadow.gdshader")

enum {OVAL, BOX, ROUND, SPIRE}
var batches=[[],[],[],[]]
var tone:Color
var city:int
var kind:int
var winter:bool
var harbor:bool
var seaside:bool
var tropical:bool
var park:bool

func base_plane(width:float, y:float, shader:Shader) -> ShaderMaterial:
	var node=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2.ONE*width
	var mat=ShaderMaterial.new()
	mat.shader=shader
	node.mesh=plane
	node.material_override=mat
	node.position.y=y
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return mat

func setup(which:int,board:bool):
	city=which
	kind=R.TERRAIN[city]
	park=board
	winter=city in [5,18,54]
	harbor=kind in [1,3,5]
	seaside=harbor or kind in [4,7]
	tropical=city>=56 or city in [4,9,12,21,33]
	tone=Color(R.FOLIAGE[city])
	var corner=5.0*(1.-[0.68,0.69,0.13,0.8,0.02,0.43,0.84,0.09][kind])
	var shadow=base_plane(10.92 if park else 12.2,-0.806 if park else -1.16,Shadow)
	shadow.set_shader_parameter("half_size",5.09 if park else 5.0)
	shadow.set_shader_parameter("roundness",0.61 if park else corner)
	shadow.set_shader_parameter("board",park)
	var surface=base_plane(6.88 if park else 10.08,0.163 if park else 0.134,Ground)
	surface.set_shader_parameter("half_size",3.436 if park else 5.01)
	surface.set_shader_parameter("roundness",0.441 if park else corner)
	surface.set_shader_parameter("board",park)
	surface.set_shader_parameter("coast",seaside)
	surface.set_shader_parameter("pier",harbor and not park)
	var land=Color(R.LAND[city]).lerp(Color("72cd75"),0.39)
	if seaside:land=Color("8ed96e")
	if city==16 or city==6:land=Color("f2b972")
	if winter:land=Color("e2f7fa")
	surface.set_shader_parameter("grass",land)
	var stream=Color(R.LAND[city]).lerp(Color("0795c9"),0.53)
	if kind in [3,7]:stream=Color("386dbd")
	surface.set_shader_parameter("stream",stream)
	var lane=Color("92a9bd") if kind not in [3,7] else Color("747ca6")
	if city in [0,2,6,16,19,24,26,64,69]:lane=Color("d7a979")
	surface.set_shader_parameter("lane",lane)
	var sites=PackedVector3Array()
	for i in 5:
		if park:
			if i==4:
				sites.append(Vector3(100,100,0))
				continue
			var p=Basis(Vector3.UP,i*PI/2)*Vector3(0.26,0.163,-2.43)
			var key=R.TYPES[city][[4,0,2,1][i]]
			sites.append(Vector3(p.x,p.z,0 if watercraft(key) else 0.84))
		else:
			var p=R.lot(city,i)
			var key=R.TYPES[city][i]
			sites.append(Vector3(p.x,p.z,0 if watercraft(key) else 1.5 if i==4 else 1.36))
	surface.set_shader_parameter("lots",sites)
	if park:
		board_planting()
	elif seaside:
		waterfront()
	else:
		square()
	finish()

func watercraft(key:String) -> bool:
	return R.is_boat(key) or key in ["bridge","golden","sail","raft","paraw","longtail","submarine","towerbridge"]

func part(shape:int,at:Vector3,s:Vector3,c:Color,a:Vector3=Vector3.ZERO):
	batches[shape].append([Transform3D(Basis.from_euler(a).scaled_local(s),at),c])

func orb(at:Vector3,size:float,c:Color):
	part(OVAL,at,Vector3.ONE*size,c)

func disc(at:Vector3,radius:float,h:float,c:Color):
	part(ROUND,at,Vector3(2*radius,h,2*radius),c)

func finish(holder:Node3D=self):
	var round_mesh=CylinderMesh.new()
	round_mesh.radial_segments=24
	round_mesh.rings=0
	round_mesh.height=1.
	var cap=CylinderMesh.new()
	cap.radial_segments=12
	cap.rings=0
	cap.height=1.
	cap.top_radius=0.07
	var sphere=SphereMesh.new()
	sphere.radial_segments=12
	sphere.rings=6
	var material=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.roughness=0.61
	material.metallic_specular=0.27
	var shapes=[sphere,BoxMesh.new(),round_mesh,cap]
	for i in batches.size():
		var batch=batches[i]
		if batch.is_empty():continue
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=shapes[i]
		mm.instance_count=batch.size()
		for j in batch.size():
			mm.set_instance_transform(j,batch[j][0])
			mm.set_instance_color(j,batch[j][1])
		var n=MultiMeshInstance3D.new()
		n.multimesh=mm
		n.material_override=material
		holder.add_child(n)
	batches.clear()

const STONE=Color("ffefce")
const BARK=Color("926142")
const JADE=Color("27865d")
const GOLD=Color("ffc452")
const SNOW=Color("f1ffff")
const PINE=Color("51af77")
const LIME=Color("8bd853")
const LIGHT=Color("fff9ab")
const IRON=Color("32607d")
const CHERRY=Color("ff7592")

func hedge(p:Vector3,k:float,seed_id:int):
	var tint=JADE.lerp(LIME,0.19+0.18*(seed_id%4))
	if winter:tint=tint.lerp(SNOW,0.58)
	if city in [16,6]:tint=tint.lerp(Color("ff9d25"),0.61)
	part(OVAL,p+Vector3(0.,0.115,0)*k,Vector3(0.72,0.45,0.64)*k,tint)
	for side in [-1,1]:
		orb(p+Vector3(0.244*side,0.093,0.053)*k,0.35*k,tint.lightened(0.075))
	for j in 3:
		var flower=[CHERRY,LIGHT,SNOW][(seed_id+j/2)%3]
		orb(p+Vector3((j-1)*0.187,0.317-0.031*abs(j-1),0.108)*k,0.115*k,flower)

func tree(p:Vector3,k:float,c:Color):
	part(ROUND,p+Vector3.UP*k*0.34,Vector3(0.12,0.71,0.12)*k,BARK)
	if winter or city in [11,45,46,49,53,89]:
		for j in 3:
			var r=1.-j*0.19
			part(SPIRE,p+Vector3.UP*k*(0.66+j*0.33),Vector3(r,0.92,r)*k,JADE.lerp(PINE,j*0.31))
			if winter:part(SPIRE,p+Vector3.UP*k*(0.79+j*0.33),Vector3(r*0.84,0.79,r*0.84)*k,SNOW)
	elif tropical:
		for j in 6:
			var yaw=j*PI/3.
			part(OVAL,p+Vector3(sin(yaw)*0.32,0.91,cos(yaw)*0.32)*k,Vector3(0.28,0.18,0.82)*k,JADE.lerp(LIME,0.34+0.21*(j%2)),Vector3(0.354,yaw,0))
		orb(p+Vector3.UP*k*0.96,0.28*k,LIME)
	else:
		part(OVAL,p+Vector3.UP*k*0.81,Vector3(0.97,0.99,0.93)*k,c)
		orb(p+Vector3(-0.176,1.11,0.0)*k,0.69*k,c.lightened(0.15))
		orb(p+Vector3(0.289,0.934,0.114)*k,0.664*k,c.lightened(0.045))

func lamp(p:Vector3):
	disc(p,0.106,0.183,IRON)
	disc(p+Vector3.UP*0.36,0.035,0.72,IRON)
	disc(p+Vector3.UP*0.63,0.116,0.049,GOLD)
	orb(p+Vector3.UP*0.79,0.289,LIGHT)
	part(SPIRE,p+Vector3.UP*0.961,Vector3(0.357,0.158,0.357),IRON)
	orb(p+Vector3.UP*1.051,0.075,GOLD)

func fountain():
	var p=Vector3(0.,0.137,0.79)
	disc(p+Vector3.UP*0.022,0.542,0.089,IRON)
	disc(p+Vector3.UP*0.094,0.517,0.117,STONE)
	disc(p+Vector3.UP*0.15,0.427,0.046,Color("31c4e3"))
	disc(p+Vector3.UP*0.257,0.099,0.259,STONE)
	disc(p+Vector3.UP*0.373,0.227,0.083,GOLD)
	disc(p+Vector3.UP*0.428,0.194,0.037,Color("45dff9"))
	var top=p+Vector3.UP*0.568
	part(OVAL,top,Vector3(0.113,0.389,0.113),SNOW)
	for j in 6:
		var a=j*PI/3.
		part(OVAL,p+Vector3(0.257*sin(a),0.302,0.257*cos(a)),Vector3(0.07,0.362,0.06),Color("a3faff"),Vector3(-0.57,a,0))
	orb(top+Vector3.UP*0.235,0.121,Color("7cdafa"))

func square():
	fountain()
	for s in [-1,1]:
		for i in 5:
			var p=Vector3(s*(1.17+i*0.543),0.123,4.148-0.046*i*i)
			if p.length()>4.94:continue
			hedge(p,0.59+(i%2)*0.18,i)
		for i in 3:
			var p=Vector3(s*(1.48+i*0.64),0.106,-4.129+i*0.081)
			var leaf=tone.darkened(0.093) if tone.r>0.79 else tone.lerp(JADE,0.31)
			tree(p,0.78+(i%3)*0.213,leaf)
		for j in 3:
			hedge(Vector3(s*(3.58+j*0.411),0.129,1.02+j*0.41),0.84,j+1)
		if city<8:
			for j in 3:
				hedge(Vector3(s*1.042,0.14,-1.91+j*1.84),0.71,j)
		else:
			lamp(Vector3(s*1.247,0.145,3.394))
		if city%3==0:
			tree(Vector3(3.733*s,0.11,2.965),0.62,tone)

func waterfront():
	if harbor:
		# The quay's low, contrasting skyline gives empty lots a sense of scale.
		for s in [-1,1]:
			for i in 4:
				var p=Vector3(s*(1.76+0.61*i),0.12,-3.757)
				var h=0.724+0.286*((i*3+city+s)%4)
				var tint=[Color("99cadc"),Color("7597c4"),Color("7eb4bb"),Color("b5c1d6")][(i+city)%4]
				part(BOX,p+Vector3.UP*h*0.5,Vector3(0.548,h,0.513),tint)
				part(BOX,p+Vector3.UP*h,Vector3(0.599,0.068,0.537),SNOW)
				for j in int(h*3.7):
					part(BOX,p+Vector3(0,0.186+j*0.241,0.267),Vector3(0.414,0.093,0.03),LIGHT if kind==3 else Color("cee9f6"))
			lamp(Vector3(s*1.399,0.144,0.028))
			for j in 3:hedge(Vector3(s*(1.824+j*0.316),0.13,-2.11),0.681,j)
			tree(Vector3(s*3.721,0.13,-2.44),0.91,tone)
	for i in 5:
		var key=R.TYPES[city][i]
		if watercraft(key):continue
		var p=R.lot(city,i)
		var s=-1 if p.x<0 else 1
		if not harbor or p.z>1.:
			tree(p+Vector3(-s*0.86,0.,-0.61),0.67,tone)
		if city<8:
			hedge(p+Vector3(0.83*s,-0.06,0.57),0.68,i)
	if not harbor:
		for i in 4:
			var p=R.lot(city,i)
			var angle=atan2(p.x,p.z)
			part(BOX,p*0.43+Vector3.UP*0.071,Vector3(0.42,0.063,1.404),BARK,Vector3(0,angle,0))
			for j in 8:
				var at=Vector3(sin(angle),0,cos(angle))*(0.642+j*0.183)
				part(BOX,at+Vector3.UP*0.201,Vector3(0.486,0.076,0.171),Color("e5a467") if j%2 else Color("f6bd80"),Vector3(0,angle,0))
		disc(Vector3.UP*0.151,0.77,0.126,BARK)
		disc(Vector3.UP*0.221,0.723,0.094,STONE)
		tree(Vector3.UP*0.261,0.934,tone)
		for s in [-1,1]:hedge(Vector3(s*0.296,0.249,0.29),0.611,city)

func board_planting():
	for i in 4:
		var b=Basis(Vector3.UP,i*PI/2)
		var key=R.TYPES[city][[4,0,2,1][i]]
		if seaside and watercraft(key):continue
		hedge(b*Vector3(0.801,0.168,-2.677),0.526,i)
		if not seaside:
			hedge(b*Vector3(-0.633,0.161,-2.797),0.674,i+1)
			tree(b*Vector3(0.93,0.16,-2.99),0.35,tone.darkened(0.05))


# Motion is reserved for the full town. Postcards stay still and inexpensive.
var craft:Node3D
var drops:MultiMesh

func local_motion():
	if seaside:
		craft=Node3D.new()
		add_child(craft)
		batches=[[],[],[],[]]
		# The pilot boat has a lower painted hull and a small upper deck.
		var paint=Color("ff5749") if city%3!=1 else Color("ef8b2d")
		part(OVAL,Vector3(0,0.054,0),Vector3(0.97,0.262,0.402),paint)
		part(OVAL,Vector3(0,0.105,0),Vector3(0.948,0.214,0.42),SNOW)
		part(OVAL,Vector3(0,0.168,0),Vector3(0.844,0.118,0.35),paint)
		part(BOX,Vector3(0.039,0.263,0),Vector3(0.408,0.181,0.243),SNOW)
		part(BOX,Vector3(0.039,0.370,0),Vector3(0.471,0.058,0.291),IRON)
		for j in 3:
			part(BOX,Vector3(-0.088+j*0.129,0.276,0),Vector3(0.095,0.089,0.257),Color("21738f"))
		disc(Vector3(-0.075,0.424,0.),0.059,0.118,paint)
		disc(Vector3(-0.075,0.497,0.),0.065,0.036,STONE)
		for s in [-1,1]:
			part(OVAL,Vector3(-0.32,0.013,0.17*s),Vector3(0.61,0.038,0.117),SNOW,Vector3(0,0.31*s,0))
		finish(craft)
	else:
		var emitter=MultiMeshInstance3D.new()
		var sphere=SphereMesh.new()
		sphere.radial_segments=8
		sphere.rings=4
		var water=StandardMaterial3D.new()
		water.albedo_color=Color("b5f7ff")
		water.roughness=0.19
		sphere.material=water
		drops=MultiMesh.new()
		drops.transform_format=MultiMesh.TRANSFORM_3D
		drops.mesh=sphere
		drops.instance_count=9
		emitter.multimesh=drops
		emitter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(emitter)
	advance(0.)

func advance(t:float):
	if craft!=null:
		# Patrol a shallow S along the free edge of the harbour.
		var phase=t*0.393+0.39
		craft.position=Vector3(sin(phase)*0.66,0.156+0.024*sin(t*2.17),4.283+sin(phase*2.0)*0.104)
		craft.rotation=Vector3(0.048*sin(2.31*t),atan2(-0.208*cos(phase*2.),0.66*cos(phase)),0.045*sin(t*2.17))
	elif drops!=null:
		for i in drops.instance_count:
			var u=fposmod(t*0.984+i*0.71,1.0)
			var a=i*TAU/drops.instance_count
			var rise=u*(1.-u)
			var r=0.058+u*0.291
			var point=Vector3(r*sin(a),0.627+rise*1.26-0.311*u,0.79+r*cos(a))
			var radius=0.057+rise*0.092
			drops.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*radius),point))

