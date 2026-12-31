extends SceneTree
const Game=preload("res://game/voyage.gd")

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("run")

func restored():
	var state=Game.new()
	state.start()
	return state

func check_targets():
	var game=Game.new()
	game.start(true)
	var d=game.data
	assert(not game.find_rival())
	d.energy=20
	d.beasts[3]=10
	d.companion=3
	d.team=[3]
	d.stage=7
	d.revenge=[0]
	assert(game.set_rate(10) and game.toss())
	game.move(0,false)
	assert(d.raid==0 and d.encounter.bonus and d.encounter.rate==10)
	var cities={}
	var spirits={}
	for n in 2000:
		var old=d.npc
		assert(game.find_rival() and old.nick!=d.npc.nick and old.city!=d.npc.city and old.spirit!=d.npc.spirit)
		assert(d.raid==0 and d.passes==1 and d.energy==10 and d.free==1 and d.visits==1)
		assert(d.encounter.rate==10 and d.encounter.bonus and d.quiet==Game.QUIET_MOVES)
		assert(d.encounter.shields.size()==2 and d.encounter.hint in d.encounter.shields)
		assert(d.npc.build.size()==5 and d.npc.build.min()>=2 and d.npc.build.max()<=5)
		assert(game.rival_hours()>=1 and game.rival_hours()<=48)
		for i in 5:assert(d.npc.gold>=game.payout(game.attack_value(i,3)))
		cities[d.npc.city]=1
		spirits[d.npc.spirit]=1
	assert(cities.size()==96 and spirits.size()==15)
	for lang in Game.Locale.CODES.size():
		d.lang=lang
		assert(d.npc.nick in game.rival_title())
	assert(game.mission("inspect") and not game.find_rival())
	var target=0
	while target in d.encounter.shields:target+=1
	var old=d.npc.duplicate(true)
	var wallet=d.coins
	assert(game.select_target(target) and not game.find_rival())
	var award=game.inspect(target)
	assert(award.money==d.coins-wallet and award.money==old.gold-d.npc.gold)
	assert(d.npc.build[target]==old.build[target]-1 and not game.find_rival())
	assert(d.log[0].slice(3)==[old.nick,old.city,old.spirit])
	print("2000 searches: 96 cities, 15 spirits, 11 languages, capped and paid bonuses checked")

func run():
	check_targets()
	var ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	assert(ui.game.login(ui.game.Account.guest()))
	var g=ui.game
	var d=ui.d
	d.lang=0
	d.intro=Game.Intro.DONE
	d.music=false
	d.sfx=false
	d.passes=4
	g.save()
	ui.play()
	g.rng.seed=2026
	await create_timer(0.45).timeout
	ui.history()
	await create_timer(0.4).timeout
	await ui.tap_point(360,ui.H/2+14)
	assert(ui.modal=="raid" and d.passes==3)
	await ui.snap("visit-random")
	# Fixed example from the design brief, local to this test.
	d.npc={"nick":"player24","city":1,"spirit":4,"build":[3,4,4,3,5],"gold":2499,"last_seen":int(Time.get_unix_time_from_system())-64800}
	g.save()
	ui.raid()
	assert(g.rival_title()=="player24 님의 부산항")
	await ui.snap("visit-busan")
	var old=d.npc
	var mid=ui.H/2
	await ui.tap_point(358,mid+63)
	assert(ui.busy and d.npc.nick!=old.nick and d.npc.city!=old.city)
	var chosen=d.npc.duplicate(true)
	ui.visit.search()
	ui.mission(0)
	ui.back()
	assert(d.npc==chosen and d.encounter.mode=="" and ui.busy)
	var saved=restored()
	assert(saved.data.npc==chosen and saved.data.encounter==d.encounter)
	await ui.snap("visit-searching")
	await create_timer(0.49).timeout
	await ui.snap("visit-reels")
	while ui.busy:await process_frame
	assert(d.npc==chosen and d.passes==3 and d.visits==1)
	await ui.snap("visit-picked")
	d.rotation=["vault"]
	await ui.tap_point(210,mid+315)
	assert(ui.busy and ui.root_ui.has_node("RaidDive"))
	ui.mission(1)
	ui.back()
	assert(restored().data.encounter==d.encounter and d.passes==3)
	while ui.busy:await process_frame
	assert(g.in_round("vault") and not g.find_rival())
	await ui.snap("visit-vault")
	var balance=d.coins
	for i in 7:
		if d.raid<0:break
		await ui.pick_safe(i)
	assert(ui.modal=="reward" and d.raid==-1 and d.npc.gold==chosen.gold-(d.coins-balance))
	await ui.snap("visit-paid")
	ui.play()
	ui.history()
	await ui.snap("visit-history")
	ui.dispatch()
	d.fast=true
	await ui.visit.search()
	assert(d.passes==2 and d.visits==2)
	var rival=d.npc.duplicate(true)
	await ui.tap_point(510,mid+310)
	while ui.busy:await process_frame
	assert(d.encounter.mode=="inspect" and not g.find_rival() and ui.inspect_view.city==rival.city)
	await ui.snap("visit-inspect")
	var site=0
	while site in d.encounter.shields:site+=1
	ui.choose_target(site)
	assert(d.encounter.target==site and restored().data.npc==rival)
	await ui.snap("visit-building")
	await ui.spin()
	assert(ui.modal=="reward" and d.npc.build[site]==rival.build[site]-1)
	await ui.snap("visit-damage")
	ui.play()
	d.lang=1
	ui.dispatch()
	await ui.snap("visit-english")
	for lang in [2,3,4,5,6,7,8,9,10]:
		d.lang=lang
		ui.raid()
		await process_frame
		await ui.visit.search()
		if lang in [5,9]:await ui.snap("visit-lang"+str(lang))
		assert(d.passes==1 and d.visits==3)
	print("Reroll lock, restore, original pass, both missions and settlement passed")
	ui.queue_free()
	await process_frame
	await process_frame
	quit()
