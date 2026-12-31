extends Control
## Reusable touch surfaces, typography, sound and effects at a 720 unit portrait width.
const SHEET=preload("res://art/icons.png")
const Locale=preload("res://game/locale.gd")
const JP=preload("res://fonts/TravelJP.ttf")
const SC=preload("res://fonts/TravelSC.ttf")
const TH=preload("res://fonts/TravelThai.ttf")
const KO=preload("res://fonts/TravelKO.ttf")
const LATIN=preload("res://fonts/lilitaone-LilitaOne-Regular.ttf")
const HILLS=["res://art/cities.png","res://art/us.png","res://art/jp.png","res://art/cn.png","res://art/fr.png","res://art/gb.png","res://art/de.png","res://art/br.png","res://art/id.png","res://art/mx.png","res://art/th.png","res://art/ph.png"]
const SKY_ROWS=[[0,341,663,959,1254],[0,345,644,944,1254],[0,337,654,953,1254],[0,314,627,940,1254],[0,340,654,958,1254],[0,313,627,940,1254],[0,332,645,946,1254],[0,313,627,940,1254],[0,313,627,940,1254],[0,313,627,940,1254],[0,313,627,940,1254],[0,313,627,940,1254]]
const WORLD=preload("res://art/world.png")
const FESTIVAL=preload("res://art/festival.png")
const BLOSSOM_CHESTS=preload("res://art/blossom_chests.png")
const GLOBE=preload("res://art/globe.png")
const VILLAGE_ICON=[4,34,35,36,43,44,45,46,47,48,49,50]
const SONGS=["res://audio/festival.ogg","res://audio/us.ogg","res://audio/jp.ogg","res://audio/cn.ogg","res://audio/fr.ogg","res://audio/gb.ogg","res://audio/de.ogg","res://audio/br.ogg","res://audio/id.ogg","res://audio/mx.ogg","res://audio/th.ogg","res://audio/ph.ogg"]
const TITLE_MUSIC="res://audio/title.ogg"
var fade_music:Tween
const LEGENDS=preload("res://art/legends.png")
const MARKET=preload("res://art/market.png")
const Region=preload("res://game/regions.gd")
const GRASS=Region.LAND
const HORIZON=Region.WATER
const Sounds={"tap":preload("res://audio/tap.wav"),"hop":preload("res://audio/hop.wav"),"cast":preload("res://audio/cast.wav"),
	"coin":preload("res://audio/coin.wav"),"win":preload("res://audio/win.wav"),"spark":preload("res://audio/spark.wav"),
	"yut_hit":preload("res://audio/yut_hit.wav"),"yut_bonus":preload("res://audio/yut_bonus.wav"),
	"flight":preload("res://audio/flight.ogg")}
const INK="422037"
const BLUE="11365b"
const JADE="009f90"
const CREAM="fff5d8"
const PALE="ffefad"
const GOLD="ffc843"
const RUBY="fa525b"
const SCHEMES={
	"green":["123833","a96417","ffe17c","0a8559","70ed4c","18be55","0e643d"],
	"orange":["611c3d","bf4526","ffed8a","d64a21","ffd133","ff8823","8f2b22"],
	"blue":["092952","13728d","b0ffff","1a69b9","35e6e6","13a6eb","11457b"],
	"red":["721b3a","bf3143","ffce77","c83358","ff8a66","ff4351","811b37"],
	"gray":["364767","738396","f7f1d3","6e8290","c2d8df","9badbc","475875"],
	"plum":["431f56","74399b","ffcfee","8044b8","df99ff","a566ea","492878"]}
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
var blossom_start:int
var music=AudioStreamPlayer.new()
var clock=0.0
var _last_sfx=0
var tracks=[]
var current_toast
var soundless=false
var korean=FontVariation.new()

func setup(testing):
	korean.base_font=KO
	korean.fallbacks=[LATIN]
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
		var a=AtlasTexture.new()
		a.atlas=MARKET
		var xs=[3,419,831,1252]
		var ys=[0,422,831,1252]
		var col=i%3
		var row=i/3
		a.region=Rect2(xs[col]+2,ys[row],xs[col+1]-xs[col]-4,ys[row+1]-ys[row]-2)
		a.filter_clip=true
		icons.append(a)
	# Preserve landmark IDs 34–36 and the six festival item IDs 37–42.
	for i in 3:
		var a=AtlasTexture.new()
		a.atlas=WORLD
		var xs=[0,416,832,1254]
		a.region=Rect2(xs[i]+3,3,xs[i+1]-xs[i]-6,429)
		a.filter_clip=true
		icons.append(a)
	append_icon_grid(FESTIVAL,3,2)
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
		if sprite.atlas==SHEET or sprite.atlas==FESTIVAL:continue
		var factor=sprite.atlas.get_width()/1254.0
		sprite.region=Rect2(sprite.region.position*factor,sprite.region.size*factor)
	for sheet in [preload("res://art/spirits0.png"),preload("res://art/spirits1.png")]:
		append_icon_grid(sheet,3,2)
	blossom_start=icons.size()
	append_icon_grid(BLOSSOM_CHESTS,4,2)
	icons.append(preload("res://art/toll.png"))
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
		sky.texture=load("res://art/cover.png")
		sky.visible=false
		grad(world,-620,-360,1960,2350,"02bbf4","0495af")
		var backdrop=place(world,NinePatchRect.new(),0,0,720,H)
		backdrop.texture=sky.texture
		backdrop.region_rect=Rect2(Vector2.ZERO,sky.texture.get_size())
		var magnify=1.0+clamp((H-1280)*0.000135,0.0,0.037)
		backdrop.scale=Vector2.ONE*720.0*magnify/sky.texture.get_width()
		backdrop.position.x=(720-720*magnify)/2
		var shift=maxf((H-1280*magnify)*0.46,top-27.0)
		backdrop.size=Vector2(720*magnify,H-shift+1)/backdrop.scale
		# Keep the treasure chest, landmarks and coastline above the stretch area.
		backdrop.patch_margin_top=int(sky.texture.get_height()*0.89)
		backdrop.patch_margin_bottom=1
		backdrop.position.y=shift
		if shift>0.5:
			var strip=AtlasTexture.new()
			strip.atlas=sky.texture
			strip.region=Rect2(0,0,sky.texture.get_width(),4)
			var fill=place(world,TextureRect.new(),backdrop.position.x,0,720*magnify,shift+1)
			fill.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			fill.texture=strip
		# The logo already spells 윷 in Korean. Other languages get a phonetic cue.
		var pronunciation=t("","YUT")
		if not pronunciation.is_empty():
			var reading=label(world,pronunciation,backdrop.position.x+97*magnify,shift+349*magnify,96*magnify,51*magnify,36,"fff8ce","064b88",7)
			reading.name="YutReading"
			reading.pivot_offset=reading.size/2
			reading.rotation=-0.08
		return
	sky.texture=null
	sky.visible=false
	var i=game.lvl() if city<0 else city
	var background=group(world)
	var y=top+314+(H-1280-top-foot)*0.521
	grad(background,-620,-320,1960,342+H,GRASS[i],HORIZON[i])
	var landscape=scenery(i)
	var headroom=maxf(0.0,y+8-720.0*landscape.region.size.y/landscape.region.size.x*1.15)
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
	grad(background,0,y-37,720,45,GRASS[i]+"00",GRASS[i])
	grad(background,0,y+7,720,H-y-5,GRASS[i],HORIZON[i])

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
	box.corner_detail=12
	if line:
		box.border_color=Color(border)
		box.set_border_width_all(line)
	if shadow>0:
		box.shadow_color=Color(0.06,0.03,0.13,0.32)
		box.shadow_size=shadow
		box.shadow_offset=Vector2(0,shadow*0.7)
	var n=place(parent,Panel.new(),x,y,w,h)
	n.add_theme_stylebox_override("panel",box)
	return n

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
	n.texture=icons[id]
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
		node.add_theme_color_override("font_outline_color",Color(stroke))
		node.add_theme_constant_override("outline_size",sw)
		node.add_theme_color_override("font_shadow_color",Color("26103675"))
		node.add_theme_constant_override("shadow_offset_y",3)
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
	var p=group(parent,x,y,w,h)
	var c=SCHEMES[scheme]
	var depth=clampi(int(h*0.08),4,10)
	panel(p,0,2,w,h,c[0],r,"",0,5)
	panel(p,3,2,w-6,h-5,c[1],r-3)
	panel(p,3,0,w-6,h-depth,c[2],r-3)
	panel(p,8,5,w-16,h-depth-9,c[3],r-7)
	panel(p,10,6,w-20,h-depth-17,c[4],r-9)
	panel(p,11,11,w-22,h-depth-22,c[5],r-10)
	panel(p,14,10,w-28,(h-depth-19)*0.45,"ffffff18",r-14)
	if w>130:panel(p,r*0.78,11,w*0.245,4,"ffffff89",2)
	return p

func action(parent,txt,x,y,w,h,cb,scheme="green",fs=38,art=-1):
	var q=face(parent,x,y,w,h,scheme,min(h/2,44))
	var extra=0
	if art!=-1:
		var sz=h*0.744
		icon(q,art,16,(h-sz)*0.34,sz)
		extra=sz+9
	label(q,txt,11+extra,-4,w-22-extra,h,fs,"fffcec",SCHEMES[scheme][6],6)
	hit(q,0,0,w,h,cb,q)
	return q

func badge(parent,x,y,s,txt="",color=RUBY):
	panel(parent,x,y,s,s,color,s*0.5,"fff1af",3,2)
	label(parent,txt,x,y,s,s,22,"ffffff","a71c44",3)

func meter(parent,x,y,w,h,fraction,txt,fill="4fe764"):
	panel(parent,x,y,w,h,"271c41",h*0.5,"ffdc75",3)
	var width=clampf(fraction,0,1)*(w-10)
	if width>6:
		panel(parent,x+5,y+5,width,h-10,fill,h*0.5)
		panel(parent,x+7,y+6,width-4,(h-10)*0.39,"ffffff55",h/4)
	label(parent,txt,x+3,y,w-6,h,25,"ffffff",INK,5)

func enter(n,duration=0.278):
	n.pivot_offset=n.size*0.5
	n.scale=Vector2.ONE*0.743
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
	panel(n,0,0,w,82,"12274bf8",41,"ffda72",4,7)
	icon(n,art,9,7,68)
	label(n,msg,82,0,w-102,82,32,CREAM)
	enter(n)
	var tw=n.create_tween()
	tw.tween_interval(1.36 if not d.fast else 0.85)
	tw.tween_property(n,"modulate:a",0.0,0.24)
	tw.tween_callback(n.queue_free)
