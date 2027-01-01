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
		if section=="town" and is_instance_valid(income_label):fit_balance(income_label,t("수익 받기","Collect")+"  +"+countstr(game.income()),27,219)
		if is_instance_valid(hud_timer):
			fit_balance(hud_timer,game.time_left() if d.energy<game.CAP else t("가득","FULL"),19,82)
			fit_balance(hud_energy,balance_text(),25,80)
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
	if e.keycode==KEY_ESCAPE:
		back()
		return
	if section=="home" and modal=="" and game.signed_in():
		get_viewport().set_input_as_handled()
		start_from_title()
		return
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
	landmark_images.clear()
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
	var header=maxf(top+8.0,22.0)
	if not game.signed_in():
		cog(world,623,header)
		login_buttons()
		if google_login.active:google_pending()
		return
	# Leave the painted title unobstructed. Settings sit above the tap area.
	var prompt=label(world,"PRESS ANY KEY",44,H-foot-185,632,95,42,"ffffff","08547a",5)
	prompt.name="TitlePrompt"
	prompt.add_theme_font_override("font",LATIN)
	prompt.add_theme_font_size_override("font_size",42)
	var pulse=prompt.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(prompt,"modulate:a",0.63,1.1)
	pulse.tween_property(prompt,"modulate:a",1.0,1.1)
	hit(world,0,0,720,H,start_from_title,null,false).accessibility_name=prompt.text
	cog(world,623,header)

func start_from_title():
	if section!="home" or modal!="" or busy or closing or not game.signed_in():return
	sfx("tap",1.0,-6)
	play()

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

var login_id=0
const COUNTRY_LANG=[0,1,2,3,4,1,5,6,7,8,9,10]

func language():
	if busy:return
	var p=dialog("languages",t("언어 설정","Select language"),1080)
	for country in COUNTRY_LANG.size():
		var i=COUNTRY_LANG[country]
		var cell=group(p,35+(country%2)*282,143+(country/2)*129,270,113)
		var chosen=i==d.lang and (i!=1 or country==(5 if d.country==5 else 1))
		panel(cell,0,0,270,109,"d7f9ef" if chosen else "edf4f7",25,"09ae94" if chosen else "",3 if chosen else 0)
		flag(cell,country,19,36,49)
		var title=Locale.NATIVE[i] if i!=1 else ("English (US)" if country==1 else "English (UK)")
		label(cell,title,81,4,176,98,29,"007364" if chosen else INK)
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
	if section=="home":panel(q,2,2,72,72,"134e7899",38,"ffffff96",2,3)
	var ink="ffffff" if section=="home" else "40627a"
	for i in 8:
		var v=Vector2.from_angle(PI*i/4)*17
		var tooth=panel(q,32.5+v.x,32.5+v.y,11,11,ink,3)
		tooth.pivot_offset=Vector2(5.5,5.5)
		tooth.rotation=PI*i/4
	panel(q,19,19,38,38,"00000000",19,ink,10)
	var button=hit(q,-2,-2,80,80,settings,q)
	button.accessibility_name=t("설정","Settings")

func play():
	if busy or not game.signed_in():return
	login_id+=1
	game.refresh()
	var first=game.claim_starter()
	board()
	if not check_extra() and first>=0:
		toast(t("첫 신수 선물","First spirit")+"  ·  "+game.text(game.BEASTS[first])+"  Lv.1",portrait(first))

func balance_text():
	return "%d / %d"%[d.energy,game.CAP] if d.energy<=game.CAP else countstr(d.energy)

func fit_balance(node,amount,max_size,width):
	var font=node.get_theme_font("font")
	var points=max_size
	while points>12 and font.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>width-2:
		points-=1
	node.add_theme_font_size_override("font_size",points)
	node.text=amount

func topbar():
	hud=group(world,0,top,720,112)
	hud.name="StatusBar"
	var has_name=section=="board" and d.intro==game.Intro.DONE
	surface(hud,16,21,688,82,"fffefa","fff8ed",41,2.2,8)
	var avatar=group(hud,16,15,92,92)
	panel(avatar,0,0,92,92,"fffefa",46,"ffffff",2,5)
	surface(avatar,5,5,82,82,"a8f2e7","5dcccf",41)
	icon(avatar,portrait(d.companion),-2,-3,96)
	if d.spirit_ticket and d.beasts.has(0):badge(avatar,62,0,29,"!")
	var book=hit(avatar,-6,-4,96,100,collection,avatar)
	book.accessibility_name=t("도감","Spirits")
	if has_name:player_name.plate(hud,27)
	else:
		label(hud,t("도감","Spirits"),113,23,112,76,27,BLUE)
		hit(hud,110,23,114,76,collection)
	for x in [250,430,617]:panel(hud,x,43,2,38,"d6dedf",1)
	icon(hud,0,259,34,56)
	hud_cash=label(hud,countstr(d.coins),312,29,111,65,30,INK)
	icon(hud,1,437,32,57)
	hud_energy=label(hud,balance_text(),489,24,80,46,25,INK)
	hud_timer=label(hud,game.time_left() if d.energy<game.CAP else t("가득","FULL"),487,62,82,28,19,JADE)
	badge(hud,570,42,39,"+","0bb58b")
	hit(hud,434,22,181,81,energy)
	cog(hud,621,23)

func bar_title(txt,y=137):
	var a=group(world,0,top+y,720,74)
	label(a,txt,32,0,656,72,45,"ffffff","164666",5)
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
	panel(base,-460,4,1640,194+foot,"fffef9",0,"",0,0 if section=="board" else 8)
	grad(base,-460,4,1640,166+foot,"fffef9","fff7e9")
	var ids=["board","town","shop","map","quests"]
	var names=[t("윷판","Board"),t("마을","Village"),t("상점","Shop"),t("여행","Journey"),t("임무","Quests")]
	for i in 5:
		var selected=ids[i]==section
		var cell=group(base,i*144,0,144,138)
		if selected:
			surface(cell,10,13,124,115,"d9f9f4","b9f1e4",29)
			panel(cell,46,4,52,6,"06aa91",4)
		var sz=82 if selected else 74
		var symbol=icon(cell,[nav_start,VILLAGE_ICON[d.country],nav_start+1,nav_start+2,nav_start+3][i],72-sz/2,9 if selected else 14,sz)
		if not selected:symbol.modulate=Color("f3f8ffeb")
		label(cell,names[i],5,86,134,40,26,"007669" if selected else "46627b")
		if i==1 or i==4:
			var dot=group(cell,100,14,21,21)
			badge(dot,0,0,21,"")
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
	if section=="home":start_music()
	reset_page("board")
	paint("board")
	nav()
	var slack=H-1280-top-foot
	table_y=top+182+slack*0.612
	table=mount(world,table_y)
	table.prepare(game,icons)
	# Warm up the throw once per board. The popup borrows the viewport texture.
	cast_view=View.instantiate()
	world.add_child(cast_view)
	cast_view.prepare_throw(game)
	topbar()
	var gauge_y=top+134+maxf(0,slack)*0.045
	meter_widget=group(world,157,gauge_y,406,77)
	draw_gauge()
	board_buttons(gauge_y)

func draw_gauge():
	clear(meter_widget)
	var gauge=meter_widget
	panel(gauge,16,11,366,53,"fffef7",27,"ffffff",1,5)
	var goal=game.flower_goal()
	meter(gauge,51,18,279,39,float(d.flowers)/goal,"%d / %d"%[d.flowers,goal],"ff6696")
	icon(gauge,3,-6,0,73)
	icon(gauge,blossom_chest(),310,-10,96)
	var ready=game.chests_ready()
	if ready:badge(gauge,369,-4,34,str(ready) if ready>1 else "!")
	hit(gauge,-6,-10,415,99,flowers,gauge)

func board_buttons(gauge_y):
	var about=group(world,28,gauge_y-1,83,86)
	surface(about,0,0,80,80,"ffffffec","d7fffbf2",40,3,4)
	icon(about,18,-4,-9,89)
	badge(about,49,48,36,str(d.guards),JADE if d.guards else RUBY)
	if game.guard_stamps()>=3:badge(about,-7,-7,25,"!")
	hit(about,-6,-6,96,96,sanctuary.guard,about)
	var gift=group(world,610,gauge_y-1,82,86)
	surface(gift,0,0,80,80,"ffffffe8","fff5def8",40,3,4)
	icon(gift,6,-2,-6,84)
	if not d.gift:badge(gift,58,3,24)
	hit(gift,-6,-6,94,96,daily,gift)
	choice_layer=group(world,0,table_y,720,720)
	lower=group(world,0,0,720,H)
	world.move_child(tabs,-1)
	controls()
	enter(meter_widget,0.24)

static func clock_text(hour:int,minute:int)->String:
	return "%s %02d:%02d"%["AM" if hour<12 else "PM",(hour+11)%12+1,minute]

func refresh_clock():
	var now=CityClock.local_time(game.lvl(),int(Time.get_unix_time_from_system()))
	var current=clock_text(now.hour,now.minute)
	if board_clock.text!=current:board_clock.text=current

func board_location(by):
	var y=by-15
	var lift=clampf((H-1280-top-foot)*0.23,0,63)
	board_clock=label(lower,"",200,y-70-lift*0.45,320,62,40,INK)
	board_clock.add_theme_font_override("font",LATIN)
	board_clock.add_theme_font_size_override("font_size",40)
	refresh_clock()
	var title=game.destination(game.lvl()).replace("  ·  "," · ")
	var place_name=label(lower,title,0,y-11-lift*0.45,310,43,27,BLUE)
	place_name.size.x=place_name.get_minimum_size().x
	var x=roundf(360-(place_name.size.x+48)*0.5)
	flag(lower,d.country,x,y-2-lift*0.45,34)
	place_name.position.x=x+48

func launch_pad(parent,by,txt,callback,full):
	var q=group(parent,154,by+30,412,129)
	surface(q,0,0,412,129,"ff8860" if full else "39d1a8","fa403f" if full else "00a884",62,10,10)
	var icon_size=131 if full else 91
	var prop=icon(q,1 if full else 33,13 if full else 28,-11 if full else 12,icon_size)
	if full:prop.texture=preload("res://art/yut_ribbon.png")
	prop.pivot_offset=prop.size/2
	prop.rotation=-0.10
	label(q,txt,124,-6,253,127,50,"ffffff","ad3438" if full else "097464",4)
	hit(q,0,0,412,129,callback,q).accessibility_name=txt
	return q

func utility(x,y,txt,callback):
	var btn=surface(lower,x,y,125,66,"ffffff","f9f7ed",33,4,4)
	label(btn,txt,7,-3,111,66,33,INK)
	hit(btn,-5,-6,135,79,callback,btn)

func controls():
	refresh_tabs()
	clear(choice_layer)
	clear(lower)
	board_clock=null
	toss_control=null
	var by=tab_top-201
	# The lower tray meets the navigation bar without a second frame.
	panel(lower,-20,by+88,760,192,"fffef9",91,"",0,6)
	panel(lower,-10,by+179,740,120,"fffef9",0)
	if d.pending==-1:
		var rate=d.turn_rate if d.free>0 else d.rate
		utility(33,by-62,"×"+str(rate),rate_picker)
		utility(562,by-62,"AI",pilot.configure)
		board_location(by)
		var txt=t("한 번 더!","FREE!") if d.free else t("윷 던지기","TOSS!")
		if not game.affordable():txt=t("윷 충전","Refill")
		var cta=launch_pad(lower,by,txt,roll,game.affordable())
		cta.set_meta("base",cta.position.y)
		toss_control=cta
		if d.spirit_ticket and d.beasts.has(0) and not pilot.active:
			var pick=group(lower,137,by+157,446,45)
			label(pick,t("신수 1마리 무료 선택","Pick a free spirit")+"   ›",10,0,426,45,25,JADE)
			hit(pick,0,0,446,45,collection,pick)
		elif d.free>1:
			label(lower,t("무료 던지기 %d회","%d free throws")%d.free,110,by+161,500,41,24,JADE)
		elif not game.affordable():
			label(lower,t("광고 보고 윷 +5","Watch ad   +5"),110,by+161,500,41,24,BLUE)
		side_btn(16,by+33,16,t("원정","Visit"),history)
		if d.passes>0:badge(lower,101,by+34,34,str(mini(99,d.passes)))
		side_btn(583,by+33,VILLAGE_ICON[d.country],t("상권","Estates"),estate)
	else:
		var head=game.text(game.CAST[d.pending])
		var steps="−1" if d.pending==0 else "+%d"%d.pending
		if d.turn_rate>1:steps+="    ×"+str(d.turn_rate)
		var instruction=t("이동","Move") if d.team.size()==1 else t("움직일 말을 골라요","Choose a runner")
		label(lower,head+"  "+steps+"   ·   "+instruction,44,by-58,632,70,35,INK)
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
	surface(box,0,0,width,149,"fffef9" if valid else "dce8eb","fff7e8" if valid else "c1ced5",29,5,6)
	var solo=num==1
	panel(box,7,7,141 if solo else width-14,130 if solo else 88,Color(color).lightened(0.52),22)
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
		label(box,title,153,10,width-163,61,32,MUTED)
		label(box,caption,153,68,width-163,68,40,JADE)
	else:
		label(box,caption,4,98,width-8,43,27,INK if valid else MUTED)
	if solo or num==2:
		panel(box,8,10,62,33,BLUE,16)
		label(box,"Lv.%d"%d.beasts[id],8,10,62,33,21,CREAM)
	else:
		panel(box,6,8,38,35,BLUE,17,"fff7ce",2)
		label(box,str(d.beasts[id]),6,8,38,35,21,CREAM)
	return box

func side_btn(x,y,id,txt,fn):
	var b=group(lower,x,y,121,134)
	surface(b,11,3,99,99,"fffdf4","fffbef",50,1,4)
	icon(b,id,9,-1,104)
	label(b,txt,0,100,121,43,26,INK)
	hit(b,0,0,121,135,fn,b)

func roll():
	if busy or modal!="" or d.pending!=-1:return
	if not game.toss(pilot.reserve if pilot.active else 0):
		if not check_extra():
			if pilot.active:pilot.finish()
			else:market.shortage()
		return
	busy=true
	fit_balance(hud_energy,balance_text(),25,80)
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
	fit_balance(hud_cash,countstr(d.coins),30,111)
	fit_balance(hud_energy,balance_text(),25,80)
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
		tw.tween_property(n,"position",Vector2(263,top+38),0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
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
	bg.color=Color(0.036,0.115,0.23,opacity*0.89)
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
	p.name="Sheet"
	surface(p,0,0,624,height,"ffffff","fff9ef",42,6,14)
	if heading.is_empty():
		surface(p,0,0,624,125,"188399","126781",38)
	else:
		label(p,heading,29,20,503 if closable else 566,87,42,INK,"",0,0 if closable else 1)
		panel(p,30,120,564,2,"e3e9e8",1)
	if closable:
		var end=group(p,534,23,68,68)
		panel(end,0,0,68,68,"edf2f3",34)
		for angle in [-0.7854,0.7854]:
			var line=panel(end,15,31,38,6,"46637b",3)
			line.pivot_offset=Vector2(19,3)
			line.rotation=angle
		hit(end,-6,-6,80,80,dismiss,end)

	enter(p)
	return p



# Village, journey and quest pages
var lot_layer
var income_label
var lot_tags=[]
var village_list
var list_y
var landmark_images=[]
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
	table_y=top+126+slack*0.69
	table=mount(world,table_y)
	table.village(game,city,town_levels,true,true)
	topbar()
	var title=group(world,0,top+123,720,75)
	var name_tag=game.destination(city)
	var stage_label=label(title,"%02d  ·  %s"%[city%Region.PER+1,name_tag],43,0,634,63,38,"ffffff","174465",5)
	stage_label.name="TownTitle"
	lot_layer=group(world,0,table_y,720,720)
	list_y=tab_top-356
	village_list=group(world,0,list_y,720,356)
	# Reuse one static miniature per site through all five upgrade steps.
	for i in 5:
		var thumbnail=View.instantiate()
		world.add_child(thumbnail)
		thumbnail.landmark_thumbnail(city,i)
		landmark_images.append(thumbnail.get_texture())
	build_list()
	if visited_city<0 and game.progress()==25 and not d.finished:complete()

func build_list():
	clear(village_list)
	clear(lot_layer)
	lot_tags.clear()
	var sheet=group(village_list,0,0,720,356)
	var built=game.progress() if visited_city<0 else 25
	surface(sheet,23,5,337,79,"ffffff","fffaf0",38,2,5)
	meter(sheet,85,25,253,39,built/25.0,"%d / 25"%built,"21c7a3")
	icon(sheet,VILLAGE_ICON[d.country],23,0,86)
	var inc=surface(sheet,381,4,316,81,"ffffff","fff7e4",38,4,5)
	if visited_city>=0:
		icon(inc,5,18,8,61)
		label(inc,t("세계 지도","World map"),83,5,211,65,31,INK)
		hit(inc,0,0,316,81,atlas,inc)
	else:
		icon(inc,0,15,10,56)
		income_label=label(inc,t("수익 받기","Collect")+"  +"+countstr(game.income()),76,5,219,65,27,JADE)
		hit(inc,0,0,316,81,collect_gold,inc)
	for i in 5:
		var level=town_levels[i]
		var value=game.cost(i) if level<5 else 0
		var ready=level<5 and d.coins>=value
		var cb=upgrade.bind(i)
		var card=surface(sheet,13+i*140,106,133,233,"fffef9","f3f9fa",23,3,5)
		for j in 5:
			panel(card,19+j*20,15,14,12,"17ba9d" if j<level else "d3e1e7",6)
		var thumbnail=place(card,TextureRect.new(),13,31,107,103)
		thumbnail.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		thumbnail.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumbnail.texture=landmark_images[i]
		var title=game.text(Region.BUILDINGS[table.city][i])
		label(card,title,6,133,121,38,23,INK)
		if level==5:
			panel(card,7,175,119,47,"ccf4e8",16)
			label(card,t("완성!","MAX"),7,174,119,47,25,JADE)
		else:
			panel(card,7,175,119,47,"059c80" if ready else "dee8ec",16)
			icon(card,0,10,180,36)
			label(card,countstr(value),45,174,77,47,24,"ffffff" if ready else MUTED)
			hit(card,0,0,133,233,cb,card).accessibility_name=title+" "+countstr(value)
		var tag=group(lot_layer,0,0,62,62)
		var symbol="+" if level==0 else str(level)
		var tag_size=56 if level==0 else 43
		var offset=(62-tag_size)*0.5
		panel(tag,offset,offset,tag_size,tag_size,"079d87" if ready else "284766d8",tag_size/2,"fffef6",3,3)
		label(tag,symbol,0,-1,62,62,36 if level==0 else 25,"ffffff")
		if level<5:hit(tag,-10,-8,82,81,cb,tag)
		else:tag.visible=false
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
	fit_balance(hud_cash,countstr(d.coins),30,111)
	build_list()
	if game.progress()==25 and not d.finished:complete()

func collect_gold():
	if visited_city>=0:return
	var coins=game.collect()
	if coins==0:
		toast(t("건물 레벨마다 분당 1냥 · 최대 8시간","1 coin per level each minute, up to 8h"),0)
		return
	sfx("coin")
	fit_balance(hud_cash,countstr(d.coins),30,111)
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
	panel(p,x-2,y-2,w+4,h+4,"ffffff",5,"dce6e8",1,2)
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
	surface(q,0,0,674,90,"ffffff","fffaf2",32,3,6)
	flag(q,d.country,29,21,62)
	label(q,game.text(Region.COUNTRIES[d.country]),116,0,411,86,39,INK,"",0,0)
	icon(q,VILLAGE_ICON[d.country],500,-5,93)
	for side in [-1,1]:
		var stroke=panel(q,609+side*9,40,30,7,BLUE,4)
		stroke.pivot_offset=Vector2(15,4)
		stroke.rotation=side*(0.69 if expanded else -0.69)
	hit(q,0,0,674,92,dismiss if expanded else open_countries,q)

func open_countries():
	modal="countries"
	var overlay=shade(0.48)
	hit(overlay,0,0,720,H,dismiss)
	nation_button(overlay,true)
	country_menu=group(overlay,22,top+236,676,797)
	surface(country_menu,0,0,676,793,"ffffff","fffaf1",36,4,10)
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
		panel(q,2,1,204,178,"d6f6ed" if chosen else "edf4f8",24,JADE,3 if chosen else 0)
		icon(q,VILLAGE_ICON[i],53,2,100)
		flag(q,i,14,17,40)
		label(q,game.text(Region.COUNTRIES[i]),6,93,195,42,28,INK)
		var n=game.completed_count(i)
		icon(q,13,53,136,30)
		label(q,"%d / %d"%[n,Region.PER],88,129,66,43,24,JADE if chosen else MUTED)
		if done:icon(q,13,157,6,43)
		elif chosen:icon(q,portrait(d.companion),154,4,48)
		hit(q,0,0,209,181,destination_tab.bind(i,true),q)
	country_menu.pivot_offset=Vector2(338,0)
	country_menu.scale.y=0.12
	country_menu.create_tween().tween_property(country_menu,"scale:y",1.0,0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func atlas():
	reset_page("map")
	paint("paper")
	nav()
	topbar()
	nation_button(world,false)
	var y=top+241
	var step=(tab_top-y-91)/4
	for k in Region.PER:
		var i=d.country*Region.PER+k
		var here=game.lvl()==i
		var done=k<d.stage or d.finished
		var cell=group(world,24+(k%2)*345,y+(k/2)*step,327,step-14)
		var h=step-15
		panel(cell,0,0,327,h,"08a98f" if here else "ffffff",27,"",0,5)
		var clip=panel(cell,5,5,317,h-11,"ffffff",23)
		clip.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
		var thumb=place(clip,TextureRect.new(),0,0,317,h-54)
		thumb.texture=scenery(i)
		thumb.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		if k>d.stage:thumb.modulate=Color("e2edf9")
		panel(clip,0,h-60,317,56,"08a98f" if here else "ffffff",0)
		badge(cell,15,14,42,str(k+1),JADE if here else "1f4257d4")
		if Region.is_capital(i):capital_mark(cell,263,15,43)
		label(cell,game.destination(i),10,h-59,307,54,26,"ffffff" if here else INK)
		if done or here:icon(cell,13 if done else portrait(d.companion),253,h-117,65)
		hit(cell,0,0,327,h,preview.bind(i),cell)
	var note=t("건물 5채를 완성하면 다음 지역이 열려요","Finish five buildings to unlock the next stop.")
	if d.finished:note=t("일주 완료!  ·  다른 나라로 떠나 보세요","Tour complete!  •  Explore another country")
	panel(world,26,tab_top-76,208,52,"caeee5",24)
	label(world,t("윷판 수입 %d%%","Board pay %d%%")%Region.BOARD_PAY[d.stage],34,tab_top-78,192,54,24,"076c63")
	label(world,note,241,tab_top-79,460,59,23,MUTED)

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
	paint("paper")
	nav()
	topbar()
	var total=0
	for done in d.claimed:
		if done:total+=1
	surface(world,26,top+150,668,tab_top-top-180,"ffffff","fffef9",39,4,9)
	label(world,t("오늘의 임무","Daily quests"),62,top+161,430,94,43,INK,"",0,0)
	icon(world,13,526,top+183,46)
	label(world,"%d / 5"%total,570,top+162,86,86,30,BLUE)
	var h=tab_top-top-311
	var sheet=group(world,43,top+266,634,h)
	surface(sheet,6,0,622,147,"287ba5","17547c",29)
	icon(sheet,blossom_chest(),18,-8,151)
	label(sheet,t("출석 선물","Daily gift"),177,14,249,58,36,"ffffff","",0,0)
	label(sheet,"+"+countstr(game.daily_reward())+t("냥   ·   윷 +3","   •   +3 throws"),177,70,248,51,25,PALE,"",0,0)
	action(sheet,t("받음","Done") if d.gift else t("열기","Open"),436,34,171,80,daily,"gray" if d.gift else "orange",32)
	var tasks=[t("윷 던지기","Toss the sticks"),t("마을 건설","Build in town"),t("상단 잡기","Catch a rival"),t("말 업기","Stack runners"),t("한 바퀴 완주","Finish a lap")]
	var step=(h-164)/5.0
	for i in 5:
		var mid=161+(i+0.5)*step
		var goal=game.GOALS[i]
		var progress=mini(d.quests[i],goal)
		var can=progress>=goal and not d.claimed[i]
		if i>0:panel(sheet,14,mid-step/2,606,2,"e6ecee",1)
		panel(sheet,12,mid-47,94,94,["fff0d6","d3f5e9","ede4fe","ffded2","d7effd"][i],47)
		icon(sheet,[1,7,6,portrait(d.team.back()),VILLAGE_ICON[d.country]][i],13,mid-46,92)
		label(sheet,tasks[i],126,mid-51,283,55,32,INK,"",0,0)
		panel(sheet,126,mid+19,174,15,"e4ebee",8)
		if progress:panel(sheet,126,mid+19,174.0*progress/goal,15,"14bf99",8)
		label(sheet,"%d / %d"%[progress,goal],307,mid+4,86,43,24,MUTED)
		if d.claimed[i]:
			label(sheet,t("수령 완료","Claimed"),419,mid-29,192,54,28,JADE)
		elif can:
			action(sheet,countstr(game.mission_reward(i)),415,mid-42,193,83,claim.bind(i),"green",32,0)
		else:
			icon(sheet,0,456,mid-28,56)
			label(sheet,countstr(game.mission_reward(i)),516,mid-32,100,64,31,MUTED,"",0,0)
			hit(sheet,414,mid-45,198,90,claim.bind(i))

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
	surface(p,24,145,576,708,"7356bc","402457",38,5,6)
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
	panel(p,31,735,562,142,"e8f6f2",24)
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
	icon(p,16,37,128,137)
	label(p,game.rival_title(),174,135,404,56,34,INK)
	label(p,t("같은 보물 3개를 모아요!","Find three of a kind!"),176,192,400,52,27,"49637d")
	for k in 3:
		var prize=2-k
		var row=group(p,36,270+k*75,552,67)
		panel(row,0,0,552,67,["e4f2ff","fff0ca","edf4f5"][k],21)
		for j in 3:
			var n=icon(row,PRIZES[prize],23+68*j,2,63)
			meters.push_front(n)
		label(row,"+"+countstr(game.payout(game.LOOT[prize])),247,0,274,67,37,["11579c","9c5206",INK][k],"",0,2)
	surface(p,30,510,564,481,"35628c","1d3058",37,5,6)
	for i in 12:
		var door=group(p,49+i%4*133,529+i/4*149,126,139)
		door.pivot_offset=door.size/2
		doors.append(door)
		if i in e.opened:show_loot(door,e.vault[i])
		else:
			panel(door,5,7,116,126,"10294880",23)
			icon(door,37,2,8,122)
			hit(door,0,0,126,139,pick_safe.bind(i),door)
	update_vault(e)

func update_vault(e):
	var counts=[0,0,0]
	for k in e.opened:counts[e.vault[k]]+=1
	for k in 3:
		for j in 3:meters[k*3+2-j].modulate=Color.WHITE if j<counts[k] else Color("6c82a442")

func show_loot(door,prize):
	clear(door)
	surface(door,6,8,114,125,"132747","27517a",24)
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
	surface(p,24,282,576,315,"ffc444","ef9336",42,7,9)
	surface(p,33,290,558,290,"c44164","762456",35)
	for k in 12:
		for y in [303,554]:
			var bulb=panel(p,55+k*45,y,17,17,"fff9d7" if k%2 else "ffb278",9)
			var light=bulb.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			light.tween_property(bulb,"modulate",Color("ffad69" if k%2 else "ffffea"),0.65)
			light.tween_property(bulb,"modulate",Color.WHITE,0.65)
	for j in 3:
		var x=55+j*175
		panel(p,x-4,328,170,219,"441941",18,"ffcc76",4)
		var window=group(p,x+4,335,154,204)
		window.clip_contents=true
		grad(window,0,0,154,204,"ffffff","fff0ca")
		var strip=group(window,0,0,154,204)
		strips.append(strip)
		var steps=9+3*j
		for k in range(-1,steps+2):
			var symbol=(k+j+3)%3 if k!=steps else e.reels[j]
			icon(strip,SYMBOLS[symbol],3,27+k*170,148)
		grad(window,0,0,154,32,"6427454d","64274500")
		grad(window,0,172,154,32,"64274500","6427454d")
	for k in 3:
		var q=group(p,28+k*191,626,184,109)
		panel(q,0,0,184,109,["edf4f6","dcf7ee","fff0c4"][k],21)
		label(q,[t("기본","Base"),t("2개 일치","Match 2"),t("3개 일치","Match 3")][k],7,5,170,46,26,BLUE)
		label(q,"+"+countstr(game.payout(game.attack_value(i,k+1))),6,47,172,53,33,[INK,"057b66","924a08"][k])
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
	panel(p,57,323,510,58,"e3f4f6",27)
	icon(p,spirit_icon(d.npc.spirit),66,318,65)
	label(p,game.rival_title(),135,323,409,58,30,BLUE)
	var details=t("항아리 두 개를 열었어요","Two jars opened")
	if r.get("vault",false):
		details=[t("엽전","Coins"),t("금괴","Gold bars"),t("푸른 보석","Sapphires")][r.detail]+t(" 3개를 찾았어요!","  •  Three of a kind!")
	if r.has("round"):
		details=festival.title(r.round)+"   ·   "+[t("엽전","Coins"),t("금괴","Gold bars"),t("푸른 보석","Sapphires")][r.detail]
	if j>0:
		details=game.text(Region.BUILDINGS[d.npc.city][r.detail])+("   ·   Lv. "+str(d.npc.build[r.detail]) if j==1 else t("   ·   위로금 지급","  •  Small reward"))
		if j==1 and r.matches>1:details+=t("   ·   %d개 일치!","  •  Match %d!")%r.matches
	label(p,details,21,383,582,56,28,BLUE)
	label(p,"+"+countstr(r.money)+t("냥"," coins"),12,439,600,83,53,INK)
	label(p,t("신수 별 +1   ·   %d턴 뒤 반격","Spirit star +1   •   Counter in %d turns")%d.counter,22,521,580,54,27,JADE)
	action(p,t("윷판으로","Back to board"),110,602,404,100,play,"green",40,1)
	sfx("win",1.08,-5)
	burst(Vector2(360,H/2-102),0,26)

func postcard(p,city,levels,y,h,animate=true):
	var frame=panel(p,29,y,566,h,"ffffff",25)
	frame.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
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
		surface(p,136,323,352,78,"187e97","145072",39,4,4)
		icon(p,3,149,335,54)
		icon(p,3,421,335,54)
		label(p,t("보상 %d배","Rewards ×%d")%chests,204,324,216,76,48,PALE).name="ChestMultiplier"
		line+=t("냥     윷 +","     Throws +")+str(game.CHEST_THROWS*chests)
	else:
		icon(p,2,190,151,248)
		line+=t("냥"," coins")
	label(p,line,21,404,582,87,52,INK).name="RewardTotal"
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
		fit_balance(hud_cash,countstr(d.coins),30,111)
		fit_balance(hud_energy,balance_text(),25,80)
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
		var active_color="007461" if current else (INK if v<=d.energy else "6d8299")
		panel(q,0,0,272,125,"d9f8ec" if current else "eef4f8",24,"08b195" if current else "",4 if current else 0)
		if current:
			panel(q,229,14,26,26,"04ac8e",13)
			panel(q,236,21,12,12,"ffffff",6)
		label(q,"×"+str(v),7,5,258,62,48,active_color)
		label(q,t("윷 %d개","%d throws")%v,7,65,258,44,25,active_color)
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
		panel(cell,0,0,262,92,"edf4f7",19)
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
	surface(p,27,144,570,188,"287789","105172",29)
	icon(p,18,30,144,177)
	label(p,t("해태 수호신  %d / 3","Haetae  %d / 3")%d.guards,205,156,372,58,36,PALE)
	var warning=t("다음 반격까지 %d턴","Counter in %d turns")%d.counter if d.counter else t("6시간마다 상대가 찾아와요","A rival visits every 6 hours")
	label(p,warning,196,210,390,46,26,CREAM)
	label(p,t("해태 칸과 출석 선물로 충전","Recharge on guard tiles or daily"),191,261,400,49,24,"b1ffef")
	label(p,t("새로운 상대를 만나 보세요","Meet a new rival"),26,338,572,55,34,INK)
	label(p,t("주머니를 잡으면 가끔 원정! 완주하면 방문권 +1","A catch may start a visit. One pass per lap."),22,393,580,45,25,BLUE)
	action(p,t("무작위 방문   ×%d","Random visit   ×%d")%d.passes,76,458,472,92,dispatch,"orange" if d.passes>0 else "gray",37,16)
	panel(p,31,578,562,274,"eaf3f7",27)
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
	label(p,("+" if safe else "−")+countstr(d.notice.amount)+t("냥"," coins"),30,451,564,79,48,INK)
	label(p,t("남은 수호신  %d / 3","Guards left   %d / 3")%d.guards,22,522,580,48,29,JADE)
	action(p,t("확인","Continue"),117,594,390,95,continue_turn,"green",39)
	sfx("spark" if safe else "cast",0.91)

func continue_turn():
	game.acknowledge()
	play()

func parade(preview_only=false):
	var p=dialog("guide" if preview_only else "parade",t("왕의 행차","Royal parade"),841,preview_only)
	surface(p,25,142,574,338,"a187eb","62429f",35)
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
			panel(q,0,0,174,193,"d4f8e8" if i in d.found else "fff1d0",29,"56cba8" if i in d.found else "ffc463",3)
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
		panel(p,45,367+i*77,534,66,"eaf3f5",21)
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
		if i>0:panel(p,49,y-5,526,2,"e2ebed",1)
		label(p,opts[i],55,y,244,98,32,INK,"",0,0)
		var s=Locale.NATIVE[d.lang] if i==0 else (t("켜짐","On") if vals[i] else t("꺼짐","Off"))
		if i==0:
			label(p,s,302,y,219,98,31,"007968","",0,2)
			for side in [-1,1]:
				var line=panel(p,544,y+46+side*7,23,6,BLUE,3)
				line.pivot_offset=Vector2(11.5,3)
				line.rotation=-side*0.78
		else:
			var on=vals[i]
			panel(p,466,y+20,108,58,"06b895" if on else "96acbc",29)
			panel(p,521 if on else 471,y+25,48,48,"ffffff",24,"",0,3)
		var option=hit(p,39,y,546,100,toggle.bind(i))
		option.accessibility_name=opts[i]+"  "+s
	if section!="home":action(p,t("시작 화면","Title"),50,622,250,91,home,"orange",33)
	action(p,t("게임 방법","How to play"),316 if section!="home" else 145,622,266 if section!="home" else 334,91,help_page,"blue",33)
	if guest:
		# Guest account linking is not wired to the title sign-in flow.
		google_button(p,50,730,532,86,func():pass)
	var privacy=t("개인정보처리방침","Privacy Policy")
	label(p,privacy,50,730+extra,532,86,29,"106c9b")
	hit(p,50,730+extra,532,86,open_privacy_policy).accessibility_name=privacy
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
		if i%2==0:panel(p,23,y,578,151,"eaf4f6",26)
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
	fit_balance(hud_energy,balance_text(),25,80)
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
