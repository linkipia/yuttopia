extends Control
## Reusable touch surfaces, typography, sound and effects at a 720 unit portrait width.
const SHEET=preload("res://art/icons.png")
const Locale=preload("res://game/locale.gd")
const JP=preload("res://fonts/TravelJP.ttf")
const SC=preload("res://fonts/TravelSC.ttf")
const TH=preload("res://fonts/TravelThai.ttf")
const KO=preload("res://fonts/VoyageHangul.ttf")
const LATIN=preload("res://fonts/VoyageRound.ttf")
const SURFACE=preload("res://game/porcelain.gdshader")
const HILLS=["res://art/cities.png","res://art/us.png","res://art/jp.png","res://art/cn.png","res://art/fr.png","res://art/gb.png","res://art/de.png","res://art/br.png","res://art/id.png","res://art/mx.png","res://art/th.png","res://art/ph.png"]
const SKY_ROWS=[[0,341,663,959,1254],[0,345,644,944,1254],[0,337,654,953,1254],[0,314,627,940,1254],[0,340,654,958,1254],[0,313,627,940,1254],[0,332,645,946,1254],[0,313,627,940,1254],[0,313,627,940,1254],[0,313,627,940,1254],[0,313,627,940,1254],[0,313,627,940,1254]]
const WORLD=preload("res://art/world.png")
const FESTIVAL="res://art/festival.png"
const BLOSSOM_CHESTS=preload("res://art/blossom_chests.png")
const GLOBE=preload("res://art/globe.png")
const VILLAGE_ICON=[4,34,35,36,43,44,45,46,47,48,49,50]
const SONGS=["res://audio/festival.ogg","res://audio/us.ogg","res://audio/jp.ogg","res://audio/cn.ogg","res://audio/fr.ogg","res://audio/gb.ogg","res://audio/de.ogg","res://audio/br.ogg","res://audio/id.ogg","res://audio/mx.ogg","res://audio/th.ogg","res://audio/ph.ogg"]
const TITLE_MUSIC="res://audio/title.ogg"
var fade_music:Tween
const LEGENDS=preload("res://art/legends.png")
const MARKET="res://art/market.png"
const Region=preload("res://game/regions.gd")
const GRASS=Region.LAND
const HORIZON=Region.WATER
const Sounds={"tap":preload("res://audio/tap.wav"),"hop":preload("res://audio/hop.wav"),"cast":preload("res://audio/cast.wav"),
	"coin":preload("res://audio/coin.wav"),"win":preload("res://audio/win.wav"),"spark":preload("res://audio/spark.wav"),
	"yut_hit":preload("res://audio/yut_hit.wav"),"yut_bonus":preload("res://audio/yut_bonus.wav"),
	"flight":preload("res://audio/flight.ogg")}
const INK="213853"
const BLUE="1b4265"
const JADE="058674"
const CREAM="fffaf1"
const PALE="fff0ba"
const GOLD="ffc552"
const RUBY="f74862"
const PAPER="fffaf0"
const MUTED="536f84"
const SCHEMES={
	"green":["125d5c","117467","b0facc","0d917b","20c99d","00a685","096354"],
	"orange":["a63232","b74322","fff19b","f77c32","ff9152","ff5541","a5332b"],
	"blue":["1b4568","167d9a","e5faff","257ec6","4ab8fc","2688ef","165791"],
	"red":["b52947","c63555","ffd0ba","cb3459","ff7a73","f64358","a72e41"],
	"gray":["6a869c","798fa5","f8fafc","899eae","b2c3d0","92a9bb","4e677e"],
	"plum":["52388c","8357ca","e5d0ff","7957d6","a989fc","805ce4","5231a1"]}
var game=preload("res://game/voyage.gd").new()
var d
var root_ui=Control.new()
var sky=TextureRect.new()
var world=Control.new()
var fx=Control.new()
var pop=Control.new()
var H=1280.0
var top=0.0
var foot=0.0
var icons=[]
var optional_icons={}
var blossom_start:int
var nav_start:int
var music=AudioStreamPlayer.new()
var clock=0.0
var _last_sfx=0
var tracks=[]
var current_toast
var soundless=false
var korean=FontVariation.new()

func setup(testing):
	korean.base_font=LATIN
	korean.fallbacks=[KO]
	game.start(testing)
	d=game.data
	soundless=testing
	for i in 16:
		var a=AtlasTexture.new()
		a.atlas=SHEET
		var origin=Vector2(SHEET.get_width()*(i%4)/4.0,SHEET.get_height()*(i/4)/4.0)
		a.region=Rect2(origin+Vector2(1,1),Vector2(SHEET.get_size())/4.0-Vector2(2,2))
		a.filter_clip=true
		icons.append(a)
	# The atlas has hand-painted gutters. Inset the source rectangles to avoid bleeding.
	for i in 9:
		var a=AtlasTexture.new()
		a.atlas=LEGENDS
		var co=[0,425,833,1254]
		var ro=[0,419,826,1254]
		var col=i%3
		var row=i/3
		a.region=Rect2(co[col]+3,ro[row]+3,co[col+1]-co[col]-6,ro[row+1]-ro[row]-6)
		a.filter_clip=true
		icons.append(a)
	for i in 9:
		var xs=[3,419,831,1252]
		var ys=[0,422,831,1252]
		var col=i%3
		var row=i/3
		reserve_icon(MARKET,Rect2(xs[col]+2,ys[row],xs[col+1]-xs[col]-4,ys[row+1]-ys[row]-2))
	# Preserve landmark IDs 34–36 and the six festival item IDs 37–42.
	for i in 3:
		var a=AtlasTexture.new()
		a.atlas=WORLD
		var xs=[0,416,832,1254]
		a.region=Rect2(xs[i]+3,3,xs[i+1]-xs[i]-6,429)
		a.filter_clip=true
		icons.append(a)
	reserve_grid(FESTIVAL,3,2)
	for i in 9:
		var a=AtlasTexture.new()
		a.atlas=GLOBE
		var xs=[0,423,823,1254]
		var ys=[0,429,812,1254]
		var col=i%3
		var row=i/3
		a.region=Rect2(xs[col]+2,ys[row]+2,xs[col+1]-xs[col]-4,ys[row+1]-ys[row]-4)
		a.filter_clip=true
		icons.append(a)
	# Sprite coordinates were authored on 1254px sheets. Keep the same crops at import sizes.
	for sprite in icons:
		if sprite==null or sprite.atlas==SHEET:continue
		var factor=sprite.atlas.get_width()/1254.0
		sprite.region=Rect2(sprite.region.position*factor,sprite.region.size*factor)
	for sheet in ["res://art/spirits0.png","res://art/spirits1.png"]:
		reserve_grid(sheet,3,2)
	blossom_start=icons.size()
	append_icon_grid(BLOSSOM_CHESTS,4,2)
	icons.append(preload("res://art/toll.png"))
	nav_start=icons.size()
	append_icon_grid(preload("res://art/tour_nav.png"),2,2)
	add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sky.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	add_child(root_ui)
	for layer in [world,pop,fx]:
		root_ui.add_child(layer)
		layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layout()
	add_child(music)
	for i in 9:
		var a=AudioStreamPlayer.new()
		add_child(a)
		tracks.append(a)

# Only live controls own the large store, event and spirit sheets. Keep the
# stable item IDs, with a weak reference for repeated symbols on the same page.
func reserve_icon(path:String, rect:Rect2, grid:Vector2=Vector2.ZERO):
	optional_icons[icons.size()]={"path":path,"rect":rect,"grid":grid,"ref":null}
	icons.append(null)

func reserve_grid(path:String,columns:int,rows:int):
	for row in rows:
		for col in columns:
			reserve_icon(path,Rect2(col,row,1,1),Vector2(columns,rows))

func icon_texture(id:int) -> Texture2D:
	if icons[id]!=null:return icons[id]
	var info=optional_icons[id]
	if info.ref!=null:
		var existing=info.ref.get_ref()
		if existing!=null:return existing
	var a=AtlasTexture.new()
	a.atlas=load(info.path)
	a.filter_clip=true
	var rect:Rect2=info.rect
	if info.grid==Vector2.ZERO:
		var scale_px=a.atlas.get_width()/1254.0
		a.region=Rect2(rect.position*scale_px,rect.size*scale_px)
	else:
		var cell=a.atlas.get_size()/info.grid
		a.region=Rect2(rect.position*cell,cell).grow(-3)
	info.ref=weakref(a)
	return a

func append_icon_grid(sheet:Texture2D,columns:int,rows:int):
	var cell=sheet.get_size()/Vector2(columns,rows)
	for row in rows:
		for col in columns:
			var a=AtlasTexture.new()
			a.atlas=sheet
			a.region=Rect2(Vector2(col,row)*cell,cell).grow(-3)
			a.filter_clip=true
			icons.append(a)

func blossom_chest():
	return blossom_start+d.stage

func layout():
	var s=get_viewport_rect().size
	var scale_ui=min(s.x/720.0,s.y/1280.0)
	root_ui.scale=Vector2.ONE*scale_ui
	# Cover 22:9 foldables, including their safe areas, without letterboxing the sky.
	H=min(1856.0,s.y/scale_ui)
	root_ui.size=Vector2(720,H)
	root_ui.position=(s-root_ui.size*scale_ui)/2
	top=0
	foot=0
	if OS.has_feature("mobile"):
		var safe=DisplayServer.get_display_safe_area()
		var full=DisplayServer.screen_get_size()
		if safe.size.x>0:
			top=maxf(0,float(safe.position.y)*s.y/full.y/scale_ui-root_ui.position.y/scale_ui)
			foot=maxf(0,float(full.y-safe.end.y)*s.y/full.y/scale_ui-root_ui.position.y/scale_ui)
	for layer in [world,pop,fx]:layer.size=root_ui.size

func t(a,b):
	return game.text([a,b])

func spirit_icon(i):
	return 48+i if i>=4 else 19+i

func portrait(i):
	return 25+i if i<4 and d.worn[i] else spirit_icon(i)

func countstr(v):
	var s=str(v)
	if v>=1000000:return "%.2fM"%(v/1000000.0)
	if v>=1000:s=s.left(-3)+","+s.right(3)
	return s

func scenery(i):
	var tex=AtlasTexture.new()
	var country=i/Region.PER
	var row=(i%Region.PER)/2
	tex.atlas=load(HILLS[country])
	var rows=SKY_ROWS[country]
	tex.region=Rect2((i%2)*627+3,rows[row]+3,621,rows[row+1]-rows[row]-6)
	tex.filter_clip=true
	return tex

func paint(key,city=-1):
	if key=="cover":
		sky.texture=load("res://art/tour_dawn.png")
		sky.visible=false
		grad(world,-620,-360,1960,2500,"109eee","06bbbf")
		var img_size=sky.texture.get_size()
		var scale_px=minf(720.0/img_size.x,(H-top-foot-240)/(img_size.y*0.794))
		var natural=img_size*scale_px
		var gap=H-natural.y
		var y=maxf(top-25.0,gap*0.28)
		# Stretch only the clear sky/sea beyond the central painted area.
		var rect=place(world,NinePatchRect.new(),0,0,720,H)
		rect.texture=sky.texture
		rect.region_rect=Rect2(Vector2.ZERO,img_size)
		rect.axis_stretch_horizontal=NinePatchRect.AXIS_STRETCH_MODE_STRETCH
		rect.scale=Vector2.ONE*scale_px
		rect.size=Vector2(720,H-y+1)/scale_px
		rect.patch_margin_top=int(img_size.y*0.792)
		rect.patch_margin_bottom=1
		rect.position.y=y
		if y>0:
			var strip=AtlasTexture.new()
			strip.atlas=sky.texture
			strip.region=Rect2(0,0,img_size.x,3)
			var fill=place(world,TextureRect.new(),0,0,720,y+1)
			fill.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			fill.texture=strip
		var pronunciation=t("","YUT")
		if not pronunciation.is_empty():
			var reading=label(world,pronunciation,98,y+natural.y*0.232,94,47,31,"fffdf3","094c81",5)
			reading.name="YutReading"
			reading.pivot_offset=reading.size/2
			reading.rotation=-0.08
		return
	sky.texture=null
	sky.visible=false
	var i=game.lvl() if city<0 else city
	var background=group(world)
	var y=top+294+(H-1280-top-foot)*0.56
	var low=Color(GRASS[i]).lerp(Color("c7f2ec"),0.53)
	var deep=Color(HORIZON[i]).lerp(Color("74cde1"),0.56)
	grad(background,-620,-320,1960,342+H,low,deep)
	var landscape=scenery(i)
	var headroom=maxf(0.0,y+8-720.0*landscape.region.size.y/landscape.region.size.x*1.24)
	if headroom>0:
		var strip=AtlasTexture.new()
		strip.atlas=landscape.atlas
		strip.region=Rect2(landscape.region.position,Vector2(landscape.region.size.x,3))
		var fill=place(background,TextureRect.new(),0,0,720,headroom+1)
		fill.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		fill.texture=strip
	var distant=place(background,TextureRect.new(),0,headroom,720,y+8-headroom)
	distant.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	distant.texture=landscape
	grad(background,0,y-45,720,53,Color(low,0),low)
	grad(background,0,y+6,720,H-y-4,low,deep)
	if key in ["board","landscape"]:
		var water=place(background,ColorRect.new(),0,y-10,720,H-y+10)
		var material=ShaderMaterial.new()
		material.shader=preload("res://game/lagoon.gdshader")
		material.set_shader_parameter("aspect",(H-y+10.0)/720)
		material.set_shader_parameter("tide",1.0 if Region.TERRAIN[i] in [1,3,4,5,7] else 0.60)
		water.material=material
	if key=="paper":
		grad(background,0,top+85,720,280,"eef6fc00","ecf4f7")
		panel(background,0,top+364,720,H,"ecf4f7",0)


func start_music(title=false,fade_in=0.36):
	if soundless:return
	if fade_music and fade_music.is_valid():fade_music.kill()
	if not d.music:
		music.stop()
		music.stream=null
		return
	var song=load(TITLE_MUSIC if title else SONGS[d.country])
	song.loop=true
	fade_music=create_tween()
	if music.playing and music.stream!=song:
		fade_music.tween_property(music,"volume_db",-42.0,0.21)
	if not music.playing or music.stream!=song:
		fade_music.tween_callback(func():
			music.volume_db=-60.0
			music.stream=song
			music.play())
	# Shape the incoming beat in amplitude, keeping the target level stable.
	fade_music.tween_property(music,"volume_linear",db_to_linear(-12.5),fade_in).set_trans(Tween.TRANS_SINE)

func sfx(key,rate=1.0,db=-3.0):
	if not d.sfx or soundless:return
	_last_sfx=(_last_sfx+1)%tracks.size()
	var a=tracks[_last_sfx]
	a.stream=Sounds[key]
	a.pitch_scale=rate
	a.volume_db=db
	a.play()

func tick(delta):
	clock+=delta

func clear(parent):
	for n in parent.get_children():
		parent.remove_child(n)
		n.queue_free()

func place(parent,node,x,y,w,h):
	parent.add_child(node)
	node.position=Vector2(x,y)
	node.size=Vector2(w,h)
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return node

func group(parent,x=0,y=0,w=720,h=1280):
	return place(parent,Control.new(),x,y,w,h)

func panel(parent,x,y,w,h,c,r=20,border="",line=0,shadow=0):
	var box=StyleBoxFlat.new()
	box.bg_color=Color(c)
	box.set_corner_radius_all(int(min(r,h/2,w/2)))
	box.corner_detail=16
	if line:
		box.border_color=Color(border)
		box.set_border_width_all(line)
	if shadow>0:
		box.shadow_color=Color("10305738")
		box.shadow_size=maxi(3,int(shadow*1.6))
		box.shadow_offset=Vector2(0,shadow*0.76)
	var n=place(parent,Panel.new(),x,y,w,h)
	n.add_theme_stylebox_override("panel",box)
	return n

## Gradient and bevel are drawn as one silhouette. Only elevated controls need a shadow.
func surface(parent,x,y,w,h,top_color,bottom_color,radius=28,depth=0,shadow=0):
	var curve=clampf(radius,0,minf(w,h)*0.5)
	var tile=group(parent,x,y,w,h)
	if shadow>0:
		panel(tile,2,2,w-4,h-4,"00000000",curve,"",0,shadow)
	var rect=place(tile,ColorRect.new(),0,0,w,h)
	var material=ShaderMaterial.new()
	material.shader=SURFACE
	material.set_shader_parameter("extent",Vector2(w,h))
	material.set_shader_parameter("radius",curve)
	material.set_shader_parameter("relief",float(depth))
	material.set_shader_parameter("light_color",Color(top_color))
	material.set_shader_parameter("deep_color",Color(bottom_color))
	rect.material=material
	return tile

func grad(parent,x,y,w,h,c1,c2):
	var g=Gradient.new()
	g.colors=PackedColorArray([Color(c1),Color(c2)])
	var tex=GradientTexture2D.new()
	tex.width=2
	tex.height=128
	tex.gradient=g
	tex.fill_from=Vector2(0.5,0)
	tex.fill_to=Vector2(0.5,1)
	var rect=place(parent,TextureRect.new(),x,y,w,h)
	rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rect.texture=tex
	return rect

func icon(parent,id,x,y,s):
	var n=place(parent,TextureRect.new(),x,y,s,s)
	n.texture=icon_texture(id)
	n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	n.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return n

func typeface(txt):
	match txt:
		"한국어":return korean
		"日本語":return JP
		"简体中文":return SC
		"ไทย":return TH
	if txt in Locale.NATIVE:return LATIN
	match d.lang:
		0:return korean
		2:return JP
		3:return SC
		9:return TH
	return LATIN

func label(parent,txt,x,y,w,h,fs,color="ffffff",stroke="",sw=6,align=1):
	var node=Label.new()
	var font=typeface(txt)
	var points=fs
	if font in [JP,SC,TH]:points=min(fs,floori((h-1)/(1.57*txt.split("\n").size())))
	for l in txt.split("\n"):
		var len_px=font.get_string_size(l,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
		if len_px>w-4:points=max(12,floori(points*(w-4)/len_px))
	node.add_theme_font_override("font",font)
	node.add_theme_font_size_override("font_size",points)
	node.add_theme_color_override("font_color",Color(color))
	node.add_theme_constant_override("line_spacing",-1)
	if stroke!="":
		# A restrained contact shadow keeps captions legible over moving scenery.
		node.add_theme_color_override("font_outline_color",Color(Color(stroke),0.45))
		node.add_theme_constant_override("outline_size",clampi(int(sw*0.27),0,4))
		node.add_theme_color_override("font_shadow_color",Color(Color(stroke),0.64))
		node.add_theme_constant_override("shadow_offset_y",2 if fs>=36 else 1)
		node.add_theme_constant_override("shadow_offset_x",0)
	node.horizontal_alignment=align
	node.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	node.text=txt
	place(parent,node,x,y,w,h)
	return node

func hit(parent,x,y,w,h,cb,shrink=null,sound=true):
	var btn=place(parent,Button.new(),x,y,w,h)
	btn.flat=true
	btn.focus_mode=Control.FOCUS_NONE
	btn.mouse_filter=Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for st in ["normal","pressed","hover","disabled","focus","hover_pressed"]:btn.add_theme_stylebox_override(st,StyleBoxEmpty.new())
	if shrink!=null:
		shrink.pivot_offset=shrink.size/2
		btn.button_down.connect(func():shrink.scale=Vector2.ONE*0.949)
		btn.button_up.connect(func():shrink.scale=Vector2.ONE)
	btn.pressed.connect(func():
		if sound:sfx("tap",randf_range(0.96,1.06),-6)
		cb.call())
	return btn

func face(parent,x,y,w,h,scheme="green",r=40):
	var c=SCHEMES[scheme]
	var q=group(parent,x,y,w,h)
	var depth=clampf(h*0.069,4,8)
	surface(q,0,0,w,h,c[4],c[5],minf(r,30),depth,6)
	return q

func action(parent,txt,x,y,w,h,cb,scheme="green",fs=38,art=-1):
	var q=face(parent,x,y,w,h,scheme,minf(h*0.36,31))
	var extra=0.0
	if art!=-1:
		var sz=minf(h*0.73,w*0.32)
		icon(q,art,13,(h-sz)*0.4,sz)
		extra=sz+7
	label(q,txt,10+extra,-3,w-20-extra,h,fs,"ffffff",SCHEMES[scheme][6],3)
	var b=hit(q,0,0,w,h,cb,q)
	b.accessibility_name=txt
	return q

func badge(parent,x,y,s,txt="",color=RUBY):
	panel(parent,x,y,s,s,color,s*0.5,"fffdfa",2,2)
	label(parent,txt,x+1,y,s-2,s,mini(23,s*0.69),"ffffff")

func meter(parent,x,y,w,h,fraction,txt,fill="10bd98"):
	panel(parent,x,y,w,h,"294761",h/2)
	var width=clampf(fraction,0,1)*(w-6)
	if width>4:
		var light=Color(fill).lightened(0.18)
		surface(parent,x+3,y+3,width,h-6,light,fill,h/2)
	if not txt.is_empty():label(parent,txt,x+4,y,w-8,h,mini(26,h*0.7),"ffffff","193851",4)

func enter(n,duration=0.278):
	n.pivot_offset=n.size*0.5
	n.scale=Vector2.ONE*0.916
	n.modulate.a=0
	var tween=n.create_tween().set_parallel()
	tween.tween_property(n,"scale",Vector2.ONE,duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(n,"modulate:a",1.0,duration*0.6)

func burst(at,art=13,n=17):
	for i in n:
		var s=randf_range(18,52)
		var sp=icon(fx,art,at.x-s/2,at.y-s/2,s)
		sp.pivot_offset=Vector2.ONE*s/2
		var a=TAU*i/n
		var toward=Vector2(sin(a),cos(a))*randf_range(79,208)
		var tw=sp.create_tween().set_parallel()
		var dur=randf_range(0.501,0.904)
		tw.tween_property(sp,"position",sp.position+toward,dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp,"rotation",randf_range(-3,3),dur)
		tw.tween_property(sp,"scale",Vector2(0.01,0.01),dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(sp.queue_free)

func toast(msg,art=13,y=-1.0):
	if is_instance_valid(current_toast):current_toast.queue_free()
	if y<0:y=H*0.32
	var w=minf(650,115+typeface(msg).get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,32).x)
	var n=group(fx,360-w/2,y,w,82)
	current_toast=n
	surface(n,0,0,w,82,"244967","17344f",38,3,8)
	icon(n,art,9,7,68)
	label(n,msg,82,0,w-102,82,32,CREAM)
	enter(n)
	var tw=n.create_tween()
	tw.tween_interval(1.36 if not d.fast else 0.85)
	tw.tween_property(n,"modulate:a",0.0,0.24)
	tw.tween_callback(n.queue_free)
