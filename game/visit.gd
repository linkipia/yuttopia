extends Node
## The carousel is presentation only. The chosen opponent is saved before it spins.
const HEIGHT=1080
const STEP=126
const RaidDive=preload("res://game/raid_dive.gd")
var ui
var game
var d
var profile
var actions
var portraits=[]
var cloud_sheet:Texture2D

func setup(parent):
	ui=parent
	game=ui.game
	d=game.data

func t(ko,en):
	return game.text([ko,en])

func open():
	# Keep one texture between the postcard and departure, including rival searches.
	cloud_sheet=load("res://art/flight.png")
	portraits.clear()
	var p=ui.dialog("raid","",HEIGHT,false)
	profile=ui.group(p,0,0,624,567)
	actions=ui.group(p,0,0,624,HEIGHT)
	draw_profile()
	var search_text=t("다른 상대 찾기","Find another rival")
	var find=ui.surface(actions,29,579,566,88,"eff9ff","dceefe",30,4,3)
	ui.icon(find,51,30,7,69)
	ui.label(find,search_text,106,-2,430,88,32,"1d608d")
	ui.hit(find,0,0,566,88,search,find).accessibility_name=search_text
	var bonus=t("잡기 성공!    윷 한 번 더","Catch bonus   •   Free toss") if d.raid<3 else t("방문권 사용   ·   무작위 방문","Visit pass   •   Random visit")
	ui.label(actions,bonus+("    ×2" if d.encounter.bonus else ""),25,670,574,66,26,ui.JADE)
	mission_card(0,t("도깨비 약탈","Goblin raid"),t("랜덤 놀이  4종","4 random games"))
	mission_card(1,t("암행어사 출두","Royal inspection"),t("건물 선택 후 돌리기","Pick a site & spin"))

func mission_card(i,title,detail):
	var colors=[["ffe5da","ffd1cd","fff4db","e54655"],["dcf2ff","c0e3fa","f1fbff","1876bd"]][i]
	var card=ui.surface(actions,29+i*292,750,274,290,colors[0],colors[1],34,5,6)
	ui.panel(card,58,12,158,158,colors[2],79)
	portraits.append(ui.icon(card,16+i,44,-19,186))
	ui.label(card,detail,8,163,258,42,24,ui.INK)
	ui.surface(card,9,205,256,72,colors[3],colors[3],25,4)
	ui.label(card,title,15,202,244,72,31,"ffffff")
	var hit=ui.hit(card,0,-12,274,302,ui.mission.bind(i),card)
	hit.accessibility_name=title
	hit.accessibility_description=detail

func draw_profile():
	var npc=d.npc
	var country=npc.city/game.Region.PER
	ui.panel(profile,26,15,94,94,"fff6df",47,"ffffff",3,3)
	ui.icon(profile,ui.spirit_icon(npc.spirit),24,11,98)
	ui.label(profile,game.rival_title(),139,8,456,63,37,"ffffff","",0,0)
	ui.flag(profile,country,141,79,33)
	ui.label(profile,game.text(game.Region.COUNTRIES[country]),188,67,398,47,25,"ddfbff","",0,0)
	# Fit the complete island, including its shadow, into the postcard aperture.
	var holder=ui.group(profile,0,144,624,358)
	var view=ui.postcard(holder,npc.city,npc.build,0,358)
	var island=view.get_parent()
	# The postcard already provides the rounded clipping mask, including for clouds.
	var mask=island.get_parent()
	island.scale=Vector2.ONE*0.592
	island.position=Vector2((566-720*island.scale.x)*0.5,-16)
	if not ui.pilot.active:
		var clouds=ui.place(mask,RaidDive.new(cloud_sheet),0,0,566,358)
		clouds.glimpse(0.38 if d.fast else 0.75)
	ui.label(profile,t("마지막 접속 %d시간 전","Last seen %dh ago")%game.rival_hours(),29,504,307,68,26,ui.MUTED,"",0,0)
	ui.panel(profile,351,523,2,30,"d4e1e5",1)
	var amount=ui.label(profile,ui.countstr(npc.gold)+t("냥"," coins"),427,504,166,68,30,ui.INK,"",0,2)
	var width=amount.get_theme_font("font").get_string_size(amount.text,HORIZONTAL_ALIGNMENT_LEFT,-1,amount.get_theme_font_size("font_size")).x
	ui.icon(profile,0,maxf(375,593-width-57),514,48)

func depart(kind):
	# mission() has already saved the opponent and round. A reload opens it directly.
	ui.busy=true
	var origin=-ui.root_ui.position/ui.root_ui.scale
	var extent=ui.get_viewport_rect().size/ui.root_ui.scale
	var dive=ui.place(ui.root_ui,RaidDive.new(cloud_sheet),origin.x,origin.y,extent.x,extent.y)
	var actor=portraits[kind]
	var rect=actor.get_global_rect()
	dive.setup(actor.texture,kind==1,dive.get_global_transform().affine_inverse()*rect.get_center(),rect.size.x/ui.root_ui.scale.x)
	actor.hide()
	portraits.clear()
	cloud_sheet=null
	var duration=0.42 if ui.pilot.active else (0.63 if d.fast else 1.28)
	ui.sfx("hop",0.85 if kind==0 else 1.24,-6)
	var trip=dive.create_tween()
	trip.tween_property(dive,"progress",RaidDive.COVERED,duration*RaidDive.COVERED)
	trip.tween_callback(ui.raid)
	trip.tween_property(dive,"progress",RaidDive.REVEAL,duration*(RaidDive.REVEAL-RaidDive.COVERED))
	trip.tween_callback(ui.sfx.bind("spark",0.96 if kind==0 else 1.26,-5))
	trip.tween_property(dive,"progress",1.0,duration*(1.0-RaidDive.REVEAL))
	await trip.finished
	dive.mouse_filter=Control.MOUSE_FILTER_IGNORE
	dive.queue_free()
	ui.busy=false
	# The drum pattern must be visible from its first beat.
	if game.in_round("drum"):ui.festival.listen()

func search():
	if ui.busy or ui.modal!="raid" or not game.find_rival():return
	ui.busy=true
	actions.modulate=Color("afbccc")
	var blocker=ui.group(actions,0,0,624,HEIGHT)
	blocker.mouse_filter=Control.MOUSE_FILTER_STOP
	ui.clear(profile)
	ui.label(profile,t("상대 찾는 중…","Finding a rival…"),35,8,554,107,38,"ffffff")
	ui.surface(profile,29,146,566,414,"bfe4f4","9dc7eb",30,4)
	ui.surface(profile,33,286,558,131,"fff8c7","ffd56c",14)
	var pace=0.58 if d.fast else 1.0
	ui.sfx("cast",1.18,-4)
	var last
	for column in 3:
		var steps=8+3*column
		var strip=make_reel(column,steps)
		var end=-steps*STEP
		var time=(0.95+column*0.36)*pace
		var spin=strip.create_tween()
		spin.tween_property(strip,"position:y",end-12.0,time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		spin.tween_callback(ui.sfx.bind("hop",0.88+column*0.23,-2))
		spin.tween_property(strip,"position:y",float(end),0.14*pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		last=spin
	for x in [24,577]:ui.panel(profile,x,340,23,23,"ffffff",12,"f5ab32",4,2)
	await last.finished
	ui.sfx("spark",1.2,-4)
	await get_tree().create_timer(0.45*pace).timeout
	ui.clear(profile)
	draw_profile()
	ui.enter(profile,0.23)
	actions.modulate=Color.WHITE
	blocker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	blocker.queue_free()
	ui.busy=false
	ui.burst(Vector2(360,ui.H/2-HEIGHT/2+320),13,12)

func make_reel(column,steps):
	var left=[47,188,391][column]
	var wide=[131,193,186][column]
	ui.panel(profile,left-2,172,wide+4,361,"5f8db0",26)
	var window=ui.panel(profile,left,174,wide,355,"ffffff",25)
	window.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
	ui.grad(window,0,0,wide,355,"eef7fd","ededfb")
	ui.grad(window,0,114,wide,126,"fffdf2","fff0c8")
	var strip=ui.group(window,0,0,wide,355)
	# Scroll icons and text only. No scenery or 3D towns are built for passing rows.
	for k in range(-1,steps+2):
		var y=177+k*STEP
		var final=k==steps
		match column:
			0:
				var id=d.npc.spirit if final else randi_range(0,game.BEASTS.size()-1)
				ui.icon(strip,ui.spirit_icon(id),wide/2-55,y-55,110)
			1:
				var country=d.npc.city/game.Region.PER if final else randi_range(0,game.Region.COUNTRIES.size()-1)
				ui.flag(strip,country,wide/2-30,y-49,60)
				ui.label(strip,game.text(game.Region.COUNTRIES[country]),7,y-1,wide-14,58,29,ui.INK)
			2:
				var city=d.npc.city if final else randi_range(0,game.CITIES.size()-1)
				ui.label(strip,game.text(game.CITIES[city]),7,y-42,wide-14,84,31,ui.BLUE)
	ui.grad(window,0,0,wide,108,"a1c4e0bb","a1c4e000")
	ui.grad(window,0,247,wide,108,"a1c4e000","a1c4e0bb")
	return strip
