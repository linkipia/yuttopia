extends Node
## Short first-run tour using the live board, roll and capture animations.
const BLUE="10375c"
const PALE="fff0b2"
const JADE="007665"
const Basics=preload("res://game/yut_basics.gd")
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
	ui.panel(p,31,148,562,329,"0b5473",34,"ffcf60",4)
	ui.panel(p,44,161,536,303,"79d8cf",26)
	ui.panel(p,52,170,520,115,"ffffff1a",21)
	for j in 6:ui.icon(p,13,72+(j%2)*428,194+92*(j/2),45)
	ui.bob(ui.icon(p,ui.portrait(d.companion),160,142,304),0)
	ui.panel(p,98,418,428,75,BLUE,36,"ffd063",4,3)
	ui.label(p,t("첫 신수 선물","First spirit")+"  ·  "+game.text(game.BEASTS[d.companion]),110,418,404,72,32,PALE)
	ui.label(p,t("윷을 던져 엽전을 모으고","Toss the sticks to earn coins")+
		"\n"+t("건물 5채를 완성해 마을을 키워요!","Finish five buildings to grow your village!"),30,511,564,100,32,BLUE)
	ui.icon(p,30,102,616,66)
	ui.label(p,t("연습을 마치면 윷 %d개 선물!","Finish the lesson for %d throws!")%game.INTRO_GIFT,173,618,363,61,30,JADE)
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
	var frame=ui.shade(0.37)
	var by=ui.tab_top-201
	var y=by-222
	ui.panel(frame,47,y,626,140,BLUE,33,"ffcd52",5,7)
	ui.icon(frame,8 if moving else 30,64,y+9,118)
	ui.label(frame,t("걸! 세 칸 앞으로","Geol! Move 3 spaces") if moving else t("첫 윷은 무료!","First toss is free!"),190,y+8,459,63,37,PALE)
	ui.label(frame,t("호리로 주머니를 잡아 보세요","Tap Hori to catch the pouch") if moving else t("아래 버튼을 눌러 윷을 던져요","Tap the button below to toss"),181,y+70,477,53,28,"ffffff")
	var x=10 if moving else 147
	var w=175 if moving else 426
	var ring=ui.panel(frame,x,by+11,w,170 if moving else 141,"fff5c51c",37,"ffe352",7,4)
	var pulse=ring.create_tween().set_loops()
	pulse.tween_property(ring,"modulate:a",0.56,0.52)
	pulse.tween_property(ring,"modulate:a",1.0,0.48)
	if moving:
		ui.panel(frame,14,by+22,166,150,"182451",29,"ffe6b4",4,4)
		ui.panel(frame,20,by+29,154,91,game.COATS[0],21)
		ui.icon(frame,8,48,by+15,98)
		ui.label(frame,t("잡기!","Catch!"),18,by+118,157,48,29,PALE,BLUE,5)
		ui.hit(frame,x,by+10,w,171,try_move)
	else:
		ui.action(frame,t("윷 던지기","TOSS!"),155,by+17,410,125,try_toss,"orange",49,1)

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
		[ui.portrait(d.companion),t("신수","Spirits"),t("동행한 신수는 별로 키우면 더 강해져요","Spend stars to strengthen your companion")],
		[16,t("공격","Attack"),t("원정에서 상대 마을을 공격해 엽전을 얻어요","Visit a rival village and attack for coins")],
		[18,t("수비","Defense"),t("해태 한 마리가 공격 한 번을 막아 줘요","Each Haetae blocks one attack")]]
	for j in rows.size():
		var row=rows[j]
		var y=147+149*j
		ui.panel(p,30,y,564,137,["bcecdc","ffdcaa","cce9ff"][j],26)
		ui.icon(p,row[0],40,y+6,124)
		ui.label(p,row[1],176,y+11,396,53,33,BLUE,"",0,0)
		ui.label(p,row[2],176,y+64,397,54,27,BLUE,"",0,0)
	ui.panel(p,32,608,560,173,"134871",29,"ffc952",4)
	ui.bob(ui.icon(p,31,56,608,168),0)
	ui.label(p,t("튜토리얼 완료","Lesson complete"),222,625,337,57,33,PALE)
	ui.label(p,t("윷","Throws")+"  +"+str(game.INTRO_GIFT),218,677,338,85,53,"ffffff",BLUE,5)
	ui.action(p,t("다음","Next"),83,822,458,103,ui.player_name.edit.bind(true),"green",41)

func finish():
	ui.board()
	ui.sfx("win",1.05,-4)
	ui.burst(Vector2(360,ui.H*0.49),13,25)
	ui.toast(t("윷","Throws")+"  +"+str(game.INTRO_GIFT),31)
