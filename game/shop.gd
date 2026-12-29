extends Node
## Full-page storefront and local, explicit confirmation sheets.
const Market=preload("res://game/market.gd")
const INK="38274a"
const BLUE="11365b"
const PALE="ffefad"
const PAPER="fff2d2"
const JADE="00816a"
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
	ui.nav()
	ui.topbar()
	var y=ui.top+127
	ui.panel(ui.world,25,y,670,81,"112f5b",37,"ffd061",4,4)
	ui.icon(ui.world,29,42,y-13,102)
	ui.label(ui.world,t("윷토피아 상점","Yutopia Shop"),145,y+5,323,70,38,PALE,BLUE,4)
	ui.panel(ui.world,474,y+14,199,52,"d64460",23,"ffe7aa",2)
	ui.label(ui.world,t("테스트 전용","TEST ONLY"),475,y+12,197,54,25,"ffffff")
	# Leave a window onto the current city while keeping room for the goods on short screens.
	var skyline=clampf(54+(ui.H-1280-ui.top-ui.foot)*0.54,0,236)
	y+=98+skyline
	var title=[t("윷 충전","Throws"),t("신수 꾸미기","Outfits"),t("패키지","Bundles"),t("여행패스","Pass")]
	for i in 4:
		var q=ui.group(ui.world,26+i*169,y,161,72)
		var selected=page==i
		ui.panel(q,0,0,161,70,"fff0bd" if selected else "155385",22,"ffbd38" if selected else "69cad4",3,3)
		ui.label(q,title[i],4,0,153,69,27,INK if selected else "ffffff")
		ui.hit(q,0,0,161,73,show_store.bind(i),q)
	y+=83
	h=ui.tab_top-y-52
	area=ui.group(ui.world,0,y,720,h)
	match page:
		0:charge_cards()
		1:outfits()
		2:bundles()
		3:pass_track()
	ui.label(ui.world,t("모의 결제  ·  실제로 돈이 청구되지 않아요","Simulation only  •  No real charges"),25,ui.tab_top-48,670,39,23,"e0faff",BLUE,3)

func charge_cards():
	var header=ui.group(area,24,0,672,144)
	ui.panel(header,0,0,672,144,"006d68",31,"82fff1",4,5)
	ui.icon(header,33,18,5,125)
	ui.label(header,t("무료 보상","Free rewards"),154,12,257,55,35,PALE,BLUE,3,0)
	ui.label(header,t("윷 5개 외 3가지","5 throws & more"),154,68,260,51,26,PAPER,"",0,0)
	ui.action(header,t("광고 보기","Watch ad"),408,27,243,88,ad_list,"green",31)
	var step=(h-158)/2
	for i in 4:
		var x=24+342*(i%2)
		var y=158+step*(i/2)
		var q=ui.group(area,x,y,330,step-11)
		var ht=step-11
		ui.panel(q,0,0,330,ht,PAPER,30,"ffd264",4,6)
		ui.panel(q,10,10,310,ht-159,["ceedfc","b9f2cf","f8d1f1","ffdc86"][i],24)
		var size=minf(ht-151,236)
		if i%2:
			for j in [-1,1]:
				var stick=ui.icon(q,30 if i<2 else 31,165-size*0.32+j*64,(ht-150)*0.5-size*0.29,size*0.64)
				stick.pivot_offset=stick.size/2
				stick.rotation=j*0.29
		ui.icon(q,30 if i<2 else 31,165-size/2,(ht-150-size)*0.5,size)
		ui.label(q,t("윷 %s개","%s throws")%ui.countstr(Market.CHARGES[i][0]),8,ht-146,314,49,35,INK)
		ui.action(q,won(shop.price("charge",i)),18,ht-94,294,80,checkout.bind("charge",i),"orange",34)
		ui.hit(q,0,0,330,ht-96,checkout.bind("charge",i),q)

func outfits():
	ui.action(area,t("신수 상점","Spirit shop"),25,0,669,85,ui.collection,"green",35,54)
	var step=(h-102)/2
	for i in 4:
		var ht=step-13
		var q=ui.group(area,25+342*(i%2),102+step*(i/2),328,ht)
		var equipped=d.worn[i] and i in d.team
		ui.panel(q,0,0,328,ht,PAPER,31,"7af8be" if equipped else "ffcf51",5,5)
		ui.panel(q,10,10,308,ht-163,["86d8e7","ffca54","ffacbc","9ab8fb"][i],22)
		var sz=minf(ht-159,260)
		var n=ui.icon(q,25+i,164-sz/2,(ht-150-sz)*0.5,sz)
		ui.bob(n,i)
		if d.outfits[i]:
			ui.panel(q,14,14,105,41,JADE,16)
			ui.label(q,t("동행 중","Active") if equipped else t("보유","Owned"),15,13,104,42,23,"ffffff")
		ui.label(q,game.text(Market.STYLES[i]),8,ht-150,312,48,31,INK)
		var txt=t("갈아입기","Change") if d.outfits[i] else won(shop.price("skin",i))
		ui.action(q,txt,19,ht-94,290,79,fitting.bind(i),"green" if d.outfits[i] else "plum",31)
		ui.hit(q,0,0,328,ht-97,fitting.bind(i),q)

func fitting(i,styled=true):
	var p=ui.dialog("fitting",t("신수 옷장","Spirit wardrobe"),903)
	ui.panel(p,32,145,560,355,"184369",33,"ffd475",4)
	ui.panel(p,48,163,528,320,"2c7290",27)
	for k in 6:ui.icon(p,13,56+(k%2)*425,187+105*(k/2),39+(k%3)*7)
	var suit=ui.icon(p,25+i if styled else 19+i,144,147,336)
	ui.bob(suit,i)
	var desc=game.text(Market.STYLES[i]) if styled else game.text(game.BEASTS[i])
	ui.label(p,desc,18,502,588,62,40,INK)
	ui.label(p,join_note(i) if d.beasts[i]==0 else t("의상은 신수의 능력치를 바꾸지 않아요","Outfits keep the same spirit ability"),19,565,586,47,26,BLUE)
	for k in 2:
		ui.action(p,t("기본 모습","Original") if k==0 else t("특별 의상","Costume"),50+k*269,629,252,77,fitting.bind(i,k==1),"blue" if styled==(k==1) else "gray",29)
	if d.outfits[i]:
		ui.action(p,t("입고 동행하기","Equip & join") if i in d.team else t("갈아입기","Change"),81,742,462,104,wear.bind(i,styled),"green",37)
	else:
		ui.action(p,won(shop.price("skin",i))+t("  구매","  Buy"),81,742,462,104,checkout.bind("skin",i),"orange",36)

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
		var q=ui.group(area,25,i*step,670,step-14)
		var mid=(step-14)/2
		var taken=i in d.packs
		ui.panel(q,0,0,670,step-14,["0a747e","552f92","923754"][i],32,"ffd878",5,6)
		ui.panel(q,14,mid-93,183,186,["9feddb","cca5ff","ffc865"][i],29)
		ui.icon(q,art("pack",i),18,mid-89,173)
		ui.label(q,details("pack",i),212,mid-minf(mid-6,111),438,44,33,PALE,BLUE,4,0)
		var items=Market.PACKS[i][3]
		var j=0
		for key in items:
			var tile=ui.group(q,211+147*j,mid-40,139,79)
			ui.panel(tile,0,0,139,79,"10214488",17)
			ui.label(tile,shop.item_name(key),4,1,131,31,22,PAPER)
			ui.icon(tile,Market.ICONS[key],9,32,43)
			ui.label(tile,"+"+str(items[key]),52,30,81,45,27 if key=="energy" else 32,"ffffff")
			j+=1
		ui.action(q,t("구매 완료","Owned") if taken else won(shop.price("pack",i)),210,mid+46,435,minf(72,mid-54),checkout.bind("pack",i),"gray" if taken else "orange",31)

func pass_track():
	ui.panel(area,25,0,670,166,"563891",28,"ffe16f",4,5)
	ui.icon(area,32,38,8,157)
	ui.label(area,t("시즌 1  ·  세계 여행","Season 1  •  World Tour"),201,10,465,53,34,PALE,BLUE,4)
	var goal=Market.TIERS.back()[0]
	ui.meter(area,216,67,440,41,float(d.tour_points)/goal,"%d / %d"%[mini(goal,d.tour_points),goal],"3add8a")
	ui.label(area,t("이동할 때마다 선택한 배수만큼 점수 획득","Each move earns points equal to the multiplier"),192,115,485,41,22,PAPER)
	ui.panel(area,25,180,670,h-295,PAPER,27,"ffc446",4,5)
	for j in 3:
		ui.label(area,[t("점수","Goal"),t("무료","Free"),t("패스 보너스","Pass bonus")][j],[43,183,414][j],186,[115,216,236][j],47,27,BLUE)
	var previous=pass_scroll.scroll_vertical if is_instance_valid(pass_scroll) else -1
	pass_scroll=ui.place(area,ScrollContainer.new(),40,236,638,h-363)
	pass_scroll.mouse_filter=Control.MOUSE_FILTER_STOP
	pass_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var bar=pass_scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x=17
	for part in ["scroll","grabber","grabber_highlight","grabber_pressed"]:
		var style=StyleBoxFlat.new()
		style.bg_color=Color("e8cd9c" if part=="scroll" else JADE)
		style.set_corner_radius_all(8)
		bar.add_theme_stylebox_override(part,style)
	var rows=ui.group(pass_scroll)
	rows.custom_minimum_size=Vector2(616,PASS_ROW*Market.TIERS.size()-8)
	rows.mouse_filter=Control.MOUSE_FILTER_STOP
	rows.gui_input.connect(drag_pass)
	var current=0
	for i in Market.TIERS.size():
		var tier=Market.TIERS[i]
		var y=PASS_ROW*i
		var done=d.tour_points>=tier[0]
		if done:current=i
		ui.panel(rows,0,y,127,PASS_ROW-8,JADE if done else "dbbf93",16)
		ui.label(rows,str(tier[0]),3,y,121,PASS_ROW-8,29,"ffffff",BLUE,3)
		for k in 2:
			var x=139+242*k
			var claimed=d.claimed_tiers.has(2*i+k)
			ui.panel(rows,x,y,226,PASS_ROW-8,"fae5bc" if k==0 else "ffce80",16)
			ui.icon(rows,Market.ICONS[tier[1]],x+16,y+(PASS_ROW-67)/2.0,59)
			ui.label(rows,t("수령","Done") if claimed else "+"+str(tier[2+k]),x+90,y,120,PASS_ROW-8,29,JADE if claimed else INK)
	# The vertical range is available after the container's first layout.
	pass_scroll.set_deferred("scroll_vertical",previous if previous>=0 else maxi(0,current-1)*PASS_ROW)
	ui.action(area,t("모두 받기","Claim all"),26,h-103,258,88,claim_pass,"green",31)
	ui.action(area,t("패스 보유 중","Pass active") if d.gold_pass else won(Market.PASS_COST)+t("  패스","  Pass"),294,h-103,398,88,checkout.bind("pass",0),"gray" if d.gold_pass else "orange",31,32)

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
	ui.label(p,t("원하는 보상 하나를 선택하세요","Pick a reward to preview a test ad"),24,140,576,55,28,BLUE)
	for i in 4:
		var y=209+i*135
		ui.panel(p,28,y,568,123,"f8dbb0",24)
		ui.icon(p,Market.ICONS[Market.ADS[i]],39,y+12,98)
		ui.label(p,t("수익 2배 받기","Double income") if i==3 else details("ad",i),149,y+8,226,103,30,INK)
		ui.action(p,t("광고 보기","Watch"),389,y+21,190,82,checkout.bind("ad",i),"green" if shop.available("ad",i) else "gray",28)
	ui.label(p,t("광고와 결제 모두 테스트용이에요","All ads and purchases are simulated"),20,763,584,59,25,BLUE)

func shortage():
	var p=ui.dialog("energy",t("윷이 부족해요","Need more throws"),825)
	ui.icon(p,30,195,136,231)
	ui.label(p,t("보유 %s개   ·   필요 %d개","Have %s   •   Need %d")%[ui.countstr(d.energy),d.rate],23,375,578,70,38,INK)
	ui.label(p,t("5분마다 1개 충전  ·  최대 20개","One every 5 minutes, up to 20"),28,454,568,46,25,BLUE)
	ui.action(p,t("광고 보고 윷 +5","Watch ad   +5"),60,517,504,103,checkout.bind("ad",0),"green",39,33)
	ui.action(p,t("상점","Shop"),46,646,255,91,show_store.bind(0),"orange",31,29)
	ui.action(p,t("배수 변경","Multiplier"),323,646,255,91,ui.rate_picker,"blue",30)
	ui.label(p,t("테스트 광고  ·  실제 광고가 나오지 않아요","Preview only  •  No real ad"),22,750,580,51,24,BLUE)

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
	var q=ui.panel(p,31,143,562,265,"145578" if ad else "ffe0a5",29)
	var photo=ui.icon(q,art(kind,i),154,4,254)
	ui.bob(photo,0)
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
	ui.icon(p,symbol,197,133,230)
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
