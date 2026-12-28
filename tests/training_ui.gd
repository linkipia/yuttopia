extends SceneTree

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("run")

func run():
	var ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	var g=ui.game
	var d=ui.d
	ui.game.demo=true
	d.intro=g.Intro.DONE
	d.music=false
	d.sfx=false
	g.choose_language(0,0)
	ui.play()
	await create_timer(0.8).timeout
	var mid=ui.H/2
	var shrine=ui.sanctuary
	await ui.tap_point(54,ui.meter_widget.position.y+46)
	assert(ui.modal=="guard")
	await ui.tap_point(351,mid+139)
	assert(ui.modal=="practice" and g.training.size()==3 and shrine.steps.size()==3)
	while not shrine.accepting:await process_frame
	assert(shrine.hint.text.ends_with("0 / 3"))
	await ui.tap_point(174+186*((g.training[0]+1)%3),mid+145)
	assert(g.training_ready() and not shrine.accepting)
	await ui.tap_point(360,mid+319)
	assert(ui.modal=="practice" and g.training.size()==3)
	ui.back()
	if ui.modal!="":ui.dismiss()
	d.stage=5
	ui.board()
	await create_timer(0.4).timeout
	await ui.tap_point(54,ui.meter_widget.position.y+46)
	assert(ui.modal=="guard" and g.training_length()==8)
	await ui.snap("haetae-eight")
	await ui.tap_point(351,mid+139)
	assert(ui.modal=="practice" and g.training.size()==8 and shrine.steps.size()==8)
	await ui.tap_point(174+186*g.training[0],mid+145)
	assert(g.trained==0)
	await create_timer(2.5).timeout
	await ui.snap("haetae-watch")
	for frame in 280:
		if shrine.accepting:break
		await process_frame
	print("Playback ready ",shrine.accepting," prompt ",shrine.hint.text," frame ",Engine.get_process_frames())
	assert(shrine.accepting)
	var sequence=g.training.duplicate()
	var stars=d.stars
	for n in 8:
		assert(shrine.hint.text.ends_with("%d / 8"%n))
		assert(shrine.steps.filter(func(x):return x.visible).size()==n and d.stars==stars)
		print("Tap ",n+1," at ",sequence[n]+1)
		if n==5:await ui.snap("haetae-play")
		await ui.tap_point(174+186*sequence[n],mid+145)
	assert(ui.modal=="guard" and d.guards==3 and d.stars==stars+2)
	await ui.tap_point(351,mid+139)
	assert(ui.modal=="guard" and not g.training_ready() and d.stars==stars+2)
	await ui.snap("haetae-reward")
	print("Training 3 and 8 UI, retry, interruption, playback lock, progress and single payout passed")
	ui.queue_free()
	await process_frame
	await process_frame
	quit()
