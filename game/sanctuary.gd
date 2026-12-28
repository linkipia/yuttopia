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

func collection(scroll=-1.0):
	var height=1162+minf(270,(ui.H-1280)*0.7)
	var p=ui.dialog("collection",t("전설의 동물 도감","Spirit collection"),height)
	ui.icon(p,13,36,138,60)
	ui.label(p,ui.countstr(d.stars),100,135,116,63,32,BLUE,"",0,0)
	ui.panel(p,213,143,152,52,JADE,24)
	ui.label(p,"%d / %d"%[d.beasts.size()-d.beasts.count(0),d.beasts.size()],215,141,148,54,30,"ffffff")
	ui.action(p,t("여행 기록","My record"),382,135,208,68,ui.profile,"blue",27)
	ui.label(p,t("8개 지역 완주 또는 구매로 신수를 열어요","Clear 8 regions or buy a spirit"),24,205,576,47,27,INK)
	grid=ui.place(p,SpiritList.new(),26,260,570,height-383)
	if scroll<0:scroll=maxf(0,(d.companion/3+1)*SpiritList.ROW-grid.size.y+8)
	grid.build(game.BEASTS.size(),scroll)
	grid.selected.connect(open_card)
	var rail=ui.panel(p,590,260,7,grid.size.y,"ead0a0",3)
	grid.thumb=ui.panel(rail,0,0,7,grid.size.y*grid.size.y/grid.content.size.y,"128c87",3)
	grid.scroll_to(scroll)
	for index in game.BEASTS.size():
		var lv=d.beasts[index]
		var active=d.companion==index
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
		var info=t("동행 중","Active") if active else nation(index)
		if lv==0:info+="  %d/8"%game.completed_count(game.homeland(index))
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
	ui.label(p,("" if lv else "Lv.1   ")+ability(i,maxi(1,lv)),27,575,570,60,36,BLUE)
	if lv:
		var note=t("다음 단계  ·  ","Next   •   ")+ability(i,lv+1) if lv<game.MAX_LEVEL else t("최종 진화 완료","Fully evolved")
		ui.label(p,note,25,637,574,55,28,JADE)
		ui.label(p,t("신수 별 보유   %d","Your stars   %d")%d.stars,29,699,566,55,30,INK)
		if lv<game.MAX_LEVEL:
			var cost=game.price(i)
			ui.action(p,t("레벨 업","Level up")+"  "+str(cost),38,782,270,99,ui.evolve.bind(i),"orange" if d.stars>=cost else "gray",31,13)
		else:ui.label(p,"MAX",38,782,270,99,42,JADE)
		var active=d.companion==i
		ui.action(p,t("동행 중","Active") if active else t("동행하기","Join me"),315,782,270,99,ui.join.bind(i),"gray" if active else "green",32)
	else:
		ui.label(p,nation(i)+"   ·   %d / 8"%game.completed_count(c),25,638,574,54,31,JADE)
		ui.label(p,t("8개 지역 완주 또는 구매로 신수를 열어요","Clear 8 regions or buy a spirit"),21,699,582,50,26,INK)
		ui.action(p,t("세계 지도","World map"),35,782,235,99,go_to.bind(c),"blue",30,51)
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
