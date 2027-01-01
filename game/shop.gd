extends Node
## Full-page storefront and local, explicit confirmation sheets.
const Market=preload("res://game/market.gd")
const Display=preload("res://game/prize_display.gd")
const INK="213853"
const BLUE="46617a"
const PAPER="fffdf7"
const JADE="00796e"
const CHARGE_TINT=["bee9ff","a6ecdb","dac7ff","ffcf82"]
const STYLE_TINT=["99e1f1","ffda82","ffb5c7","b6cdff"]

var ui
var game
var d
var shop
var page=0
var area
var h
var source=""
var source_index=-1
var pass_scroll:ScrollContainer
const PASS_ROW=104

func setup(parent):
	ui=parent
	game=ui.game
	d=game.data
	shop=Market.new(game)

func t(a,b):
	return game.text([a,b])

func won(n):
	return ui.countstr(n)+t("원"," KRW")

func show_store(index=-1):
	if index>=0:page=index
	shop.cancel()
	ui.reset_page("shop")
	ui.paint("landscape")
	var usable=ui.H-ui.top-ui.foot
	var y=ui.top+131+clampf((usable-1220)*0.41,0,282)
	# The top of the store is a single sheet. Keep the current city visible above it.
	var view=ui.scenery(game.lvl())
	var skyline_height=maxf(y+28,720.0*view.region.size.y/view.region.size.x)
	var skyline=ui.place(ui.world,TextureRect.new(),0,y+28-skyline_height,720,skyline_height)
	skyline.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	skyline.texture=view
	ui.panel(ui.world,-600,y+39,1920,ui.H-y,PAPER,0)
	ui.panel(ui.world,0,y,720,ui.H-y,PAPER,42)
	ui.nav()
	ui.topbar()
	ui.icon(ui.world,29,22,y-22,121)
	ui.label(ui.world,t("윷토피아 상점","Yutopia Shop"),154,y+5,337,76,43,INK,"",0,0)
	ui.panel(ui.world,522,y+21,166,45,"ffe4d7",23)
	ui.label(ui.world,t("테스트 전용","TEST ONLY"),529,y+17,152,52,23,"a3422a")
	var titles=[t("윷 충전","Throws"),t("신수 꾸미기","Outfits"),t("패키지","Bundles"),t("여행패스","Pass")]
	Display.selector(ui,ui.world,titles,page,24,y+92,672,66,show_store)
	y+=177
	h=ui.tab_top-y-52
	area=ui.group(ui.world,0,y,720,h)
	match page:
		0:charge_cards()
		1:outfits()
		2:bundles()
		3:pass_track()
	ui.label(ui.world,t("모의 결제  ·  실제로 돈이 청구되지 않아요","Simulation only  •  No real charges"),25,ui.tab_top-52,670,42,23,BLUE)

func charge_cards():
	var header=ui.group(area,24,0,672,136)
	ui.surface(header,0,0,672,136,"24627a","174963",28)
	Display.portrait(ui,header,33,80,66,124)
	ui.label(header,t("무료 보상","Free rewards"),158,13,258,54,35,"ffffff","",0,0)
	ui.label(header,t("윷 5개 외 3가지","5 throws & more"),158,66,258,49,26,"b9f0e8","",0,0)
	ui.action(header,t("광고 보기","Watch ad"),422,24,226,86,ad_list,"green",30)
	var step=(h-154)*0.5
	for i in Market.CHARGES.size():
		var q=product(i,154,step,CHARGE_TINT[i],details("charge",i),won(shop.price("charge",i)),checkout.bind("charge",i),"green")
		var sz=minf(q.size.y-160,208)
		var mid=Vector2(164,(q.size.y-34)*0.5)
		# Fan out the larger bundles so each denomination reads at a glance.
		if i%2:
			for side in [-1,1]:
				var stick=Display.portrait(ui,q,art("charge",i),mid.x+side*sz*0.325,mid.y-3,sz*0.76)
				stick.pivot_offset=stick.size*0.5
				stick.rotation=side*0.24
		Display.portrait(ui,q,art("charge",i),mid.x,mid.y,sz)

func product(i,top,step,tint,title,price,callback,scheme):
	var ht=step-16
	var q=ui.group(area,24+344*(i%2),top+step*(i/2),328,ht)
	var art_size=minf(ht-160,208)
	Display.stage(ui,q,0,0,328,ht,tint,30,(ht-34)*0.5+art_size*0.38,0.5,true)
	ui.label(q,title,14,7,300,58,34,INK)
	ui.action(q,price,20,ht-94,288,77,callback,scheme,31)
	ui.hit(q,0,0,328,ht-95,callback,q).accessibility_name=title
	return q

func outfits():
	var header=ui.group(area,24,0,672,100)
	ui.panel(header,0,0,672,100,"d7f4f1",25)
	for i in 3:Display.portrait(ui,header,ui.portrait([0,4,6][i]),84+i*70,49,98)
	ui.label(header,t("신수 상점","Spirit shop"),268,5,315,88,34,JADE,"",0,0)
	for side in [-1,1]:
		var line=ui.panel(header,602,46+side*8,28,7,JADE,4)
		line.pivot_offset=line.size*0.5
		line.rotation=-side*0.76
	ui.hit(header,0,0,672,100,ui.collection,header).accessibility_name=t("신수 상점","Spirit shop")
	var step=(h-116)*0.5
	for i in Market.STYLES.size():
		var equipped=d.worn[i] and i in d.team
		var txt=t("갈아입기","Change") if d.outfits[i] else won(shop.price("skin",i))
		var q=product(i,116,step,STYLE_TINT[i],game.text(Market.STYLES[i]),txt,fitting.bind(i),"blue" if d.outfits[i] else "green")
		var sz=minf(q.size.y-157,220)
		Display.portrait(ui,q,25+i,164,(q.size.y-28)*0.5,sz,equipped,i)
		if d.outfits[i]:
			ui.panel(q,15,70,107,40,JADE if equipped else INK,20)
			ui.label(q,t("동행 중","Active") if equipped else t("보유","Owned"),18,69,101,42,22,"ffffff")

func fitting(i,styled=true):
	var p=ui.dialog("fitting",t("신수 옷장","Spirit wardrobe"),903)
	Display.stage(ui,p,32,139,560,356,STYLE_TINT[i],32,315,0.5,true)
	Display.portrait(ui,p,25+i if styled else 19+i,312,322,327,true,i)
	var desc=game.text(Market.STYLES[i]) if styled else game.text(game.BEASTS[i])
	ui.label(p,desc,18,505,588,62,40,INK)
	ui.label(p,join_note(i) if d.beasts[i]==0 else t("의상은 신수의 능력치를 바꾸지 않아요","Outfits keep the same spirit ability"),27,566,570,47,26,BLUE)
	Display.selector(ui,p,[t("기본 모습","Original"),t("특별 의상","Costume")],int(styled),71,627,482,78,func(k):fitting(i,k==1))
	if d.outfits[i]:
		ui.action(p,t("입고 동행하기","Equip & join") if i in d.team else t("갈아입기","Change"),73,742,478,104,wear.bind(i,styled),"green",37)
	else:
		ui.action(p,won(shop.price("skin",i))+t("  구매","  Buy"),73,742,478,104,checkout.bind("skin",i),"green",36)

func wear(i,on):
	if shop.equip(i,on):
		ui.show_page(ui.section)
		ui.sfx("spark")
		ui.toast(t("동행 신수를 변경했어요","Companion updated") if i in d.team else t("대기 중","Reserve"),ui.portrait(i))

func join_note(i):
	if d.team.size()==game.TEAM_LIMIT and i not in d.team:return t("도감에서 출전 신수를 교체하세요","Swap spirits in your collection")
	return t("신수 포함  ·  획득 즉시 동행해요","Spirit included  •  Joins you right away")

func details(kind,i):
	match kind:
		"rename":return i
		"charge":return t("윷 %s개","%s throws")%ui.countstr(Market.CHARGES[i][0])
		"spirit":return game.text(game.BEASTS[i])+"  ·  Lv.1"
		"skin":return game.text(Market.STYLES[i])
		"pack":return game.text(Market.PACKS[i])
		"pass":return t("세계 여행패스","World Travel Pass")
		"ad":return shop.item_name(Market.ADS[i])+" +"+ui.countstr(shop.ad_value(i))
	return ""

func description(kind,i):
	match kind:
		"rename":return t("닉네임 변경","Change nickname")
		"charge":return t("충전 후 윷  %s개","Balance after purchase  •  %s")%ui.countstr(d.energy+Market.CHARGES[i][0])
		"spirit":return join_note(i)
		"skin":return t("의상을 입고 바로 동행해요","Unlock and equip the costume")
		"pack":
			var items=Market.PACKS[i][3]
			var parts=[]
			for key in items:parts.append(shop.item_name(key)+" +"+str(items[key]))
			return "  ·  ".join(parts)
		"pass":return t("시즌 1 보너스 개방  ·  1회 구매","Unlock Season 1 rewards  •  One time")
		"ad":return t("확인하면 바로 보상을 받아요","Confirm to collect your reward")
	return ""

func art(kind,i):
	match kind:
		"rename":return ui.portrait(d.companion)
		"charge":return 30 if i<2 else 31
		"spirit":return ui.portrait(i)
		"skin":return 25+i
		"pack":return [30,6,31][i]
		"pass":return 32
		"ad":return 33
	return 30

func bundles():
	var step=h/Market.PACKS.size()
	for i in Market.PACKS.size():
		var ht=step-17
		var q=ui.group(area,24,i*step,672,ht)
		var mid=ht*0.5
		var taken=i in d.packs
		var sz=minf(ht-20,218)
		Display.stage(ui,q,0,0,672,ht,["aeeae6","dbc6ff","ffd582"][i],28,mid+sz*0.37,0.175,true)
		Display.portrait(ui,q,art("pack",i),118,mid,sz)
		ui.label(q,details("pack",i),240,mid-100,406,51,36,INK,"",0,0)
		var items=Market.PACKS[i][3]
		var j=0
		for key in items:
			var x=237+135*j
			var tile=ui.group(q,x,mid-44,133,55)
			ui.icon(tile,Market.ICONS[key],0,0,55)
			ui.label(tile,"+"+str(items[key]),56,0,76,53,27,INK,"",0,0)
			j+=1
		ui.action(q,t("구매 완료","Owned") if taken else won(shop.price("pack",i)),236,mid+29,406,minf(80,mid-42),checkout.bind("pack",i),"gray" if taken else "green",31)

func pass_track():
	ui.surface(area,24,0,672,169,"24627a","174963",28)
	ui.icon(area,32,36,6,157)
	ui.label(area,t("시즌 1  ·  세계 여행","Season 1  •  World Tour"),197,8,470,55,34,"ffffff")
	var goal=Market.TIERS.back()[0]
	ui.meter(area,212,68,440,40,float(d.tour_points)/goal,"%d / %d"%[mini(goal,d.tour_points),goal],"29c7a1")
	ui.label(area,t("이동할 때마다 선택한 배수만큼 점수 획득","Each move earns points equal to the multiplier"),195,113,470,46,23,"bef6ed")
	for j in 3:
		ui.label(area,[t("점수","Goal"),t("무료","Free"),t("패스 보너스","Pass bonus")][j],[36,160,423][j],182,[113,245,245][j],52,26,INK)
	var previous=pass_scroll.scroll_vertical if is_instance_valid(pass_scroll) else -1
	pass_scroll=ui.place(area,ScrollContainer.new(),33,242,654,h-366)
	pass_scroll.mouse_filter=Control.MOUSE_FILTER_STOP
	pass_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var bar=pass_scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x=12
	for part in ["scroll","grabber","grabber_highlight","grabber_pressed"]:
		var style=StyleBoxFlat.new()
		style.bg_color=Color("e3ebe9" if part=="scroll" else "7aaba8")
		style.set_corner_radius_all(6)
		bar.add_theme_stylebox_override(part,style)
	# Fit a whole number of milestones above the actions, including on foldables.
	var count=maxi(1,roundi((pass_scroll.size.y+10)/PASS_ROW))
	var spacing=(pass_scroll.size.y+10)/count
	var rows=ui.group(pass_scroll)
	rows.custom_minimum_size=Vector2(635,spacing*Market.TIERS.size()-10)
	rows.mouse_filter=Control.MOUSE_FILTER_STOP
	rows.gui_input.connect(drag_pass)
	var current=0
	var first_ready=-1
	for i in Market.TIERS.size():
		var tier=Market.TIERS[i]
		var y=spacing*i
		var mid=y+(spacing-10)*0.5
		var done=d.tour_points>=tier[0]
		if done:current=i
		# Connected milestones let players scan the next unlock without a second progress bar.
		if i>0:ui.panel(rows,55,mid-spacing+34,7,spacing-68,"55bfa5" if done else "d7e4e6",3)
		ui.panel(rows,19,mid-39,79,79,JADE if done else "e5edf0",40)
		ui.label(rows,str(tier[0]),20,mid-38,77,77,28,"ffffff" if done else BLUE)
		for k in 2:
			var x=126+261*k
			var claimed=d.claimed_tiers.has(2*i+k)
			var ready=shop.earned(i,k==1)
			if ready and first_ready<0:first_ready=i
			var tile=ui.group(rows,x,y,248,spacing-10)
			ui.panel(tile,0,0,248,spacing-10,("def8ec" if ready else "ecf2f3") if k==0 else ("ffdd8a" if ready else "fff0cd"),23)
			ui.icon(tile,Market.ICONS[tier[1]],23,(spacing-79)*0.5,69)
			ui.label(tile,t("수령","Done") if claimed else "+"+str(tier[2+k]),97,0,129,spacing-10,30,JADE if claimed else INK)
			if claimed:tile.modulate.a=0.62
	var initial=first_ready if first_ready>=0 else maxi(0,current-1)
	pass_scroll.set_deferred("scroll_vertical",previous if previous>=0 else roundi(initial*spacing))
	ui.action(area,t("모두 받기","Claim all"),26,h-103,263,88,claim_pass,"green",31)
	ui.action(area,t("패스 보유 중","Pass active") if d.gold_pass else won(Market.PASS_COST)+t("  패스","  Pass"),301,h-103,393,88,checkout.bind("pass",0),"gray" if d.gold_pass else "orange",31,32)

func drag_pass(event):
	if event is InputEventScreenDrag:
		pass_scroll.scroll_vertical-=roundi(event.relative.y)
	elif event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION:
		pass_scroll.scroll_vertical-=roundi(event.relative.y)

func claim_pass():
	var items=shop.claim_all()
	if items.is_empty():
		ui.toast(t("받을 수 있는 보상이 없어요","No rewards ready"),32)
		return
	show_store()
	var prizes=[]
	for k in items:prizes.append(shop.item_name(k)+" +"+str(items[k]))
	ui.toast("   ".join(prizes),32)
	ui.sfx("win")

func ad_list():
	var p=ui.dialog("ads",t("광고 보상 고르기","Choose a reward"),852)
	ui.label(p,t("원하는 보상 하나를 선택하세요","Pick a reward to preview a test ad"),24,133,576,54,28,BLUE)
	for i in 4:
		var y=207+i*135
		ui.panel(p,28,y,568,121,"eaf5f4" if i%2==0 else "eef3f8",24)
		ui.icon(p,Market.ICONS[Market.ADS[i]],42,y+13,96)
		ui.label(p,t("수익 2배 받기","Double income") if i==3 else details("ad",i),155,y,221,119,30,INK,"",0,0)
		ui.action(p,t("광고 보기","Watch"),392,y+18,186,82,checkout.bind("ad",i),"green" if shop.available("ad",i) else "gray",28)
	ui.label(p,t("광고와 결제 모두 테스트용이에요","All ads and purchases are simulated"),28,759,568,59,25,BLUE)

func shortage():
	var p=ui.dialog("energy",t("윷이 부족해요","Need more throws"),825)
	Display.stage(ui,p,33,139,558,219,"b4e3f3",28,187,0.5,true)
	Display.portrait(ui,p,30,312,252,208,true)
	ui.label(p,t("보유 %s개   ·   필요 %d개","Have %s   •   Need %d")%[ui.countstr(d.energy),d.rate],23,375,578,70,38,INK)
	ui.label(p,t("5분마다 1개 충전  ·  최대 20개","One every 5 minutes, up to 20"),28,450,568,46,25,BLUE)
	ui.action(p,t("광고 보고 윷 +5","Watch ad   +5"),56,517,512,103,checkout.bind("ad",0),"green",39,33)
	ui.action(p,t("상점","Shop"),56,641,248,89,show_store.bind(0),"blue",31,29)
	ui.action(p,t("배수 변경","Multiplier"),320,641,248,89,ui.rate_picker,"blue",30)
	ui.label(p,t("테스트 광고  ·  실제 광고가 나오지 않아요","Preview only  •  No real ad"),22,748,580,51,24,BLUE)

func checkout(kind,i):
	var id=shop.offer(kind,i)
	if id<0:
		var error=t("이미 보유한 상품이에요","Already owned")
		if kind=="ad":error=t("해태가 가득 찼어요","Guards are full") if i==2 else t("쌓인 마을 수익이 없어요","No town income to collect")
		ui.toast(error,13)
		return
	source=ui.modal
	source_index=i
	var ad=kind=="ad"
	var p=ui.dialog("checkout",t("테스트 광고","Test ad") if ad else t("테스트 결제","Test purchase"),816,false)
	var tint="a9ece8" if ad else "ffdc97"
	if kind=="skin":tint=STYLE_TINT[i]
	if kind=="charge":tint=CHARGE_TINT[i]
	Display.stage(ui,p,31,139,562,258,tint,30,221,0.5,true)
	Display.portrait(ui,p,art(kind,i),312,272,244,true)
	ui.label(p,details(kind,i),21,413,582,59,39,INK)
	ui.label(p,description(kind,i),20,475,584,78,28,BLUE)
	var price=t("실제 광고 없이 보상만 지급돼요","Simulated ad   •   No external video") if ad else won(shop.price(kind,i))+t("  ·  실제 청구 없음","  •  No real charge")
	ui.label(p,price,21,561,582,59,33,"ac3e41")
	ui.action(p,t("취소","Cancel"),36,662,212,98,cancel,"gray",33)
	ui.action(p,t("보상 받기","Claim") if ad else t("확인","Confirm"),265,662,322,98,confirm.bind(id),"green",38)

func cancel():
	shop.cancel()
	if source=="energy":shortage()
	elif source=="ads":ad_list()
	elif source=="spirit":ui.spirit(source_index)
	elif source=="nickname":
		ui.dismiss()
		ui.player_name.edit(false,source_index)
	else:ui.dismiss()

func confirm(id):
	if ui.modal!="checkout" or shop.pending.get("id",-1)!=id:return
	var kind=shop.pending.kind
	var i=shop.pending.index
	var title=details(kind,i)
	if not shop.confirm(id):
		cancel()
		return
	ui.show_page(ui.section)
	var p=ui.dialog("receipt",t("보상 도착!","Reward received!") if kind=="ad" else t("테스트 결제 완료","Test complete"),732,false)
	var symbol=art(kind,i) if kind!="ad" else Market.ICONS[Market.ADS[i]]
	Display.stage(ui,p,30,136,564,219,"b5ebda",27,187,0.5,true)
	Display.portrait(ui,p,symbol,312,250,209,true)
	ui.label(p,title,20,367,584,65,41,INK)
	var note=t("현재 윷 %s개","Throws left   %s")%ui.countstr(d.energy)
	if kind in ["spirit","skin"] and i not in d.team:note=join_note(i)
	elif kind=="spirit":note=t("동행 신수를 변경했어요","Companion updated")
	elif kind=="rename":note=t("닉네임 변경 완료","Nickname updated")
	elif kind=="skin":note=t("의상을 입고 동행 중이에요","Equipped as your companion")
	elif kind=="pack":note=description("pack",i)
	elif kind=="pass":note=t("패스에서 보상을 받아 보세요","Claim your unlocked pass rewards")
	elif kind=="ad" and i>0:note=t("게임에 바로 반영했어요","Added to your game")
	ui.label(p,note,24,441,576,91,29,JADE)
	ui.action(p,t("좋아요!","Done"),110,568,404,101,ui.spirit.bind(i) if kind=="spirit" else ui.dismiss,"green",40)
	ui.sfx("win",1.14,-5)
	ui.burst(Vector2(360,ui.H/2-115),13,20)
