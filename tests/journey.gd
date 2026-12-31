extends SceneTree

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("run")

func run():
	var ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	assert(ui.game.login(ui.game.Account.guest()))
	var g=ui.game
	var d=g.data
	d.intro=g.Intro.DONE
	d.music=false
	d.sfx=false
	d.lang=0
	d.turned=8
	d.coins=11852
	d.pending=-1
	if d.country==10:assert(g.switch_country(1))
	assert(g.switch_country(10))
	for id in [1,5,6]:g.recruit(id)
	d.stage=2
	d.build=[1,2,1,1,1]
	d.flowers=13
	d.lots=[1,3,12]
	d.slots=[22,22,8,16]
	d.via=[1,1,-1,-1]
	d.foes=[3,12,18]
	d.banked=114
	g.save()
	ui.atlas()
	var current=g.lvl()
	ui.destination_tab(10,true)
	assert(d.slots==[22,22,8,16] and not ui.busy)
	# Enter the first completed Thai village from the live map.
	await ui.tap_point(182,ui.top+335)
	assert(ui.section=="town" and ui.visited_city==80 and ui.table.city==80)
	assert(ui.town_levels==[5,5,5,5,5] and ui.modal=="" and ui.income_label==null)
	assert(ui.lot_tags.size()==5)
	for i in 5:
		assert(ui.lot_tags[i].get_child(1).text=="5" and ui.table.buildings[i].visible)
	ui.upgrade(0)
	ui.collect_gold()
	assert(d.coins==11852 and d.banked==114 and g.lvl()==current and d.build==[1,2,1,1,1])
	ui.resize_dirty=true
	await ui.snap("completed-village")
	assert(ui.visited_city==80 and ui.table.city==80)
	await ui.tap_point(503,ui.list_y+46)
	assert(ui.section=="map")
	ui.preview(current+1)
	assert(ui.modal=="preview")
	ui.dismiss()
	ui.preview(current)
	assert(ui.visited_city==-1 and ui.town_levels==d.build and ui.table.city==current)
	ui.atlas()
	ui.preview(81)
	ui.back()
	assert(ui.section=="map")
	print("Revisit, return, locked village and active progress passed")
	await ui.destination_tab(8,true)
	assert(d.slots==[0,0,0,0] and d.via==[-1,-1,-1,-1])
	ui.board()
	await ui.snap("arrival-ubud")
	ui.atlas()
	ui.destination_tab(10,true)
	await create_timer(0.55).timeout
	await ui.snap("flight-thailand")
	assert(ui.busy and ui.root_ui.get_child(-1).find_children("*","Label",true,false).is_empty())
	while ui.busy:await process_frame
	assert(d.slots==[0,0,0,0] and d.via==[-1,-1,-1,-1])
	assert(g.lvl()==current and d.build==[1,2,1,1,1] and d.flowers==13 and d.lots==[1,3,12])
	ui.board()
	await ui.snap("arrival-thailand")
	assert(ui.table.active.size()==4 and not ui.table.royal.visible)
	for i in 4:
		assert(g.group(i)==[i])
		d.slots=[0,0,0,0]
		d.pending=1
		ui.board()
		await process_frame
		var point=ui.table.screen(ui.table.pieces[i].position+Vector3.UP*0.5)
		await ui.tap_point(point.x,point.y+ui.table_y)
		while ui.busy:await process_frame
		assert(d.slots[i]==1 and d.slots.count(0)==3)
	var restored=load("res://game/voyage.gd").new()
	restored.start()
	assert(restored.data.slots==[0,0,0,1] and restored.data.country==10)
	d.pending=0
	assert(g.choose_language(0,0) and g.choose_language(0,10))
	assert(d.pending==1 and not g.options(0).is_empty() and d.slots==[0,0,0,0])
	print("All four home buttons, country reset, saved move and Back Do passed")
	await ui.exit_game()

