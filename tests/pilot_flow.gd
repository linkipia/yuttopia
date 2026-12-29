extends SceneTree
var ui
var g
var d
var ai

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("test")

func test():
	ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	g=ui.game
	g.demo=true
	g.rng.seed=217
	d=g.data
	d.intro=g.Intro.DONE
	d.fast=true
	ai=ui.pilot
	ui.play()
	ai.configure()
	ai.start()
	await ui.tap_point(560,ui.tab_top+64)
	assert(not ai.active)
	while ui.busy:await process_frame
	var previous=d.turned
	await create_timer(1.6).timeout
	assert(not ai.active and previous==d.turned)
	print("Stop button passed")
	for mode in 4:
		if mode>0:g.recruit([4,7,9,5][mode])
		d.slots=[0,0,0,0]
		for seat in d.team.size():d.slots[seat]=[0,4,11,16][seat]
		d.via=[-1,-1,-1,-1]
		d.foes=[3,8,18]
		d.turned=0
		d.tags=0
		d.quiet=0
		d.rotation=[["drum","wheel","hammer","vault"][mode]]
		d.free=0
		d.energy=22
		d.pending=-1
		d.guards=2
		d.notice={}
		d.puzzle=[]
		d.raid=-1
		d.encounter={}
		d.parade=0
		g.set_rate(3)
		ui.play()
		ai.configure()
		ai.select(mode)
		ai.preset(7)
		ai.start()
		var limit=0
		var saw_inspection=false
		var saw_raid=false
		while ai.active and limit<2400:
			assert(d.energy>=7)
			assert(ui.modal not in ["checkout","energy","ads","receipt"])
			if d.encounter.get("mode","")=="inspect":saw_inspection=true
			if d.encounter.get("mode","")=="raid":saw_raid=true
			limit+=1
			await process_frame
		print("AI ",mode," turns ",ai.turns," energy ",d.energy," visited ",saw_inspection or saw_raid)
		assert(not ai.active and ui.modal=="summary" and d.pending==-1)
		assert(d.energy>=7 and d.energy<10)
		assert((mode!=3 or saw_inspection) and (mode!=0 or saw_raid))
		ui.dismiss()
	# Force a visible memory pair puzzle, leaving the reserve untouched after it.
	d.slots=[3,4,11,16]
	d.turned=0
	d.energy=10
	d.pending=-1
	d.free=0
	d.foes=[8,7,13]
	d.via=[-1,-1,-1,-1]
	ui.play()
	ai.configure()
	ai.select(0)
	ai.preset(7)
	ai.start()
	var seen=false
	while ai.active:
		if ui.modal=="puzzle":seen=true
		await process_frame
	assert(seen and d.puzzle.is_empty() and not ui.puzzle_lock and d.energy==7)
	print("AI memory puzzle passed")
	# A fixed-FPS headless run advances faster than the audio driver.
	ui.music.stop()
	for channel in ui.tracks:channel.stop()
	OS.delay_msec(320)
	ui.exit_game()
