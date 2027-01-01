extends Node
## Short first-run tour using the live board, roll and capture animations.
const INK="213853"
const MUTED="45627c"
const JADE="007969"
const Basics=preload("res://game/yut_basics.gd")
const Display=preload("res://game/prize_display.gd")
var ui
var game
var d

func setup(parent):
	ui=parent
	game=ui.game
	d=game.data

func t(ko,en):
	return game.text([ko,en])

func resume():
	if is_instance_valid(ui.current_toast):ui.current_toast.queue_free()
	match d.intro:
		game.Intro.WELCOME:greet()
		game.Intro.RULES:show_rules()
		game.Intro.THROW:coach(false)
		game.Intro.MOVE:coach(true)
		game.Intro.REWARD:reward()

func greet():
	var p=ui.dialog("intro",t("윷topia에 온 걸 환영해!","Welcome to Yutopia!"),864,false)
	Display.stage(ui,p,31,143,562,316,"8ce3e3",32,273,0.5,true)
	Display.portrait(ui,p,ui.portrait(d.companion),312,278,287,true)
	ui.surface(p,94,427,436,63,"078d82","007869",32,3,5)
	ui.label(p,t("첫 신수 선물","First spirit")+"  ·  "+game.text(game.BEASTS[d.companion]),108,426,408,62,31,"ffffff")
	ui.label(p,t("윷을 던져 엽전을 모으고","Toss the sticks to earn coins")+
		"\n"+t("건물 5채를 완성해 마을을 키워요!","Finish five buildings to grow your village!"),30,505,564,100,31,INK)
	ui.panel(p,58,611,508,70,"fff0cb",24)
	ui.icon(p,30,64,606,79)
	ui.label(p,t("연습을 마치면 윷 %d개 선물!","Finish the lesson for %d throws!")%game.INTRO_GIFT,142,611,406,70,29,"96501c")
	ui.action(p,t("시작하기","Let’s play"),83,709,458,103,begin,"green",40)

func begin():
	if game.begin_intro():resume()

func show_rules(replay=false):
	var p=ui.dialog("guide" if replay else "intro",t("윷놀이 첫걸음","How to play Yut"),1140,replay)
	var basics=Basics.new()
	p.add_child(basics)
	basics.setup(ui,p)
	ui.action(p,t("확인","Got it!") if replay else t("직접 던져 보기","Try a toss"),73,1014,478,95,ui.help_page.bind(0) if replay else next_step,"green",37,1)

func next_step():
	if game.finish_rules():resume()

func coach(moving):
	ui.modal="intro"
	var frame=ui.shade(0.46)
	var by=ui.tab_top-201
	# The coach replaces the clock and shortcuts, including their shadows.
	for item in ui.lower.get_children():
		if item is Control and item.visible and (item.position.y<by or item==ui.toss_control):
			item.hide()
			frame.tree_exiting.connect(item.show,CONNECT_ONE_SHOT)
	var y=by-151
	ui.surface(frame,40,y,640,153,"ffffff","fffaf1",39,0,9)
	var tail=ui.panel(frame,345,y+136,30,30,"fffaf1",6)
	tail.pivot_offset=Vector2(15,15)
	tail.rotation=PI/4
	ui.panel(frame,58,y+16,120,120,"ddf6f0" if moving else "ffeaca",60)
	Display.portrait(ui,frame,ui.portrait(d.team[0]) if moving else 30,118,y+74,128)
	ui.label(frame,t("걸! 세 칸 앞으로","Geol! Move 3 spaces") if moving else t("첫 윷은 무료!","First toss is free!"),194,y+16,464,62,38,JADE,"",0,0)
	ui.label(frame,t("신수를 눌러 주머니를 잡아 보세요","Tap your spirit to catch the pouch") if moving else t("아래 버튼을 눌러 윷을 던져요","Tap the button below to toss"),194,y+76,464,54,28,INK,"",0,0)
	var ring=ui.panel(frame,155,by+12,410,173,"ffedb8",39) if moving else ui.panel(frame,143,by+19,434,151,"ffedb8",75)
	var pulse=ring.create_tween().set_loops()
	pulse.tween_property(ring,"modulate:a",0.45,0.52)
	pulse.tween_property(ring,"modulate:a",1.0,0.48)
	if moving:
		ui.runner_card(frame,0,by+23,true)
		ui.hit(frame,155,by+10,410,171,try_move).accessibility_name=t("잡기!","Catch!")
	else:
		ui.launch_pad(frame,by,t("윷 던지기","TOSS!"),try_toss,true)

func try_toss():
	if d.intro!=game.Intro.THROW:return
	ui.dismiss()
	ui.roll()

func try_move():
	if d.intro!=game.Intro.MOVE:return
	ui.dismiss()
	ui.choose(0)

func reward():
	var p=ui.dialog("intro",t("첫 번째 잡기 성공!","First catch!"),978,false)
	var rows=[
		[ui.portrait(d.companion),t("신수","Spirits"),t("완주할 때마다 신수의 능력이 발동해요","Each spirit earns a bonus every lap")],
		[16,t("공격","Attack"),t("원정에서 상대 마을을 공격해 엽전을 얻어요","Visit a rival village and attack for coins")],
		[18,t("수비","Defense"),t("해태 한 마리가 공격 한 번을 막아 줘요","Each Haetae blocks one attack")]]
	for j in rows.size():
		var row=rows[j]
		var y=147+149*j
		ui.panel(p,38,y+5,124,124,["d6f3e9","ffe5dc","deedff"][j],62)
		ui.icon(p,row[0],36,y+1,128)
		ui.label(p,row[1],183,y+11,401,53,34,INK,"",0,0)
		ui.label(p,row[2],183,y+65,401,53,27,MUTED,"",0,0)
		if j<2:ui.panel(p,183,y+141,401,2,"e4eaed",1)
	Display.stage(ui,p,32,608,560,173,"ffda7f",29,145,0.19,true)
	Display.portrait(ui,p,31,140,689,175,true)
	ui.label(p,t("신수 선택권 +1","Spirit ticket +1"),222,624,337,57,32,"925016")
	ui.label(p,t("윷","Throws")+"  +"+str(game.INTRO_GIFT),218,671,338,86,50,INK)
	ui.action(p,t("다음","Next"),83,822,458,103,ui.player_name.edit.bind(true),"green",41)

func finish():
	ui.board()
	ui.sfx("win",1.05,-4)
	ui.burst(Vector2(360,ui.H*0.49),13,25)
	ui.sanctuary.ticket_gift()
