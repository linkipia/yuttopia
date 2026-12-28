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

func bake(id):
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
	mat.roughness=0.72
	mat.metallic_specular=0.22
	mesh.surface_set_material(0,mat)
	var err=ResourceSaver.save(mesh,"res://models/"+id+".res",ResourceSaver.FLAG_COMPRESS)
	assert(err==OK)
