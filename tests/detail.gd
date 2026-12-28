extends SceneTree
var phone=SubViewport.new()
# Check the actual mobile render path with a tall display and an isolated save.
func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("run")

func frames(count):
	for j in count:await RenderingServer.frame_post_draw

func shot(label):
	await RenderingServer.frame_post_draw
	var bitmap=phone.get_texture().get_image()
	bitmap.save_png("res://review/hq-"+label+".png")

func run():
	phone.size=Vector2i(1080,2640)
	phone.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(phone)
	var ui=load("res://game/main.tscn").instantiate()
	phone.add_child(ui)
	ui.game.demo=true
	ui.d.music=false
	ui.d.sfx=false
	ui.game.choose_language(0,0)
	ui.home()
	await frames(6)
	await shot("title")
	ui.play()
	await frames(32)
	print("Viewport ",ui.get_viewport_rect().size," board ",ui.table.size," msaa ",ui.table.msaa_3d," cap ",Engine.max_fps)
	assert(ui.table.msaa_3d==Viewport.MSAA_2X and ui.table.size.x>=800)
	assert(Engine.max_fps==60 and ui.SHEET.get_width()==1254)
	assert(ui.cast_view.sticks.size()==4)
	await shot("board")
	assert(ui.H==1760 and ui.root_ui.position.y==0)
	for i in 4:
		ui.rate_picker()
		await frames(25)
		await ui.tap_point(216+288*(i%2),ui.H/2-55+139*(i/2))
		assert(ui.modal=="" and ui.d.rate==[1,3,5,10][i])
	ui.rate_picker()
	await frames(25)
	await shot("rates")
	ui.apply_rate(1)
	var first=ui.cast_view
	var tabs=ui.tabs
	ui.roll()
	await frames(18)
	await shot("cast")
	await frames(43)
	await shot("result")
	while ui.busy:await process_frame
	assert(not ui.cast_view.is_processing() and ui.d.pending==3)
	ui.d.foes=[8,10,14]
	ui.move_hero(0,false)
	await frames(19)
	await shot("move")
	while ui.busy:await process_frame
	assert(ui.tabs==tabs and ui.d.slots[0]==3)
	await ui.roll()
	assert(ui.cast_view==first and first.sticks.size()==4)
	assert(ui.table.render_target_update_mode==SubViewport.UPDATE_ALWAYS)
	ui.d.pending=-1
	ui.village()
	await frames(8)
	assert(not is_instance_valid(first))
	for nation in [0,2,4,11]:
		ui.game.switch_country(nation)
		ui.d.build=[5,5,5,5,4]
		ui.village()
		await frames(9)
		await shot("town"+str(nation))
		ui.board()
		await frames(28)
		await shot("board"+str(nation))
		assert(ui.cast_view.sticks.size()==4)
	print("Detail pass. Original sprites, reuse, transition and four countries.")
	await ui.exit_game()
