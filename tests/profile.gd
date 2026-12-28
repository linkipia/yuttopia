extends SceneTree
# Render on a real desktop driver. Compare builds at the same resolution and camera.
var ui
var loaded
var stage_max=0
var board_max=0
var sample=0
var total=0
var boards=0
var atlas_ids=["cities","us","jp","cn","fr","gb","de","br","id","mx","th","ph"]
var audio_ids=["festival","us","jp","cn","fr","gb","de","br","id","mx","th","ph"]
func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("test")

func frames(n):
	for j in n:await RenderingServer.frame_post_draw

func measure(scene):
	var n=0
	var sounds=0
	for i in 12:
		n+=int(ResourceLoader.has_cached("res://art/"+atlas_ids[i]+".png"))
		sounds+=int(ResourceLoader.has_cached("res://audio/"+audio_ids[i]+".ogg"))
	var c=0
	for j in 96:
		c+=int(ResourceLoader.has_cached("res://models/town%d.res"%j))
		c+=int(ResourceLoader.has_cached("res://models/park%d.res"%j))
	print(scene, " textures=", snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)/1048576.0,0.1)," MB buffers=",snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)/1048576.0,0.1)," MB static=", snappedf(OS.get_static_memory_usage()/1048576.0,0.1)," MB, cached country/BGM/town+park ",[n,sounds,c]," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," triangles=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

func test():
	ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	ui.game.demo=true
	await frames(30)
	measure("Title")
	ui.play()
	await frames(25)
	measure("First board")
	for country in 12:
		ui.game.switch_country(country)
		ui.start_music()
		ui.atlas()
		await frames(4)
		ui.d.build=[5,5,5,5,4]
		for stage in 8:
			ui.d.stage=stage
			ui.village()
			await frames(4)
			var n=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			stage_max=maxi(n,stage_max)
			total+=n
			if country==2 and stage==0:measure("Kyoto")
			ui.board()
			await frames(4)
			n=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			boards+=n
			board_max=maxi(n,board_max)
			sample+=1
		if country==3:measure("Board 32")
	await create_timer(0.83).timeout
	measure("Board 96")
	ui.atlas()
	await frames(10)
	measure("Map")
	ui.home()
	await frames(20)
	measure("Back home")
	print("Town mean/peak ",[int(total/sample),stage_max]," Board mean/peak ",[int(boards/sample),board_max])
	await ui.exit_game()
