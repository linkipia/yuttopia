extends SceneTree

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("check")

func check():
	var ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	var dims=DisplayServer.window_get_size()
	var stem="tour-"+str(dims.x)
	ui.d.sfx=false
	await create_timer(0.52).timeout
	assert(ui.section=="home")
	assert(ui.music.playing and ui.music.stream.resource_path==ui.TITLE_MUSIC and ui.music.stream.loop)
	assert(ui.game.choose_language(0,0))
	ui.home()
	await ui.snap(stem)
	await ui.tap_point(659,59)
	assert(ui.modal=="settings")
	ui.dismiss()
	await ui.tap_point(95,57)
	assert(ui.modal=="languages")
	await ui.tap_point(508,(ui.H-1080)/2+200)
	assert(ui.section=="home" and ui.d.lang==1 and ui.d.country==1)
	await ui.snap(stem+"-en")
	await ui.tap_point(357,ui.H-132)
	assert(ui.section=="board" and ui.d.lang==1 and ui.d.country==1)
	await ui.snap(stem+"-board")
	assert(ui.music.playing and ui.music.stream.resource_path==ui.SONGS[1])
	ui.top=67
	ui.foot=45
	ui.home()
	await ui.snap(stem+"-safe")
	await ui.tap_point(80,ui.top+38)
	assert(ui.modal=="languages")
	ui.dismiss()
	await ui.tap_point(356,ui.toss_control.position.y+74)
	assert(ui.section=="board")
	print("Title OK ",dims," safe inset, language, settings and PLAY")
	# The fixed-FPS test can finish before the audio thread has mixed the last fade.
	ui.d.music=false
	ui.start_music()
	for channel in ui.tracks:channel.stop()
	OS.delay_msec(320)
	await ui.exit_game()
