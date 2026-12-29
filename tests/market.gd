extends SceneTree
const Run=preload("res://game/voyage.gd")
const Shop=preload("res://game/market.gd")
const Pilot=preload("res://game/pilot.gd")
var checks=0
var failed=0

func verify(ok,msg):
	checks+=1
	if not ok:
		failed+=1
		if failed<7:push_error(msg)

func _initialize():
	var g=Run.new()
	g.start(true)
	var d=g.data
	var s=Shop.new(g)
	var random_state=g.rng.state
	for n in 250:
		var nick=g.suggested_name()
		verify(g.valid_name(nick) and nick.right(4).is_valid_int() and not nick.is_valid_int(),"Suggested nickname")
	verify(g.rng.state==random_state and not g.valid_name("A b") and not g.valid_name("A한") and not g.valid_name("_7"),"Name validation")
	verify(s.offer("rename","Alpha8")==-1 and g.set_first_name("Z9") and not g.set_first_name("Z8"),"One free name for old saves")
	verify(s.offer("rename","Z9")==-1 and s.offer("rename","Z9?")==-1,"Block invalid and unchanged purchases")
	var candidate="WWWWWWWWWWWWWWWWWW99"
	var rename=s.offer("rename",candidate)
	verify(s.price("rename",candidate)==1100 and s.confirm(rename) and not s.confirm(rename) and d.nickname==candidate,"Rename 20 chars once")
	verify(d.energy==12 and d.rate==1,"New balance")
	verify(Run.RATES==[1,3,5,10] and not g.set_rate(20) and not g.set_rate(50) and d.rate==1,"Maximum selectable cost")
	var old=s.offer("charge",0)
	s.cancel()
	verify(not s.confirm(old) and d.energy==12,"Cancel is free")
	for i in 4:
		var cash=d.energy
		var id=s.offer("charge",i)
		verify(not s.confirm(old) and d.energy==cash and s.confirm(id),"Valid checkout only")
		verify(not s.confirm(id) and d.energy==cash+Shop.CHARGES[i][0],"Charged once")
		old=id
	g.refresh()
	verify(d.energy>g.CAP,"Overflow preserved")
	for i in 4:
		verify(s.confirm(s.offer("skin",i)) and d.outfits[i] and d.beasts[i]>0 and d.companion==i and d.worn[i],"Skin and companion")
		verify(s.offer("skin",i)<0 and s.equip(i,false) and not d.worn[i],"No duplicate skin, can remove")
		verify(s.equip(i,true) and d.worn[i],"Can re-equip")
	for owned in [false,true]:
		var run=Run.new()
		run.start(true)
		var store=Shop.new(run)
		var profile=run.data
		if owned:
			for i in 2:store.confirm(store.offer("skin",i))
		for i in Shop.PACKS.size():
			var before=profile.duplicate(true)
			var order=store.offer("pack",i)
			verify(store.confirm(order) and not store.confirm(order) and store.offer("pack",i)==-1,"Single purchase pack")
			var items=Shop.PACKS[i][3]
			for key in ["energy","stars","passes"]:
				verify(items[key]>0 and profile[key]==before[key]+items[key],"Pack contents "+key)
			for key in ["beasts","outfits","worn","companion"]:
				verify(profile[key]==before[key],"Packs leave spirit state unchanged")
	verify(s.offer("ad",3)==-1 and s.offer("invalid",0)==-1,"No empty requests")
	for i in 3:
		var prior=d[Shop.ADS[i]]
		var token=s.offer("ad",i)
		verify(s.confirm(token) and d[Shop.ADS[i]]==prior+s.ad_value(i) and not s.confirm(token),"One ad, one prize")
	verify(s.offer("ad",2)<0,"No ad when capped")
	d.banked=350
	var prev=d.coins
	verify(s.confirm(s.offer("ad",3)) and d.coins==prev+700 and g.collect()==0,"Double idle income consumed")
	verify(s.claim_all().is_empty(),"Missing points")
	d.tour_points=100
	var earned=s.claim_all()
	verify(earned=={"stars":3,"passes":1,"energy":5} and s.claim_all().is_empty(),"Free path")
	verify(s.confirm(s.offer("pass",0)) and s.offer("pass",0)==-1,"One premium pass")
	earned=s.claim_all()
	verify(earned=={"stars":9,"passes":3,"energy":28} and s.claim_all().is_empty(),"Premium path backfill")
	verify(Shop.TIERS.back()[0]==300 and d.claimed_tiers.size()==10,"Old pass claims retained")
	for i in range(5,Shop.TIERS.size()):
		var tier=Shop.TIERS[i]
		d.tour_points=tier[0]-1
		verify(s.claim_all().is_empty(),"Next tier locked")
		d.tour_points+=1
		earned=s.claim_all()
		verify(earned.size()==1 and earned[tier[1]]==tier[2]+tier[3] and s.claim_all().is_empty(),"New tier paid once")
	d.tour_points=500
	verify(s.claim_all().is_empty() and d.claimed_tiers.size()==2*Shop.TIERS.size(),"No repeat past the end")
	for rate in Run.RATES:
		g=Run.new()
		g.start(true)
		d=g.data
		d.energy=rate+5
		verify(not g.set_rate(-5) and g.set_rate(rate) and not g.toss(6),"Stop at reserve")
		verify(g.toss(5) and d.energy==5 and not g.set_rate(1),"Rate frozen")
		verify(g.move(0,false).coins==48*rate and d.tour_points==rate,"Move coins and event points")
		d.rotation=["vault"]
		g.mission("raid")
		var vault=d.encounter.vault
		var loot={}
		for k in 7:
			loot=g.open_safe(k)
			if d.raid<0:break
		verify(loot.money==g.visit_pay(g.LOOT[loot.detail])*rate,"Visit pays the rate")
		verify(g.set_rate(1) and g.toss() and d.turn_rate==rate and d.energy==5,"Free throw retains rate")
		g=Run.new()
		g.start(true)
		d=g.data
		d.energy=rate-1
		g.set_rate(rate)
		verify(not g.toss() and d.energy==rate-1,"No partial spend")
	var ai=Pilot.new()
	g=Run.new()
	g.start(true)
	g.unlock_country(0)
	d=g.data
	ai.game=g
	ai.d=d
	d.pending=1
	d.slots=[1,7,11,12]
	d.foes=[8,16,23]
	for mode in 4:
		ai.mode=mode
		ai.moves=[4,4,4,0]
		verify(ai.decide()[0]==[0,3,2,1][mode],"Distinct strategy "+str(mode))
	# Two steps from the first fork in region 7. The outer route charges a toll.
	d.stage=6
	d.slots=[5,5,5,5]
	d.foes=[3,8,18]
	d.pending=2
	for mode in 4:
		ai.mode=mode
		verify(ai.decide()[1],"Avoid toll via shortcut "+str(mode))
	d.stage=0
	# Stress all paths, including backward moves and four-runner groups.
	for mode in 4:
		ai.mode=mode
		g=Run.new()
		g.start(true)
		for id in range(1,mode+1):g.recruit(id)
		d=g.data
		ai.game=g
		ai.d=d
		ai.moves=[0,0,0,0]
		ai.leader=0
		for n in 750:
			d.energy=53
			g.set_rate(Run.RATES[n%Run.RATES.size()])
			verify(g.toss(3) and d.energy>=3,"AI toss is affordable")
			var move=ai.decide()
			verify(move.size()==3 and move[1] in g.options(move[0]),"AI legal path")
			for k in g.group(move[0]):ai.moves[k]+=1
			if move[2]:ai.leader=(move[0]+1)%4
			g.move(move[0],move[1])
			if d.parade:g.acknowledge()
			if not d.notice.is_empty():g.acknowledge()
			if d.raid>=0:
				g.mission("inspect")
				g.inspect((d.encounter.hint+1)%5)
			while d.puzzle.size()>0:
				var a=0
				while a in d.found:a+=1
				g.pair(a,d.puzzle.rfind(d.puzzle[a]))
	ai.free()
	print("Shop, rate and AI checks ",checks," | failures ",failed)
	quit(1 if failed else 0)
