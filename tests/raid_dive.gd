extends SceneTree
const Game=preload("res://game/voyage.gd")
var ui
var g
var d

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("run")

func restored():
	var game=Game.new()
	game.start()
	return game.data

func shot(id):
	if DisplayServer.get_name()=="headless" or "--no-photos" in OS.get_cmdline_user_args():return
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	assert(image.save_png(ProjectSettings.globalize_path("res://review/"+id+".png"))==OK)

func attack(kind):
	var before=d.passes
	var target=d.npc.duplicate(true)
	var label=["goblin","inspector"][kind]
	assert(ui.modal=="raid" and not ui.busy)
	await create_timer(1.12).timeout
	ui.mission(kind)
	var layer=ui.root_ui.get_node("RaidDive")
	assert(ui.busy and layer.mouse_filter==Control.MOUSE_FILTER_STOP)
	ui.visit.search()
	ui.mission(1-kind)
	ui.back()
	assert(ui.busy and restored().encounter==d.encounter and target==d.npc)
	await create_timer(0.54).timeout
	await shot("dive-"+label)
	while ui.busy:await process_frame
	await process_frame
	assert(d.passes==before and d.npc==target and d.encounter.mode==["raid","inspect"][kind])
	assert(not ui.root_ui.has_node("RaidDive"))
	await create_timer(0.81).timeout
	print(label," saved, guarded, revealed, cleaned up")

func run():
	ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	assert(ui.game.login(ui.game.Account.guest()))
	g=ui.game
	d=ui.d
	d.intro=Game.Intro.DONE
	d.music=false
	d.lang=0
	d.nickname="Sori7"
	d.passes=3
	d.energy=20
	g.save()
	ui.play()
	g.rng.seed=224
	d.rotation=["vault"]
	ui.dispatch()
	await attack(0)
	assert(g.in_round("vault"))
	for i in 7:
		if d.raid<0:break
		g.open_safe(i)
	assert(d.raid<0)
	# Captures and purchased visits use the same transition.
	d.slots[0]=0
	d.foes=[3,8,18]
	d.tags=0
	d.quiet=0
	d.pending=3
	assert(g.move(0,false).rival==0 and d.raid==0)
	ui.play()
	await attack(1)
	assert(ui.inspect_view.city==d.npc.city and d.passes==2 and d.free==1)
	assert(g.select_target(0) and not g.inspect(0).is_empty())
	d.free=0
	d.pending=1
	d.slots[0]=19
	d.flowers=27-4
	d.turn_rate=1
	ui.play()
	var energy=d.energy
	await create_timer(0.58).timeout
	ui.choose(0)
	await create_timer(0.95).timeout
	await shot("dive-lap")
	while ui.busy:await process_frame
	assert(d.energy==energy+1 and d.laps==1 and d.flowers==27)
	var money=d.coins
	var gifts=d.gifts
	var chest=g.flower_reward()
	var tap_y=ui.meter_widget.position.y+38
	await create_timer(0.75).timeout
	await ui.tap_point(557,tap_y)
	assert(ui.modal=="reward")
	assert(ui.pop.find_child("ChestMultiplier",true,false).text=="보상 2배")
	assert(ui.pop.find_child("RewardTotal",true,false).text=="+300냥     윷 +2")
	ui.flowers()
	var saved=restored()
	assert(saved.flowers==7 and saved.gifts==gifts+2 and saved.coins==money+2*chest and saved.energy==energy+3)
	await create_timer(0.48).timeout
	await shot("dive-chest")
	await ui.tap_point(360,ui.H/2+233)
	assert(ui.modal=="" and d.flowers==7)
	await shot("dive-overflow")
	await create_timer(0.6).timeout
	await ui.tap_point(557,tap_y)
	assert(ui.modal=="flowers" and d.flowers==7 and d.gifts==gifts+2 and d.coins==money+2*chest and d.energy==energy+3)
	await create_timer(0.35).timeout
	ui.play()
	await create_timer(0.76).timeout
	assert(g.flower_gift()==0 and restored().flowers==7 and d.energy==energy+3)
	print("Lap and 27 -> 7, double reward in one tap, over-cap throws and restore OK")
	# Fixed frame tests can outrun the audio thread on the dummy driver.
	for channel in ui.tracks:channel.stop()
	OS.delay_msec(320)
	ui.exit_game()
