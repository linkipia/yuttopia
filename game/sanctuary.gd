extends Node
## Collection, companion upgrades and Haetae's daily memory game.
const SpiritList=preload("res://game/spirit_list.gd")
const Display=preload("res://game/prize_display.gd")
const BLUE="45627c"
const INK="213853"
const JADE="007969"
const GOLD="ffbd47"
const TINT=["8fe7e7","9ecafa","ffba90","afe2be","aadef9","ffbed7","9ee5ca","ffd895","e0c5ff","9ae2cd","ffce78","c3e595","ffbfd9","ffde8b","b7d2ff"]

const SKILLS=[
	["이동 엽전 +%d%%","Move coins +%d%%"],["완주 시 윷 +%d","Lap throws +%d"],
	["꽃 칸에서 꽃 +%d","Flower tile +%d"],["원정 엽전 +%d%%","Visit coins +%d%%"],
	["완주 보너스 +%d%%","Lap bonus +%d%%"],["꽃 상자 엽전 +%d%%","Blossom chest +%d%%"],
	["업은 말 이동 엽전 +%d%%","Stacked move +%d%%"],["출석 엽전 +%d%%","Daily coins +%d%%"],
	["건설 비용 -%d%%","Build cost -%d%%"],["대각선 칸 엽전 +%d%%","Diagonal coins +%d%%"],
	["잡기 기본 엽전 +%d","Base catch coins +%d"],["해태 방어 엽전 +%d%%","Guard coins +%d%%"],
	["짝 맞추기 엽전 +%d%%","Pair game +%d%%"],["임무 엽전 +%d%%","Quest coins +%d%%"],
	["완주 시 신수 별 +%d","Lap stars +%d"]]
var ui
var game
var d
var accepting=false
var buttons=[]
var steps=[]
var hint
var round_view
var saved_scroll=0.0
var grid

func setup(parent):
	ui=parent
	game=ui.game
	d=game.data

func t(ko,en):
	return game.text([ko,en])

func ability(i,lv):
	return game.text(SKILLS[i])%(game.POWER[i]*lv)

func nation(i):
	return game.text(game.Region.COUNTRIES[game.homeland(i)])

func ticket_gift():
	var p=ui.dialog("ticket",t("신수 선택권 +1","Spirit ticket +1"),750)
	var friends=[0,4,5,6,12]
	friends.erase(d.team[0])
	Display.stage(ui,p,32,139,560,280,"a0ebe1",32)
	for j in 4:
		var x=116+j*131
		var y=302+absf(1.5-j)*13
		Display.portrait(ui,p,ui.portrait(friends[j]),x,y,150,true,j)
	Display.portrait(ui,p,32,309,198,123)
	ui.label(p,t("신수 1마리 무료 선택","Pick a free spirit"),28,423,568,62,38,INK)
	ui.label(p,t("윷","Throws")+"  +"+str(game.INTRO_GIFT)+"    ·    "+t("출전","On board")+"  1 / 4",30,484,564,43,28,JADE)
	ui.action(p,t("신수 고르기","Choose a spirit"),67,546,490,99,collection.bind(0.0),"green",37)
	Display.text_button(ui,p,t("나중에 도감에서 선택","Choose later in Spirits"),58,654,508,66,ui.dismiss,BLUE)

func ticket_confirm(i):
	if not d.spirit_ticket or d.beasts[i]>0:return
	var p=ui.dialog("ticket_confirm",t("신수 1마리 무료 선택","Pick a free spirit"),735,false)
	Display.stage(ui,p,34,137,556,291,TINT[i],29,253,0.5,true)
	Display.portrait(ui,p,ui.portrait(i),312,283,281,true)
	ui.label(p,game.text(game.BEASTS[i])+"   Lv.1",25,439,574,68,38,INK)
	ui.label(p,t("선택권 1장을 사용할까요?","Use your spirit ticket?"),24,507,576,60,30,BLUE)
	ui.action(p,t("취소","Cancel"),35,593,210,99,detail.bind(i),"gray",33)
	ui.action(p,t("무료 선택","Use ticket"),256,593,337,99,redeem.bind(i),"green",36)

func redeem(i):
	if ui.modal!="ticket_confirm" or not game.redeem_spirit(i):return
	ui.show_page(ui.section)
	ui.sfx("win",1.19,-3)
	ui.burst(Vector2(360,ui.H*0.49),13,23)
	if i in d.team:
		ui.toast(game.text(game.BEASTS[i])+"   ·   "+t("출전","On board")+" %d / 4"%d.team.size(),ui.portrait(i))
	else:detail(i)

func swap_picker(i):
	var p=ui.dialog("swap",t("교체할 신수 선택","Choose who to replace"),847)
	Display.stage(ui,p,33,137,558,165,TINT[i],29,138,0.163)
	Display.portrait(ui,p,ui.portrait(i),130,220,153)
	ui.label(p,game.text(game.BEASTS[i])+"   Lv.%d"%d.beasts[i],223,161,347,58,34,INK,"",0,0)
	ui.label(p,ability(i,d.beasts[i]),223,219,347,52,27,INK,"",0,0)
	ui.label(p,t("선택한 신수의 위치를 이어받아요","Your spirit takes over this position"),32,311,560,57,27,BLUE)
	for j in d.team.size():
		var id=d.team[j]
		var cell=ui.group(p,36+284*(j%2),383+208*(j/2),268,191)
		Display.stage(ui,cell,0,0,268,191,TINT[id],25,131,0.5)
		Display.portrait(ui,cell,ui.portrait(id),134,76,138)
		ui.label(cell,"Lv.%d"%d.beasts[id],6,7,60,34,21,INK)
		ui.label(cell,game.text(game.BEASTS[id]),10,140,248,44,27,INK)
		ui.hit(cell,0,0,268,191,swap.bind(i,j),cell).accessibility_name=game.text(game.BEASTS[id])

func swap(i,j):
	if ui.modal!="swap":return
	if not game.substitute(i,j):
		ui.toast(t("진행 중인 턴을 먼저 마쳐 주세요","Finish this turn before changing countries"),1)
		return
	ui.show_page(ui.section)
	ui.sfx("spark")
	ui.toast(game.text(game.BEASTS[i])+"   ·   "+t("출전","On board"),ui.portrait(i))

func celebrate(result):
	var awards=result.awards
	var w=clampi(awards.size()*139+37,584,696)
	var card=ui.group(ui.pop,360-w*0.5,ui.table_y+218,w,273)
	card.name="LapAwards"
	card.z_index=2
	ui.panel(card,0,0,w,273,"fffdf8",37,"",0,8)
	ui.label(card,t("완주 능력 발동!","Lap powers!"),18,4,w-36,64,36,INK)
	for j in awards.size():
		var item=awards[j]
		var span=minf(154,(w-20.0)/awards.size())
		var x=w/2.0+(j-(awards.size()-1)*0.5)*span
		var circle=ui.group(card,x-48,69,96,95)
		ui.panel(circle,3,3,90,90,TINT[item.id],45)
		Display.portrait(ui,circle,ui.portrait(item.id),48,43,94)
		ui.enter(circle,0.23+0.05*j)
		var reward="+"+ui.countstr(item.amount)
		var width=minf(span-41,ui.typeface(reward).get_string_size(reward,HORIZONTAL_ALIGNMENT_LEFT,-1,29).x+5)
		var left=x-(width+38)*0.5
		ui.icon(card,game.LAP_ICONS[item.kind],left,167,37)
		ui.label(card,reward,left+38,162,width,46,29,JADE,"",0,0)
	ui.panel(card,12,212,w-24,49,"e8f3f5",23)
	ui.label(card,t("완주! 방문권 +1   ","Lap! Pass +1   ").strip_edges(),21,211,w*0.33,50,27,INK)
	var rate=result.mult*d.turn_rate
	var gold=("×%d  "%rate if rate>1 else "")+"+"+ui.countstr(result.coins)
	for item in [[13,"+1",0.38],[1,"+%d"%result.extra,0.53],[0,gold,0.68]]:
		var x=w*item[2]
		ui.icon(card,item[0],x,215,42)
		ui.label(card,item[1],x+43,210,w-65-x if item[0]==0 else 47,50,27,INK,"",0,0)
	ui.enter(card,0.24)
	ui.sfx("spark",1.17,-6)

func collection(scroll=-1.0):
	# Size the sheet in full rows so card names stay visible at rest.
	var available=ui.H-2*maxf(ui.top,ui.foot)-48
	var rows=clampi(floori((available-487)/SpiritList.ROW),3,ceili(game.BEASTS.size()/3.0))
	var height=minf(available,487+rows*SpiritList.ROW)
	var p=ui.dialog("collection",t("전설의 동물 도감","Spirit collection"),height)
	ui.icon(p,13,34,134,54)
	ui.label(p,ui.countstr(d.stars),95,130,109,62,30,INK,"",0,0)
	ui.icon(p,15,203,137,48)
	ui.label(p,"%d / %d"%[d.beasts.size()-d.beasts.count(0),d.beasts.size()],259,130,107,62,28,INK,"",0,0)
	ui.action(p,t("여행 기록","My record"),387,127,203,67,ui.profile,"blue",27)
	var ticket=d.spirit_ticket and d.beasts.has(0)
	ui.panel(p,28,215,566,91,"e2f4f1",26)
	ui.label(p,t("출전","On board")+"  %d / 4"%d.team.size(),39,235,185,49,28,JADE)
	for seat in game.TEAM_LIMIT:
		var x=233+seat*89
		var filled=seat<d.team.size()
		ui.panel(p,x,223,75,75,"ffffff" if filled else "c5e4e1",38)
		if filled:
			var id=d.team[seat]
			Display.portrait(ui,p,ui.portrait(id),x+37.5,259,78)
			ui.hit(p,x,222,76,77,detail.bind(id)).accessibility_name=game.text(game.BEASTS[id])
		else:ui.label(p,str(seat+1),x,222,75,76,27,"55847f")
	var note=t("신수 1마리 무료 선택","Pick a free spirit")+"   ×1" if ticket else t("8개 지역 완주 또는 구매로 신수를 열어요","Clear 8 regions or buy a spirit")
	ui.label(p,note,24,309,576,52,26,JADE if ticket else BLUE)
	grid=ui.place(p,SpiritList.new(),26,369,570,height-492)
	if scroll<0:scroll=maxf(0,(d.companion/3+1)*SpiritList.ROW-grid.size.y+8)
	grid.build(game.BEASTS.size(),scroll)
	grid.selected.connect(open_card)
	var rail=ui.panel(p,590,369,7,grid.size.y,"e6eeed",3)
	rail.visible=grid.limit>0
	grid.thumb=ui.panel(rail,0,0,7,grid.size.y*grid.size.y/grid.content.size.y,"7cafab",3)
	grid.scroll_to(scroll)
	for index in game.BEASTS.size():
		var lv=d.beasts[index]
		var active=index in d.team
		var cell=ui.group(grid.content,(index%3)*SpiritList.COL,(index/3)*SpiritList.ROW,SpiritList.WIDTH,SpiritList.HEIGHT)
		cell.accessibility_name=game.text(game.BEASTS[index])
		var ht=SpiritList.HEIGHT
		var tint=Color(TINT[index]).lightened(0.42)
		Display.stage(ui,cell,0,0,180,ht,tint,24,131)
		if active:ui.panel(cell,0,0,180,ht,"ffffff00",24,"14b09c",4)
		Display.portrait(ui,cell,ui.portrait(index),90,73,139,active,index%4)
		if lv>0:
			ui.panel(cell,5,5,64,32,JADE if active else INK,15)
			ui.label(cell,"Lv.%d"%lv,5,4,64,34,19,"ffffff")
		ui.label(cell,game.text(game.BEASTS[index]),3,ht-77,174,40,26,INK)
		var info=nation(index)
		if active:info=t("출전","On board")+"  "+str(d.team.find(index)+1)
		elif lv>0:info=t("대기 중","Reserve")
		elif not ticket:info+="  %d/8"%game.completed_count(game.homeland(index))
		ui.label(cell,info,9,ht-42,162,34,21,JADE if active else BLUE)
	ui.action(p,t("왕의 행차 미리보기","Preview royal parade"),63,height-108,498,81,ui.parade.bind(true),"plum",30,23)

func open_card(i,scroll):
	ui.sfx("tap",1.0,-6)
	saved_scroll=scroll
	detail(i)

func detail(i):
	var lv=d.beasts[i]
	var c=game.homeland(i)
	var p=ui.dialog("spirit",game.text(game.BEASTS[i]),1048)
	Display.stage(ui,p,31,137,562,358,TINT[i],34,317,0.5,true)
	Display.portrait(ui,p,ui.portrait(i),312,306,314,true,i)
	ui.flag(p,c,83 if lv else 56,164,49)
	if lv:ui.label(p,nation(i),48,211,119,42,23,INK)
	var status="Lv.%d  /  %d"%[lv,game.MAX_LEVEL] if lv else nation(i)+"   %d / 8"%game.completed_count(c)
	var badge_w=184 if lv else 288
	ui.panel(p,312-badge_w*0.5,457,badge_w,62,JADE if lv else INK,31,"",0,4)
	ui.label(p,status,323-badge_w*0.5,457,badge_w-22,60,30,"ffffff")
	if lv:
		for j in game.MAX_LEVEL:
			ui.panel(p,59+j*51,543,45,13,"12b38f" if j<lv else "dae6e7",7)
	else:
		# Locked heroes show regional progress in place of ten empty level marks.
		var completed=game.completed_count(c)
		for j in game.Region.PER:
			ui.panel(p,59+j*64,543,57,13,"12b38f" if j<completed else "dae6e7",7)
	ui.label(p,("" if lv else "Lv.1   ")+ability(i,maxi(1,lv)),27,573,570,55,33,INK)
	var gift=game.lap_reward(i,maxi(1,lv),1)
	ui.panel(p,61,639,502,59,"e3f4f0",27)
	ui.label(p,t("완주 능력","Lap power"),77,639,221,59,27,JADE)
	ui.icon(p,game.LAP_ICONS[gift.kind],316,644,48)
	ui.label(p,"+"+ui.countstr(gift.amount),375,637,165,60,29,INK,"",0,0)
	if lv:
		var note=t("다음 단계  ·  ","Next   •   ")+ability(i,lv+1) if lv<game.MAX_LEVEL else t("최종 진화 완료","Fully evolved")
		ui.label(p,note,33,707,392,58,25,BLUE)
		ui.icon(p,13,431,711,46)
		ui.label(p,ui.countstr(d.stars),478,705,110,57,27,INK,"",0,0)
		if lv<game.MAX_LEVEL:
			var cost=game.price(i)
			ui.action(p,t("레벨 업","Level up")+"  "+str(cost),38,782,270,99,ui.evolve.bind(i),"orange" if d.stars>=cost else "gray",31,13)
		else:ui.label(p,"MAX",38,782,270,99,42,JADE)
		var active=d.companion==i
		var title=t("대표 신수","Leader") if active else t("대표로 설정","Set leader") if i in d.team else t("교체","Swap")
		ui.action(p,title,318,782,270,99,ui.join.bind(i),"gray" if active else "green",32)
	else:
		var note=t("신수 1마리 무료 선택","Pick a free spirit") if d.spirit_ticket else t("8개 지역 완주 또는 구매로 신수를 열어요","Clear 8 regions or buy a spirit")
		ui.label(p,note,25,705,574,57,26,BLUE)
		if d.spirit_ticket:
			ui.action(p,t("무료 선택","Use ticket")+"   ×1",44,782,536,99,ticket_confirm.bind(i),"green",36)
		else:
			var price=ui.market.won(ui.market.shop.price("spirit",i))
			ui.action(p,price+t("  구매","  Buy"),44,782,536,99,ui.market.checkout.bind("spirit",i),"green",36)
	Display.text_button(ui,p,t("도감으로","Collection"),43 if i<4 else 105,907,256 if i<4 else 414,85,collection.bind(saved_scroll),BLUE,30)
	if i<4:
		ui.panel(p,311,928,2,42,"d1dfe3",1)
		Display.text_button(ui,p,t("꾸미기","Outfits"),323,907,256,85,ui.market.fitting.bind(i),JADE,30)

func homecoming():
	var c=d.country
	var ids=range(4) if c==0 else [game.representative(c)]
	var p=ui.dialog("homecoming",t("일주 성공!","Tour complete!"),774)
	ui.label(p,game.text(game.Region.COUNTRIES[c])+t("  ·  여덟 마을 완성!","  •  All 8 villages complete!"),20,136,584,72,37,INK)
	Display.stage(ui,p,32,218,560,305,"ffda86",31,217 if c!=0 else 0,0.5,true)
	for j in ids.size():
		var i=ids[j]
		var sz=136 if c==0 else 223
		var x=312+(j-(ids.size()-1)*0.5)*135
		Display.portrait(ui,p,ui.portrait(i),x,342 if c==0 else 334,sz,true,j)
		var width=130 if c==0 else 524
		ui.label(p,game.text(game.BEASTS[i]),x-width*0.5,435,width,64,30,INK)
	ui.label(p,t("신수를 선택하고 별로 키워 보세요","Pick a spirit and raise it with stars"),22,539,580,65,30,BLUE)
	ui.action(p,t("도감으로","Collection"),91,627,442,99,collection.bind(0.0) if c==0 else open_card.bind(ids[0],(ids[0]/3)*SpiritList.ROW),"green",37,13)

func training_prize():
	if d.guards==game.MAX_GUARD:return t("신수 별","Stars")+" +3"
	return t("해태","Guard")+" +1    ·    "+t("신수 별","Stars")+" +2"

func guard():
	var p=ui.dialog("guard",t("해태 수호당","Haetae shrine"),1086)
	Display.stage(ui,p,31,136,562,241,"96dcd7",31,203,0.22,true)
	Display.portrait(ui,p,18,163,255,231,true)
	ui.label(p,t("해태 수호신  %d / 3","Haetae  %d / 3")%d.guards,279,167,285,63,34,INK)
	for j in 3:
		var shield=ui.icon(p,63,287+91*j,236,87)
		if j>=d.guards:shield.modulate=Color("6c939d65")
	var warning=t("다음 반격까지 %d턴","Counter in %d turns")%d.counter if d.counter else t("6시간마다 상대가 찾아와요","A rival visits every 6 hours")
	ui.label(p,warning,44,388,536,52,28,BLUE)
	ui.label(p,t("방어 성공","Defense")+"    +"+ui.countstr(game.boosted(120*(d.stage+1),11))+"  "+t("엽전","Coins"),42,439,540,45,26,JADE)
	var ready=game.training_ready()
	ui.panel(p,32,510,560,228,"e6f4f6",26)
	var title=t("오늘의 수련","Daily training")
	if ready:title+="   ·   "+t("순서 %d개","%d steps")%game.training_length()
	ui.label(p,title,47,520,530,57,34,INK)
	ui.label(p,training_prize() if ready else t("오늘 수련 완료","Training complete"),42,576,540,46,27,JADE)
	ui.action(p,t("도깨비 찾기","Find Duri") if ready else t("수령","Done"),81,634,462,86,practice,"green" if ready else "gray",32,16)
	var stamps=game.guard_stamps()
	var sets=maxi(1,floori(stamps/3.0))
	ui.panel(p,32,758,560,277,"fff0cd",27)
	ui.label(p,t("방어 보상","Defense reward")+"    %d / 3"%mini(stamps,3),44,766,536,55,32,INK)
	for j in 3:
		var star=ui.icon(p,13,200+j*78,822,66)
		if stamps<=j:star.modulate=Color("a6804c66")
	ui.action(p,t("윷","Throws")+" +%d    ·    "%sets+t("신수 별","Stars")+" +%d"%(sets*3),75,908,474,90,collect_guard,"orange" if stamps>=3 else "gray",31,63)

func collect_guard():
	if not game.claim_guard():return
	ui.show_page(ui.section)
	guard()
	ui.sfx("win")
	ui.burst(Vector2(360,ui.H*0.5+320),13,15)

func practice():
	if not game.start_training():return
	accepting=false
	round_view=ui.dialog("practice",t("도깨비 찾기","Find Duri"),864)
	var p=round_view
	Display.stage(ui,p,32,133,560,216,"96dcd7",28,184,0.5,true)
	Display.portrait(ui,p,18,312,239,207,true)
	hint=ui.label(p,t("도깨비가 나타나는 순서를 기억해요","Remember where Duri appears, in order"),44,353,536,59,28,INK)
	steps=[]
	var total=game.training.size()
	for j in total:
		var x=312+(j-(total-1)*0.5)*45
		ui.panel(p,x-13,428,26,26,"d3e2e7",13)
		var dot=ui.panel(p,x-13,428,26,26,GOLD,13)
		dot.visible=false
		steps.append(dot)
	buttons=[]
	for j in 3:
		var q=ui.face(p,36+186*j,484,180,206,"blue",30)
		var pic=ui.icon(q,63,17,9,146)
		ui.label(q,str(j+1),11,142,158,48,31,"ffffff")
		ui.hit(q,0,0,180,206,pick.bind(j),q)
		buttons.append(pic)
	ui.label(p,training_prize(),25,727,574,61,32,JADE).name="Prize"
	# Timers belong to this panel, so an old sequence cannot affect a new attempt.
	var seq=p.create_tween()
	seq.tween_interval(0.72)
	for n in total:
		var j=game.training[n]
		seq.tween_callback(steps[n].show)
		seq.tween_callback(flash.bind(j,true))
		seq.tween_interval(0.67)
		seq.tween_callback(flash.bind(j,false))
		seq.tween_interval(0.27)
	seq.tween_callback(ready_to_play)

func flash(index,on):
	buttons[index].texture=ui.icon_texture(16 if on else 63)
	if on:ui.sfx("spark",0.9+index*0.17,-8)

func ready_to_play():
	for dot in steps:
		dot.hide()
		dot.get_theme_stylebox("panel").bg_color=Color("10b392")
	accepting=true
	update_hint(0)

func update_hint(step):
	hint.text=t("순서대로 눌러요","Tap in order")+"    %d / %d"%[step,steps.size()]

func pick(index):
	if not accepting or ui.modal!="practice":return
	var prize=training_prize()
	var step=game.train(index)
	if step<=0:
		accepting=false
		hint.text=t("순서를 다시 확인해요","Watch again") if step==0 else t("오늘 수련 완료","Training complete")
		round_view.get_node("Prize").hide()
		ui.action(round_view,t("다시 도전","Retry"),85,712,454,94,practice if step==0 else guard,"orange",35)
		return
	steps[step-1].show()
	if step==steps.size():
		accepting=false
		ui.show_page(ui.section)
		guard()
		ui.sfx("win")
		ui.burst(Vector2(360,ui.H*0.5),13,23)
		ui.toast(prize,63)
		return
	update_hint(step)
	flash(index,true)
	round_view.create_tween().tween_interval(0.2).finished.connect(flash.bind(index,false))
