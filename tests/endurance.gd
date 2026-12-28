extends SceneTree
# Use the production UI on a temporary profile, never a player's saves.
var ui
var start
var errors=0
var count=0
var peak=0.0
var peak_objects=0
var shots=false

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("test")

func frames(n):
	for j in n:await RenderingServer.frame_post_draw

func check(ok,why):
	if not ok:
		errors+=1
		push_error(why)

func sample(lap):
	var m=[]
	for k in [Performance.OBJECT_COUNT,Performance.OBJECT_NODE_COUNT,Performance.OBJECT_RESOURCE_COUNT,Performance.OBJECT_ORPHAN_NODE_COUNT]:
		m.append(int(Performance.get_monitor(k)))
	var gpu=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.0
	var mem=OS.get_static_memory_usage()/1048576.0
	var buf=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)/1048576.0
	var c=0
	var music=0
	var landscapes=0
	for j in 12:
		music+=int(ResourceLoader.has_cached(ui.SONGS[j]))
		landscapes+=int(ResourceLoader.has_cached(ui.HILLS[j]))
	for j in 96:
		for id in ["park","town"]:
			c+=int(ResourceLoader.has_cached("res://models/%s%d.res"%[id,j]))
	check(c==1 and music==1 and landscapes==1,"Stale assets after lap %d"%lap)
	check(m[3]==0,"Orphan nodes")
	print("Lap ",lap," visits=",count," objects/nodes/resources/orphans=",m," static/texture/buffer MiB=", [snappedf(mem,0.01),snappedf(gpu,0.01),snappedf(buf,0.01)]," cache=", [landscapes,music,c])
	if lap==1:start=m
	if lap>=2:
		check(m[1]==start[1] and m[2]<=start[2]+2 and m[0]<=start[0]+8, "Object count increased")

func test():
	ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	ui.game.demo=true
	ui.d.intro=ui.game.Intro.DONE
	ui.d.nickname="Hori24"
	ui.d.music=true
	ui.d.lang=0
	ui.start_music()
	shots="--capture" in OS.get_cmdline_user_args()
	await frames(15)
	ui.play()
	for lap in range(1,7):
		for country in 12:
			ui.atlas()
			ui.open_countries()
			await frames(2)
			ui.destination_tab(country)
			check(ui.d.country==country,"Country navigation failed")
			await frames(2)
			ui.d.build=[5,5,5,5,4]
			for stage in 8:
				ui.d.stage=stage
				ui.village()
				await frames(2)
				ui.board()
				await frames(2)
				count+=1
				if shots and lap==1 and country==0:
					ui.d.flowers=ui.game.flower_goal()-1
					ui.draw_gauge()
					await frames(3)
					root.get_texture().get_image().save_png("res://review/flower%d.png"%(stage+1))
				if stage%4==0 or (lap==1 and country==0):
					ui.d.flowers=ui.game.flower_goal()-1
					var before=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
					ui.flowers()
					await frames(3)
					# UPDATE_ONCE is stored on the node even once the rendering server has stopped.
					var after=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
					if count==1:print("Primitives, board / dialog: ",[before,after])
					check(after<before/2.0,"Overlay still rendering")
					if shots and lap==1 and country==0:
						await frames(15)
						root.get_texture().get_image().save_png("res://review/chest%d.png"%(stage+1))
					ui.dismiss()
					check(ui.table.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"Failed to resume")
					await frames(1)
				peak=maxf(peak,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.0)
				peak_objects=maxi(peak_objects,int(Performance.get_monitor(Performance.OBJECT_COUNT)))
			# Exercise transient controls and their timers before returning to the same board.
			var point=ui.table.screen(ui.table.pieces[0].position+Vector3.UP*0.84)
			for n in 3:ui.chatter.pat(0,point)
			await frames(2)
			ui.sanctuary.guard()
			ui.sanctuary.practice()
			await frames(2)
			ui.dismiss()
			ui.player_name.edit()
			ui.player_name.suggest()
			ui.player_name.submit()
			await frames(2)
			check(ui.modal=="checkout","Rename checkout")
			ui.market.cancel()
			ui.dismiss()
			ui.settings()
			await frames(2)
			ui.dismiss()
			ui.market.show_store()
			await frames(2)
			ui.home()
			await frames(2)
		ui.board()
		await frames(60)
		sample(lap)
	print("END visits=",count," failures=",errors," sampled peak texture=",snappedf(peak,0.1)," MiB peak objects=",peak_objects)
	await ui.exit_game()
