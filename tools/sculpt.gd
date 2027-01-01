extends RefCounted
## Offline mesh baker. Merge shapes in local space with painted vertex colours.
var points=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var indices=PackedInt32Array()
var ball_mesh=SphereMesh.new()
var cube=BoxMesh.new()
var tube=CylinderMesh.new()
var origin=Transform3D.IDENTITY
var cache={}
var roughness=0.72
var specular=0.22
func _init():
	ball_mesh.radial_segments=14
	ball_mesh.rings=7
	cube.size=Vector3.ONE
	tube.radial_segments=10
	tube.rings=0

func emit(pos,norm,col):
	points.append(origin*pos)
	normals.append((origin.basis*norm).normalized())
	colors.append(col)

func tri(a,b,c):
	indices.push_back(a)
	indices.push_back(b)
	indices.push_back(c)

func part(mesh,p,s,col,rot=Vector3.ZERO):
	if not cache.has(mesh):cache[mesh]=mesh.get_mesh_arrays()
	var arr=cache[mesh]
	var v=arr[Mesh.ARRAY_VERTEX]
	var n=arr[Mesh.ARRAY_NORMAL]
	var b=Basis.from_euler(rot)
	var start=points.size()
	var tint=Color(col)
	for i in v.size():
		emit(p+b*(v[i]*s),b*(n[i]/s),tint)
	for i in arr[Mesh.ARRAY_INDEX]:indices.append(i+start)

func ball(p,s,c,r=Vector3.ZERO):
	part(ball_mesh,p,s,c,r)

func box(p,s,c,r=Vector3.ZERO):
	part(cube,p,s,c,r)

func rod(a,b,r,c):
	var axis=b-a
	var rot=Basis(Quaternion(Vector3.UP,axis.normalized())).get_euler()
	part(tube,(a+b)/2,Vector3(r,axis.length()/2,r),c,rot)

# A bevelled circular or rounded-square porcelain, lacquer or metal piece
func disc(pos,r,h,col,square=0.0,bevel=0.035,segments=8):
	var c=Color(col)
	var n=segments*4
	var lo=points.size()
	var b=min(h*0.45,bevel)
	var profile=[[r-b,-h/2,0,-1],[r,-h/2+b,1,-0.2],[r,h/2-b,1,0.15],[r-b,h/2,0.28,1]]
	for line in profile:
		for i in n:
			var a=(i/segments+float(i%segments)/(segments-1))*PI/2
			var corner=PI/4+PI/2*(i/segments)
			var d=Vector3(cos(a),0,sin(a))
			var wedge=Vector3(cos(corner),0,sin(corner))*sqrt(2)
			var horiz=(d*(1-square)+wedge*square)*line[0]
			emit(pos+horiz+Vector3.UP*line[1],d*line[2]+Vector3.UP*line[3],c)
	# Each cap only needs a single central vertex.
	var bottom=points.size()
	emit(pos+Vector3.DOWN*h/2,Vector3.DOWN,c)
	emit(pos+Vector3.UP*h/2,Vector3.UP,c)
	for k in n:
		var x=lo+k
		var y=lo+((k+1)%n)
		tri(bottom,y,x)
		for j in 3:
			tri(x,y,x+n)
			tri(y,y+n,x+n)
			x+=n
			y+=n
		tri(x,y,bottom+1)

# Sweep a moulding around a true rounded rectangle. Each profile row holds
# inset, height, lateral normal, vertical normal, vertex tint. The straight
# sections retain flat faces even on narrow pieces such as the lane borders.
func mould(pos:Vector3,half:Vector2,radius:float,profile:Array,caps:bool,steps:int=6):
	var center=half-Vector2.ONE*radius
	# A capsule or a circle has shared quarter endpoints. Emit those once.
	var arcs=[steps+int(center.x>0.000001),steps+int(center.y>0.000001)]
	var count=2*(arcs[0]+arcs[1])
	var first=points.size()
	for row in profile:
		for corner in 4:
			var sx=1 if corner in [0,3] else -1
			var sz=1 if corner<2 else -1
			var anchor=Vector3(sx*center.x,row[1],sz*center.y)
			for i in arcs[corner%2]:
				var a=(corner+float(i)/steps)*PI*0.5
				var ray=Vector3(cos(a),0,sin(a))
				emit(pos+anchor+ray*(radius-row[0]),ray*row[2]+Vector3.UP*row[3],row[4])
	var base=points.size()
	if caps:
		emit(pos+Vector3.UP*profile[0][1],Vector3.DOWN,profile[0][4])
		emit(pos+Vector3.UP*profile[-1][1],Vector3.UP,profile[-1][4])
	for i in count:
		var a=first+i
		var b=first+((i+1)%count)
		if caps:tri(base,b,a)
		for j in profile.size()-1:
			tri(a,b,a+count)
			tri(b,b+count,a+count)
			a+=count
			b+=count
		if caps:tri(a,b,base+1)

# Closed, softly bevelled body with a shaded foot and an enamel lip.
func pad(p,half,h,color,radius,bevel,steps=6):
	var c=Color(color)
	var v=h*0.5
	var b=minf(minf(v*0.98,radius*0.92),bevel)
	var flare=c.lightened(0.19)
	mould(p,half,radius,[
		[b,-v,0,-1,c.darkened(0.24)],[b*0.25,-v+b*0.32,0.74,-0.68,c.darkened(0.17)],
		[0,-v+b,1,0,c.darkened(0.10)],[0,v-b,1,0,c],
		[b*0.12,v-b*0.50,0.87,0.50,c],[b*0.5,v-b*0.12,0.5,0.87,flare],
		[b,v,0,1,c]],true,steps)

# A thin, raised edge without filling or covering the face beneath it.
func inlay(p,half,radius,width,h,color,steps=6):
	var c=Color(color)
	mould(p,half,radius,[
		[0,0,0.78,0.63,c.darkened(0.09)],
		[width*0.41,h,0,1,c.lightened(0.18)],
		[width,0,-0.56,0.83,c]],false,steps)

func bake(id,clean_poles=false):
	# SphereMesh repeats pole vertices for UV seams. These vertex-painted
	# pieces use no UVs, so discard the collapsed triangles at bake time.
	if clean_poles:
		var clean=PackedInt32Array()
		for j in range(0,indices.size(),3):
			var x=indices[j]
			var y=indices[j+1]
			var z=indices[j+2]
			if (points[y]-points[x]).cross(points[z]-points[x]).length_squared()<=1e-15:continue
			clean.append(x)
			clean.append(y)
			clean.append(z)
		indices=clean
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=roughness
	mat.metallic_specular=specular
	mesh.surface_set_material(0,mat)
	var err=ResourceSaver.save(mesh,"res://models/"+id+".res",ResourceSaver.FLAG_COMPRESS)
	assert(err==OK)
