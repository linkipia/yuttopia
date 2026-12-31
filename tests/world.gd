extends SceneTree
const Catalog=preload("res://game/mesh_catalog.gd")
const Game=preload("res://game/voyage.gd")
const Locale=preload("res://game/locale.gd")
const Region=preload("res://game/regions.gd")

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("check_world")

func check_world():
	var langs=[0,1,2,3,4,1,5,6,7,8,9,10]
	var g=Game.new()
	g.start(true)
	var d=g.data
	assert(Locale.defaults("en-GB")==[1,5] and Locale.defaults("zh_Hans_CN")==[3,3])
	assert(Locale.defaults("pt-BR")==[6,7] and Locale.defaults("fr_US")==[4,1])
	assert(Locale.defaults("tl_PH")==[10,11] and Locale.defaults("in_ID")==[7,8])
	assert(Locale.defaults("es")==[8,9] and Locale.defaults("de_AT")==[5,6])
	assert(Locale.defaults("zz_ZZ")==[1,0])
	for text in Locale.Words.PACK:
		var choices=Locale.Words.PACK[text]
		assert(choices.size()==9)
		for s in choices:
			assert(s.length()>0 and s.count("%d")==text.count("%d") and s.count("%s")==text.count("%s"))
	d.flowers=9
	assert(g.toss())
	assert(not g.switch_country(2))
	assert(g.choose_language(2,2) and d.pending==-1 and d.flowers==0)
	assert(g.choose_language(0,0) and d.pending==3 and d.flowers==9)
	d.pending=-1
	d.coins=50000000
	var unique={}
	for country in 12:
		assert(g.choose_language(langs[country],country))
		var prior=0
		for k in 8:
			var id=country*8+k
			assert(g.lvl()==id and not d.finished and g.completed_count(country)==k)
			var cost=g.city_cost(k)
			d.flowers=g.flower_goal()-1
			assert(g.flower_gift()==0)
			d.flowers+=g.flower_goal()+3
			var energy=d.energy
			var gifts=d.gifts
			var coins=d.coins
			assert(g.chests_ready()==2 and g.flower_gift()==2*g.flower_reward())
			assert(d.flowers==2 and g.chests_ready()==0 and g.flower_gift()==0)
			assert(d.coins==coins+2*g.flower_reward())
			assert(d.energy==energy+2 and d.gifts==gifts+2)
			d.flowers+=g.flower_goal()
			assert(cost>prior)
			prior=cost
			var before=d.coins
			for piece in ["park","town"]:
				assert(ResourceLoader.exists(Catalog.path(piece+str(id))))
			for b in 5:
				var key=Region.TYPES[id][b]
				assert(ResourceLoader.exists(Catalog.path("place_"+key)))
				unique[key]=true
				assert(g.building(b).length()>0)
				while d.build[b]<5:assert(g.buy(b))
			assert(before-d.coins==cost and g.completed_count(country)==k+1)
			assert(g.travel() and d.flowers==2)
		assert(d.finished and not g.travel() and d.stage==7)
	for c in 12:
		assert(g.switch_country(c) and d.finished and g.progress()==25)
	print("Routes passed: 96 cities, ",unique.size()," model keys, all prices, save states and 12 finishes.")
	var ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	assert(ui.game.login(ui.game.Account.guest()))
	g=ui.game
	d=g.data
	assert(g.choose_language(0,0))
	d.music=true
	d.intro=Game.Intro.DONE
	g.save()
	ui.start_music()
	ui.play()
	await create_timer(0.8).timeout
	assert(ui.music.stream.loop and ui.music.stream.resource_path==ui.SONGS[0] and ui.music.playing)
	await ui.tap_point(656,62)
	assert(ui.modal=="settings")
	assert(ui.pop.find_child("GoogleLogin",true,false)!=null)
	await ui.snap("settings-guest-ko")
	await ui.tap_point(360,ui.H/2+251)
	assert(ui.modal=="settings" and not ui.google_login.active and g.account.provider=="guest")
	await ui.tap_point(487,ui.H/2-322)
	assert(ui.modal=="languages")
	await ui.tap_point(508,ui.H/2-83)
	assert(ui.section=="home" and d.country==5 and d.lang==1)
	await create_timer(1.8).timeout
	assert(ui.section=="board" and d.country==5 and d.lang==1)
	assert(ui.music.stream.loop and ui.music.stream.resource_path==ui.SONGS[5] and ui.music.playing)
	ui.atlas()
	ui.destination_tab(2)
	ui.destination_tab(8)
	ui.destination_tab(10)
	await create_timer(0.91).timeout
	assert(ui.music.stream.loop and ui.music.stream.resource_path==ui.SONGS[10] and ui.music.playing)
	ui.open_countries()
	await create_timer(0.25).timeout
	for card in ui.country_menu.get_children():
		if card.get_meta("country",-1)==0:
			await ui.tap_point(22+card.position.x+90,ui.top+236+card.position.y+80)
			break
	assert(ui.busy and d.country==0 and ui.music.volume_db < -12.5)
	ui.destination_tab(6,true)
	ui.back()
	assert(d.country==0 and ui.section=="map")
	while ui.busy:await process_frame
	await create_timer(0.15).timeout
	assert(ui.music.playing and ui.music.stream.resource_path==ui.SONGS[0])
	assert(ui.root_ui.get_child_count()==3 and is_equal_approx(ui.music.volume_db,-12.5))
	ui.destination_tab(0,true)
	assert(not ui.busy)
	d.music=false
	d.sfx=false
	d.fast=true
	ui.start_music()
	var before_mute=ui._last_sfx
	await ui.destination_tab(4,true)
	assert(d.country==4 and ui._last_sfx==before_mute and not ui.busy)
	assert(not ui.music.playing and ui.music.stream==null)
	d.coins=3000
	for c in 12:
		assert(load(ui.SONGS[c]).get_length()>30.0)
		assert(ui.icons[ui.VILLAGE_ICON[c]]!=null)
		assert(g.choose_language(langs[c],c))
		assert(g.buy(0))
		ui.atlas()
		await process_frame
		ui.board()
		await process_frame
		ui.settings()
		await process_frame
		ui.dismiss()
		ui.market.show_store()
		await process_frame
		ui.village()
		await process_frame
	var reload=Game.new()
	reload.start()
	assert(reload.data.lang==10 and reload.data.country==11 and not reload.data.music)
	for c in 11:assert(reload.switch_country(c) and reload.data.build[0]==1)
	print("Language and profile passed: settings, UK re-entry, 12 countries, rapid music switch, mute, saves.")
	await create_timer(1.1).timeout
	ui.music.stop()
	for channel in ui.tracks:channel.stop()
	OS.delay_msec(320)
	ui.exit_game()
