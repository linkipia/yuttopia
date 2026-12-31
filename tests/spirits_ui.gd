extends SceneTree

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("run")

func swipe(ui,grid,amount):
	for k in 13:
		var pos=grid.get_global_transform_with_canvas()*Vector2(277,grid.size.y-72-amount*k/12.0)
		var event
		if k==0 or k==12:
			event=InputEventMouseButton.new()
			event.button_index=MOUSE_BUTTON_LEFT
			event.pressed=k==0
		else:
			event=InputEventMouseMotion.new()
			event.relative=Vector2(0,-amount/12.0)
		event.position=pos
		event.global_position=pos
		event.button_mask=0 if k==12 else MOUSE_BUTTON_MASK_LEFT
		ui.get_viewport().push_input(event,true)
		await process_frame
	await create_timer(0.75).timeout

func touch_swipe(ui,grid):
	for j in 13:
		var input
		if j==0 or j==12:
			input=InputEventScreenTouch.new()
			input.pressed=j==0
		else:
			input=InputEventScreenDrag.new()
			input.relative=Vector2(0,42)
		input.position=grid.get_global_transform_with_canvas()*Vector2(264,62+j*42)
		ui.get_viewport().push_input(input,true)
		await process_frame
	await create_timer(0.65).timeout

func run():
	var ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	ui.game.demo=true
	ui.d.intro=ui.game.Intro.DONE
	ui.d.music=false
	ui.d.sfx=false
	ui.start_music()
	ui.game.choose_language(0,0)
	ui.home()
	await create_timer(0.5).timeout
	ui.play()
	await create_timer(2.1).timeout
	var d=ui.d
	var mid=ui.H/2
	d.stars=300
	d.blocked=2
	await ui.tap_point(54,ui.meter_widget.position.y+46)
	assert(ui.modal=="guard")
	await ui.snap("spirits-guard")
	await ui.tap_point(351,mid+139)
	assert(ui.modal=="practice")
	await ui.snap("spirits-training")
	while not ui.sanctuary.accepting:await process_frame
	var steps=ui.game.training.duplicate()
	await ui.tap_point(174+186*((steps[0]+1)%3),mid+145)
	assert(ui.game.training_ready() and not ui.sanctuary.accepting)
	await ui.tap_point(360,mid+319)
	while not ui.sanctuary.accepting:await process_frame
	for k in ui.game.training.duplicate():await ui.tap_point(174+186*k,mid+145)
	assert(d.guards==3 and d.stars==302 and ui.modal=="guard")
	ui.dismiss()
	await create_timer(0.4).timeout
	await ui.tap_point(73,ui.tab_top-130)
	assert(ui.modal=="history","After visit tap: "+ui.modal)
	ui.dismiss()
	await ui.tap_point(64,65)
	assert(ui.modal=="collection")
	await ui.snap("spirits-gallery")
	var grid=ui.sanctuary.grid
	await swipe(ui,grid,520)
	assert(ui.modal=="collection" and is_equal_approx(grid.offset,grid.limit))
	var old=grid.offset
	await ui.snap("spirits-gallery2")
	await touch_swipe(ui,grid)
	assert(ui.modal=="collection" and grid.offset==0)
	await swipe(ui,grid,520)
	assert(is_equal_approx(grid.offset,old))
	var target=grid.position.y+(ui.H-grid.get_parent().size.y)*0.5+3*228+107-old
	await ui.tap_point(359,target)
	assert(ui.modal=="spirit")
	await ui.tap_point(359,mid+424)
	assert(ui.modal=="collection" and is_equal_approx(ui.sanctuary.grid.offset,old))
	await ui.tap_point(359,target)
	assert(ui.modal=="spirit")
	await ui.snap("spirits-locked")
	# The former map area opens checkout without changing countries.
	await ui.tap_point(200,mid+312)
	assert(ui.modal=="checkout")
	await ui.snap("spirits-checkout")
	ui.back()
	assert(ui.modal=="spirit" and d.beasts[10]==0)
	await create_timer(0.4).timeout
	await ui.tap_point(360,mid+312)
	await ui.tap_point(471,mid+302)
	assert(ui.modal=="receipt" and d.companion==10 and d.beasts[10]==1)
	await ui.tap_point(360,mid+248)
	assert(ui.modal=="spirit")
	await ui.snap("spirits-first")
	await ui.tap_point(213,mid+305)
	print("After level tap ",ui.modal," ",d.beasts[10]," stars ",d.stars," cost ",ui.game.price(10))
	await ui.snap("spirits-level-check")
	assert(d.beasts[10]==2 and d.stars==297)
	await ui.snap("spirits-evolve")
	for level in range(2,10):assert(ui.game.evolve(10))
	ui.spirit(10)
	await ui.snap("spirits-max")
	ui.market.show_store(1)
	await ui.snap("spirits-shop")
	await ui.tap_point(360,ui.market.area.position.y+48)
	assert(ui.modal=="collection")
	ui.dismiss()
	assert(ui.game.switch_country(9))
	d.stage=7
	d.build=[5,5,5,5,4]
	d.coins=1000000
	assert(ui.game.buy(4))
	ui.travel()
	assert(ui.modal=="homecoming" and d.beasts[12]==1)
	await create_timer(1.8).timeout
	await ui.snap("spirits-tour")
	ui.dismiss()
	ui.game.choose_language(5,6)
	ui.board()
	ui.sanctuary.collection(0)
	await ui.snap("spirits-de")
	ui.d.lang=9
	ui.spirit(11)
	await ui.snap("spirits-th")
	ui.d.lang=1
	ui.sanctuary.guard()
	await ui.snap("spirits-en")
	ui.music.stop()
	for channel in ui.tracks:channel.stop()
	await create_timer(0.32).timeout
	ui.queue_free()
	await process_frame
	await process_frame
	print("Spirits UI checks passed")
	quit()
