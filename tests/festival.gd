extends SceneTree

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("test")

func test():
	var ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	assert(ui.game.login(ui.game.Account.guest()))
	var g=ui.game
	var d=g.data
	d.passes=60
	d.fast=true
	g.rng.seed=147
	var modes={}
	var last=""
	ui.play()
	for i in 40:
		var before=d.coins
		assert(g.dispatch())
		assert(g.mission("raid"))
		var mode=d.encounter.round
		if i%4==0:modes.clear()
		assert(not modes.has(mode) and last!=mode)
		last=mode
		modes[mode]=true
		var reload=load("res://game/voyage.gd").new()
		reload.start()
		assert(reload.data.encounter==d.encounter and reload.data.rotation==d.rotation)
		if i<8:
			ui.raid()
			await create_timer(0.31).timeout
			while ui.busy:await process_frame
			match mode:
				"vault":
					for j in 7:
						await ui.pick_safe(j)
						if d.raid<0:break
				"wheel":await ui.festival.spin()
				"drum":
					var beats=d.encounter.beats.duplicate()
					await ui.festival.tap(beats[0])
					var resume=load("res://game/voyage.gd").new()
					resume.start()
					assert(resume.data.encounter.taps==[beats[0]])
					await ui.festival.listen()
					await ui.festival.tap(beats[1])
					await ui.festival.tap(beats[2])
					assert(d.coins-before==g.visit_pay(1000))
				"hammer":await ui.festival.strike()
			assert(ui.modal=="reward")
			ui.play()
		else:
			match mode:
				"vault":
					for k in 7:g.open_safe(k)
				"wheel":g.spin_wheel()
				"drum":
					for k in 3:g.tap_drum(k)
				"hammer":
					assert(g.strike(-1).is_empty())
					g.strike(d.encounter.center)
					assert(d.coins-before==g.visit_pay(1000))
		assert(d.raid==-1 and d.coins-before in [144,336,800] and g.spin_wheel().is_empty() and g.strike(0.5).is_empty() and g.tap_drum(0).is_empty())
	assert(d.passes==20 and d.visits==40)
	print("40 visits, 10 shuffled sets, UI play, resume, no repeat, payout once OK")
	var auto_count=0
	var last_turn=-9
	g.demo=true
	d.tags=1
	d.quiet=0
	for turn in 1000:
		d.slots=[0,4,11,16]
		d.via=[-1,-1,-1,-1]
		d.foes=[3,8,18]
		d.pending=3
		d.notice={}
		var stars=d.stars
		var bonus=d.free
		var move=g.move(0,false)
		assert(move.rival==0 and d.free==bonus+1)
		if d.raid!=-1:
			assert(turn-last_turn>g.QUIET_MOVES)
			last_turn=turn
			auto_count+=1
			g.mission("inspect")
			g.inspect(0)
		assert(d.stars==stars+1)
	print("Auto visits per 1000 consecutive catches: ",auto_count)
	assert(auto_count>=80 and auto_count<=143)
	ui.music.stop()
	for channel in ui.tracks:channel.stop()
	OS.delay_msec(320)
	ui.exit_game()
