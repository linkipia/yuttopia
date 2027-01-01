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
	assert(not ui.game.signed_in() and ui.world.has_node("GoogleLogin") and ui.world.has_node("GuestLogin"))
	ui.play()
	assert(ui.section=="home" and not ui.game.save())
	ProjectSettings.set_setting("login/google/desktop_client_id","")
	await ui.tap_point(360,ui.H-232)
	assert(not ui.game.signed_in() and ui.modal=="" and not ui.google_login.active)
	assert(not FileAccess.file_exists(ui.game.Account.SESSION))
	await create_timer(1.35).timeout
	assert(ui.music.playing and ui.music.stream.resource_path==ui.TITLE_MUSIC and ui.music.stream.loop)
	var readings=["","YUT","ユッ","优特","YOUTE","JUT","IUT","YUT","YUT","ยุต","YUT"]
	assert(readings.size()==ui.Locale.CODES.size())
	for lang in readings.size():
		ui.d.lang=lang
		ui.home()
		var reading=ui.world.get_node_or_null("YutReading")
		if lang==0:
			assert(reading==null)
			continue
		assert(reading.text==readings[lang])
		var font=reading.get_theme_font("font")
		for ch in reading.text:assert(font.has_char(ch.unicode_at(0)))
		assert(font.get_string_size(reading.text,HORIZONTAL_ALIGNMENT_LEFT,-1,reading.get_theme_font_size("font_size")).x<=reading.size.x)
		if lang in [2,3,4,5,6,9]:await ui.snap("title-"+ui.Locale.CODES[lang])
	print("Title pronunciation and font coverage passed for all 11 languages")
	assert(ui.game.choose_language(0,0))
	ui.home()
	await ui.snap(stem)
	await ui.snap("login-ko")
	await ui.tap_point(95,57)
	assert(ui.modal=="")
	await ui.tap_point(659,59)
	assert(ui.modal=="settings")
	assert(ui.pop.find_child("GoogleLogin",true,false)==null)
	await ui.tap_point(487,ui.H/2-269)
	assert(ui.modal=="languages")
	await ui.tap_point(508,(ui.H-1080)/2+200)
	assert(ui.section=="home" and ui.d.lang==1 and ui.d.country==1)
	assert(ui.world.get_node("YutReading").text=="YUT")
	await ui.snap(stem+"-en")
	await ui.snap("login-en")
	await ui.tap_point(357,ui.H-132)
	assert(ui.section=="board" and ui.d.lang==1 and ui.d.country==1)
	assert(ui.game.account.provider=="guest" and ui.modal=="intro")
	var restored=preload("res://game/voyage.gd").new()
	restored.start()
	assert(restored.signed_in() and restored.account==ui.game.account)
	await ui.snap(stem+"-board")
	assert(ui.music.playing and ui.music.stream.resource_path==ui.SONGS[1])
	ui.top=67
	ui.foot=45
	ui.home()
	assert(not ui.world.has_node("GuestLogin") and ui.toss_control==null)
	var prompt=ui.world.get_node("TitlePrompt")
	assert(prompt is Label and prompt.text=="PRESS ANY KEY")
	assert(prompt.position.y+prompt.size.y<=ui.H-ui.foot)
	await ui.snap(stem+"-safe")
	ui.settings()
	assert(ui.pop.find_child("GoogleLogin",true,false)!=null)
	await ui.snap("settings-guest-en")
	ui.dismiss()
	var guest=ui.game.account
	ui.game.account=ui.game.Account.google("test-account")
	ui.settings()
	assert(ui.pop.find_child("GoogleLogin",true,false)==null)
	ui.dismiss()
	ui.game.account=guest
	await ui.tap_point(659,ui.top+38)
	assert(ui.modal=="settings")
	await ui.tap_point(487,ui.H/2-322)
	assert(ui.modal=="languages")
	ui.dismiss()
	await ui.tap_point(356,prompt.position.y+48)
	assert(ui.section=="board")
	ui.home()
	await ui.tap_point(80,ui.top+38)
	assert(ui.section=="board")
	ui.home()
	var key=InputEventKey.new()
	key.keycode=KEY_SPACE
	key.pressed=true
	ui.settings()
	ui.get_viewport().push_input(key,true)
	assert(ui.section=="home" and ui.modal=="settings")
	ui.dismiss()
	var before=ui.d.energy
	ui.get_viewport().push_input(key,true)
	assert(ui.section=="board" and ui.d.energy==before)
	print("Full-screen tap, text tap, keyboard and settings input separation passed")
	print("Title OK ",dims," safe inset, language, settings and PLAY")
	# The fixed-FPS test can finish before the audio thread has mixed the last fade.
	ui.d.music=false
	ui.start_music()
	for channel in ui.tracks:channel.stop()
	OS.delay_msec(320)
	await ui.exit_game()
