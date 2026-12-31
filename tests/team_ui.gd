extends SceneTree
var ui
var g
var d
var mid
var by
func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("run")

func tap_card(id):
	var grid=ui.sanctuary.grid
	grid.scroll_to(id/3*grid.ROW)
	await process_frame
	var p=grid.get_global_transform_with_canvas()*Vector2(89+id%3*grid.COL,100+id/3*grid.ROW-grid.offset)
	p=ui.root_ui.get_global_transform_with_canvas().affine_inverse()*p
	await ui.tap_point(p.x,p.y)

func run():
	ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	assert(ui.game.login(ui.game.Account.guest()))
	g=ui.game
	d=g.data
	d.sfx=false
	d.music=false
	d.lang=0
	g.claim_starter()
	d.intro=g.Intro.REWARD
	assert(g.claim_intro("Player24"))
	ui.play()
	mid=ui.H/2
	by=ui.tab_top-201
	await ui.snap("team-solo")
	assert(d.team==[4] and ui.table.active==[0])
	ui.welcome.finish()
	await ui.snap("team-invite")
	await ui.tap_point(360,mid+214)
	assert(ui.modal=="collection")
	await ui.snap("team-collection")
	await tap_card(1)
	assert(ui.modal=="spirit")
	await ui.snap("team-choose")
	# The former map area now belongs to the full-width ticket button.
	await ui.tap_point(200,mid+303)
	assert(ui.modal=="ticket_confirm" and d.spirit_ticket)
	await ui.snap("team-confirm")
	await ui.tap_point(172,mid+271)
	assert(ui.modal=="spirit" and d.spirit_ticket and d.beasts[1]==0)
	await ui.tap_point(360,mid+303)
	var before=[d.coins,d.energy,d.stars]
	await ui.tap_point(450,mid+271)
	assert(ui.modal=="" and not d.spirit_ticket and d.team==[4,1] and ui.table.pieces.size()==2)
	assert(before==[d.coins,d.energy,d.stars])
	var again=preload("res://game/voyage.gd").new()
	again.start()
	assert(again.data.team==[4,1] and not again.redeem_spirit(7))
	await create_timer(1.45).timeout
	d.pending=3
	ui.controls()
	await ui.snap("team-duo")
	assert(ui.lower.has_node("Runner1") and not ui.lower.has_node("Runner2"))
	assert(not g.substitute(9,0))
	d.pending=-1
	for i in [2,14,9]:
		var store=ui.market.shop
		assert(store.confirm(store.offer("spirit",i)))
	assert(d.team==[4,1,2,14])
	d.slots=[3,10,13,18]
	d.foes=[5,8,15]
	ui.board()
	await ui.snap("team-full")
	ui.collection()
	await ui.snap("team-roster")
	await tap_card(9)
	assert(ui.modal=="spirit")
	await ui.tap_point(476,mid+303)
	assert(ui.modal=="swap")
	await ui.snap("team-swap")
	await ui.tap_point(482,mid+252)
	assert(ui.modal=="" and d.team==[4,1,2,9] and d.slots==[3,10,13,18])
	assert(ui.table.pieces[3].mesh.resource_path.ends_with("spirit9.res"))
	d.slots=[19,19,19,19]
	d.pending=1
	ui.board()
	await ui.snap("team-riders")
	ui.choose(0)
	await create_timer(0.19).timeout
	await ui.snap("team-awards")
	while ui.busy:await process_frame
	assert(d.laps==4 and d.slots==[0,0,0,0] and ui.table.active.size()==4)
	await ui.snap("team-home")
	for j in 5:
		d.team=[[0,1,2,3],[4,5,6,7],[8,9,10,11],[12,13,14,4],[0,1,2,3]][j]
		for id in d.team:d.beasts[id]=1
		d.slots=[2,7,12,17]
		d.foes=[1,11,16]
		d.pending=1
		d.lang=1 if j in [0,2] else 0
		if j==4:d.worn=[true,true,true,true]
		ui.board()
		await ui.snap("team-lineup%d"%j)
		for seat in d.team.size():
			var id=d.team[seat]
			assert(ui.table.pieces[seat].mesh.resource_path.ends_with("spirit%d.res"%(id+15 if j==4 else id)))
	print("Ticket cancel, redemption, restore, field selection, 4-rider lap, 19 3D pieces OK")
	ui.queue_free()
	await process_frame
	await process_frame
	quit()
