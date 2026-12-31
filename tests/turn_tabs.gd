extends SceneTree

var ui
var d

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("run")

func check_tabs(blocked):
	assert(ui.tab_buttons.size()==5)
	for button in ui.tab_buttons:
		assert(button.disabled==blocked)
		assert((button.get_parent().modulate.a<1.0)==blocked)
	if blocked:
		for alert in ui.tab_alerts.values():assert(not alert.visible)

func run():
	ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	assert(ui.game.login(ui.game.Account.guest()))
	d=ui.d
	d.lang=0
	d.intro=ui.game.Intro.DONE
	d.sfx=false
	d.music=false
	d.foes=[8,10,14]
	ui.game.save()
	ui.play()
	await create_timer(0.5).timeout
	check_tabs(false)
	var original=ui.tabs
	ui.roll()
	assert(ui.busy and d.pending==3)
	check_tabs(true)
	while ui.busy:await process_frame
	check_tabs(true)
	await ui.snap("turn-tabs-disabled")
	for i in 5:
		await ui.tap_point(72+144*i,ui.tab_top+60)
		assert(ui.tabs==original and ui.section=="board" and d.pending==3 and ui.modal=="")
	print("Five disabled tab taps ignored, runner selection untouched")
	ui.home()
	ui.play()
	assert(d.pending==3)
	check_tabs(true)
	await ui.tap_point(360,ui.tab_top-110)
	assert(ui.busy and d.pending==-1)
	check_tabs(true)
	while ui.busy:await process_frame
	assert(d.slots[0]==3)
	check_tabs(false)
	await ui.snap("turn-tabs-ready")
	var ids=["board","town","shop","map","quests"]
	for i in 5:
		await ui.tap_point(72+144*i,ui.tab_top+60)
		assert(ui.section==ids[i])
		check_tabs(false)
	await ui.tap_point(72,ui.tab_top+60)
	assert(ui.section=="board")
	print("Reload, animation and restored navigation passed")
	d.pending=0
	ui.controls()
	check_tabs(true)
	d.pending=3
	d.slots=[3,4,11,16]
	ui.board()
	check_tabs(true)
	await ui.move_hero(0,false)
	assert(ui.modal=="puzzle")
	check_tabs(true)
	for k in 3:
		var i=0
		while i in d.found:i+=1
		var pair=d.puzzle.rfind(d.puzzle[i])
		ui.flip(i)
		await ui.flip(pair)
		check_tabs(true)
	assert(ui.modal=="reward")
	ui.back()
	assert(ui.modal=="")
	check_tabs(false)
	d.pending=1
	d.slots=[5,4,11,16]
	ui.board()
	ui.choose(0)
	assert(ui.modal=="fork")
	check_tabs(true)
	ui.dismiss()
	check_tabs(true)
	await ui.move_hero(0,true)
	check_tabs(false)
	d.free=1
	ui.controls()
	check_tabs(false)
	print("Back Do, puzzle, reward, shortcut, free throw and tab checks passed")
	ui.queue_free()
	await process_frame
	await process_frame
	quit()
