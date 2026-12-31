extends "res://game/skin.gd"
const View=preload("res://game/diorama.tscn")
const ThrowImpact=preload("res://game/throw_impact.gd")
const Flight=preload("res://game/journey_flight.gd")
const CityClock=preload("res://game/city_clock.gd")
const Track=preload("res://game/track.gd")
const PRIVACY_URL="https://linkipia.orb-team-planner.workers.dev/privacy/yuttopia/"
var section="home"
var modal=""
var table
var table_y=0.0
var lower
var hud
var hud_cash
var hud_energy
var hud_timer
var board_clock:Label
var choice_layer
var toss_control
var busy=false
var resize_dirty=false
var ticked=0.0
var puzzle_pick=-1
var puzzle_lock=false
var tab_top
var cast_view
var tabs
var tab_alerts={}
var tab_buttons:Array[Button]=[]
var meter_widget
var fast_qa=false
var preview_movie=false
var closing=false
var market=preload("res://game/shop.gd").new()
var pilot=preload("res://game/pilot.gd").new()
var festival=preload("res://game/festival.gd").new()
var sanctuary=preload("res://game/sanctuary.gd").new()
var welcome=preload("res://game/welcome.gd").new()
var visit=preload("res://game/visit.gd").new()
var chatter=preload("res://game/runner_chat.gd").new()
var player_name=preload("res://game/player_name.gd").new()
var google_login=preload("res://game/google_login.gd").new()
var jar_nodes=[]
var inspect_view

func _ready():
	if OS.has_feature("mobile") or "--lite" in OS.get_cmdline_user_args():
		Engine.max_fps=60
	preview_movie=OS.has_feature("editor") and "--reel" in OS.get_cmdline_user_args()
	fast_qa=OS.has_feature("editor") and ("--review" in OS.get_cmdline_user_args() or preview_movie)
	setup(fast_qa)
	add_child(google_login)
	google_login.finished.connect(google_finished)
	for feature in [market,pilot,festival,sanctuary,welcome,visit,chatter,player_name]:
		feature.setup(self)
		add_child(feature)
	get_tree().auto_accept_quit=false
	get_viewport().size_changed.connect(func():resize_dirty=true)
	home()
	if preview_movie:
		soundless=false
		start_music(true)
		if "--festival" in OS.get_cmdline_user_args():call_deferred("festival_review",true)
		else:call_deferred("reel")
	elif fast_qa:call_deferred("review")

func _process(delta):
	tick(delta)
	if section=="town" and is_instance_valid(table) and lot_tags.size()==5:position_tags()
	ticked+=delta
	if ticked>=1:
		ticked=0
		var could_toss=game.affordable()
		game.refresh()
		if not d.notice.is_empty() and section=="board" and modal=="" and not busy:check_extra()
		if not could_toss and game.affordable() and section=="board" and not busy and d.pending<0:controls()
		if section=="town" and is_instance_valid(income_label):income_label.text=t("수익 받기","Collect")+"  +"+countstr(game.income())
		if is_instance_valid(hud_timer):
			hud_timer.text=game.time_left() if d.energy<game.CAP else t("가득","FULL")
			hud_energy.text=balance_text()
		if is_instance_valid(board_clock):refresh_clock()
	if resize_dirty and not busy and not puzzle_lock and not player_name.is_editing():
		resize_dirty=false
		layout()
		if section=="town":village(visited_city)
		else:show_page(section)
	if is_instance_valid(toss_control) and not busy:
		toss_control.position.y=toss_control.get_meta("base",0)+3*sin(clock*3.4)

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		exit_game()
	elif what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if pilot.active and what==NOTIFICATION_APPLICATION_PAUSED:pilot.stop()
		if d!=null:game.save()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:back()

func exit_game():
	if closing:return
	closing=true
	if d!=null:game.save()
	soundless=true
	music.stop()
	for channel in tracks:channel.stop()
	await get_tree().create_timer(0.16).timeout
	get_tree().quit()

func _unhandled_key_input(e):
	if not e.pressed or e.echo:return
	if e.keycode==KEY_ESCAPE:back()
	if pilot.active or busy or section!="board" or modal!="":return
	if e.keycode==KEY_SPACE:roll()
	if e.keycode>=KEY_1 and e.keycode<=KEY_4:choose(e.keycode-KEY_1)

func back():
	if modal=="google":
		google_login.cancel()
		return
	if pilot.active:
		pilot.stop()
		return
	if busy or puzzle_lock or modal=="intro":return
	if modal=="spirit":
		sanctuary.collection(sanctuary.saved_scroll)
		return
	if modal=="practice":
		sanctuary.guard()
		return
	if modal=="checkout":
		market.cancel()
		return
	if modal!="":
		if modal not in ["raid","puzzle","complete","parade","notice"]:
			dismiss()
			if section=="board":check_extra()
	elif section=="town" and visited_city>=0:atlas()
	elif section=="board":home()
	elif section=="home":exit_game()
	else:show_page("board")

func reset_page(name_):
	chatter.reset()
	clear(world)
	clear(pop)
	section=name_
	modal=""
	table=null
	cast_view=null
	tab_alerts.clear()
	tab_buttons.clear()
	toss_control=null
	visited_city=-1
	income_label=null
	hud_timer=null
	board_clock=null
	busy=false

func show_page(id):
	if busy:return
	match id:
		"home":home()
		"board":
			board()
			check_extra()
		"town":village()
		"map":atlas()
		"quests":journal()
		"shop":market.show_store()

func home():
	login_id+=1
	reset_page("home")
	start_music(true)
	paint("cover")
	var sheet=load("res://art/tour_ui.png")
	var header=maxf(top+8.0,28.0)
	tour_button(sheet,Rect2(616,20,88,80),616,header-8,settings)
	if not game.signed_in():
		login_buttons()
		if google_login.active:google_pending()
		return
	var cta=tour_button(sheet,Rect2(126,100,468,190),126,H-210-maxf(0,foot-22),play)
	cta.set_meta("base",cta.position.y)
	toss_control=cta

func login_buttons():
	var bottom=H-maxf(foot,12)
	google_button(world,110,bottom-274,500,96,begin_google)
	var guest=action(world,t("게스트로 시작","Play as guest"),110,bottom-162,500,99,guest_login,"orange",38,portrait(d.companion))
	guest.name="GuestLogin"
	label(world,t("이 기기에만 저장돼요","Saved only on this device"),45,bottom-56,630,49,26,"ffffff","094668",4)

func google_button(parent,x,y,w,h,callback):
	var google=group(parent,x,y,w,h)
	google.name="GoogleLogin"
	panel(google,0,0,w,h,"ffffff",h/2,"747775",2,6)
	var mark=place(google,TextureRect.new(),28,(h-48)/2,48,48)
	mark.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	mark.texture=preload("res://art/google_signin.png")
	label(google,t("Google로 로그인","Sign in with Google"),92,0,w-123,h,36,"1f1f1f")
	hit(google,0,0,w,h,callback,google)

func guest_login():
	if section=="home" and modal=="" and not game.signed_in() and not closing:
		enter_account(game.Account.guest())

func enter_account(identity):
	if not game.login(identity):
		toast(t("저장할 수 없어요","Unable to save"),13)
		return
	play()

func begin_google():
	if section!="home" or modal!="" or game.signed_in() or closing:return
	google_pending()
	google_login.begin()

func google_pending():
	var p=dialog("google",t("Google로 로그인","Sign in with Google"),370,false)
	label(p,t("로그인 확인 중","Signing in")+"...",36,144,552,79,33,BLUE)
	action(p,t("취소","Cancel"),145,245,334,86,google_login.cancel,"blue",32)

func google_finished(subject,reason):
	if closing or section!="home" or modal!="google":return
	dismiss()
	if not subject.is_empty():
		enter_account(game.Account.google(subject))
	elif reason=="setup":
		toast(t("Google 로그인 설정이 필요해요","Google sign-in needs setup"),13)
	elif reason!="cancel":
		toast(t("로그인할 수 없어요. 다시 시도해 주세요","Could not sign in. Please try again."),13)

func tour_button(sheet,crop,x,y,callback):
	var face_texture=AtlasTexture.new()
	face_texture.atlas=sheet
	face_texture.region=Rect2(crop.position*1.5,crop.size*1.5)
	face_texture.filter_clip=true
	var surface=place(world,TextureRect.new(),x,y,crop.size.x,crop.size.y)
	surface.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	surface.texture=face_texture
	hit(surface,0,0,crop.size.x,crop.size.y,callback,surface)
	return surface

var login_id=0
const COUNTRY_LANG=[0,1,2,3,4,1,5,6,7,8,9,10]

func language():
	if busy:return
	var p=dialog("languages",t("언어 설정","Select language"),1080)
	for country in COUNTRY_LANG.size():
		var i=COUNTRY_LANG[country]
		var cell=group(p,35+(country%2)*282,143+(country/2)*129,270,113)
		var chosen=i==d.lang and (i!=1 or country==(5 if d.country==5 else 1))
		panel(cell,0,0,270,109,JADE if chosen else "f3ddb2",26,GOLD if chosen else "e5ac54",4,4)
		icon(cell,VILLAGE_ICON[country],6,18,74)
		var title=Locale.NATIVE[i] if i!=1 else ("English (US)" if country==1 else "English (UK)")
		label(cell,title,80,4,180,98,31,"ffffff" if chosen else BLUE)
		hit(cell,0,0,270,113,set_language.bind(i,country),cell)
	var system=Locale.defaults(OS.get_locale())
	action(p,t("기기 언어","Device language"),81,930,463,98,set_language.bind(system[0],system[1]),"blue",32,51)

func set_language(i,country):
	if busy:return
	var return_to_game=section!="home"
	if not game.choose_language(i,country):
		toast(t("진행 중인 턴을 먼저 마쳐 주세요","Finish this turn before changing countries"),1)
		return
	if pilot.active:pilot.stop()
	home()
	if not return_to_game:return
	# Re-enter the local profile after showing the title. An early tap also enters.
	login_id+=1
	var token=login_id
	await get_tree().create_timer(1.45).timeout
	if login_id==token and section=="home" and modal=="" and not closing:play()

func cog(parent,x,y):
	var q=group(parent,x,y,76,76)
	panel(q,1,3,74,74,"112344",40,"ffca48",3,5)
	panel(q,5,6,66,64,"157696",34,"fff0a5",2)
	for i in 8:
		var v=Vector2.from_angle(PI*i/4)*19
		var tooth=panel(q,33+v.x,33+v.y,10,12,CREAM,2)
		tooth.pivot_offset=Vector2(5,6)
		tooth.rotation=PI*i/4
	panel(q,18,18,40,40,CREAM,22)
	panel(q,30,30,16,16,"114979",10)
	hit(q,-1,-1,80,80,settings,q)

func play():
	if busy or not game.signed_in():return
	login_id+=1
	if section=="home":
		start_music()
	game.refresh()
	var first=game.claim_starter()
	board()
	if not check_extra() and first>=0:
		toast(t("첫 신수 선물","First spirit")+"  ·  "+game.text(game.BEASTS[first])+"  Lv.1",portrait(first))

func balance_text():
	return "%d / %d"%[d.energy,game.CAP] if d.energy<=game.CAP else countstr(d.energy)

func topbar():
	hud=group(world,0,top,720,180)
	grad(hud,-620,-100-top,1960,250+top,"0d1b4836","0a2c4100")
	var expanded=section=="board"
	if expanded and d.intro==game.Intro.DONE:player_name.plate(hud,24)
	panel(hud,21,15,94,94,"073257",47,"ffd055",5,6)
	icon(hud,portrait(d.companion),22,12,90)
	panel(hud,19,83,98,34,"105771",16,"ffda74",2)
	label(hud,t("도감","Spirits"),19,81,98,37,22,CREAM,BLUE,2)
	if d.spirit_ticket and d.beasts.has(0):badge(hud,87,10,36,"!")
	hit(hud,13,7,101,112,collection)
	var y=121 if expanded else 33
	var left=44 if expanded else 140
	var width=296 if expanded else 205
	var energy_width=292 if expanded else 214
	var end=381+energy_width
	panel(hud,left,y,width,58,"302242ed",32,PALE,3,4)
	icon(hud,0,left-22,y-11,78)
	hud_cash=label(hud,countstr(d.coins),left+52,y-1,width-62,57,34 if expanded else 32,"fff0a5","652635",4)
	panel(hud,381,y,energy_width,58,"172c56f5",32,PALE,3,4)
	icon(hud,1,358,y-15,79)
	hud_energy=label(hud,balance_text(),425,y-5,energy_width-67,50,31 if expanded else 29,"ffffff",INK,4)
	hud_timer=label(hud,game.time_left() if d.energy<game.CAP else t("가득","FULL"),431,y+30,energy_width-88,30,20,"cdffb1",BLUE,4)
	badge(hud,end-33,y+6,46,"+","0eab69")
	hit(hud,354,y-14,energy_width+43,85,energy)
	cog(hud,621,21)

func bar_title(txt,y=137):
	var a=group(world,0,top+y,720,74)
	panel(a,90,2,540,70,"12305cde",34,"ffcc52",4,6)
	label(a,txt,112,2,496,66,40,CREAM,INK,5)
	return a

func notify_ready():
	if not d.gift:return true
	for j in 5:
		if not d.claimed[j] and d.quests[j]>=game.GOALS[j]:return true
	return false

func can_build():
	for i in 5:
		if d.build[i]<5 and game.cost(i)<=d.coins:return true
	return game.progress()==25 and not d.finished

func nav():
	tab_top=H-foot-138
	if is_instance_valid(tabs) and tabs.get_parent()==world:
		refresh_tabs()
		return
	var base=group(world,0,tab_top,720,142)
	tabs=base
	panel(base,-460,3,1640,196+foot,"ffb733",0)
	panel(base,-460,8,1640,194+foot,"ffe597",0)
	grad(base,-460,12,1640,194+foot,"19547b","0c1d43")
	var ids=["board","town","shop","map","quests"]
	var names=[t("윷판","Board"),t("마을","Village"),t("상점","Shop"),t("여행","Journey"),t("임무","Quests")]
	for i in 5:
		var selected=ids[i]==section
		var cell=group(base,i*144,0,144,138)
		if selected:
			panel(cell,5,-8,134,144,"082952",34,"ffe485",4,5)
			panel(cell,10,-3,124,132,"018e96",30,"25d3ca",3)
			panel(cell,13,-1,118,53,"ffffff20",20)
		var sz=98 if selected else 85
		icon(cell,[1,VILLAGE_ICON[d.country],29,5,15][i],72-sz/2,-12 if selected else 4,sz)
		label(cell,names[i],4,85,136,43,29,PALE if selected else "ffffff",BLUE,4)
		if i==1 or i==4:
			var dot=group(cell,100,4,31,31)
			badge(dot,0,0,31,"!")
			tab_alerts[i]=dot
		tab_buttons.append(hit(cell,4,-8,136,145,select_tab.bind(ids[i]),cell))
	refresh_tabs()

func turn_in_progress():
	# move() consumes the throw before the piece finishes animating.
	return section=="board" and (busy or game.locked() or modal in ["raid","puzzle","reward","intro"])

func select_tab(id):
	if not turn_in_progress():show_page(id)

func refresh_tabs():
	if tab_buttons.is_empty():return
	var blocked=turn_in_progress()
	for button in tab_buttons:
		if button.disabled==blocked:continue
		button.disabled=blocked
		button.mouse_default_cursor_shape=Control.CURSOR_ARROW if blocked else Control.CURSOR_POINTING_HAND
		var cell=button.get_parent()
		cell.scale=Vector2.ONE
		cell.modulate=Color(0.64,0.72,0.8,0.63) if blocked else Color.WHITE
	tab_alerts[1].visible=not blocked and can_build()
	tab_alerts[4].visible=not blocked and notify_ready()

func mount(parent,y):
	var v=View.instantiate()
	parent.add_child(v)
	display_view(parent,v,y)
	return v

func display_view(parent,v,y):
	var display=place(parent,TextureRect.new(),0,y,720,720)
	display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	display.texture=v.get_texture()
	display.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	return display

func board():
	reset_page("board")
	paint("landscape")
	nav()
	var slack=H-1280-top-foot
	table_y=top+213+slack*0.624
	panel(world,26,table_y+141,668,529,"0938502a",38,"",0,10)
	table=mount(world,table_y)
	table.prepare(game,icons)
	# Warm up the throw once per board. The popup borrows the viewport texture.
	cast_view=View.instantiate()
	world.add_child(cast_view)
	cast_view.prepare_throw(game)
	topbar()
	var gauge_y=top+190+maxf(0,slack)*0.09
	meter_widget=group(world,113,gauge_y,494,85)
	draw_gauge()
	board_buttons(gauge_y)

func draw_gauge():
	clear(meter_widget)
	var gauge=meter_widget
	panel(gauge,26,15,445,55,"fff2d8",31,"ffffff",2,4)
	var goal=game.flower_goal()
	meter(gauge,77,24,323,37,float(d.flowers)/goal,"%d / %d"%[d.flowers,goal],"ff649c")
	icon(gauge,3,-12,-6,96)
	icon(gauge,blossom_chest(),393,-15,114)
	var ready=game.chests_ready()
	if ready:badge(gauge,461,-8,39,str(ready) if ready>1 else "!")
	hit(gauge,-6,-12,510,109,flowers,gauge)
	
func board_buttons(gauge_y):
	var about=group(world,20,gauge_y+12,76,69)
	panel(about,0,0,72,72,"13557f",36,"ffedb7",4,3)
	icon(about,18,-6,-11,83)
	badge(about,49,40,36,str(d.guards),JADE if d.guards else RUBY)
	if game.guard_stamps()>=3:badge(about,-7,-7,30,"!")
	hit(about,-6,-6,94,89,sanctuary.guard,about)
	var gift=group(world,623,gauge_y,78,83)
	icon(gift,6,-4,-1,84)
	if not d.gift:badge(gift,51,-6,30,"!")
	hit(gift,-2,-5,84,90,daily,gift)
	choice_layer=group(world,0,table_y,720,720)
	lower=group(world,0,0,720,H)
	controls()
	enter(meter_widget,0.24)

static func clock_text(hour:int,minute:int)->String:
	return "%s %02d:%02d"%["AM" if hour<12 else "PM",(hour+11)%12+1,minute]

func refresh_clock():
	var now=CityClock.local_time(game.lvl(),int(Time.get_unix_time_from_system()))
	var current=clock_text(now.hour,now.minute)
	if board_clock.text!=current:board_clock.text=current

func board_location(by):
	# Keep both lines between the buttons on 16:9. Use the extra space on tall phones.
	var lift=clampf((H-1280-top-foot)*0.18,0,34)
	var cy=by-49-lift*1.2
	var clock_size=40+roundi(lift*0.25)
	board_clock=label(lower,"",200,cy-40,320,80,clock_size,"ffffff",BLUE,5)
	board_clock.add_theme_font_override("font",LATIN)
	refresh_clock()
	var y=by-8-lift*0.56
	var title=game.destination(game.lvl()).replace("  ·  "," · ")
	var place_name=label(lower,title,0,y-28,312,56,32,"fff3b9",BLUE,5)
	place_name.size.x=place_name.get_minimum_size().x
	var x=roundf(362-(place_name.size.x+52)*0.5)
	flag(lower,d.country,x,y-15,40)
	place_name.position.x=x+52

func controls():
	refresh_tabs()
	clear(choice_layer)
	clear(lower)
	board_clock=null
	toss_control=null
	var by=tab_top-201
	if d.pending==-1:
		var rate=d.turn_rate if d.free>0 else d.rate
		action(lower,"×"+str(rate),22,by-63,148,73,rate_picker,"plum",32,1)
		action(lower,"AI",554,by-63,142,73,pilot.configure,"green",34)
		board_location(by)
		var txt=t("한 번 더!","FREE!") if d.free else t("윷 던지기","TOSS!")
		if not game.affordable():txt=t("윷 충전","Refill")
		var cta=action(lower,txt,155,by+17,410,125,roll,"orange" if game.affordable() else "green",51,1 if game.affordable() else 33)
		cta.set_meta("base",cta.position.y)
		toss_control=cta
		var info=t("무료 던지기 %d회","%d free throws")%d.free if d.free else t("윷 %d개 사용   ·   보상 ×%d","Cost %d   •   Rewards ×%d")%[d.rate,d.rate]
		if d.free==1:info=t("무료 던지기 1회","One free throw")
		if not game.affordable():info=t("윷이 부족해요  ·  광고 보고 +5","Need throws?  Watch an ad for +5")
		if d.spirit_ticket and d.beasts.has(0) and not pilot.active:
			var pick=group(lower,92,by+146,536,47)
			label(pick,t("신수 1마리 무료 선택","Pick a free spirit")+"   ›",10,0,516,45,30,PALE,BLUE,5)
			hit(pick,0,-1,536,50,collection,pick)
		else:label(lower,info,55,by+149,610,38,26,"ffffff",BLUE,5)
		side_btn(19,by+19,16,t("원정","Visit"),history)
		if d.passes>0:badge(lower,104,by+19,36,str(mini(99,d.passes)))
		side_btn(580,by+19,VILLAGE_ICON[d.country],t("상권","Estates"),estate)
	else:
		var head=game.text(game.CAST[d.pending])
		var steps="−1" if d.pending==0 else "+%d"%d.pending
		if d.turn_rate>1:steps+="    ×"+str(d.turn_rate)
		panel(lower,83,by-51,554,63,"123058eb",32,"ffe187",4,4)
		var instruction=t("이동","Move") if d.team.size()==1 else t("움직일 말을 골라요","Choose a runner")
		label(lower,head+"  "+steps+"    "+instruction,87,by-49,546,57,32,"fff4be",BLUE,4)
		for i in d.team.size():runner_card(lower,i,by+23)
	for i in table.active:
		var piece=table.pieces[i]
		var point=table.screen(piece.position+Vector3.UP*0.94*piece.scale.y)
		var radius=clampf(piece.scale.y*57,23,51)
		var g=game.group(i)
		if g.size()>1:
			badge(choice_layer,point.x-69,point.y+4,46,"×%d"%game.multiplier(g.size()),"238755")
		if d.pending==-1:
			hit(choice_layer,point.x-radius,point.y-radius,radius*2,radius*2,chatter.pat.bind(i,point),null,false)
		elif game.options(i).size()>0:
			panel(choice_layer,point.x-radius,point.y-radius,2*radius,2*radius,"fffed50f",radius,PALE,4)
			hit(choice_layer,point.x-radius,point.y-radius,radius*2,radius*2,choose.bind(i))

func runner_card(parent,i,y,tutorial=false):
	var id=d.team[i]
	var num=d.team.size()
	var width=[0,388,266,215,165][num]
	var box=group(parent,360-(num*(width+10)-10)*0.5+i*(width+10),y,width,151)
	box.name="Runner"+str(i)
	var valid=not game.options(i).is_empty()
	var color=game.COATS[i]
	panel(box,0,2,width,149,"182451",29,"fff4b2" if valid else "7e8295",4,5)
	var solo=num==1
	panel(box,6,7,141 if solo else width-12,137 if solo else 91,color,23)
	icon(box,portrait(id),8 if solo else width*0.5-48,8 if solo else -5,137 if solo else 104)
	var caption=t("업힘","Stacked") if game.group(i)[0]!=i else t("대기","Home")
	var title=game.text(game.BEASTS[id])
	if valid:
		var end=game.route(i,false).steps.back()
		if not tutorial:
			shine_target(i,end)
			if game.options(i).size()==2:shine_target(i,game.route(i,true).steps.back())
		caption=title
		if game.options(i).size()==2:caption=t("길 선택","Fork")
		elif end in d.foes:caption=t("잡기!","Catch!")
		elif end==0:caption=t("출발칸","Home") if d.pending==0 else t("완주!","Finish!")
		elif d.slots.has(end):caption=t("업기!","Stack!")
		elif game.is_toll(end):
			icon(box,Track.TOLL_ICON,104 if solo else width-54,100 if solo else 55,49)
			caption=loss_text(game.toll_cost())
		else:
			icon(box,Track.mark(end,d.stage),104 if solo else width-50,103 if solo else 65,43)
			if solo:caption=t("이동","Move")+"  "+("−1" if d.pending==0 else "+%d"%d.pending)
		if not tutorial:hit(box,0,0,width,151,choose.bind(i),box)
	else:box.modulate=Color(0.59,0.61,0.69)
	if solo:
		label(box,title,153,10,width-163,61,35,CREAM,INK,3)
		label(box,caption,153,68,width-163,68,40,PALE,INK,3)
	else:
		label(box,caption,4,98,width-8,48,29,CREAM if valid else "b4abd1",INK,3)
	if solo or num==2:
		panel(box,8,10,62,33,BLUE,16)
		label(box,"Lv.%d"%d.beasts[id],8,10,62,33,21,CREAM)
	else:
		panel(box,6,8,38,35,BLUE,17,"fff7ce",2)
		label(box,str(d.beasts[id]),6,8,38,35,21,CREAM)
	return box

func side_btn(x,y,id,txt,fn):
	var b=group(lower,x,y,121,134)
	panel(b,10,4,102,102,"123762e8",51,"ffe08c",4,4)
	icon(b,id,9,-3,105)
	label(b,txt,0,91,121,43,27,"fff4df",BLUE,5)
	hit(b,0,0,121,135,fn,b)

func roll():
	if busy or modal!="" or d.pending!=-1:return
	if not game.toss(pilot.reserve if pilot.active else 0):
		if not check_extra():
			if pilot.active:pilot.finish()
			else:market.shortage()
		return
	busy=true
	hud_energy.text=balance_text()
	var blocker=shade()
	var impact=place(blocker,ThrowImpact.new(),360,H*0.47,0,0)
	var sticks=display_view(blocker,cast_view,H*0.47-360)
	cast_view.quick_cast=pilot.active
	cast_view.cast(d.mask)
	await delay(0.325)
	sfx("cast",1.06,1)
	await delay(0.405)
	reveal_throw(blocker,impact,sticks,d.pending)
	await delay(0.695)
	cast_view.finish_throw()
	clear(pop)
	busy=false
	controls()
	if d.intro==game.Intro.MOVE:welcome.resume()

func reveal_throw(blocker,impact,sticks,result):
	var bonus=result>=4
	var pace=0.43 if d.fast or pilot.active else 1.0
	var pitch=[0.81,0.98,1.07,1.16,1.06,0.9][result]
	sfx("yut_bonus" if bonus else "yut_hit",pitch,-1 if bonus else -3)
	impact.play(result,pace,icons[13])
	var landing=sticks.create_tween()
	var y=sticks.position.y
	landing.tween_property(sticks,"position:y",y+(12 if bonus else 6),0.045*pace)
	landing.tween_property(sticks,"position:y",y,0.19*pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var text=game.text(game.CAST[result])+"!   "+("−1" if result==0 else "+%d"%result)
	var n=label(blocker,text,35,H*0.47+152,650,138,99 if bonus else 93,impact.tint,INK,14)
	n.pivot_offset=n.size*0.5
	n.scale=Vector2(0.62,0.5)
	var pop_in=n.create_tween()
	pop_in.tween_property(n,"scale",Vector2(1.09,1.15),0.095*pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop_in.tween_property(n,"scale",Vector2.ONE,0.16*pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if bonus:
		sfx("win",1.32,-9)
		var extra=label(blocker,t("한 번 더!","Extra throw!"),100,H*0.47+284,520,80,45,"ffffff",INK)
		enter(extra,0.24*pace)
	else:
		impact.create_tween().tween_interval(0.075*pace).finished.connect(sfx.bind("coin",1.05+0.09*result,-15))

func delay(s):
	return get_tree().create_timer(s*(0.43 if d.fast or pilot.active else 1.0)).timeout

func choose(i):
	if busy or modal!="" or game.options(i).is_empty():return
	if game.options(i).size()==1:
		move_hero(i,false)
		return
	var p=dialog("fork",t("어느 길로 갈까?","Pick your path"),553)
	var pos=d.slots[i]
	for j in 2:
		var to=game.route(i,j==1).steps.back()
		var sub=t("바깥길","Outer road") if j==0 else t("지름길","Shortcut")
		if pos==22:sub=t("왼쪽 아래","Lower left") if j==0 else t("집으로","To home")
		var key=6 if to in d.foes else Track.mark(to,d.stage)
		if to in d.slots and to!=0:key=portrait(d.team[d.slots.find(to)])
		icon(p,key,103+j*285,162,120)
		if game.is_toll(to):
			label(p,loss_text(game.toll_cost()),43+j*285,258,255,48,34,"fff5dc","ae183b",7)
		action(p,sub,42+j*284,311,257,106,move_hero.bind(i,j==1),"blue" if j==0 else "green",35)
	label(p,t("도착할 칸의 보상을 확인하세요","See what awaits at the destination"),22,445,577,55,25,BLUE)

func loss_text(amount):
	return ("−" if amount>0 else "")+countstr(amount)+t("냥"," coins")

func shine_target(i,end):
	var dest=table.screen(Track.spot(end)+Vector3.UP*0.493)
	var r=48 if end<20 else 43
	var toll=game.is_toll(end)
	var halo=panel(choice_layer,dest.x-r,dest.y-r,r*2,r*2,"ff283423" if toll else "ffffff06",18 if end<20 else r,"ff3150" if toll else "fff996",5)
	var loop=halo.create_tween().set_loops()
	loop.tween_property(halo,"modulate:a",0.3,0.55)
	loop.tween_property(halo,"modulate:a",1.0,0.55)
	var color=game.COATS[i]
	var offset=Vector2(-r*0.55,-r*0.74)
	panel(choice_layer,dest.x+offset.x-11,dest.y+offset.y-11,22,22,color,11,"ffffff",3)

func move_hero(i,shortcut):
	if busy:return
	dismiss()
	var r=game.move(i,shortcut)
	if r.is_empty():return
	busy=true
	shade(0)
	clear(lower)
	clear(choice_layer)
	table.flying=i
	var piece=table.pieces[i]
	if piece.scale.x<0.8:piece.create_tween().tween_property(piece,"scale",Vector3.ONE*0.895,0.12)
	var pitch=1.0
	for pos in r.path:
		var loc=Track.spot(pos)+Vector3.UP*0.451
		sfx("hop",pitch,-3)
		pitch+=0.105
		var anim=create_tween()
		anim.tween_method(table.leap.bind(piece,piece.position,loc),0.0,1.0,0.113 if d.fast or pilot.active else 0.219)
		await anim.finished
		table.marks[pos].visible=false
	table.flying=-1
	table.sync()
	if not d.fast and not pilot.active:
		var bump=table.create_tween()
		bump.tween_property(table.lens,"size",10.61 if r.rival!=-1 or r.joined else 10.8,0.09)
		bump.tween_property(table.lens,"size",10.92,0.343).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var impact=table.screen(piece.position)+Vector2(0,table_y)
	if r.toll:
		sfx("hop",0.57,-3)
		toast(t("통행료","Toll")+"   "+loss_text(-r.coins),Track.TOLL_ICON,table_y+290)
		var drop=icon(fx,Track.TOLL_ICON,impact.x-43,impact.y-120,86)
		var fall=drop.create_tween().set_parallel()
		var seconds=0.25 if d.fast or pilot.active else 0.58
		fall.tween_property(drop,"position:y",impact.y+40,seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(drop,"modulate:a",0.0,seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.chain().tween_callback(drop.queue_free)
	else:show_move_reward(impact,r)
	await delay(1.54 if r.lap else 0.67)
	busy=false
	dismiss()
	hud_cash.text=countstr(d.coins)
	hud_energy.text=balance_text()
	if r.guard or r.awards.any(func(item):return item.kind=="guards"):
		play()
	else:
		draw_gauge()
		nav()
		controls()
		check_extra()

func show_move_reward(impact,r):
	burst(impact,13 if r.rival!=-1 else 0,22 if r.rival!=-1 else 11)
	sfx("win" if r.lap or r.joined or r.rival!=-1 else "coin",1.15,-4)
	fly_gold(impact)
	var msg="+"+countstr(r.coins)
	if r.lap:
		fly_blooms(impact,r.petals)
		sanctuary.celebrate(r)
		return
	elif r.guard:msg=t("해태 +1   ","Guard +1   ")+msg
	elif r.joined:msg=t("업기!  ","Stack!  ")+msg
	elif r.rival!=-1:msg=t("잡았다!  ","Caught!  ")+msg
	elif r.deed==1:msg=t("새 땅!  ","New lot!  ")+msg
	elif r.deed==2:msg=t("상권 완성!  ","Color set!  ")+msg
	elif r.deed==3:msg=t("임대 수익!  ","Rent!  ")+msg
	if r.rival!=-1 and d.raid<0:msg+=t("   ·   별 +1","   •   Star +1")
	if r.extra>0:msg+=t("    윷 +","    Throws +")+str(r.extra)
	if r.mult*d.turn_rate>1:msg=t("배율 ×","Rate ×")+str(r.mult*d.turn_rate)+"   "+msg
	toast(msg,0,table_y+290)

func fly_blooms(point,amount):
	var token=group(fx,point.x-90,point.y-100,134,70)
	icon(token,3,0,0,70)
	label(token,"+%d"%amount,65,0,69,70,38,"fff7f5","92244c",7)
	var pace=0.43 if d.fast or pilot.active else 1.0
	var tw=token.create_tween()
	tw.tween_property(token,"position",Vector2(295,table_y+135),0.28*pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(token,"position",meter_widget.position+Vector2(1,7),0.36*pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(token.queue_free)

func fly_gold(point):
	for j in 8:
		var n=icon(fx,0,point.x-20+randf_range(-50,50),point.y-20+randf_range(-60,60),49)
		var tw=n.create_tween()
		tw.tween_interval(j*0.037)
		tw.tween_property(n,"position",Vector2(134,top+37),0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(n.queue_free)

func check_extra():
	if section=="board" and not game.demo and d.intro!=game.Intro.DONE:
		welcome.resume()
		return true
	if (d.parade or not d.notice.is_empty()) and is_instance_valid(current_toast):current_toast.queue_free()
	if d.parade:parade()
	elif d.raid>=0:raid()
	elif not d.notice.is_empty():guard_notice()
	elif d.puzzle.size()>0:puzzle()
	else:return false
	return true


func shade(opacity=0.71):
	chatter.reset()
	refresh_tabs()
	clear(pop)
	var p=group(pop,0,0,720,H)
	if opacity>0.5 and is_instance_valid(table):
		# Keep one complete frame behind the popup, even if it opened on a new board.
		table.render_target_update_mode=SubViewport.UPDATE_ONCE
		p.tree_exiting.connect(table.set_update_mode.bind(SubViewport.UPDATE_ALWAYS),CONNECT_ONE_SHOT)
	var bg=place(p,ColorRect.new(),-800,-350,2320,H+700)
	bg.color=Color(0.03,0.068,0.178,opacity)
	bg.mouse_filter=Control.MOUSE_FILTER_STOP
	return p

func dismiss():
	if puzzle_lock:return
	modal=""
	clear(pop)
	refresh_tabs()

func dialog(id,heading,height,closable=true):
	modal=id
	var mask=shade()
	var p=group(mask,48,(H-height)/2,624,height)
	panel(p,0,7,624,height,"56213d",41,"",0,14)
	panel(p,0,0,624,height,"ed9834",42,"ffdb79",5)
	panel(p,9,8,606,height-17,"fff3d3",36,"fffbdc",6)
	panel(p,11,10,602,114,"0b5872",33,"ffce53",4)
	panel(p,15,14,594,54,"ffffff16",30)
	label(p,heading,32,19,560,92,43,"ffefac","10234c",7)
	if closable:action(p,"X",550,-21,86,83,dismiss,"red",38)
	enter(p)
	return p



# Village, journey and quest pages
var lot_layer
var income_label
var lot_tags=[]
var village_list
var list_y
var visited_city=-1
var town_levels=[]

func village(completed_city=-1):
	if completed_city!=-1 and completed_city not in range(d.country*Region.PER,game.lvl()):return
	reset_page("town")
	visited_city=completed_city
	var city=game.lvl() if visited_city<0 else visited_city
	town_levels=d.build if visited_city<0 else [5,5,5,5,5]
	paint("landscape",city)
	nav()
	var slack=H-1280-top-foot
	table_y=top+45+slack*0.56
	table=mount(world,table_y)
	table.village(game,city,town_levels)
	topbar()
	label(world,"%02d  ·  %s"%[city%Region.PER+1,game.destination(city)],85,top+109,550,59,35,"ffffff",BLUE,6)
	lot_layer=group(world,0,table_y,720,720)
	list_y=tab_top-488
	village_list=group(world,0,list_y,720,488)
	build_list()
	if visited_city<0 and game.progress()==25 and not d.finished:complete()

func build_list():
	clear(village_list)
	clear(lot_layer)
	lot_tags.clear()
	var sheet=panel(village_list,22,0,676,476,"fff2cf",35,"ffc44f",6,8)
	panel(sheet,6,6,664,86,"154168",28)
	var built=game.progress() if visited_city<0 else 25
	meter(sheet,38,29,273,44,built/25.0,"%d / 25"%built,"26cd83")
	icon(sheet,VILLAGE_ICON[d.country],4,9,75)
	var inc=group(sheet,331,9,327,77)
	panel(inc,2,5,317,65,"0b294b",32,"5193a9",2)
	if visited_city>=0:
		icon(inc,5,12,9,56)
		label(inc,t("세계 지도","World map"),71,6,231,64,29,PALE)
		hit(inc,0,0,327,79,atlas,inc)
	else:
		icon(inc,0,12,9,56)
		income_label=label(inc,t("수익 받기","Collect")+"  +"+countstr(game.income()),71,6,231,64,27,PALE)
		hit(inc,0,0,327,79,collect_gold,inc)
	for i in 5:
		var level=town_levels[i]
		var value=game.cost(i) if level<5 else 0
		var y=96+i*75
		if i%2==0:panel(sheet,15,y+1,646,74,"f6dfb4",20)
		label(sheet,game.text(Region.BUILDINGS[table.city][i]),25,y+5,155,66,32,INK,"",0,0)
		for j in 5:
			var sp=icon(sheet,13,185+j*40,y+18,41)
			if j>=level:sp.modulate=Color("8a5d4a56")
		var cb=upgrade.bind(i)
		if level==5:
			label(sheet,t("완성!","MAX"),414,y+2,217,69,32,"0b886b")
		else:
			action(sheet,countstr(value),406,y+2,246,70,cb,"green" if d.coins>=value else "gray",33,0)
		var tag=group(lot_layer,0,0,62,62)
		var symbol="+" if level==0 else str(level)
		panel(tag,0,1,62,62,"109555" if d.coins>=value and level<5 else BLUE,31,"ffedb1",4,5)
		label(tag,symbol,0,-2,62,62,37,"ffffff",BLUE,4)
		if level<5:hit(tag,-10,-8,82,81,cb,tag)
		lot_tags.append(tag)
	position_tags()

func position_tags():
	for i in lot_tags.size():
		var p=table.lot_point(i)
		var adjust=Vector2.ZERO
		if town_levels[i] and i in [2,3]:
			adjust=Vector2(-44 if i==2 else 44,-33)
			if Region.TERRAIN[table.city] in [1,3] and i==3:adjust=Vector2(-57,-28)
		lot_tags[i].position=p-Vector2(31,39 if town_levels[i]==0 else 0)+adjust

func upgrade(i):
	if modal!="" or busy or visited_city>=0:return
	if not game.buy(i):
		toast(t("윷판에서 엽전을 더 모아요!","Toss to earn more coins!"),0)
		return
	table.upgrade(i)
	var p=table.lot_point(i)+Vector2(0,table_y-42)
	burst(p,13,20)
	sfx("cast",0.85,1)
	sfx("coin",1.06+0.13*d.build[i])
	hud_cash.text=countstr(d.coins)
	build_list()
	if game.progress()==25 and not d.finished:complete()

func collect_gold():
	if visited_city>=0:return
	var coins=game.collect()
	if coins==0:
		toast(t("건물 레벨마다 분당 1냥 · 최대 8시간","1 coin per level each minute, up to 8h"),0)
		return
	sfx("coin")
	hud_cash.text=countstr(d.coins)
	fly_gold(Vector2(525,list_y))
	build_list()

func complete():
	var last=d.stage==Region.PER-1
	var p=dialog("complete",t("일주 성공!","Tour complete!") if last else t("마을 완성!","Village complete!"),730,false)
	postcard(p,game.lvl(),d.build,144,262)
	label(p,game.destination(game.lvl()),26,411,572,66,39,INK)
	var note=game.text(Region.COUNTRIES[d.country])+t("  ·  여덟 마을 완성!","  •  All 8 villages complete!")
	if not last:note=t("다음 여행지  ·  ","Next stop  •  ")+game.text(game.CITIES[game.lvl()+1])
	label(p,note,26,484,572,64,31,BLUE)
	action(p,t("세계 지도","World map") if last else t("여행 떠나기","Set off!"),104,580,416,102,travel,"green",42,5)
	burst(Vector2(360,H/2-64),13,40)
	sfx("win")

func travel():
	if game.travel():
		if d.finished:
			atlas()
			sanctuary.homecoming()
		else:board()
		toast(t("윷 +1   ·   신수 별 +3   ·   해태 충전!","+1 throw   •   +3 stars   •   Guards full!"),VILLAGE_ICON[d.country])
		burst(Vector2(360,H*0.5),3,27)

func destination_tab(i,fly=false):
	if busy:return
	if i==d.country:
		dismiss()
		return
	if not game.switch_country(i):
		toast(t("진행 중인 턴을 먼저 마쳐 주세요","Finish this turn before changing countries"),1)
		return
	if fly:
		await country_flight()
		return
	start_music()
	atlas()
	sfx("spark",1.05+i*0.08,-6)

func country_flight():
	dismiss()
	busy=true
	# Keep the transition above the page layers that atlas() replaces.
	var origin=-root_ui.position/root_ui.scale
	var extent=get_viewport_rect().size/root_ui.scale
	var flight=place(root_ui,Flight.new(),origin.x,origin.y,extent.x,extent.y)
	flight.setup()
	var duration=1.65 if d.fast else 2.2
	if fade_music and fade_music.is_valid():fade_music.kill()
	if music.playing:
		fade_music=create_tween()
		fade_music.tween_property(music,"volume_db",-50.0,duration*Flight.COVERED).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	sfx("flight",2.2/duration,-6)
	var trip=flight.create_tween()
	trip.tween_property(flight,"progress",Flight.COVERED,duration*Flight.COVERED)
	trip.tween_callback(func():
		music.stop()
		atlas()
		busy=true)
	trip.tween_property(flight,"progress",Flight.REVEAL,duration*(Flight.REVEAL-Flight.COVERED))
	trip.tween_callback(start_music.bind(false,duration*(1.0-Flight.REVEAL)))
	trip.tween_property(flight,"progress",1.0,duration*(1.0-Flight.REVEAL))
	await trip.finished
	flight.queue_free()
	busy=false

var country_menu

func flag(p,c,x,y,w):
	var h=w*0.75
	panel(p,x-3,y-3,w+6,h+6,"fff9dd",6,"edb34e",2,2)
	var rect=place(p,TextureRect.new(),x,y,w,h)
	rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rect.texture=load("res://art/flags/"+Locale.REGIONS[c].to_lower()+".svg")
	rect.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func capital_mark(p,x,y,w=46):
	var crown=place(p,TextureRect.new(),x,y,w,w*5.0/6.0)
	crown.name="Capital"
	crown.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	crown.texture=preload("res://art/capital.svg")
	crown.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	crown.accessibility_name=t("수도","Capital")

func nation_button(p,expanded):
	var q=group(p,23,top+128,674,92)
	panel(q,0,0,674,90,"113856",37,GOLD,5,6)
	panel(q,7,6,659,40,"ffffff13",26)
	icon(q,VILLAGE_ICON[d.country],23,-7,97)
	flag(q,d.country,138,21,64)
	label(q,game.text(Region.COUNTRIES[d.country]),220,0,357,89,41,PALE,BLUE,4,0)
	for side in [-1,1]:
		var stroke=panel(q,606+side*9,40,31,9,PALE,4)
		stroke.pivot_offset=Vector2(15,4)
		stroke.rotation=side*(0.69 if expanded else -0.69)
	hit(q,0,0,674,92,dismiss if expanded else open_countries,q)

func open_countries():
	modal="countries"
	var overlay=shade(0.48)
	hit(overlay,0,0,720,H,dismiss)
	nation_button(overlay,true)
	country_menu=group(overlay,22,top+236,676,797)
	panel(country_menu,0,0,676,793,"103555",37,"ffdc75",5,9)
	var first=d.starter_country if d.starter_country>=0 else d.country
	var order=range(Region.COUNTRIES.size())
	order.erase(first)
	order.push_front(first)
	for pos in order.size():
		var i=order[pos]
		var chosen=i==d.country
		var done=d.finished if chosen else d.journeys.get(i,{}).get("finished",false)
		var q=group(country_menu,17+216*(pos%3),18+191*(pos/3),209,182)
		q.set_meta("country",i)
		panel(q,0,0,209,181,"048e89" if chosen else "fff1cf",26,GOLD if chosen else "ffca61",5 if chosen else 3,4)
		panel(q,6,6,197,85,"ffffff23" if chosen else "fff9e8",20)
		icon(q,VILLAGE_ICON[i],54,1,101)
		flag(q,i,14,17,44)
		label(q,game.text(Region.COUNTRIES[i]),7,93,195,42,29,PALE if chosen else BLUE)
		var n=game.completed_count(i)
		panel(q,44,136,121,37,"064e62" if chosen else "eed5a4",19)
		icon(q,13,50,136,36)
		label(q,"%d / %d"%[n,Region.PER],88,132,69,44,26,"ffffff" if chosen else BLUE)
		if done:icon(q,13,157,6,43)
		elif chosen:icon(q,portrait(d.companion),154,4,48)
		hit(q,0,0,209,181,destination_tab.bind(i,true),q)
	country_menu.pivot_offset=Vector2(338,0)
	country_menu.scale.y=0.12
	country_menu.create_tween().tween_property(country_menu,"scale:y",1.0,0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func atlas():
	reset_page("map")
	paint("landscape")
	nav()
	topbar()
	nation_button(world,false)
	var y=top+241
	var step=(tab_top-y-95)/4
	for k in Region.PER:
		var i=d.country*Region.PER+k
		var here=game.lvl()==i
		var done=k<d.stage or d.finished
		var cell=group(world,23+(k%2)*344,y+(k/2)*step,330,step-11)
		panel(cell,0,0,330,step-11,"046d73" if here else "0f2b53",27,GOLD if here else "ffefaf",6 if here else 4,5)
		var thumb=place(cell,TextureRect.new(),11,12,308,step-80)
		thumb.texture=scenery(i)
		thumb.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		if k>d.stage:thumb.modulate=Color("e7eaff")
		badge(cell,13,13,52,str(k+1),"ed5549" if here else "0c4966")
		if Region.is_capital(i):capital_mark(cell,263,19)
		label(cell,game.destination(i),10,step-70,310,54,27,PALE if here else "ffffff",BLUE,4)
		if done or here:icon(cell,13 if done else portrait(d.companion),241,step-147,77)
		hit(cell,0,0,330,step-11,preview.bind(i),cell)
	var note=t("건물 5채를 완성하면 다음 지역이 열려요","Finish five buildings to unlock the next stop.")
	if d.finished:note=t("일주 완료!  ·  다른 나라로 떠나 보세요","Tour complete!  •  Explore another country")
	panel(world,27,tab_top-86,666,65,"14345bea",31,PALE,3)
	panel(world,36,tab_top-78,209,49,"087a78",23,"45d9ce",2)
	label(world,t("윷판 수입 %d%%","Board pay %d%%")%Region.BOARD_PAY[d.stage],43,tab_top-80,196,53,25,PALE,BLUE,3)
	label(world,note,253,tab_top-86,419,65,24,CREAM,BLUE,4)

func preview(i):
	if i<game.lvl():
		village(i)
		return
	if i==game.lvl():
		village()
		return
	var p=dialog("preview",game.destination(i),930)
	postcard(p,i,[5,5,5,5,5],141,414)
	if Region.is_capital(i):capital_mark(p,520,154,54)
	var names=[]
	for pair in Region.BUILDINGS[i]:names.append(game.text(pair))
	label(p,"   ·   ".join(names.slice(0,3))+"\n"+"   ·   ".join(names.slice(3)),23,561,578,87,29,INK)
	label(p,t("총 건설비  %s냥","Construction  •  %s coins")%countstr(game.city_cost(i%Region.PER)),21,652,336,56,30,JADE)
	panel(p,365,653,236,53,BLUE,26,GOLD,3)
	label(p,t("윷판 수입 %d%%","Board pay %d%%")%Region.BOARD_PAY[i%Region.PER],371,652,224,55,25,CREAM)
	label(p,t("이전 도시를 완성하면 열려요","Complete the previous city to unlock"),16,709,592,63,28,BLUE)
	action(p,t("내 마을로","My village"),122,795,380,88,show_page.bind("town"),"green")

func journal():
	reset_page("quests")
	paint("landscape")
	nav()
	topbar()
	bar_title(t("오늘의 임무","Daily quests"))
	var h=tab_top-top-296
	var sheet=panel(world,29,top+245,662,h,"fff2d2",42,"ffd275",6,9)
	panel(sheet,15,14,632,149,"692f68",32,"ffd779",4)
	icon(sheet,2,19,21,127)
	label(sheet,t("출석 선물","Daily gift"),145,24,272,55,36,"ffed99",INK,4,0)
	label(sheet,"+"+countstr(game.daily_reward())+t("냥   ·   윷 +3","   •   +3 throws"),145,81,269,51,24,CREAM,"",0,0)
	action(sheet,t("받음","Done") if d.gift else t("열기","Open"),435,47,189,82,daily,"gray" if d.gift else "orange",33)
	var tasks=[t("윷 던지기","Toss the sticks"),t("마을 건설","Build in town"),t("상단 잡기","Catch a rival"),t("말 업기","Stack runners"),t("한 바퀴 완주","Finish a lap")]
	var step=(h-196)/5.0
	for i in 5:
		var y=182+i*step
		if i%2==0:panel(sheet,15,y,632,step-4,"f7dfb2",24)
		icon(sheet,[1,7,6,portrait(d.team.back()),4][i],29,y+step/2-45,91)
		label(sheet,tasks[i],131,y+step/2-52,267,49,31,INK,"",0,0)
		var goal=game.GOALS[i]
		meter(sheet,130,y+step/2+4,248,36,float(d.quests[i])/goal,"%d / %d"%[min(d.quests[i],goal),goal])
		var can=d.quests[i]>=goal and not d.claimed[i]
		if d.claimed[i]:label(sheet,t("수령 완료","Claimed"),418,y+step/2-29,192,54,29,"128670")
		else:action(sheet,countstr(game.mission_reward(i)),413,y+step/2-41,215,81,claim.bind(i),"green" if can else "gray",30,0)

func claim(i):
	if game.claim(i):
		journal()
		sfx("spark")
		burst(Vector2(425,H*0.49))
		toast("+"+countstr(game.mission_reward(i))+t("냥"," coins"),0)
	else:toast(t("먼저 임무를 완료하세요","Finish this quest first"),15)

func daily():
	var p=dialog("daily",t("오늘의 선물","Daily gift"),641)
	icon(p,2,184,135,256)
	label(p,"+"+countstr(game.daily_reward())+t("냥   윷 +3   해태 +1"," coins   +3 throws   +1 guard"),22,394,580,60,33,INK)
	if d.gift:
		label(p,t("내일 또 만나요!","Come back tomorrow!"),45,483,534,100,39,JADE)
	else:action(p,t("선물 받기","Collect!"),110,488,404,102,claim_gift,"green",41)

func claim_gift():
	if game.gift():
		show_page(section)
		sfx("win",1.25,-5)
		burst(Vector2(360,H*0.5),0,26)
		toast(t("선물 받았어요!   윷 +3","Gift collected!   +3 throws"),2)


# Rewards, local visitors and a pocket memory puzzle
func raid():
	if is_instance_valid(current_toast):current_toast.queue_free()
	if d.encounter.mode=="raid":
		if d.encounter.has("jars"):jars()
		elif d.encounter.get("round","vault")=="vault":vault()
		else:festival.show_round()
		return
	if d.encounter.mode=="inspect":
		if d.encounter.get("target",-1)>=0:reels()
		else:checkpoint()
		return
	visit.open()

func mission(i):
	if busy or not game.mission(["raid","inspect"][i]):return
	await visit.depart(i)

func jars():
	jar_nodes.clear()
	var e=d.encounter
	var p=dialog("raid",t("도깨비 약탈","Goblin raid"),924,false)
	panel(p,24,145,576,708,"402456",32,"ba73dd",4)
	grad(p,33,231,558,477,"652c8100","773893")
	icon(p,16,53,144,172)
	label(p,game.rival_title(),219,171,347,63,37,PALE,INK,4)
	label(p,t("남은 기회   %d / 2","Picks left    %d / 2")%(2-e.opened.size()),211,239,357,55,30,CREAM)
	for i in 5:
		var x=42+(i%3)*182 if i<3 else 133+(i-3)*182
		var y=340 if i<3 else 558
		var jar=group(p,x,y,176,195)
		jar_nodes.append(jar)
		var clue=i in e.get("clues",[])
		panel(jar,16,147,144,30,"ffd038" if clue else "211335a0",18)
		if i in e.opened:
			icon(jar,0,10,5,157)
			label(jar,"+"+str(e.jars[i]),0,148,176,60,38,PALE,INK,6)
		else:
			var n=icon(jar,24,4,0,168)
			bob(n,i)
			if clue:icon(jar,13,122,-4,58)
			hit(jar,0,-9,176,197,smash.bind(i,jar),jar)
	var hint=t("한 곳에 500냥! 첫 선택 후 단서가 나와요","One holds 500 coins. Pick once for a clue!")
	if e.opened.size():hint=t("남은 최고 보상은 별이 붙은 두 곳 중 하나!","A starred jar holds the best remaining loot!")
	label(p,hint,30,776,564,63,26,PALE)
	label(p,t("내 도시 단계가 높을수록 보상이 커져요","Rewards grow with your city"),32,859,560,45,23,INK)

func bob(n,i):
	var y=n.position.y
	var tw=n.create_tween().set_loops()
	tw.tween_interval(i*0.052)
	tw.tween_property(n,"position:y",y-9,0.52).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n,"position:y",y,0.52).set_trans(Tween.TRANS_SINE)

func smash(i,jar):
	if busy:return
	var value=d.encounter.jars[i]
	var r=game.open_jar(i)
	if r.is_empty():return
	busy=true
	clear(jar)
	icon(jar,0,13,5,150)
	label(jar,"+"+str(value),0,148,176,60,38,PALE,INK,6)
	sfx("cast",1.37,0)
	sfx("coin",1.28)
	burst(jar.global_position/root_ui.scale.x-root_ui.position/root_ui.scale.x+Vector2(88,84),0,12)
	await delay(0.58)
	busy=false
	if r.first:jars()
	else:visit_result(r)

func checkpoint():
	var p=dialog("raid",t("암행어사 출두!","Royal inspection"),994,false)
	icon(p,17,29,132,154)
	label(p,game.rival_title(),184,150,412,53,32,BLUE)
	label(p,t("조사할 건물 하나를 고르세요","Choose a site to inspect"),185,209,411,56,27,INK)
	var v=postcard(p,d.npc.city,d.npc.build,282,433,false)
	inspect_view=v
	for i in 5:
		var spot=v.lot_point(i)*0.785+Vector2(29,232)
		spot.x=clampf(spot.x,91,533)
		spot.y=clampf(spot.y,364,645)
		var b=group(p,spot.x-49,spot.y-59,98,88)
		var protected_=d.encounter.hint==i
		panel(b,2,27,94,57,"1e7795" if protected_ else "dd4536",27,"fff5bf",4,4)
		if protected_:icon(b,18,15,-25,68)
		else:icon(b,13,29,-4,42)
		label(b,str(d.npc.build[i]),7,26,84,56,32,"ffffff",INK,4)
		hit(b,-13,-28,124,116,choose_target.bind(i),b)
	panel(p,31,735,562,142,"f4ddb0",24)
	icon(p,18,43,749,109)
	label(p,t("해태 두 마리 중 한 마리만 보여요.\n숫자가 클수록 성공 보상이 커요!","Two guards, only one is visible.\nHigher level, bigger payout!"),166,743,406,123,26,BLUE)
	label(p,t("성공하면 상대 건물 1단계 하락","Success lowers the site by one level"),25,891,574,65,27,INK)

const PRIZES=[0,39,38]
const SYMBOLS=[40,39,42]
var doors=[]
var meters=[]
var strips=[]
var spin_button

func vault():
	var e=d.encounter
	doors.clear()
	meters.clear()
	var p=dialog("raid",t("도깨비의 보물 금고","Goblin vault"),1050,false)
	panel(p,24,137,576,875,"10284d",33,"efac3b",6,6)
	grad(p,30,174,564,192,"10284d","176789")
	grad(p,30,366,564,580,"176789","10284d")
	icon(p,16,34,139,146)
	label(p,game.rival_title(),176,153,387,54,35,PALE,BLUE,5)
	label(p,t("같은 보물 3개를 모아요!","Find three of a kind!"),178,208,385,54,29,"ffffff",BLUE,4)
	for k in 3:
		var prize=2-k
		var row=group(p,55,285+k*75,514,69)
		panel(row,0,0,514,69,"073762",25,"67e8e1",2)
		for j in 3:
			var n=icon(row,PRIZES[prize],12+68*j,3,63)
			meters.push_front(n)
		label(row,"+"+countstr(game.payout(game.LOOT[prize])),237,0,259,67,39,PALE,INK,5)
	for i in 12:
		var door=group(p,49+i%4*133,529+i/4*149,126,139)
		door.pivot_offset=door.size/2
		doors.append(door)
		if i in e.opened:show_loot(door,e.vault[i])
		else:
			panel(door,3,5,120,131,"164768",24,"82e6d9",3,4)
			icon(door,37,2,8,122)
			hit(door,0,0,126,139,pick_safe.bind(i),door)
	update_vault(e)

func update_vault(e):
	var counts=[0,0,0]
	for k in e.opened:counts[e.vault[k]]+=1
	for k in 3:
		for j in 3:meters[k*3+2-j].modulate=Color.WHITE if j<counts[k] else Color("7586a880")

func show_loot(door,prize):
	clear(door)
	panel(door,3,5,120,131,"071c40",24,"52bbca",4,4)
	panel(door,9,12,108,112,"195481",19)
	icon(door,PRIZES[prize],8,12,110)

func pick_safe(i):
	if busy:return
	var e=d.encounter
	var r=game.open_safe(i)
	if r.is_empty():return
	busy=true
	var door=doors[i]
	var tw=door.create_tween()
	tw.tween_property(door,"scale:x",0.02,0.10)
	await tw.finished
	show_loot(door,r.detail)
	update_vault(e)
	sfx("coin",1.02+e.opened.size()*0.07)
	door.create_tween().tween_property(door,"scale:x",1.0,0.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	burst(Vector2(160+i%4*133,H/2+71+i/4*149),PRIZES[r.detail],9)
	await delay(0.32)
	if not r.first:
		for j in e.opened:
			if e.vault[j]==r.detail:
				doors[j].create_tween().tween_property(doors[j],"scale",Vector2.ONE*1.08,0.18)
		sfx("spark")
		await delay(0.59)
		r.vault=true
		visit_result(r)
	busy=false

func choose_target(i):
	if busy or not game.select_target(i):return
	sfx("spark")
	reels()

func reels():
	var e=d.encounter
	var i=e.target
	strips.clear()
	var p=dialog("raid",t("암행어사 출두!","Royal inspection"),1010,false)
	icon(p,17,39,135,138)
	var place_name=game.text(Region.BUILDINGS[d.npc.city][i])
	label(p,place_name+"   ·   Lv. "+str(d.npc.build[i]),184,141,403,63,36,INK)
	label(p,t("같은 그림이 많을수록 보상 UP!","Match more to earn more!"),177,205,418,51,27,BLUE)
	panel(p,27,282,570,315,"7a2348",41,"ffbd35",8,8)
	grad(p,39,321,546,232,"ca3452","64205e")
	for k in 12:
		for y in [304,569]:
			panel(p,54+k*45,y,19,19,PALE if k%2 else "ff8b4a",10)
	for j in 3:
		var x=55+j*175
		panel(p,x-4,332,170,222,"351937",20,GOLD,5)
		var window=group(p,x+4,341,154,204)
		window.clip_contents=true
		grad(window,0,0,154,204,"fff0b3","ffdb81")
		var strip=group(window,0,0,154,204)
		strips.append(strip)
		var steps=9+3*j
		for k in range(-1,steps+2):
			var symbol=(k+j+3)%3 if k!=steps else e.reels[j]
			icon(strip,SYMBOLS[symbol],3,27+k*170,148)
		grad(window,0,0,154,32,"6a162566","6a162500")
		grad(window,0,172,154,32,"6a162500","6a162566")
	for k in 3:
		var q=group(p,28+k*191,626,184,109)
		panel(q,0,0,184,109,"163958",20,GOLD,3)
		label(q,[t("기본","Base"),t("2개 일치","Match 2"),t("3개 일치","Match 3")][k],7,5,170,46,26,"c9ffff")
		label(q,"+"+countstr(game.payout(game.attack_value(i,k+1))),6,47,172,53,31,PALE,BLUE,4)
	icon(p,41,53,744,67)
	label(p,t("해태가 막으면 %s냥을 받아요","Guarded sites award %s coins")%countstr(game.payout(120)),114,744,453,67,26,BLUE)
	spin_button=action(p,t("출두 돌리기!","Spin!"),85,832,454,124,spin,"orange",42,40)

func spin():
	if busy or d.raid<0 or d.encounter.get("target",-1)<0:return
	busy=true
	var e=d.encounter
	spin_button.modulate=Color("c0aeba")
	sfx("cast",1.1)
	var pace=0.51 if d.fast or pilot.active else 1.0
	var last
	for j in 3:
		var strip=strips[j]
		var tw=strip.create_tween()
		last=tw
		tw.tween_property(strip,"position:y",-(9+3*j)*170.0,(1.03+0.42*j)*pace).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_callback(sfx.bind("hop",0.92+j*0.23,0))
		tw.tween_property(strip,"position:y",strip.position.y-(9+3*j)*170.0+14,0.07)
		tw.tween_property(strip,"position:y",-(9+3*j)*170.0,0.10)
	await last.finished
	var r=game.inspect(e.target)
	var stop=r.kind=="repel"
	sfx("cast" if stop else "spark",0.74 if stop else 1.22)
	if stop:
		var a=icon(pop,41,265,H/2-163,190)
		enter(a)
	else:burst(Vector2(360,H/2-65),13 if r.matches==3 else 0,24)
	await delay(0.86)
	busy=false
	visit_result(r)

func visit_result(r):
	var j=["raid","inspect","repel"].find(r.kind)
	var p=dialog("reward",[t("보물 획득!","Treasure found!"),t("조사 성공!","Case closed!"),t("해태가 막았어요","Guarded!")][j],752,false)
	var a=icon(p,16+j,204,125,216)
	bob(a,1)
	panel(p,57,323,510,58,BLUE,27,GOLD,3)
	icon(p,spirit_icon(d.npc.spirit),66,318,65)
	label(p,game.rival_title(),135,323,409,58,30,PALE)
	var details=t("항아리 두 개를 열었어요","Two jars opened")
	if r.get("vault",false):
		details=[t("엽전","Coins"),t("금괴","Gold bars"),t("푸른 보석","Sapphires")][r.detail]+t(" 3개를 찾았어요!","  •  Three of a kind!")
	if r.has("round"):
		details=festival.title(r.round)+"   ·   "+[t("엽전","Coins"),t("금괴","Gold bars"),t("푸른 보석","Sapphires")][r.detail]
	if j>0:
		details=game.text(Region.BUILDINGS[d.npc.city][r.detail])+("   ·   Lv. "+str(d.npc.build[r.detail]) if j==1 else t("   ·   위로금 지급","  •  Small reward"))
		if j==1 and r.matches>1:details+=t("   ·   %d개 일치!","  •  Match %d!")%r.matches
	label(p,details,21,383,582,56,28,BLUE)
	label(p,"+"+countstr(r.money)+t("냥"," coins"),12,439,600,83,53,PALE,INK,7)
	label(p,t("신수 별 +1   ·   %d턴 뒤 반격","Spirit star +1   •   Counter in %d turns")%d.counter,22,521,580,54,27,JADE)
	action(p,t("윷판으로","Back to board"),110,602,404,100,play,"green",40,1)
	sfx("win",1.08,-5)
	burst(Vector2(360,H/2-102),0,26)

func postcard(p,city,levels,y,h,animate=true):
	var frame=group(p,29,y,566,h)
	frame.clip_contents=true
	grad(frame,0,0,566,h,Region.LAND[city],Region.WATER[city])
	var pic=place(frame,TextureRect.new(),0,0,566,0.57*h)
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.texture=scenery(city)
	grad(frame,0,0.44*h,566,0.136*h,Region.LAND[city]+"00",Region.LAND[city])
	var inner=group(frame,0,(h-565)/2+16,720,720)
	inner.scale=Vector2.ONE*0.785
	var v=mount(inner,0)
	v.village(game,city,levels,animate)
	return v

func reward(title,money,chests=0):
	var p=dialog("reward",title,663,false)
	var line="+"+countstr(money)
	if chests>0:
		icon(p,blossom_chest(),209,116,206)
		panel(p,136,323,352,78,BLUE,39,GOLD,4,3)
		icon(p,3,149,335,54)
		icon(p,3,421,335,54)
		label(p,t("보상 %d배","Rewards ×%d")%chests,204,324,216,76,48,PALE).name="ChestMultiplier"
		line+=t("냥     윷 +","     Throws +")+str(game.CHEST_THROWS*chests)
	else:
		icon(p,2,190,151,248)
		line+=t("냥"," coins")
	label(p,line,21,404,582,87,52,PALE,INK,8).name="RewardTotal"
	action(p,t("좋아요!","Great!"),124,516,376,99,play,"green",43)
	sfx("win",1.12,-6)
	burst(Vector2(360,H*0.5-36),0,32)

func bloom_help():
	return t("이동하면 한 송이, 꽃 칸이나 완주 때는 네 송이!\n%d송이로 상자 하나를 열면 엽전과 윷 1개!","1 bloom per move, 4 on a flower or a lap.\n%d blooms open 1 chest for coins and +1 throw.")%game.flower_goal()

func flowers():
	if busy or modal!="":return
	var chests=game.chests_ready()
	if chests>0:
		var cash=game.flower_gift()
		draw_gauge()
		hud_cash.text=countstr(d.coins)
		hud_energy.text=balance_text()
		reward(t("꽃 축제 선물","Blossom bonus"),cash,chests)
		return
	var goal=game.flower_goal()
	var p=dialog("flowers",t("벚꽃 축제","Blossom festival"),648)
	icon(p,blossom_chest(),203,146,218)
	meter(p,76,381,472,53,float(d.flowers)/goal,"%d / %d"%[d.flowers,goal],"ff7398")
	label(p,bloom_help(),21,447,582,94,28,INK)
	icon(p,0,114,551,57)
	label(p,"+"+countstr(game.flower_reward()),175,549,152,62,36,JADE,"",0,0)
	icon(p,1,354,550,60)
	label(p,"+%d"%game.CHEST_THROWS,416,549,92,62,36,JADE,"",0,0)

func rate_picker():
	if d.pending>=0 or pilot.active:return
	var p=dialog("rates",t("윷 배수 선택","Throw multiplier"),753)
	label(p,t("선택한 개수만큼 윷을 써요.\n이동 엽전과 여행패스 점수도 같은 배수로 받아요.","Spend the selected number of throws.\nMultiply move coins and pass points by the same amount."),22,144,580,99,27,BLUE)
	for i in game.RATES.size():
		var v=game.RATES[i]
		var q=group(p,32+i%2*288,259+(i/2)*139,272,125)
		var current=v==d.rate
		var shade_="orange" if current else ("blue" if v<=d.energy else "gray")
		face(q,0,0,272,125,shade_,29)
		label(q,"×"+str(v),7,5,258,62,48,PALE,BLUE,5)
		label(q,t("윷 %d개","%d throws")%v,7,64,258,44,25,CREAM,BLUE,3)
		hit(q,0,0,272,125,apply_rate.bind(v),q)
	var help=t("무료 던지기는 기존 ×%d 유지","Free throws keep ×%d")%d.turn_rate if d.free else t("보유 윷   %s개","Available throws   %s")%countstr(d.energy)
	label(p,help,22,531,580,61,31,JADE)
	action(p,t("윷 충전","Add throws"),108,612,408,92,market.show_store.bind(0),"green",35,30)

func apply_rate(value):
	if game.set_rate(value):
		dismiss()
		controls()
		if not game.affordable():market.shortage()

func energy():
	if not game.affordable() and d.pending<0:market.shortage()
	else:market.show_store(0)

func estate():
	var p=dialog("estate",t("나의 상권","My estates"),926)
	label(p,t("색띠 칸에 도착하면 내 땅이 돼요.\n같은 색 두 칸을 모으면 임대료가 2배!","Land on a striped tile to claim it.\nOwn both lots of a color for double rent!"),20,144,584,114,29,BLUE)
	for i in 8:
		var x=42+(i%2)*278
		var y=277+(i/2)*105
		var cell=group(p,x,y,263,94)
		panel(cell,0,0,262,92,"fffbeb",19,"eed1a7",3)
		panel(cell,8,7,32,77,Track.STRIPES[i],12)
		var n=game.pair_count(i)
		for j in 2:
			var house=icon(cell,VILLAGE_ICON[d.country],45+j*62,12,67)
			if j>=n:house.modulate=Color("6d457147")
		label(cell,"×2" if n==2 else "%d/2"%n,181,11,69,73,30,JADE if n==2 else INK)
	label(p,t("다시 방문할 때마다 기본 %d냥을 받아요.\n새 마을에서는 새 땅을 모아요.","Return for %d base rent.\nEach village has its own estates.")%(game.board_pay(60)),20,700,584,92,26,INK)
	panel(p,38,801,548,85,"ffdcd2",24)
	icon(p,Track.TOLL_ICON,51,806,74)
	label(p,t("통행료","Toll")+"   ×1    "+loss_text(game.board_pay(100)),128,808,442,69,31,"a52037")

func history():
	var p=dialog("history",t("마을 원정","Village visits"),981)
	panel(p,27,144,570,188,"145979",27,"67cfbe",4)
	icon(p,18,30,144,177)
	label(p,t("해태 수호신  %d / 3","Haetae  %d / 3")%d.guards,205,156,372,58,36,PALE)
	var warning=t("다음 반격까지 %d턴","Counter in %d turns")%d.counter if d.counter else t("6시간마다 상대가 찾아와요","A rival visits every 6 hours")
	label(p,warning,196,210,390,46,26,CREAM)
	label(p,t("해태 칸과 출석 선물로 충전","Recharge on guard tiles or daily"),191,261,400,49,24,"b1ffef")
	label(p,t("새로운 상대를 만나 보세요","Meet a new rival"),26,338,572,55,34,INK)
	label(p,t("주머니를 잡으면 가끔 원정! 완주하면 방문권 +1","A catch may start a visit. One pass per lap."),22,393,580,45,25,BLUE)
	action(p,t("무작위 방문   ×%d","Random visit   ×%d")%d.passes,76,458,472,92,dispatch,"orange" if d.passes>0 else "gray",37,16)
	panel(p,31,578,562,274,"f6dda8",27)
	if d.log.is_empty():label(p,t("아직 방문 기록이 없어요","No visits yet"),48,650,528,115,29,INK)
	for j in min(4,d.log.size()):
		var e=d.log[j]
		var k=["raid","inspect","repel","guard","loss"].find(e[0])
		icon(p,spirit_icon(e[5]) if e.size()>=6 else [16,17,18,18,16][k],51,590+62*j,55)
		var title=[t("도깨비 약탈","Goblin raid"),t("암행어사 출두","Inspection"),t("상대 해태 방어","Rival guard"),t("내 해태 방어","Guard bonus"),t("미수령 수익","Unclaimed")][k]
		if e.size()>=6:
			label(p,e[3]+"  ·  "+game.text(Region.NAMES[e[4]]),119,586+62*j,266,34,24,BLUE,"",0,0)
			label(p,title,119,618+62*j,265,30,20,INK,"",0,0)
		else:label(p,title,123,589+62*j,259,55,26,INK,"",0,0)
		label(p,("−" if k==4 else "+")+countstr(e[1]),378,589+62*j,182,55,30,"af314b" if k==4 else "08785f")
	label(p,t("해태가 없으면 쌓인 수익의 최대 20%를 잃어요.\n이미 받은 엽전과 내 건물은 안전해요.","Without a guard, up to 20% of idle income is at risk.\nYour wallet and buildings stay safe."),28,861,568,94,24,BLUE)

func dispatch():
	if game.dispatch():raid()
	elif not check_extra():toast(t("완주하면 방문권을 받아요","Finish a lap for a pass"),6)

func guard_notice():
	var safe=d.notice.guarded
	var p=dialog("notice",t("해태가 지켰어요!","Haetae defended!") if safe else t("상대가 다녀갔어요","A rival visited"),733,false)
	icon(p,18 if safe else 16,183,140,260)
	label(p,t("방어 보너스","Guard bonus") if safe else t("받지 않은 수익에서만 차감","Only unclaimed income affected"),21,398,582,53,31,BLUE)
	label(p,("+" if safe else "−")+countstr(d.notice.amount)+t("냥"," coins"),30,451,564,79,48,PALE,INK,7)
	label(p,t("남은 수호신  %d / 3","Guards left   %d / 3")%d.guards,22,522,580,48,29,JADE)
	action(p,t("확인","Continue"),117,594,390,95,continue_turn,"green",39)
	sfx("spark" if safe else "cast",0.91)

func continue_turn():
	game.acknowledge()
	play()

func parade(preview_only=false):
	var p=dialog("guide" if preview_only else "parade",t("왕의 행차","Royal parade"),841,preview_only)
	panel(p,25,142,574,338,"553581",35,"e99f3d",5)
	var crown=icon(p,23,189,116,246)
	bob(crown,1)
	for i in 4:
		var n=icon(p,portrait(d.team[i]) if i<d.team.size() else 13,44+133*i,313,143)
		if i>=d.team.size():n.modulate.a=0.33
		bob(n,i+1)
	label(p,t("네 말을 한 칸에 업으면 발동!","Stack all four runners to trigger!") if preview_only else t("네 친구가 다 모였어요!","All four ride together!"),23,493,578,58,34,BLUE)
	label(p,"+"+countstr(game.board_pay(1500) if preview_only else d.parade)+t("냥   ·   윷 +%d"," coins   •   +%d throws")%game.PARADE_THROWS,24,554,576,71,41,PALE,INK,7)
	label(p,t("신수 별 +4   ·   함께 이동할 때 보상 5배","Spirit stars +4   •   Travel together for ×5"),25,629,574,56,27,JADE)
	action(p,t("도감으로","Collection") if preview_only else t("행차 시작!","Ride on!"),101,708,422,94,collection if preview_only else continue_turn,"orange",38)
	sfx("win",0.95)
	burst(Vector2(360,H/2-173),13,37)

func collection():
	if turn_in_progress():
		toast(t("움직일 말을 골라요","Choose a runner"),portrait(d.team[0]))
		return
	sanctuary.collection()

func spirit(i):
	sanctuary.detail(i)

func join(i):
	if i not in d.team and d.team.size()==game.TEAM_LIMIT and d.beasts[i]>0:
		sanctuary.swap_picker(i)
		return
	if not game.accompany(i):
		toast(t("먼저 신수를 획득하세요","Unlock this spirit first"),13)
		return
	show_page(section)
	sanctuary.collection(sanctuary.saved_scroll)

func evolve(i):
	if game.evolve(i):
		show_page(section)
		spirit(i)
		sfx("win",1.3)
		burst(Vector2(360,H/2-113),13,25)
	else:toast(t("원정이나 완주로 신수 별을 모아요","Earn stars from visits and laps"),13)

var cards=[]
var count_label
func puzzle():
	puzzle_lock=false
	puzzle_pick=-1
	cards.clear()
	var p=dialog("puzzle",t("보물 짝 맞추기","Treasure pairs"),822,false)
	if is_instance_valid(current_toast):current_toast.queue_free()
	label(p,t("같은 그림을 찾아 보물 세 쌍을 모아요!","Find all three matching pairs!"),18,144,588,63,30,INK)
	count_label=label(p,"",20,219,584,63,39,JADE)
	for i in 6:
		var card=group(p,39+185*(i%3),304+209*(i/3),174,193)
		cards.append(card)
	update_cards()
	label(p,t("많이 맞힐수록 더 큰 보상!","Every pair adds to the prize!"),24,736,576,56,27,BLUE)

func update_cards():
	count_label.text=t("남은 기회   %d","Turns left   %d")%d.tries
	for i in 6:
		var q=cards[i]
		clear(q)
		if i in d.found or i==puzzle_pick:
			panel(q,0,0,174,193,"c6f1af" if i in d.found else "ffdf95",29,"bf7022",5)
			icon(q,d.puzzle[i],21,25,131)
		else:
			face(q,0,0,174,193,"plum",35)
			icon(q,12,34,35,106)
			hit(q,0,0,174,193,flip.bind(i),q)

func flip(i):
	if puzzle_lock or d.puzzle.is_empty():return
	if puzzle_pick==-1:
		puzzle_pick=i
		update_cards()
		return
	var a=puzzle_pick
	if i==a:return
	puzzle_lock=true
	var q=cards[i]
	clear(q)
	panel(q,0,0,174,193,"ffdf95",29,"bf7022",5)
	icon(q,d.puzzle[i],21,25,131)
	var match_=d.puzzle[a]==d.puzzle[i]
	var payout=game.pair(a,i)
	if match_:
		sfx("coin",1.33)
		burst(Vector2(360,H/2),13,9)
	else:sfx("hop",0.72)
	await get_tree().create_timer(0.55).timeout
	puzzle_lock=false
	puzzle_pick=-1
	if payout>0:
		reward(t("보물 발견!","Treasure found!"),payout)
	else:update_cards()

# Settings and the travel handbook
func profile():
	var p=dialog("profile",t("여행 기록","Travel record"),736)
	icon(p,portrait(d.companion),194,129,235)
	var names=[t("윷 던지기","Throws"),t("마을 원정","Visits"),t("완주한 말","Laps"),t("왕의 행차","Royal parades")]
	for i in 4:
		panel(p,45,367+i*77,534,66,"f5d6ac",21)
		label(p,names[i],68,369+i*77,321,62,30,INK,"",0,0)
		label(p,countstr([d.turned,d.visits,d.laps,d.royals][i]),373,369+i*77,177,62,32,BLUE)
		
func settings():
	if busy:return
	var guest=game.account.get("provider")=="guest"
	var extra=106 if guest else 0
	var p=dialog("settings",t("설정","Settings"),938+extra)
	var opts=[t("언어","Language"),t("배경 음악","Music"),t("효과음","Sounds"),t("빠른 연출","Quick play")]
	var vals=[d.lang==0,d.music,d.sfx,d.fast]
	for i in 4:
		var y=151+111*i
		panel(p,42,y,540,98,"f8dbb6",28)
		label(p,opts[i],65,y+4,243,93,33,INK,"",0,0)
		var s=Locale.NATIVE[d.lang] if i==0 else (t("켜짐","On") if vals[i] else t("꺼짐","Off"))
		action(p,s,329,y+7,240,82,toggle.bind(i),"blue" if i==0 else ("green" if vals[i] else "gray"),33)
	if section!="home":action(p,t("시작 화면","Title"),50,622,250,91,home,"orange",33)
	action(p,t("게임 방법","How to play"),316 if section!="home" else 145,622,266 if section!="home" else 334,91,help_page,"blue",33)
	if guest:
		# Guest account linking is not wired to the title sign-in flow.
		google_button(p,50,730,532,86,func():pass)
	action(p,t("개인정보처리방침","Privacy Policy"),50,730+extra,532,86,open_privacy_policy,"blue",32)
	var saved=t("YUTOPIA  0.4   ·   이 기기에 자동 저장","YUTOPIA  0.4   •   Saved on this device")
	label(p,saved.replace("0.4",ProjectSettings.get_setting("application/config/version")),21,837+extra,582,57,25,BLUE)

func open_privacy_policy():
	var url=PRIVACY_URL if d.lang==0 else PRIVACY_URL+"#en"
	if OS.shell_open(url)!=OK:
		var p=dialog("privacy",t("개인정보처리방침","Privacy Policy"),405,false)
		label(p,url.replace("/privacy/","\n/privacy/"),30,146,564,99,26,INK)
		action(p,t("설정","Settings"),145,272,334,86,settings,"blue",33)

func toggle(i):
	if i==0:
		language()
		return
	elif i==1:
		d.music=not d.music
		start_music(section=="home")
	elif i==2:d.sfx=not d.sfx
	else:d.fast=not d.fast
	game.save()
	settings()

func help_page(page=0):
	var p=dialog("guide",t("윷 여행 안내","How to play"),941)
	var rows=[
		[1,t("윷을 던져요","Toss four sticks"),t("도 1칸 · 개 2칸 · 걸 3칸 · 윷 4칸 · 모 5칸\n윷·모는 한 번 더! 빽도는 뒤로 한 칸.","Do 1, Gae 2, Geol 3, Yut 4, Mo 5.\nYut and Mo give a free throw. Back Do −1.")],
		[portrait(d.team[0]),t("말을 골라요","Choose a runner"),t("오른쪽 아래에서 출발해 반시계로 돌아요.\n위쪽 모서리와 중앙에서 길을 선택해요.","Go counterclockwise from the bottom right.\nChoose a route at top corners and center.")],
		[portrait(d.team.back()),t("친구를 업어요","Stack friends"),t("같은 칸의 친구와 함께 움직여요.\n둘이면 2배, 셋은 3배, 넷은 보상 5배!","Land on a friend and travel together.\nTwo earn ×2, three ×3, four ×5!")],
		[6,t("상단 잡기","Catch a rival"),t("보라색 주머니를 잡으면 엽전과 추가 기회!\n첫 던지기는 연습용 걸로 시작해요.","Catch a purple pouch for loot and a free toss!\nYour first tutorial throw is always Geol.")],
		[3,t("꽃을 모아요","Pick blooms"),bloom_help()],
		[2,t("보물과 윷","Bonus tiles"),t("상자 칸은 짝 맞히기, 윷 칸은 윷 1개!\n완주하면 방문권 1장과 윷 1개를 받아요.","Match pairs on chest tiles. Stick tiles give +1 throw.\nEach lap earns a pass and +1 throw.")],
		[7,t("마을을 키워요","Build your village"),t("건물 다섯 채를 5단계까지 키워요.\n마을 수익은 최대 8시간 동안 쌓여요.","Upgrade five buildings to level 5.\nCollect up to eight hours of income.")],
		[5,t("새로운 여정","Keep exploring"),t("마을을 완성하면 새 지역이 열려요.\n12개국의 마을 8곳씩을 완성해 보세요.","Finish your village to open a new region.\nExplore 8 villages in each of 12 countries.")],
		[16,t("원정을 떠나요","Visit a rival"),t("잡기나 방문권으로 원정을 떠나요.\n상대 정보는 기기에서 생성돼요.","Catch a pouch or use a visit pass.\nRival profiles are generated on this device.")],
		[18,t("해태 수호신","Haetae guards"),t("원정 3턴 뒤 또는 6시간마다 반격이 와요.\n해태 칸과 출석 선물로 3마리까지 모아요.","Counter after 3 moves or every 6 hours.\nGuard tiles and daily gifts fill up to three.")],
		[portrait(d.companion),t("전설의 동물 도감","Spirit collection"),t("도감에서 최대 4마리까지 출전해요.\n업고 완주하면 모두의 능력이 발동해요!","Field up to 4 spirits from the collection.\nStack them to earn every lap bonus!")],
		[23,t("왕의 행차","Royal parade"),t("네 말을 업는 순간 엽전과 윷 %d개, 별 4개!\n함께 움직이는 동안 보상이 5배예요.","Stack all four for coins, %d throws and 4 stars!\nMove the group together for ×5 rewards.")%game.PARADE_THROWS],
		[30,t("윷 배수","Multiplier"),t("던지기 위 ×1로 배수를 바꾸세요.\n이동 엽전과 패스 점수가 함께 늘어요.","Tap ×1 to change how many throws to spend.\nEarn multiplied coins and pass points.")],
		[portrait(d.companion),t("AI 자동 진행","AI play"),t("남길 윷 개수와 성향을 정하세요.\nAI는 원정과 퍼즐도 진행해요.","Choose a reserve and a play style.\nThe AI handles visits and puzzles too.")],
		[29,t("상점과 신수 옷장","Shop and outfits"),t("의상을 사면 해당 신수도 열려요.\n테스트 결제는 실제 돈이 들지 않아요.","An outfit unlocks its spirit and equips it.\nTest purchases cost no real money.")],
		[33,t("테스트 광고","Test ads"),t("상점에서 보상을 고르고 확인하세요.\n윷이 부족하면 광고 보기를 눌러 보세요.","Choose a shop reward and confirm.\nWhen low on throws, tap Watch ad.")]]
	for i in 4:
		var row=rows[i+4*page]
		var y=143+i*158
		if i%2==0:panel(p,23,y,578,151,"f6dfb2",26)
		icon(p,row[0],39,y+30,89)
		label(p,row[1],143,y+6,291 if page==0 and i==0 else 438,54,32,"0f6575","",0,0)
		label(p,row[2],143,y+57,441,81,24,INK,"",0,0)
		if page==0 and i==0:
			action(p,t("보기","View"),443,y+2,146,57,welcome.show_rules.bind(true),"blue",23)
	action(p,t("다음","Next") if page<3 else t("확인","Got it!"),164,801,296,93,help_page.bind(page+1) if page<3 else dismiss,"green")
	label(p,"%d / 4"%(page+1),468,819,119,57,26,BLUE)


func tap_point(x,y):
	var point=root_ui.get_global_transform_with_canvas()*Vector2(x,y)
	for state in [true,false]:
		var click=InputEventMouseButton.new()
		click.position=point
		click.global_position=point
		click.button_index=MOUSE_BUTTON_LEFT
		click.button_mask=MOUSE_BUTTON_MASK_LEFT if state else 0
		click.pressed=state
		get_viewport().push_input(click,true)
		await get_tree().process_frame
		if state:await get_tree().create_timer(0.10).timeout
	await get_tree().create_timer(0.39).timeout

func reel():
	await delay(0.72)
	await tap_point(348,H-151)
	assert(section=="board" and d.energy==12)
	d.energy=9
	hud_energy.text=balance_text()
	await tap_point(95,tab_top-230)
	assert(modal=="rates")
	await tap_point(504,H/2+84)
	assert(modal=="energy" and d.rate==10)
	await tap_point(335,H/2+155)
	assert(modal=="checkout")
	await delay(0.56)
	await tap_point(472,H/2+301)
	assert(modal=="receipt" and d.energy==14)
	await tap_point(350,H/2+248)
	await tap_point(360,tab_top+50)
	assert(section=="shop")
	await delay(0.66)
	await tap_point(193,market.area.position.y+151+(market.h-158)/2-55)
	assert(modal=="checkout")
	await delay(0.74)
	await tap_point(458,H/2+300)
	assert(d.energy==44 and modal=="receipt")
	await tap_point(360,H/2+249)
	await tap_point(279,market.area.position.y-48)
	await delay(0.75)
	await tap_point(185,market.area.position.y+market.h/2-65)
	assert(modal=="fitting")
	await delay(0.45)
	await tap_point(353,H/2+336)
	await tap_point(433,H/2+302)
	assert(d.worn[0])
	await tap_point(360,H/2+249)
	await tap_point(445,market.area.position.y-48)
	await delay(0.65)
	await tap_point(614,market.area.position.y-48)
	await delay(0.69)
	await tap_point(73,tab_top+50)
	await tap_point(82,tab_top-226)
	await tap_point(504,H/2+84)
	assert(d.rate==10)
	await tap_point(632,tab_top-226)
	assert(modal=="pilot")
	await tap_point(565,H/2-179)
	await tap_point(310,H/2+177)
	assert(pilot.mode==2 and pilot.reserve==20)
	await delay(0.72)
	await tap_point(349,H/2+451)
	assert(pilot.active)
	while pilot.active:await get_tree().process_frame
	assert(d.energy>=20 and d.energy<30 and modal=="summary")
	await delay(0.79)
	await tap_point(360,H/2+251)
	print("Tap flow passed: ad, charge, skin, shop, rate, AI/reserve, visits ",d.visits," balance ",d.energy)
	await delay(0.77)
	var fade=create_tween()
	fade.tween_property(music,"volume_db",-42.0,0.53)
	await fade.finished
	exit_game()

func snap(id):
	await get_tree().create_timer(0.51).timeout
	await RenderingServer.frame_post_draw
	var img=get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://review/"+id+".png"))
	print("preview: ",id)

func store_review():
	play()
	await snap("board3")
	rate_picker()
	await snap("multiplier")
	d.energy=9
	apply_rate(10)
	await snap("shortage")
	market.checkout("ad",0)
	await snap("ad")
	market.confirm(market.shop.sequence)
	await snap("ad_success")
	market.show_store(0)
	await snap("shop")
	market.ad_list()
	await snap("ad_menu")
	market.checkout("charge",0)
	await snap("purchase")
	market.confirm(market.shop.sequence)
	await snap("purchased")
	market.show_store(1)
	await snap("costumes")
	market.fitting(0)
	await snap("costume")
	market.checkout("skin",0)
	market.confirm(market.shop.sequence)
	market.show_store(2)
	await snap("bundles")
	d.tour_points=18
	market.show_store(3)
	await snap("pass")
	market.checkout("pass",0)
	market.confirm(market.shop.sequence)
	market.show_store(3)
	market.claim_pass()
	await delay(1.64)
	await snap("pass_rewards")
	play()
	collection()
	await snap("dressed")
	dismiss()
	game.set_rate(3)
	d.energy=12
	play()
	pilot.configure()
	pilot.select(2)
	pilot.preset(5)
	await snap("ai")
	pilot.start()
	await snap("ai_play")
	while pilot.active:await get_tree().process_frame
	await snap("ai_stop")
	assert(d.energy>=5 and d.turn_rate==3 and d.pending<0)
	print("AI stop: ",d.energy," turns ",pilot.turns," visits ",d.visits)
	d.lang=1
	market.show_store(0)
	await snap("shop_en")
	play()
	pilot.configure()
	await snap("ai_en")
	get_tree().quit()

func world_review():
	play()
	for c in Region.COUNTRIES.size():
		atlas()
		if c!=d.country:
			await tap_point(331,top+168)
			assert(modal=="countries")
			if c==1:await snap("countries")
			var button=country_menu.get_child(1)
			for child in country_menu.get_children():
				if child.get_meta("country",-1)==c:
					button=child
					break
			await tap_point(22+button.position.x+101,top+236+button.position.y+80)
			while busy:await get_tree().process_frame
		assert(d.country==c)
		await snap("world"+str(c))
		village()
		await snap("first"+str(c))
		d.build=[5,5,5,5,4]
		for k in Region.PER:
			d.stage=k
			village()
			await snap("tour"+str(game.lvl()))
			if k==0:
				board()
				await snap("park"+str(c))
		atlas()
		preview(c*8)
		await snap("post"+str(c))
	home()
	language()
	await snap("languages")
	for i in Locale.CODES.size():
		home()
		set_language(i,Locale.DEFAULT_COUNTRY[i])
		play()
		settings()
		await snap("settings"+str(i))
		atlas()
		open_countries()
		await snap("menu"+str(i))
	print("World review complete")
	get_tree().quit()

func menu_review():
	play()
	for i in [4,0]:
		game.switch_country(i)
		d.coins=95000
		for k in (1 if i==4 else 3):
			for j in 5:
				while d.build[j]<5:
					if not game.buy(j):break
			game.travel()
	atlas()
	await snap("progress-map")
	await tap_point(333,top+169)
	await snap("progress")
	dismiss()
	game.switch_country(2)
	atlas()
	open_countries()
	await snap("progress-jp")
	dismiss()
	home()
	language()
	await snap("languages")
	for i in Locale.CODES.size():
		home()
		set_language(i,Locale.DEFAULT_COUNTRY[i])
		play()
		settings()
		await snap("settings"+str(i))
		atlas()
		open_countries()
		await snap("menu"+str(i))
		dismiss()
		if i in [2,3,4,9,10]:
			village()
			await snap("village-lang"+str(i))
	print("Menu review complete")
	get_tree().quit()

func festival_review(film=false):
	await delay(0.86)
	play()
	await delay(0.93)
	# A separate, non-persistent profile for captures and screen recording.
	d.coins=95000
	for c in [4,0]:
		game.switch_country(c)
		for k in (1 if c==4 else 3):
			for j in 5:
				while d.build[j]<5:
					if not game.buy(j):break
			game.travel()
	atlas()
	await delay(0.94)
	await tap_point(343,top+168)
	if not film:await snap("progress")
	await delay(1.07)
	for c in [2,4]:
		destination_tab(c)
		await delay(0.84)
		preview(c*8+7)
		await delay(1.56)
		dismiss()
		open_countries()
		await delay(0.61)
	destination_tab(0)
	board()
	await delay(0.62)
	d.passes=5
	d.rotation=["wheel","drum","hammer","vault"]
	for id in ["wheel","drum","hammer","vault","inspect"]:
		dispatch()
		assert(d.raid>=0)
		await delay(0.47)
		await tap_point(225 if id!="inspect" else 492,H/2+210)
		if id!="inspect":assert(d.encounter.round==id)
		await delay(0.45)
		while busy:await get_tree().process_frame
		if not film:await snap("game-"+id)
		match id:
			"wheel":await tap_point(350,H/2+367)
			"drum":
				var taps=d.encounter.beats.duplicate()
				for i in taps:await tap_point(178+i*180,H/2+22)
			"hammer":
				await delay(0.82)
				while abs(festival.position-d.encounter.center)>0.042:await get_tree().process_frame
				await festival.strike()
			"vault":
				for j in [0,6,9,5,3,7,1]:
					await tap_point(160+j%4*133,H/2+71+j/4*149)
					if d.raid<0:break
			"inspect":
				choose_target((d.encounter.hint+1)%5)
				await delay(0.83)
				if not film:await snap("reels")
				await tap_point(350,H/2+367)
		while busy:await get_tree().process_frame
		assert(modal=="reward" and d.raid<0)
		if not film:await snap("win-"+id)
		await delay(0.75)
		await tap_point(360,H/2+275)
		assert(section=="board" and modal=="")
	await tap_point(658,59)
	await tap_point(483,H/2-216)
	assert(modal=="languages")
	await delay(0.81)
	await tap_point(214,H/2-215)
	assert(section=="home" and d.country==2)
	await delay(2.32)
	assert(section=="board")
	await tap_point(218,tab_top+61)
	await delay(1.42)
	print("Festival flow complete")
	var fade=create_tween()
	fade.tween_property(music,"volume_db",-42.0,0.53)
	await fade.finished
	exit_game()

func review():
	if "--festival" in OS.get_cmdline_user_args():
		await festival_review()
		return
	if "--menu" in OS.get_cmdline_user_args():
		await menu_review()
		return
	if "--world" in OS.get_cmdline_user_args():
		await world_review()
		return
	if "--store" in OS.get_cmdline_user_args():
		await store_review()
		return
	await snap("title")
	play()
	await snap("board")
	roll()
	while busy:await get_tree().process_frame
	await snap("choice")
	await move_hero(0,false)
	await snap("raid")
	d.rotation=["vault"]
	await mission(0)
	await snap("vault")
	for i in 7:
		await pick_safe(i)
		if i==1:await snap("vault2")
		if d.raid<0:break
	await snap("prize")
	play()
	history()
	await snap("visits")
	dispatch()
	await mission(1)
	await snap("inspect")
	choose_target(d.encounter.hint)
	await snap("reels")
	await spin()
	await snap("blocked")
	game.retaliate(int(Time.get_unix_time_from_system()))
	play()
	await snap("guard")
	continue_turn()
	collection()
	await snap("spirits")
	spirit(1)
	await snap("dragon")
	evolve(1)
	await snap("unlocked")
	game.unlock_country(0)
	play()
	d.pending=1
	d.slots=[1,1,1,0]
	d.via=[-1,-1,-1,-1]
	d.foes=[5,10,15]
	board()
	await move_hero(3,false)
	await snap("parade")
	continue_turn()
	await snap("royal")
	village()
	await snap("town")
	for i in 4:upgrade(i)
	await delay(0.65)
	await snap("upgrade")
	atlas()
	await snap("map")
	preview(1)
	await snap("busan")
	d.build=[5,5,5,5,4]
	d.coins=5000
	for city in 8:
		d.stage=city
		village()
		await snap("city"+str(city))
		board()
		await snap("board"+str(city))
	d.lang=1
	atlas()
	await snap("atlas_en")
	collection()
	await snap("spirits_en")
	play()
	history()
	await snap("visits_en")
	village()
	upgrade(4)
	await snap("complete")
	travel()
	await snap("again")
	print("Visual review complete")
	get_tree().quit()
