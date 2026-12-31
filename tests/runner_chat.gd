extends SceneTree

var ui

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("run")

func tap(i):
	var pt=ui.table.screen(ui.table.pieces[i].position+Vector3.UP*0.84)+Vector2(0,ui.table_y)
	await ui.tap_point(pt.x,pt.y)

func run():
	ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	assert(ui.game.login(ui.game.Account.guest()))
	var d=ui.d
	var g=ui.game
	d.lang=0
	d.intro=g.Intro.DONE
	d.music=false
	d.sfx=false
	d.slots=[4,21,11,16]
	d.via[1]=0
	d.energy=42
	d.turned=5
	d.nickname="Hori24"
	g.claim_starter()
	for id in [1,5,14]:g.recruit(id)
	g.save()
	ui.play()
	var tag="phone-" if ui.H>1500 and ui.H<1600 else "test-%d-"%int(ui.H)
	var chat=ui.chatter
	await create_timer(0.8).timeout
	print("Viewport ",DisplayServer.window_get_size()," logical height ",ui.H)
	for set_of_lines in chat.LINES:
		for pair in set_of_lines:
			for language in range(2,11):
				assert(g.Locale.translate(pair,language)!=pair[1])
	await ui.snap(tag+"board")
	var state=g.rng.state
	await tap(2)
	assert(chat.taps==1)
	for i in 4:
		await tap(i)
		assert(chat.taps==1 and chat.last==i and not is_instance_valid(chat.bubble))
		await tap(i)
		assert(chat.taps==2 and not is_instance_valid(chat.bubble))
		await tap(i)
		assert(chat.taps==0 and is_instance_valid(chat.bubble))
		assert(chat.bubble.position.x>=10 and chat.bubble.position.x+chat.bubble.size.x<=710)
		await ui.snap(tag+"chat-"+str(i))
	var prev=chat.previous[3]
	for n in 3:await tap(3)
	assert(prev!=chat.previous[3])
	await create_timer(2.8).timeout
	assert(not is_instance_valid(chat.bubble))
	for n in 3:await tap(1)
	assert(is_instance_valid(chat.bubble))
	assert(g.rng.state==state and d.energy==42 and d.turned==5 and d.pending==-1)
	ui.settings()
	assert(not is_instance_valid(chat.bubble))
	ui.dismiss()
	for n in 3:await tap(0)
	assert(is_instance_valid(chat.bubble))
	d.turned=0
	ui.roll()
	assert(not is_instance_valid(chat.bubble))
	while ui.busy:await process_frame
	assert(d.pending==3)
	await tap(0)
	while ui.busy:await process_frame
	assert(d.slots[0]==7 and chat.taps==0 and d.pending==-1)
	print("All runners, chatter, repeat prevention, localization, no rewards or RNG changes, dismissal and one-tap move passed")
	ui.queue_free()
	await process_frame
	await process_frame
	quit()
