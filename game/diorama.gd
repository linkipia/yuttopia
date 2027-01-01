extends SubViewport
const Track=preload("res://game/track.gd")
const Catalog=preload("res://game/mesh_catalog.gd")
const Garden=preload("res://game/garden.gd")
const Lacquer=preload("res://game/miniature.gdshader")
var lens=Camera3D.new()
var pivot=Node3D.new()
var sun=DirectionalLight3D.new()
var pieces=[]
var active=[]
var marks=[]
var deeds={}
var foes=[]
var buildings=[]
var sticks=[]
var cast_shadows=[]
var landscape
var game
var icons
var town=false
var flying=-1
var pat_times=[-1.0,-1.0,-1.0,-1.0]
var elapsed=0.0
var throw_time=-1.0
var bits=0
var quick_cast=false
var geometry={}
const Region=preload("res://game/regions.gd")
var city=0
var plots=[]
var royal
var spin=true
var boat_ids=[]

# The mobile RGB10_A2 target offers only four transparency steps. An HDR
# subviewport keeps the cast shadows smooth. Convert linear render values to
# the parent canvas' display curve just once, including on the one-frame cards.
static var display_curve:GradientTexture1D
func setup_colour():
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":return
	use_hdr_2d=true
	if display_curve==null:
		display_curve=GradientTexture1D.new()
		var ramp=Gradient.new()
		for i in range(1,128):
			var f=i/128.
			var tint=Color(f,f,f).linear_to_srgb()
			ramp.add_point(f,tint)
		display_curve.gradient=ramp
	lens.environment.adjustment_enabled=true
	lens.environment.adjustment_color_correction=display_curve

func _ready():
	if OS.has_feature("mobile") or get_tree().root.size.x>800 or "--lite" in OS.get_cmdline_user_args():
		# Match the width of the portrait board on the device. Keep 2x MSAA.
		var width=clampi(get_tree().root.size.x,900,1440)
		size=Vector2i(width,width)
		msaa_3d=Viewport.MSAA_2X
	add_child(pivot)
	add_child(lens)
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.keep_aspect=Camera3D.KEEP_WIDTH
	lens.size=10.92
	lens.current=true
	lens.environment=Environment.new()
	setup_colour()
	lens.environment.background_mode=Environment.BG_COLOR
	lens.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color=Color("d6e6ff")
	lens.environment.ambient_light_energy=0.46
	add_child(sun)
	sun.light_color=Color("ffe7c3")
	sun.light_energy=0.92
	sun.rotation_degrees=Vector3(-51,-39,0)
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=25
	sun.shadow_bias=0.03
	sun.shadow_blur=1.72
	sun.shadow_opacity=0.81
	var rim=DirectionalLight3D.new()
	add_child(rim)
	rim.rotation_degrees=Vector3(-18,127,0)
	rim.light_color=Color("e2f9ff")
	rim.light_energy=0.51
	aim(57)

func aim(degrees):
	lens.rotation_degrees=Vector3(-degrees,0,0)
	lens.position=lens.basis.z*16
	lens.near=0.5
	lens.far=30

func screen(p):
	return lens.unproject_position(p)*720.0/size.x

func mesh(key,at=Vector3.ZERO):
	var n=MeshInstance3D.new()
	if not geometry.has(key):geometry[key]=load(Catalog.path(key))
	n.mesh=geometry[key]
	if key.begins_with("place_") or key.begins_with("plot") or key.begins_with("town") or key.begins_with("park"):
		var mat=ShaderMaterial.new()
		mat.shader=Lacquer
		var bounds=n.get_aabb()
		mat.set_shader_parameter("height",maxf(bounds.size.y,0.01))
		mat.set_shader_parameter("floor_y",bounds.position.y)
		mat.set_shader_parameter("foundation",key.begins_with("park") or key.begins_with("town"))
		mat.set_shader_parameter("plot",key.begins_with("plot"))
		n.material_override=mat
	n.position=at
	pivot.add_child(n)
	return n

func signpost(icon,p,diameter,angle=-81.0):
	var sp=Sprite3D.new()
	sp.texture=icons[icon]
	sp.pixel_size=diameter/sp.texture.get_width()
	sp.rotation_degrees.x=angle
	sp.position=p
	sp.no_depth_test=false
	sp.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(sp)
	return sp

func prepare(g,sheet):
	game=g
	icons=sheet
	mesh("board")
	var location=g.lvl()
	mesh("park%d"%location,Vector3.UP*0.15)
	var garden=Garden.new()
	pivot.add_child(garden)
	garden.setup(location,true)
	for i in 4:
		var kind=Region.TYPES[location][[4,0,2,1][i]]
		var center=Basis(Vector3.UP,i*PI/2)*Vector3(0.26,0.163,-2.43)
		var landmark=mesh("place_"+kind,center)
		landmark.rotation.y=-0.125
		landmark.scale=Vector3.ONE*(0.49 if kind in ["bridge","cable","redbridge","gate","tower","spire","golden","greatwall","liberty","tokyo"] else 0.57)
	for i in 29:
		var p=Track.spot(i)
		var iconic=Track.mark(i,g.data.stage)
		var diameter=1.18 if i==22 else 0.81 if i in [0,5,10,15] else (0.81 if iconic==0 else 0.91)
		if Track.district(i)>=0:
			deeds[i]=mesh("deed",p-Track.inland(i)*0.525+Vector3.UP*0.484)
			p+=Track.inland(i)*0.178
		if i in [5,10,15]:p.z+=0.053
		marks.append(signpost(iconic,p+Vector3.UP*0.546,diameter))
	for id in g.data.team:
		var model=id+15 if id<4 and g.data.worn[id] else id
		pieces.append(mesh("spirit%d"%model))
	royal=signpost(23,Vector3.ZERO,0.885,-56.0)
	for i in 3:foes.append(signpost(6,Vector3.ZERO,1.01,-56.0))
	sync()

func sync():
	var d=game.data
	active.clear()
	royal.visible=false
	var waiting=d.slots.slice(0,d.team.size()).count(0)
	var seat=0
	for i in d.team.size():
		var p=d.slots[i]
		var n=pieces[i]
		n.visible=game.group(i)[0]==i
		var count=game.group(i).size()
		n.position=Track.spot(p)+Vector3.UP*0.454
		n.scale=Vector3.ONE*(0.816+count*0.079)
		# Share the home tile in two rows without stacking or covering tile 19.
		if p==0 and waiting>1:
			n.scale=Vector3.ONE*(0.59 if waiting==2 else 0.53)
			n.position.x+=0.0 if waiting==3 and seat==2 else (seat%2-0.5)*0.88
			if waiting>2:n.position.z+=(seat/2-0.5)*0.91
			seat+=1
		n.rotation_degrees.y=-n.position.x*2.48
		if n.visible:active.append(i)
		if n.visible and count==4:
			royal.visible=true
			royal.position=n.position+Vector3.UP*2.17+Vector3.FORWARD*0.201
	for k in deeds:
		deeds[k].visible=d.lots.has(k)
	for i in 29:marks[i].visible=(waiting==0 if i==0 else not d.slots.has(i)) and not d.foes.has(i)
	for i in 3:
		foes[i].position=Track.spot(d.foes[i])+Vector3(0,0.92,0.143)

# Each build card borrows a one-frame render of its city's actual model.
func landmark_thumbnail(city_id:int,idx:int) -> void:
	size=Vector2i(192,192)
	sun.shadow_enabled=false
	aim(26)
	var n=mesh("place_"+Region.TYPES[city_id][idx])
	n.rotation.y=-0.36
	var bounds=(lens.global_transform.affine_inverse()*n.transform)*n.get_aabb()
	lens.size=maxf(bounds.size.x,bounds.size.y)*1.015
	lens.position+=lens.basis*Vector3(bounds.get_center().x,bounds.get_center().y,0)
	set_process(false)
	render_target_update_mode=SubViewport.UPDATE_ONCE

func village(g,which=-1,levels=[],animate=true,expanded=false):
	town=true
	game=g
	city=g.lvl() if which<0 else which
	spin=animate
	lens.size=11.08 if expanded else 12.22
	aim(39 if expanded else 36)
	mesh("town%d"%city)
	landscape=Garden.new()
	pivot.add_child(landscape)
	landscape.setup(city,false)
	for i in 5:
		var key=Region.TYPES[city][i]
		var p=Region.lot(city,i)
		var n=mesh("place_"+key,p+U_OFFSET)
		var boat=Region.is_boat(key)
		var plot=mesh("plot1",p)
		if boat:
			boat_ids.append(i)
			n.position.y=0.045
		n.rotation_degrees.y=0 if key in ["cable","bridge","redbridge","golden"] else clamp(-p.x*5.5,-18,18)
		plot.rotation_degrees.y=n.rotation_degrees.y
		plots.append(plot)
		buildings.append(n)
		set_level(i,levels[i] if levels.size()==5 else g.data.build[i])
	pivot.position.y=-0.71
	if expanded:
		landscape.local_motion()
		pivot.position.y=-0.61

const U_OFFSET=Vector3(0,0.123,0)
func lot_point(i):
	return screen(pivot.transform*Region.lot(city,i))

func set_level(i,level,bounce=false):
	var n=buildings[i]
	var key=Region.TYPES[city][i]
	var scale_=0.649+level*0.082
	if i==4:scale_*=1.04
	if key in ["tower","spire","gate","tokyo","verm","tallpagoda","liberty","needle","pearl","canton","abbey","neuschwanstein","berlinTV"]:scale_*=0.898
	if key in ["bigben","eiffel"]:scale_*=0.82
	n.visible=level>0
	var plot=plots[i]
	plot.visible=level==0 or not (i in boat_ids or key in ["bridge","cable","peak","redbridge","golden","snow","pyramid"])
	if plot.visible:
		plot.mesh=load("res://models/plot%d.res"%level)
		plot.scale=Vector3.ONE*(0.97 if level==0 else scale_)
	if bounce:
		n.scale=Vector3.ONE*0.21
		n.create_tween().tween_property(n,"scale",Vector3.ONE*scale_,0.41).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:n.scale=Vector3.ONE*scale_

func upgrade(i):
	set_level(i,game.data.build[i],true)

func prepare_throw(g):
	game=g
	# The throw's projected shadows are drawn directly beneath the four sticks.
	sun.shadow_enabled=false
	aim(76)
	lens.size=7.78
	for j in 4:
		sticks.append(mesh("stick"))
		var shadow=MeshInstance3D.new()
		var surface=PlaneMesh.new()
		surface.size=Vector2(1.72,4.21)
		shadow.mesh=surface
		var material=ShaderMaterial.new()
		material.shader=Garden.Shadow
		material.set_shader_parameter("stick",true)
		shadow.material_override=material
		shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(shadow)
		cast_shadows.append(shadow)
	scatter(1.1)
	set_process(false)
	render_target_update_mode=SubViewport.UPDATE_ONCE

func cast(mask):
	bits=mask
	throw_time=0.0
	scatter(0.0)
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
	set_process(true)

func finish_throw():
	set_process(false)
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	throw_time=-1.0

func scatter(t):
	for i in 4:
		var n=sticks[i]
		var p=clampf(t-i*0.032,0.0,1.0)
		var horiz=1-pow(1-p,2.6)
		var rise=4.0*p*(1-p)
		var roll=0 if bits&(1<<i) else PI
		var x=lerpf((i-1.5)*0.7,(i-1.5)*1.324,horiz)
		var bounce=abs(sin(PI*3.0*max(0.0,p-0.74)/0.26))*(1.0-p)
		n.position=Vector3(x,2.87*rise+bounce,5.5*(1-horiz)+[0.32,-0.13,0.02,0.35][i])
		n.rotation=Vector3((i%2*2-1)*TAU*(1-p)+bounce*1.3,[0.16,0.046,-0.056,-0.164][i],roll+(1-p)*TAU*(i%2+1))
		n.scale=Vector3.ONE*(1+0.235*rise)
		var shadow=cast_shadows[i]
		shadow.position=Vector3(x+0.053+0.18*rise,-0.42,n.position.z+0.012)
		shadow.rotation.y=n.rotation.y
		shadow.scale=Vector3(1.+0.36*rise,1,1.-0.35*abs(sin(n.rotation.x)))
		shadow.material_override.set_shader_parameter("air",rise)

func pat(i):
	pat_times[i]=elapsed

func _process(delta):
	elapsed+=delta
	if throw_time>=0.0:
		throw_time+=delta*(2.6 if quick_cast or (game!=null and game.data.fast) else 1.0)
		var t=throw_time/0.712
		scatter(t)
		if t>=1.0+3*0.032:
			# Retain the final pose without redrawing the result while reading it.
			render_target_update_mode=SubViewport.UPDATE_ONCE
			set_process(false)
		return
	if town:
		if spin:pivot.rotation.y=sin(elapsed*0.53)*0.088
		if spin and landscape!=null:landscape.advance(elapsed)
		for i in boat_ids:
			buildings[i].position.y=0.04+sin(elapsed*2.23+i)*0.054
			buildings[i].rotation.z=0.034*sin(elapsed*1.848+i)
		return
	for i in active:
		if i==flying:continue
		pieces[i].rotation.z=sin(elapsed*2.7+i*2.1)*0.042
		pieces[i].position.y=0.453+0.038*abs(sin(elapsed*2.73+i))
		var since=elapsed-pat_times[i]
		if since<0.36:
			var u=since/0.36
			pieces[i].position.y+=0.43*4.0*u*(1.0-u)
			pieces[i].rotation.z+=0.19*sin(TAU*u)*(1 if i%2 else -1)
	for i in foes.size():
		foes[i].position.y=0.92+sin(elapsed*3+i*1.8)*0.072
		foes[i].rotation.z=0.074*sin(elapsed*2.4+i)

func leap(u,node,start,end):
	node.position=start.lerp(end,u)+Vector3.UP*0.91*sin(PI*u)
	node.rotation.z=0.153*sin(TAU*u)
