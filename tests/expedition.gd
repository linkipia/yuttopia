extends SceneTree
const Run=preload("res://game/voyage.gd")
var checks=0
var bad=0

func verify(ok,what):
	checks+=1
	if not ok:
		bad+=1
		if bad<=5:push_error(what)

func _initialize():
	var game=Run.new()
	game.start(true)
	var d=game.data
	var now=int(Time.get_unix_time_from_system())
	var versions={}
	d.passes=128
	for turn in 128:
		verify(game.dispatch() and not game.dispatch(),"Cannot double-spend a ticket")
		var e=d.encounter
		versions[str(e.vault)]=1
		var balance=d.coins
		var old=d.npc.gold
		verify(not game.toss(),"No throw during visit")
		verify(not game.mission("unknown"),"Invalid mode")
		if turn%2==0:
			d.rotation=["vault"]
			verify(game.mission("raid") and game.inspect(1).is_empty(),"Only vault")
			var a=turn%5
			verify(game.open_safe(a).first and game.open_safe(a).is_empty() and d.coins==balance,"First jar persists")
			var win={}
			for k in range(1,7):
				win=game.open_safe((a+k)%12)
				if d.raid<0:break
			verify(win.money==game.visit_pay(game.LOOT[win.detail]) and game.open_safe(2).is_empty(),"Vault paid once")
		else:
			verify(game.mission("inspect") and game.open_safe(0).is_empty(),"Only inspection")
			verify(e.hint in e.shields and e.shields.size()==2,"One shield shown")
			var i=turn%5
			var before=d.npc.build[i]
			verify(game.select_target(i) and not game.select_target((i+1)%5),"Cannot reroll")
			var paid=game.inspect(i)
			verify(paid.kind==("repel" if i in e.shields else "inspect"),"Inspection outcome")
			verify(d.npc.build[i]==before-int(i not in e.shields) and d.npc.build.min()>=1,"NPC damage only on hit")
			verify(game.inspect(i).is_empty(),"No repeated strike")
		verify(old-d.npc.gold==d.coins-balance and d.npc.gold>0,"Displayed treasury pays the displayed coins")
	verify(versions.size()>15 and d.visits==128 and not game.dispatch(),"Randomized, exact tickets")
	d.guards=1
	d.income=now-3000
	d.banked=50
	d.visit=now-21601
	var previous=d.coins
	game.refresh()
	verify(d.guards==0 and d.notice.guarded and d.coins==previous+120 and game.income()==100,"Guard blocked offline loss")
	game.refresh()
	verify(d.coins==previous+120,"No double reward")
	game.acknowledge()
	d.visit=now-21601
	game.refresh()
	verify(not d.notice.guarded and d.notice.amount==20 and d.coins==previous+120 and game.income()==80,"Loss from pending balance only")
	game.acknowledge()
	d.pending=1
	d.slots[0]=4
	game.move(0,false)
	verify(d.guards==1,"Guard corner")
	d.guards=3
	game.gift()
	verify(d.guards==3,"Shield cap")
	d.stars=0
	verify(not game.evolve(1) and not game.accompany(2),"Locked companion")
	d.stars=80
	verify(not game.evolve(1) and not game.accompany(1),"Stars never bypass a locked spirit")
	game.unlock_country(0)
	for i in 4:
		while d.beasts[i]<3:
			var spent=game.price(i)
			var balance=d.stars
			verify(game.evolve(i) and d.stars==balance-spent and d.companion==i,"Spirit evolved")
		verify(game.price(i)>0 and game.talent(i)==3,"Legacy level three retained")
	d.passes=1
	game.dispatch()
	game.mission("inspect")
	verify(game.inspect(d.encounter.hint).money==153,"Black turtle visit bonus")
	game.accompany(0)
	d.slots=[1,1,1,0]
	d.foes=[11,12,13]
	d.pending=1
	var prior_energy=d.energy
	var payout=game.move(3,false)
	verify(d.energy==prior_energy+3,"Royal parade gives three throws")
	verify(d.royals==1 and d.parade==600 and payout.mult==5 and payout.coins==234,"Stack, white tiger, royal parade")
	game.acknowledge()
	game.accompany(2)
	d.pending=1
	payout=game.move(0,false)
	verify(d.parade==0 and d.royals==1 and payout.petals==35,"Vermilion bloom, no repeat parade")
	game.accompany(1)
	d.slots=[19,19,19,19]
	d.pending=2
	payout=game.move(0,false)
	verify(payout.awards[1].kind=="energy" and payout.awards[1].amount==3 and d.passes==1 and d.laps==4 and payout.petals==20,"Azure dragon, one pass per crossing")
	if not d.notice.is_empty():game.acknowledge()
	d.coins=99999999
	for c in 8:
		for i in 5:
			verify(not game.building(i).is_empty(),"Building name")
			while d.build[i]<5:
				if not game.buy(i):break
		verify(game.travel() and d.guards==3 and game.progress()==(25 if c==7 else 0),"City complete")
	verify(d.stage==7 and game.lvl()==7 and d.finished and not game.travel(),"Country completed once")
	print("Expedition checks ",checks," | failures ",bad)
	quit(int(bad>0))
