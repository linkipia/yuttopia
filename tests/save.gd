extends SceneTree
const Session=preload("res://game/voyage.gd")
func _initialize():
	# Only run against an isolated test slot. Never write a real player's game.
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		printerr("Choose a separate test APPDATA directory.")
		quit(2)
		return
	var game=Session.new()
	game.start()
	assert(game.login(Session.Account.guest()))
	assert(game.data.lang==1 and game.data.country==1 and game.lvl()==8)
	assert(game.data.companion==4 and game.data.beasts[4]==1 and game.data.beasts.count(0)==14)
	game.toss()
	var reload=Session.new()
	reload.start()
	assert(reload.data.pending==3 and reload.data.energy==11 and reload.data.lang==1)
	assert(reload.data.starter_country==1 and reload.data.companion==4 and reload.data.beasts[0]==0)
	assert(not reload.toss())
	reload.move(0,false)
	var catch_state=Session.new()
	catch_state.start()
	assert(catch_state.data.raid==0 and not catch_state.toss())
	catch_state.data.rotation=["vault"]
	catch_state.mission("raid")
	catch_state.open_safe(2)
	var visit=Session.new()
	visit.start()
	assert(visit.data.encounter==catch_state.data.encounter and visit.open_safe(2).is_empty())
	var loot={}
	for k in range(3,9):
		loot=visit.open_safe(k)
		if visit.data.raid<0:break
	assert(loot.money>0)
	catch_state=visit
	catch_state.data.foes=[2,8,18]
	catch_state.data.pending=3
	catch_state.move(0,false)
	var cards=catch_state.data.puzzle
	assert(cards.size()==6)
	catch_state.pair(0,cards.rfind(cards[0]))
	var restored=Session.new()
	restored.start()
	assert(restored.data.puzzle==cards and restored.data.tries==4 and restored.data.found.size()==2)
	assert(restored.data.lots==[3,6] and restored.data.slots[0]==6 and restored.data.log.size()==1)
	assert(not restored.toss())
	var old={"slots":[7,11,13,15],"build":[3,1,4,1,5],"coins":5410,"raid":2,"stage":4,"lang":0,"revenge":[2]}
	var f=FileAccess.open(game.slot,FileAccess.WRITE)
	f.store_var(old)
	f.close()
	var legacy=Session.new()
	legacy.start()
	assert(legacy.data.raid==2 and legacy.data.encounter.bonus and legacy.data.coins==5410)
	assert(legacy.data.build==old.build and legacy.data.stage==4 and legacy.data.slots==[7,0,0,0])
	assert(legacy.data.team==[0] and legacy.data.spirit_ticket)
	assert(legacy.mission("inspect"))
	var saved=Session.new()
	saved.start()
	assert(saved.data.encounter==legacy.data.encounter)
	assert(saved.select_target(saved.data.encounter.hint))
	var pending=Session.new()
	pending.start()
	assert(pending.data.encounter==saved.data.encounter)
	saved=pending
	var block=saved.inspect(saved.data.encounter.hint)
	assert(block.money==120*5*2 and saved.inspect(1).is_empty())
	assert(not saved.evolve(1))
	var vendor=preload("res://game/market.gd").new(saved)
	assert(vendor.confirm(vendor.offer("spirit",1)))
	saved.data.stars=5
	assert(saved.evolve(1))
	saved.retaliate(int(Time.get_unix_time_from_system()))
	saved.save()
	var guardian=Session.new()
	guardian.start()
	assert(guardian.data.guards==1 and guardian.data.notice.guarded and guardian.data.companion==1)
	guardian.acknowledge()
	guardian.unlock_country(0)
	guardian.data.slots=[1,1,1,0]
	guardian.data.pending=1
	guardian.move(3,false)
	var royal=Session.new()
	royal.start()
	assert(royal.data.parade==3750 and royal.data.royals==1 and not royal.toss())
	var total=royal.data.coins
	royal.acknowledge()
	royal.acknowledge()
	assert(total==royal.data.coins)
	# Simulate a pre-store v0.2 save with pending free throw and overflow.
	var v2={"slots":[0,4,11,16],"energy":82,"free":1,"beasts":[2,0,0,0],"lang":0}
	f=FileAccess.open(game.slot,FileAccess.WRITE)
	f.store_var(v2)
	f.close()
	var previous=Session.new()
	previous.start()
	assert(previous.data.energy==82 and previous.data.rate==1 and previous.data.free==1)
	var shop=preload("res://game/market.gd").new(previous)
	assert(shop.confirm(shop.offer("charge",1)))
	assert(shop.confirm(shop.offer("skin",1)))
	assert(shop.confirm(shop.offer("pass",0)))
	previous.data.tour_points=300
	previous.data.claimed_tiers=range(10)
	previous.data.reserve=5
	previous.data.strategy=2
	previous.data.free=0
	assert(previous.set_rate(10) and previous.toss(5))
	var reloaded=Session.new()
	reloaded.start()
	var details=reloaded.data
	assert(details.worn[1] and details.companion==1 and details.gold_pass)
	assert(details.energy==172 and details.turn_rate==10 and details.pending==3)
	assert(details.strategy==2 and details.reserve==5 and reloaded.move(0,false).coins==520)
	shop=preload("res://game/market.gd").new(reloaded)
	assert(details.tour_points==310 and details.claimed_tiers==range(10))
	assert(shop.claim_all()=={"stars":32,"passes":17,"energy":94})
	assert(details.claimed_tiers.size()==30 and shop.claim_all().is_empty())
	# Old selections and free throws in a different country must also respect 10x.
	var high=Session.new()
	high.start(true)
	high.demo=false
	assert(high.login(Session.Account.guest()))
	high.data.intro=Session.Intro.DONE
	high.data.rate=50
	high.data.turn_rate=20
	high.data.energy=37
	high.data.free=1
	high.data.foes=[8,10,14] # Keep the restored move independent of the capture cooldown.
	assert(high.switch_country(1))
	high.data.turn_rate=50
	high.data.raid=0
	high.begin_visit()
	high.save()
	var capped=Session.new()
	capped.start()
	assert(capped.data.rate==10 and capped.data.turn_rate==10 and capped.data.encounter.rate==10)
	assert(capped.data.energy==37 and capped.data.journeys[0].turn_rate==10)
	capped.data.raid=-1
	capped.data.encounter={}
	assert(capped.switch_country(0) and capped.toss() and capped.data.turn_rate==10 and capped.data.energy==37)
	assert(capped.move(0,false).coins==480)
	print("Resume OK: v0.1 to v0.4, active events, clothing, store, reserve and capped rates")
	quit()

