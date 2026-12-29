extends Node
## Local rule-based player. Decisions only use visible tiles, public hints and
## cards this player has already flipped. Never initiates a purchase or an ad.
const MODES=[["순서대로 완주","Finish in order"],["고르게 이동","Take turns"],["업기 우선","Stack first"],["보상 우선","Chase prizes"]]
const NOTES=[
	["첫 신수부터 차례로 완주해요","Finish one runner before the next"],
	["가장 적게 움직인 말부터 골라요","Move the least-used runner first"],
	["같은 칸에 모여 배율을 키워요","Land on friends and increase stacks"],
	["주머니와 상자, 완주 보상을 노려요","Look for pouches, chests and laps"]]
const BLUE="11365b"
const PALE="ffefad"
const INK="392743"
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

func setup(parent):
	ui=parent
	game=ui.game
	d=game.data

func t(a,b):
	return game.text([a,b])

func configure():
	if active or ui.busy:return
	reserve=mini(d.reserve,d.energy)
	mode=d.strategy
	var p=ui.dialog("pilot",t("AI 자동 진행","AI play"),1085)
	ui.label(p,t("최소로 남길 윷 개수","Minimum to keep"),45,142,355,56,33,BLUE,"",0,0)
	ui.label(p,t("보유  %s개","Have  %s")%ui.countstr(d.energy),383,146,198,50,26,INK)
	ui.panel(p,34,208,556,106,"163858",29,"ffbd44",4)
	for i in 4:
		var value=[-10,-1,1,10][i]
		ui.action(p,("+" if value>0 else "")+str(value),[44,139,397,492][i],220,89,79,adjust.bind(value),"blue",28)
	step_label=ui.label(p,"",229,217,166,85,44,PALE,BLUE,4)
	for j in 4:
		var value=[0,5,10,20][j]
		var title=str(value)
		ui.action(p,title,36+139*j,329,132,61,preset.bind(value),"blue",24)
	ui.label(p,t("AI는 어떻게 움직일까요?","Choose a play style"),35,410,554,59,34,BLUE)
	selector=ui.group(p,33,476,558,447)
	update_options()
	ui.action(p,t("AI 돌리기","Start AI"),71,946,482,100,start,"green",43)

func update_options():
	step_label.text=ui.countstr(reserve)
	ui.clear(selector)
	for i in 4:
		var cell=ui.group(selector,0,i*100,558,94)
		var chosen=mode==i
		ui.panel(cell,0,0,558,94,"0c797c" if chosen else "f7dfb3",23,"ffbf39" if chosen else "ecc488",4 if chosen else 2)
		ui.icon(cell,[ui.portrait(d.team[0]),5,23,2][i],16,6,80)
		ui.label(cell,game.text(MODES[i]),109,4,369,45,30,PALE if chosen else BLUE,"",0,0)
		ui.label(cell,game.text(NOTES[i]),108,48,390,39,23,"ffffff" if chosen else INK,"",0,0)
		ui.panel(cell,497,26,42,42,"fbf4da",21,"ffc442" if chosen else "c99c6b",4)
		if chosen:ui.panel(cell,507,36,22,22,"00aa7c",12)
		ui.hit(cell,0,0,558,94,select.bind(i),cell)
	ui.label(selector,t("한 번에 윷 %d개  ·  최소 수량을 지키고 멈춰요","Cost %d  •  Stops before dropping below reserve")%d.rate,0,404,558,44,25,BLUE)

func adjust(by):
	preset(reserve+by)

func preset(value):
	reserve=clampi(value,0,d.energy)
	step_label.text=ui.countstr(reserve)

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
	ui.panel(row,-160,0,1040,195+ui.foot,"112e50",0,"ffc448",4)
	ui.label(row,"AI   ·   "+game.text(MODES[mode]),19,12,402,51,31,PALE)
	remaining_label=ui.label(row,"",16,66,413,50,25,"ffffff")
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
	ui.icon(p,ui.portrait(d.companion),213,139,198)
	ui.label(p,game.text(MODES[mode])+t("    ·    %d턴","    •    %d turns")%turns,25,333,574,61,33,BLUE)
	ui.label(p,t("남은 윷 %s개   ·   최소 %s개","%s throws left   •   Reserve %s")%[ui.countstr(d.energy),ui.countstr(reserve)],22,404,580,53,29,INK)
	var net=d.coins-begin_coins
	var change=("−" if net<0 else "+")+ui.countstr(absi(net))
	ui.label(p,change+t("냥"," coins"),24,466,576,60,35,"cb3b42" if net<0 else "007a66")
	ui.action(p,t("확인","Done"),134,557,356,97,ui.dismiss,"green",39)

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

func _process(delta):
	if not active:return
	if ui.section!="board" or ui.closing:
		stop()
		return
	remaining_label.text=t("%d턴   ·   윷 %s개   ·   목표 %s","%d turns   •   %s left   •   Keep %s")%[turns,ui.countstr(d.energy),ui.countstr(reserve)]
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
