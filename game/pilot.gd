extends Node
## Local rule-based player. Decisions only use visible tiles, public hints and
## cards this player has already flipped. Never initiates a purchase or an ad.
const MODES=[["순서대로 완주","Finish in order"],["고르게 이동","Take turns"],["업기 우선","Stack first"],["보상 우선","Chase prizes"]]
const NOTES=[
	["첫 신수부터 차례로 완주해요","Finish one runner before the next"],
	["가장 적게 움직인 말부터 골라요","Move the least-used runner first"],
	["같은 칸에 모여 배율을 키워요","Land on friends and increase stacks"],
	["주머니와 상자, 완주 보상을 노려요","Look for pouches, chests and laps"]]
const PRESETS=[0,5,10,20]
const MINT="d9f7ee"
const TEAL="00796b"
var ui
var game
var d
var active=false
var shield
var remaining_label
var reserve=0
var mode=0
var waited=0.0
var turns=0
var moves=[0,0,0,0]
var leader=0
var memory={}
var begin_coins=0
var selector
var step_label
var preset_row

func setup(parent):
	ui=parent
	game=ui.game
	d=game.data

func t(a,b):
	return game.text([a,b])

func configure():
	if active or ui.busy:return
	if is_instance_valid(ui.current_toast):ui.current_toast.queue_free()
	reserve=mini(d.reserve,d.energy)
	mode=d.strategy
	var p=ui.dialog("pilot",t("AI 자동 진행","AI play"),1085)
	ui.label(p,t("남길 윷","Minimum to keep"),36,142,349,50,32,ui.INK,"",0,0)
	var balance=t("보유  %s개","Have  %s")%ui.countstr(d.energy)
	var width=minf(160,ui.typeface(balance).get_string_size(balance,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x+10)
	ui.icon(p,1,542-width,143,44)
	ui.label(p,balance,589-width,142,width,48,25,ui.MUTED,"",0,2)
	ui.panel(p,32,205,560,102,"e9f3f5",29)
	for i in 4:
		var value=[-10,-1,1,10][i]
		var text=("+" if value>0 else "−")+str(absi(value))
		var key=ui.group(p,[43,138,397,492][i],216,89,80)
		ui.surface(key,0,0,89,80,"ffffff","f7fcff",20,3,2)
		ui.label(key,text,2,-2,85,80,31,TEAL if value>0 else ui.BLUE)
		ui.hit(key,-2,-5,93,90,adjust.bind(value),key).accessibility_name=text
	step_label=ui.label(p,"",231,214,162,84,48,ui.INK)
	preset_row=ui.group(p,32,322,560,72)
	update_reserve()
	ui.label(p,t("이동 방식","Choose a play style"),36,407,552,61,32,ui.INK,"",0,0)
	selector=ui.group(p,32,471,560,400)
	update_options()
	ui.label(p,t("한 번에 윷 %d개  ·  남길 윷은 쓰지 않아요","Cost %d  •  Stops before dropping below reserve")%d.rate,30,881,564,46,24,ui.MUTED)
	ui.action(p,t("AI 시작","Start AI"),40,945,544,101,start,"green",39)

func update_reserve():
	step_label.text=ui.countstr(reserve)
	var width=ui.typeface(step_label.text).get_string_size(step_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,48).x
	step_label.add_theme_font_size_override("font_size",mini(48,floori(48*156/maxf(width,1))))
	ui.clear(preset_row)
	for j in PRESETS.size():
		var value=PRESETS[j]
		var current=reserve==value
		var key=ui.group(preset_row,143*j,0,131,72)
		ui.panel(key,0,3,131,66,TEAL if current else "edf3f6",26)
		ui.label(key,str(value),4,0,123,72,29,"ffffff" if current else ui.BLUE)
		ui.hit(key,0,-3,131,78,preset.bind(value),key).accessibility_name=str(value)

func update_options():
	ui.clear(selector)
	for i in 4:
		var cell=ui.group(selector,0,i*100,560,98)
		var chosen=mode==i
		var title=game.text(MODES[i])
		if chosen:
			ui.panel(cell,0,0,560,98,MINT,25,"71d5bf",2)
			ui.panel(cell,500,28,42,42,"039e87",21)
			var tick=Line2D.new()
			tick.points=PackedVector2Array([Vector2(511,49),Vector2(518,56),Vector2(531,42)])
			tick.width=5
			tick.begin_cap_mode=Line2D.LINE_CAP_ROUND
			tick.end_cap_mode=Line2D.LINE_CAP_ROUND
			tick.antialiased=true
			cell.add_child(tick)
			ui.label(cell,game.text(NOTES[i]),96,50,393,39,23,"295e65","",0,0)
		else:
			if i<3 and mode!=i+1:ui.panel(cell,96,98,440,2,"e1eaed",1)
			ui.panel(cell,504,32,34,34,"ffffff",17,"c1d2dc",3)
		ui.icon(cell,[ui.portrait(d.team[0]),5,23,2][i],14,14,70)
		ui.label(cell,title,96,6 if chosen else 24,389,49,30,TEAL if chosen else ui.INK,"",0,0)
		ui.hit(cell,0,0,560,98,select.bind(i),cell).accessibility_name=title

func adjust(by):
	preset(reserve+by)

func preset(value):
	reserve=clampi(value,0,d.energy)
	update_reserve()

func select(i):
	mode=i
	update_options()

func start():
	if active or ui.section!="board" or ui.busy:return
	if game.locked():
		ui.dismiss()
		ui.check_extra()
		return
	if not game.affordable() or d.energy==0:
		ui.market.shortage()
		return
	if d.energy<=reserve or not game.affordable(reserve):
		ui.toast(t("남길 윷을 줄이거나 윷을 충전하세요","Lower the reserve or add throws"),30)
		return
	d.reserve=reserve
	d.strategy=mode
	game.save()
	leader=0
	moves=[0,0,0,0]
	turns=0
	begin_coins=d.coins
	memory.clear()
	active=true
	waited=0.2
	ui.dismiss()
	shield=ui.group(ui.root_ui,-500,-300,1720,ui.H+600)
	shield.mouse_filter=Control.MOUSE_FILTER_STOP
	var row=ui.group(shield,500,300+ui.tab_top,720,140)
	ui.panel(row,-160,0,1040,195+ui.foot,"fffdf6",0,"",0,7)
	ui.panel(row,29,22,69,45,MINT,21)
	ui.label(row,"AI",29,22,69,45,27,TEAL)
	ui.label(row,game.text(MODES[mode]),110,17,312,54,30,ui.INK,"",0,0)
	remaining_label=ui.label(row,"",29,71,393,44,25,ui.MUTED,"",0,0)
	update_progress()
	ui.action(row,t("AI 멈추기","Stop AI"),438,20,253,92,stop,"red",32)

func stop():
	if not active:return
	active=false
	if is_instance_valid(shield):
		shield.mouse_filter=Control.MOUSE_FILTER_IGNORE
		shield.queue_free()
	if not ui.busy and ui.modal=="" and not ui.closing:
		ui.toast(t("AI 중지  ·  윷 %s개 남음","Paused   •   %s throws left")%ui.countstr(d.energy),30)

func finish():
	stop()
	if is_instance_valid(ui.current_toast):ui.current_toast.queue_free()
	var p=ui.dialog("summary",t("AI 진행 완료","AI finished"),710)
	ui.panel(p,226,152,172,172,MINT,86)
	ui.icon(p,ui.portrait(d.companion),215,133,194)
	ui.label(p,game.text(MODES[mode])+t("    ·    %d턴","    •    %d turns")%turns,28,328,568,59,32,ui.INK)
	ui.label(p,t("남은 윷 %s개   ·   최소 %s개","%s throws left   •   Reserve %s")%[ui.countstr(d.energy),ui.countstr(reserve)],32,467,560,63,27,ui.MUTED)
	var net=d.coins-begin_coins
	var change=("−" if net<0 else "+")+ui.countstr(absi(net))
	var text=change+t("냥"," coins")
	var width=minf(446,ui.typeface(text).get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,47).x+14)
	ui.icon(p,0,312-width/2-35,395,67)
	ui.label(p,text,312-width/2+38,390,width,77,47,"c53a4d" if net<0 else TEAL)
	ui.action(p,t("확인","Done"),80,558,464,101,ui.dismiss,"green",37)

func decide():
	var best=[]
	var board=game.tiles()
	var high=-999999999
	for i in d.team.size():
		var friends=game.group(i)
		for shortcut in game.options(i):
			var path=game.route(i,shortcut)
			var end=path.steps.back()
			var stack=game.group(d.slots.find(end)).size() if end!=0 and end in d.slots else 0
			var prize=60*int(path.lap)+73*int(end in d.foes)+46*int(end in board.chests)+26*int(end in board.sticks)+11*int(end in board.blooms)
			if end in game.GUIDE and d.guards<game.MAX_GUARD:prize+=21
			var score=prize+int(shortcut)
			match mode:
				0:
					var distance=d.team.size()
					for j in friends:distance=mini(distance,posmod(j-leader,d.team.size()))
					score+=(-distance*1000)+200*int(shortcut)
				1:
					var low=moves[i]
					for j in friends:low=mini(low,moves[j])
					score-=low*1000+i*10
				2:score+=stack*300+1000*int(stack>0)+friends.size()*90
				3:score=(prize+45)*game.multiplier(friends.size()+stack)
			if game.is_toll(end):score-=10000
			if score>high:
				high=score
				best=[i,shortcut,path.lap]
	return best

func play_pair():
	var available=[]
	for k in 6:
		if k not in d.found and k!=ui.puzzle_pick:available.append(k)
	var choice=available[0]
	if ui.puzzle_pick!=-1:
		for k in available:
			if memory.get(k,-1)==memory.get(ui.puzzle_pick,-2):
				choice=k
				break
			if not memory.has(k):choice=k
	else:
		for k in available:
			if not memory.has(k):choice=k
			for b in available:
				if b!=k and memory.has(k) and memory.get(b)==memory[k]:
					choice=k
					break
			if choice==k and memory.has(k):break
	ui.flip(choice)
	if not d.puzzle.is_empty():memory[choice]=d.puzzle[choice]

func update_progress():
	var text=t("%d턴   ·   윷 %s개   ·   목표 %s","%d turns   •   %s left   •   Keep %s")%[turns,ui.countstr(d.energy),ui.countstr(reserve)]
	if text==remaining_label.text:return
	remaining_label.text=text
	var width=ui.typeface(text).get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x
	remaining_label.add_theme_font_size_override("font_size",mini(25,floori(25*385/maxf(width,1))))

func _process(delta):
	if not active:return
	if ui.section!="board" or ui.closing:
		stop()
		return
	update_progress()
	if ui.busy or ui.puzzle_lock:return
	waited-=delta
	if waited>0:return
	waited=0.48 if not d.fast else 0.23
	match ui.modal:
		"parade","notice":ui.continue_turn()
		"reward":ui.play()
		"raid":
			var e=d.encounter
			if e.mode=="":
				ui.mission(1 if mode==3 else 0)
			elif e.mode=="raid" and e.get("round","vault")!="vault":
				ui.festival.autoplay()
			elif e.mode=="raid" and e.has("vault"):
				var pick=(turns+e.opened.size()*5)%12
				while pick in e.opened:pick=(pick+1)%12
				ui.pick_safe(pick)
			elif e.mode=="raid":
				var pick=turns%5 if e.opened.is_empty() else e.get("clues",[0])[0]
				if pick in e.opened:pick=(pick+1)%5
				ui.smash(pick,ui.jar_nodes[pick])
			else:
				var target=(e.hint+1)%5
				for i in 5:
					if i!=e.hint and d.npc.build[i]>d.npc.build[target]:target=i
				if e.get("target",-1)>=0:ui.spin()
				else:ui.choose_target(target)
		"puzzle":play_pair()
		"":
			if d.pending>=0:
				var move=decide()
				if move.is_empty():
					stop()
					return
				for j in game.group(move[0]):moves[j]+=1
				if move[2]:leader=(move[0]+1)%d.team.size()
				turns+=1
				memory.clear()
				ui.move_hero(move[0],move[1])
			elif ui.check_extra():return
			elif d.energy<=reserve or not game.affordable(reserve):finish()
			else:ui.roll()
		_:stop()
