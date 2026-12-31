extends SceneTree
# Desktop regression test. Run with real time and -- --lite, never --fixed-fps.
var ui
var samples=[]
var measuring=false
var last_us=0
var loaded_scenes={}
var toss_frames=0
var hop_frames=0

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("test")

func frame():
	if not measuring:return
	var now=Time.get_ticks_usec()
	samples.append((now-last_us)/1000.0)
	last_us=now
	if is_instance_valid(ui.cast_view) and ui.cast_view.throw_time>=0:
		if ui.cast_view.throw_time<0.781:toss_frames+=1
		loaded_scenes[ui.cast_view.get_instance_id()]=true
	if is_instance_valid(ui.table) and ui.table.flying>=0:hop_frames+=1

func begin():
	samples.clear()
	hop_frames=0
	toss_frames=0
	last_us=Time.get_ticks_usec()
	measuring=true

func report(section):
	measuring=false
	if samples.size()<3:
		push_error("Missing real rendered frames")
		quit(1)
		return
	samples.sort()
	var count=samples.size()
	var rate=1000.0*count/samples.reduce(func(x,y):return x+y,0.0)
	print("%s fps=%.1f p50=%.1f p95=%.1f max=%.1f ms frames=%d airborne=%d hopping=%d"%[section,rate,samples[count/2],samples[int(count*0.95)],samples[-1],count,toss_frames,hop_frames])

func test():
	ui=load("res://game/main.tscn").instantiate()
	if "--tall-test" in OS.get_cmdline_user_args():
		var phone=SubViewport.new()
		phone.size=Vector2i(1080,2640)
		phone.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(phone)
		phone.add_child(ui)
	else:root.add_child(ui)
	assert(ui.game.login(ui.game.Account.guest()))
	ui.game.choose_language(0,0)
	ui.play()
	RenderingServer.frame_post_draw.connect(frame)
	await create_timer(1.0).timeout
	print("fps cap=",Engine.max_fps," viewport=",ui.get_viewport().size," table=",ui.table.size)
	await RenderingServer.frame_post_draw
	begin()
	await create_timer(1.0).timeout
	report("board")
	for k in 4:
		ui.d.turned=0
		ui.d.slots=[0,0,0,0]
		ui.d.foes=[8,10,14]
		ui.d.via=[-1,-1,-1,-1]
		ui.d.fast=k==3
		ui.table.sync()
		await create_timer(0.42).timeout
		await RenderingServer.frame_post_draw
		begin()
		await ui.roll()
		await RenderingServer.frame_post_draw
		report("roll %d"%k)
		assert(ui.d.pending==3 and not ui.busy)
		await create_timer(0.25).timeout
		await RenderingServer.frame_post_draw
		begin()
		await ui.move_hero(0,false)
		await RenderingServer.frame_post_draw
		report("move %d"%k)
		assert(ui.d.slots[0]==3 and not ui.busy and ui.modal=="")
		assert(ui.table.render_target_update_mode==SubViewport.UPDATE_ALWAYS)
	print("cast viewports over 4 turns=",loaded_scenes.size())
	assert(loaded_scenes.size()==1)
	RenderingServer.frame_post_draw.disconnect(frame)
	await ui.exit_game()
