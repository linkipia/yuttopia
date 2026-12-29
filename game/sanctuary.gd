extends Node
## Collection, companion upgrades and Haetae's daily memory game.
const SpiritList=preload("res://game/spirit_list.gd")
const BLUE="11365b"
const INK="392444"
const JADE="007668"
const PALE="ffecaa"
const GOLD="ffcb54"
const TINT=["a2ebef","b3d6ff","ffbd94","b3e3cc","abdffa","ffbfdc","aceac9","ffcd83","e1c2ff","a2e3cb","ffd27f","bce894","ffc3dd","ffe396","bbdaff"]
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
	ui.panel(p,33,147,558,302,"12365c",32,GOLD,4)
	var friends=[0,4,5,6,12]
	friends.erase(d.team[0])
	for j in 4:
		ui.bob(ui.icon(p,ui.portrait(friends[j]),34+j*137,174+absf(1.5-j)*24,144),j)
	ui.label(p,t("신수 1마리 무료 선택","Pick a free spirit"),55,350,514,70,38,PALE,BLUE,4)
	ui.label(p,t("윷","Throws")+"  +"+str(game.INTRO_GIFT)+"    ·    "+t("출전","On board")+"  1 / 4",30,461,564,54,32,JADE)
	ui.action(p,t("신수 고르기","Choose a spirit"),67,539,490,104,collection.bind(0.0),"green",37,13)
	ui.label(p,t("나중에 도감에서 선택","Choose later in Spirits"),65,656,494,60,28,BLUE)
	ui.hit(p,58,652,508,66,ui.dismiss)

func ticket_confirm(i):
	if not d.spirit_ticket or d.beasts[i]>0:return
	var p=ui.dialog("ticket_confirm",t("신수 1마리 무료 선택","Pick a free spirit"),735,false)
	ui.panel(p,43,138,538,305,TINT[i],30,GOLD,4)
	ui.bob(ui.icon(p,ui.portrait(i),166,133,292),0)
	ui.label(p,game.text(game.BEASTS[i])+"   Lv.1",25,450,574,68,38,BLUE)
	ui.label(p,t("선택권 1장을 사용할까요?","Use your spirit ticket?"),24,510,576,60,31,JADE)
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
	ui.panel(p,33,139,558,159,TINT[i],30,GOLD,4)
	ui.icon(p,ui.portrait(i),50,146,142)
	ui.label(p,game.text(game.BEASTS[i])+"   Lv.%d"%d.beasts[i],194,159,365,63,36,BLUE)
	ui.label(p,ability(i,d.beasts[i]),188,218,384,55,28,BLUE)
	ui.label(p,t("선택한 신수의 위치를 이어받아요","Your spirit takes over this position"),32,310,560,61,29,JADE)
	for j in d.team.size():
		var id=d.team[j]
		var cell=ui.group(p,36+280*(j%2),388+202*(j/2),270,189)
		ui.panel(cell,0,0,270,189,BLUE,27,GOLD,4,4)
		ui.panel(cell,6,6,258,125,TINT[id],22)
		ui.icon(cell,ui.portrait(id),69,1,132)
		ui.label(cell,"Lv.%d"%d.beasts[id],9,10,64,34,22,BLUE)
		ui.label(cell,game.text(game.BEASTS[id]),10,132,250,52,29,PALE)
		ui.hit(cell,0,0,270,189,swap.bind(i,j),cell)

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
	# Readable even during the coin flight, which runs on a separate FX layer.
	card.z_index=2
	ui.panel(card,0,0,w,273,"143567f7",37,GOLD,5,8)
	ui.panel(card,10,10,w-20,66,"086e83",29)
	ui.label(card,t("완주 능력 발동!","Lap powers!"),18,8,w-36,67,38,PALE,BLUE,4)
	for j in awards.size():
		var item=awards[j]
		var span=minf(154,(w-20.0)/awards.size())
		var x=w/2.0+(j-(awards.size()-1)*0.5)*span
		var circle=ui.group(card,x-48,76,96,95)
		ui.panel(circle,4,3,88,88,TINT[item.id],44,GOLD,3)
		ui.icon(circle,ui.portrait(item.id),-3,-4,102)
		ui.enter(circle,0.23+0.05*j)
		var reward="+"+ui.countstr(item.amount)
		var width=minf(span-41,ui.typeface(reward).get_string_size(reward,HORIZONTAL_ALIGNMENT_LEFT,-1,29).x+5)
		var left=x-(width+38)*0.5
		ui.icon(card,game.LAP_ICONS[item.kind],left,167,37)
		ui.label(card,reward,left+38,162,width,46,29,PALE,BLUE,3,0)
	# Keep the fixed lap rewards separate from the individual spirit powers above.
	ui.panel(card,12,211,w-24,50,"0b2850",23)
	ui.label(card,t("완주! 방문권 +1   ","Lap! Pass +1   ").strip_edges(),21,210,w*0.33,50,27,"ffffff")
	var rate=result.mult*d.turn_rate
	var gold=("×%d  "%rate if rate>1 else "")+"+"+ui.countstr(result.coins)
	for item in [[13,"+1",0.38],[1,"+%d"%result.extra,0.53],[0,gold,0.68]]:
		var x=w*item[2]
		ui.icon(card,item[0],x,215,42)
		ui.label(card,item[1],x+43,210,w-65-x if item[0]==0 else 47,50,27,PALE,"",0,0)
	ui.enter(card,0.24)
	ui.sfx("spark",1.17,-6)

func collection(scroll=-1.0):
	var height=1162+minf(270,(ui.H-1280)*0.7)
	var p=ui.dialog("collection",t("전설의 동물 도감","Spirit collection"),height)
	ui.icon(p,13,36,138,60)
	ui.label(p,ui.countstr(d.stars),100,135,116,63,32,BLUE,"",0,0)
	ui.panel(p,213,143,152,52,JADE,24)
	ui.label(p,"%d / %d"%[d.beasts.size()-d.beasts.count(0),d.beasts.size()],215,141,148,54,30,"ffffff")
	ui.action(p,t("여행 기록","My record"),382,135,208,68,ui.profile,"blue",27)
	var ticket=d.spirit_ticket and d.beasts.has(0)
	ui.panel(p,29,215,562,91,"104568",23,GOLD,3)
	ui.label(p,t("출전","On board")+"  %d / 4"%d.team.size(),42,235,177,49,29,PALE)
	for seat in game.TEAM_LIMIT:
		var x=228+seat*90
		var filled=seat<d.team.size()
		ui.panel(p,x,222,77,77,TINT[d.team[seat]] if filled else "123454",40,GOLD if filled else "4586a1",3)
		if filled:
			ui.icon(p,ui.portrait(d.team[seat]),x-1,220,81)
			ui.hit(p,x,222,77,77,detail.bind(d.team[seat]))
		else:ui.label(p,"+",x,222,77,77,42,"60a8c0")
	var note=t("신수 1마리 무료 선택","Pick a free spirit")+"   ×1" if ticket else t("8개 지역 완주 또는 구매로 신수를 열어요","Clear 8 regions or buy a spirit")
	ui.label(p,note,24,309,576,52,29,JADE if ticket else INK)
	grid=ui.place(p,SpiritList.new(),26,369,570,height-492)
	if scroll<0:scroll=maxf(0,(d.companion/3+1)*SpiritList.ROW-grid.size.y+8)
	grid.build(game.BEASTS.size(),scroll)
	grid.selected.connect(open_card)
	var rail=ui.panel(p,590,369,7,grid.size.y,"ead0a0",3)
	grid.thumb=ui.panel(rail,0,0,7,grid.size.y*grid.size.y/grid.content.size.y,"128c87",3)
	grid.scroll_to(scroll)
	for index in game.BEASTS.size():
		var lv=d.beasts[index]
		var active=index in d.team
		var cell=ui.group(grid.content,(index%3)*SpiritList.COL,(index/3)*SpiritList.ROW,SpiritList.WIDTH,SpiritList.HEIGHT)
		var ht=SpiritList.HEIGHT
		ui.panel(cell,0,0,180,ht,"037865" if active else "134370",24,"06b982" if active else "eaa344",4,4)
		ui.panel(cell,6,6,168,ht-83,TINT[index],19)
		ui.panel(cell,10,10,160,(ht-85)*0.48,"ffffff2e",16)
		var sz=minf(ht-78,181)
		var pic=ui.icon(cell,ui.portrait(index),90-sz/2,5+(ht-83-sz)*0.5,sz)
		if active:ui.bob(pic,0)
		if lv>0:
			ui.panel(cell,7,7,73,35,JADE if active else BLUE,16,"fff1b9",2)
			ui.label(cell,"Lv.%d"%lv,7,6,73,36,22,"ffffff")
		ui.label(cell,game.text(game.BEASTS[index]),5,ht-77,170,41,27,PALE,BLUE,3)
		var info=t("출전","On board")+"  "+str(d.team.find(index)+1) if active else nation(index)
		if lv==0:
			if ticket:
				ui.panel(cell,6,7,84,36,JADE,17,"fff0af",2)
				ui.label(cell,t("무료 선택","Use ticket"),8,7,80,36,21,"ffffff")
			else:info+="  %d/8"%game.completed_count(game.homeland(index))
		elif not active:info=t("대기 중","Reserve")
		ui.label(cell,info,9,ht-39,162,34,22,"a5ffdf" if active else "e9fbff")
	ui.action(p,t("왕의 행차 미리보기","Preview royal parade"),58,height-108,508,81,ui.parade.bind(true),"plum",31,23)

func open_card(i,scroll):
	ui.sfx("tap",1.0,-6)
	saved_scroll=scroll
	detail(i)

func detail(i):
	var lv=d.beasts[i]
	var c=game.homeland(i)
	var p=ui.dialog("spirit",game.text(game.BEASTS[i]),1048)
	ui.panel(p,32,140,560,353,"104568",32,GOLD,4)
	ui.panel(p,44,152,536,329,TINT[i],24)
	for j in 6:ui.icon(p,13,67+(j%2)*439,221+91*(j/2),34+(j%3)*6)
	ui.bob(ui.icon(p,ui.portrait(i),149,145,326),i)
	ui.panel(p,48,155,157,49,BLUE,23)
	ui.label(p,nation(i),54,154,145,50,26,"ffffff")
	ui.panel(p,185,449,254,62,JADE if lv else BLUE,29,GOLD,3,3)
	ui.label(p,"Lv.%d  /  10"%lv if lv else t("아직 만나지 못했어요","Not yet unlocked"),192,450,240,58,32,PALE)
	for j in game.MAX_LEVEL:
		ui.panel(p,61+j*51,537,44,22,"15ba86" if j<lv else "d8bea0",10,"00896e" if j<lv else "c1a386",2)
	ui.label(p,("" if lv else "Lv.1   ")+ability(i,maxi(1,lv)),27,565,570,56,33,BLUE)
	var gift=game.lap_reward(i,maxi(1,lv),1)
	ui.panel(p,62,621,500,58,"104568",27)
	ui.label(p,t("완주 능력","Lap power"),72,621,246,57,28,PALE)
	ui.icon(p,game.LAP_ICONS[gift.kind],325,626,47)
	ui.label(p,"+"+ui.countstr(gift.amount)+("   ×1" if gift.kind=="coins" else ""),381,620,161,58,30,"ffffff",BLUE,3,0)
	if lv:
		var note=t("다음 단계  ·  ","Next   •   ")+ability(i,lv+1) if lv<game.MAX_LEVEL else t("최종 진화 완료","Fully evolved")
		ui.label(p,note,33,688,394,64,26,JADE)
		ui.icon(p,13,429,696,46)
		ui.label(p,ui.countstr(d.stars),476,692,110,55,27,INK,"",0,0)
		if lv<game.MAX_LEVEL:
			var cost=game.price(i)
			ui.action(p,t("레벨 업","Level up")+"  "+str(cost),38,782,270,99,ui.evolve.bind(i),"orange" if d.stars>=cost else "gray",31,13)
		else:ui.label(p,"MAX",38,782,270,99,42,JADE)
		var active=d.companion==i
		var title=t("대표 신수","Leader") if active else t("대표로 설정","Set leader") if i in d.team else t("교체","Swap")
		ui.action(p,title,315,782,270,99,ui.join.bind(i),"gray" if active else "green",32)
	else:
		ui.label(p,nation(i)+"   ·   %d / 8"%game.completed_count(c),25,691,574,57,31,JADE)
		ui.action(p,t("세계 지도","World map"),35,782,235,99,go_to.bind(c),"blue",30,51)
		if d.spirit_ticket:
			ui.action(p,t("무료 선택","Use ticket")+"   ×1",282,782,307,99,ticket_confirm.bind(i),"green",34)
		else:
			var price=ui.market.won(ui.market.shop.price("spirit",i))
			ui.action(p,price+t("  구매","  Buy"),282,782,307,99,ui.market.checkout.bind("spirit",i),"orange",32)
	ui.action(p,t("도감으로","Collection"),43 if i<4 else 105,913,256 if i<4 else 414,85,collection.bind(saved_scroll),"blue",30)
	if i<4:ui.action(p,t("꾸미기","Outfits"),323,913,256,85,ui.market.fitting.bind(i),"plum",29)

func go_to(c):
	if c==d.country:ui.atlas()
	else:ui.destination_tab(c,true)

func homecoming():
	var c=d.country
	var ids=range(4) if c==0 else [game.representative(c)]
	var p=ui.dialog("homecoming",t("일주 성공!","Tour complete!"),774)
	ui.label(p,game.text(game.Region.COUNTRIES[c])+t("  ·  여덟 마을 완성!","  •  All 8 villages complete!"),20,141,584,72,37,BLUE)
	ui.panel(p,32,228,560,290,"10486b",31,GOLD,4)
	for j in ids.size():
		var i=ids[j]
		var sz=133 if c==0 else 224
		var x=312+(j-(ids.size()-1)*0.5)*135
		ui.bob(ui.icon(p,ui.portrait(i),x-sz/2,355-sz/2,sz),j)
		ui.label(p,game.text(game.BEASTS[i]),x-sz/2,447,sz,54,29,PALE)
	ui.label(p,t("신수를 선택하고 별로 키워 보세요","Pick a spirit and raise it with stars"),22,540,580,65,32,JADE)
	ui.action(p,t("도감으로","Collection"),91,627,442,99,collection.bind(0.0) if c==0 else open_card.bind(ids[0],(ids[0]/3)*SpiritList.ROW),"green",37,13)

func training_prize():
	if d.guards==game.MAX_GUARD:return t("신수 별","Stars")+" +3"
	return t("해태","Guard")+" +1    ·    "+t("신수 별","Stars")+" +2"

func guard():
	var p=ui.dialog("guard",t("해태 수호당","Haetae shrine"),1086)
	ui.panel(p,31,142,562,361,"0e4167",34,GOLD,4)
	ui.panel(p,44,155,536,233,"14758b",27)
	ui.panel(p,52,162,520,94,"ffffff0e",22)
	ui.bob(ui.icon(p,18,58,153,230),0)
	ui.label(p,t("해태 수호신  %d / 3","Haetae  %d / 3")%d.guards,274,184,293,64,36,PALE,BLUE,4)
	for j in 3:
		var shield=ui.icon(p,63,275+96*j,253,96)
		if j>=d.guards:shield.modulate=Color("8bc7eb55")
	var warning=t("다음 반격까지 %d턴","Counter in %d turns")%d.counter if d.counter else t("6시간마다 상대가 찾아와요","A rival visits every 6 hours")
	ui.label(p,warning,44,392,536,55,31,PALE)
	ui.label(p,t("방어 성공","Defense")+"    +"+ui.countstr(game.boosted(120*(d.stage+1),11))+"  "+t("엽전","Coins"),42,444,540,45,27,"b0fff1")
	var ready=game.training_ready()
	ui.panel(p,32,523,560,217,"f6ddac",27)
	var title=t("오늘의 수련","Daily training")
	if ready:title+="   ·   "+t("순서 %d개","%d steps")%game.training_length()
	ui.label(p,title,47,530,530,56,35,INK)
	ui.label(p,training_prize() if ready else t("오늘 수련 완료","Training complete"),42,586,540,46,28,JADE)
	ui.action(p,t("도깨비 찾기","Find Duri") if ready else t("수령","Done"),81,641,462,82,practice,"green" if ready else "gray",33,16)
	var stamps=game.guard_stamps()
	var sets=maxi(1,floori(stamps/3.0))
	ui.panel(p,32,756,560,279,"16496d",27,GOLD,3)
	ui.label(p,t("방어 보상","Defense reward")+"    %d / 3"%mini(stamps,3),44,770,536,55,32,PALE)
	for j in 3:
		var star=ui.icon(p,13,200+j*78,822,66)
		if stamps<=j:star.modulate=Color("abcdef55")
	ui.action(p,t("윷","Throws")+" +%d    ·    "%sets+t("신수 별","Stars")+" +%d"%(sets*3),75,909,474,90,collect_guard,"orange" if stamps>=3 else "gray",31,63)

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
	ui.panel(p,32,148,560,267,"104367",32,GOLD,4)
	ui.bob(ui.icon(p,18,194,133,236),0)
	hint=ui.label(p,t("도깨비가 나타나는 순서를 기억해요","Remember where Duri appears, in order"),44,349,536,59,28,PALE)
	steps=[]
	var total=game.training.size()
	for j in total:
		var x=312+(j-(total-1)*0.5)*45
		ui.panel(p,x-14,428,28,28,"d6b78c",14,"aa7546",2)
		var dot=ui.panel(p,x-13,429,26,26,GOLD,13,"ffffff",3,2)
		dot.visible=false
		steps.append(dot)
	buttons=[]
	for j in 3:
		var q=ui.face(p,36+186*j,470,180,209,"blue",30)
		var pic=ui.icon(q,63,17,14,146)
		ui.label(q,str(j+1),11,147,158,48,31,"ffffff",BLUE,4)
		ui.hit(q,0,0,180,210,pick.bind(j),q)
		buttons.append(pic)
	ui.label(p,training_prize(),25,727,574,61,32,JADE)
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
	buttons[index].texture=ui.icons[16 if on else 63]
	if on:ui.sfx("spark",0.9+index*0.17,-8)

func ready_to_play():
	for dot in steps:
		dot.hide()
		dot.modulate=Color("54edc8")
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
