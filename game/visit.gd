extends Node
## The carousel is presentation only. The chosen opponent is saved before it spins.
const BLUE="10355b"
const INK="44213f"
const PALE="ffedac"
const GOLD="ffca49"
const JADE="008171"
const HEIGHT=1130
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
	profile=ui.group(p,0,0,624,576)
	actions=ui.group(p,0,0,624,HEIGHT)
	draw_profile()
	ui.action(actions,t("다른 상대 찾기","Find another rival"),61,584,502,94,search,"blue",35,51)
	ui.label(actions,t("어떻게 방문할까?","Choose your mission"),32,688,560,65,36,INK)
	for i in 2:
		var cell=ui.face(actions,28+287*i,756,279,267,"plum" if i==0 else "blue",34)
		portraits.append(ui.icon(cell,16+i,57,-9,165))
		ui.label(cell,[t("도깨비 약탈","Goblin raid"),t("암행어사 출두","Royal inspection")][i],12,151,255,54,36,"ffffff",BLUE,5)
		ui.label(cell,[t("랜덤 놀이  4종","4 random games"),t("건물 선택 후 돌리기","Pick a site & spin")][i],10,204,259,41,24,PALE,BLUE,3)
		ui.hit(cell,0,0,279,267,ui.mission.bind(i),cell)
	var bonus=t("잡기 성공!    윷 한 번 더","Catch bonus   •   Free toss") if d.raid<3 else t("방문권 사용   ·   무작위 방문","Visit pass   •   Random visit")
	ui.label(actions,bonus+("    ×2" if d.encounter.bonus else ""),25,1034,574,65,29,JADE)

func draw_profile():
	var npc=d.npc
	ui.panel(profile,33,20,92,92,"ffdd94",46,"fff5c7",4,4)
	ui.icon(profile,ui.spirit_icon(npc.spirit),31,17,96)
	ui.label(profile,game.rival_title(),134,17,456,96,39,PALE,BLUE,6)
	ui.panel(profile,24,135,576,431,BLUE,21,GOLD,4,4)
	ui.postcard(profile,npc.city,npc.build,143,348)
	if not ui.pilot.active:
		var clouds=ui.place(profile,RaidDive.new(cloud_sheet),29,143,566,348)
		clouds.glimpse(0.38 if d.fast else 0.75)
	var country=npc.city/game.Region.PER
	ui.panel(profile,39,152,181,50,"102e51ec",23,"ffe499",2)
	ui.flag(profile,country,51,163,36)
	ui.label(profile,game.text(game.Region.COUNTRIES[country]),94,153,116,47,23,"ffffff")
	ui.label(profile,t("마지막 접속 %d시간 전","Last seen %dh ago")%game.rival_hours(),37,492,281,67,27,"def8ff")
	ui.panel(profile,320,504,2,42,"5986a1",1)
	ui.icon(profile,0,335,500,50)
	ui.label(profile,ui.countstr(npc.gold)+t("냥"," coins"),388,492,196,67,32,PALE,BLUE,3)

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
	ui.label(profile,t("상대 찾는 중…","Finding a rival…"),46,14,532,101,39,PALE,BLUE,5)
	ui.panel(profile,24,135,576,431,"842151",35,GOLD,6,5)
	ui.panel(profile,35,147,554,407,"ba3964",28)
	for j in 12:
		for y in [160,524]:
			ui.panel(profile,56+45*j,y,17,17,PALE if j%2==0 else "ffb642",9,"ce6632",1)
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
	for x in [28,567]:ui.panel(profile,x,332,29,29,"ffffbb",14,"ff982c",4,3)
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
	var left=[46,192,389][column]
	var wide=[136,187,189][column]
	ui.panel(profile,left-4,184,wide+8,333,"4f2147",16,GOLD,3)
	var window=ui.group(profile,left,190,wide,320)
	window.clip_contents=true
	ui.grad(window,0,0,wide,320,"e9c6ad","f4ddbc")
	ui.panel(window,0,97,wide,126,"fff6d2",4,"ffb61e",4)
	var strip=ui.group(window,0,0,wide,320)
	# Scroll icons and text only. No scenery or 3D towns are built for passing rows.
	for k in range(-1,steps+2):
		var y=160+k*STEP
		var final=k==steps
		match column:
			0:
				var id=d.npc.spirit if final else randi_range(0,game.BEASTS.size()-1)
				ui.icon(strip,ui.spirit_icon(id),wide/2-55,y-55,110)
			1:
				var country=d.npc.city/game.Region.PER if final else randi_range(0,game.Region.COUNTRIES.size()-1)
				ui.flag(strip,country,wide/2-30,y-49,60)
				ui.label(strip,game.text(game.Region.COUNTRIES[country]),7,y-1,wide-14,58,29,INK)
			2:
				var city=d.npc.city if final else randi_range(0,game.CITIES.size()-1)
				ui.label(strip,game.text(game.CITIES[city]),7,y-42,wide-14,84,31,BLUE)
	ui.grad(window,0,0,wide,90,"451634bb","4516340d")
	ui.grad(window,0,230,wide,90,"4516340d","451634bb")
	return strip
