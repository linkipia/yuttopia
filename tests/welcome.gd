extends SceneTree
const Game=preload("res://game/voyage.gd")

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("test")

func load_slot():
	var g=Game.new()
	g.start()
	return g

func test():
	for c in 12:
		var fresh=Game.new()
		fresh.start(true)
		fresh.data.intro=Game.Intro.WELCOME
		assert(fresh.choose_language([0,1,2,3,4,1,5,6,7,8,9,10][c],c))
		assert(fresh.claim_starter()==fresh.representative(c))
		assert(fresh.begin_intro() and fresh.data.intro==Game.Intro.RULES)
		assert(not fresh.toss() and not fresh.claim_intro() and fresh.finish_rules())
		assert(fresh.toss() and fresh.data.pending==3 and fresh.data.energy==12)
		assert(not fresh.move(0,false).is_empty())
		assert(not fresh.claim_intro("  ") and not fresh.claim_intro("!abc"))
		assert(not fresh.claim_intro("123456789012345678901") and fresh.data.energy==12)
		assert(not fresh.claim_intro("한글") and not fresh.claim_intro("Hori_7"))
		assert(fresh.claim_intro("Hori7") and fresh.data.nickname=="Hori7")
		assert(fresh.data.energy==42 and not fresh.claim_intro())
	print("Onboarding and 30 throws verified for all 12 starting countries")
	var ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	var g=ui.game
	var d=g.data
	d.music=false
	d.sfx=false
	var us="--us-start" in OS.get_cmdline_user_args()
	var prefix="usa-" if us else "welcome-"
	if us:
		assert(d.country==1 and d.lang==1 and d.companion==4 and d.beasts.count(0)==14)
		assert(g.text(g.BEASTS[4])=="Bald Eagle" and g.text(g.CITIES[g.lvl()])=="San Francisco")
		assert(d.beasts[0]==0 and d.starter_country<0)
	else:g.choose_language(0,0)
	ui.home()
	await create_timer(0.65).timeout
	await ui.tap_point(360,ui.H-128)
	assert(ui.modal=="intro" and d.intro==Game.Intro.WELCOME)
	if us:assert(d.country==1 and d.lang==1 and d.starter_country==1 and d.companion==4 and d.beasts[0]==0)
	await ui.snap(prefix+"gift")
	var mid=ui.H/2
	var by=ui.tab_top-201
	await ui.tap_point(360,mid+327)
	assert(d.intro==Game.Intro.RULES and load_slot().data.intro==d.intro)
	assert(not g.toss() and not g.claim_intro())
	await create_timer(0.91).timeout
	await ui.snap(prefix+"rules")
	var lesson=ui.pop.get_child(0).get_child(1).get_children().filter(func(x):return x.get_script()==preload("res://game/yut_basics.gd")).front()
	assert(lesson.get_script()==preload("res://game/yut_basics.gd"))
	for j in 6:
		await ui.tap_point(168+191*(j%3),mid-262+158*(j/3))
		var n=[1,2,3,4,5,-1][j]
		assert(Game.throw_result(lesson.MASKS[j])==maxi(n,0))
		if lesson.motion.is_running():await lesson.motion.finished
		assert(is_equal_approx(lesson.runner.position.x,98+n*74.0),"Preview %d landed at %s"%[j,lesson.runner.position.x])
		if j==5:await ui.snap(prefix+"backdo")
	assert(d.energy==12 and d.turned==0 and d.slots==[0,0,0,0] and d.pending==-1)
	assert(d.team==[d.companion] and ui.table.pieces.size()==1 and not d.spirit_ticket)
	await ui.tap_point(360,mid+492)
	assert(d.intro==Game.Intro.THROW and load_slot().data.intro==d.intro)
	await ui.snap(prefix+"throw")
	await ui.tap_point(355,by+77)
	while ui.busy:await process_frame
	assert(d.energy==12 and d.pending==3 and d.intro==Game.Intro.MOVE)
	for button in ui.tab_buttons:assert(button.disabled)
	var during=load_slot()
	assert(during.data.pending==3 and during.data.intro==Game.Intro.MOVE)
	assert(not during.claim_intro() and during.move(1,false).is_empty())
	await ui.snap(prefix+"move")
	await ui.tap_point(360,by+87)
	while ui.busy:await process_frame
	assert(d.raid<0 and d.slots[0]==3 and d.intro==Game.Intro.REWARD and d.tags==1)
	assert(load_slot().data.intro==Game.Intro.REWARD)
	await ui.snap(prefix+"complete")
	await ui.tap_point(360,mid+386)
	var editor=ui.player_name
	assert(editor.is_editing() and d.intro==Game.Intro.REWARD and d.energy==12)
	await ui.snap(prefix+"name")
	var auto=editor.field.text
	assert(g.valid_name(auto) and auto.right(4).is_valid_int())
	await ui.tap_point(175,mid+240)
	assert(g.valid_name(editor.field.text) and editor.field.text!=auto)
	editor.field.text="bad name"
	await ui.tap_point(440,mid+240)
	assert(d.energy==12 and editor.is_editing())
	await ui.tap_point(360,mid+48)
	assert(editor.field.has_focus())
	var example="Hori24" if us else "Sunny123"
	editor.field.clear()
	editor.field.insert_text_at_caret(example)
	editor.fit_text(example)
	await ui.snap(prefix+"name-input")
	await ui.tap_point(440,mid+240)
	assert(d.energy==42 and ui.modal=="ticket" and d.intro==Game.Intro.DONE)
	assert(load_slot().data.spirit_ticket and d.team.size()==1)
	await ui.snap(prefix+"spirit-ticket")
	await ui.tap_point(360,mid+309)
	assert(ui.modal=="" and d.spirit_ticket and d.team.size()==1)
	assert(d.nickname==example and load_slot().data.nickname==example)
	assert(ui.hud.get_node("PlayerName").get_child(1).text==example)
	for button in ui.tab_buttons:assert(not button.disabled)
	assert(not g.claim_intro() and not g.begin_intro() and d.energy==42)
	await ui.snap(prefix+"received")
	await ui.tap_point(193,55)
	assert(ui.modal=="nickname" and editor.field.text==example)
	editor.field.text="Luna7"
	editor.field.text_submitted.emit(editor.field.text)
	assert(ui.modal=="checkout" and ui.market.shop.price("rename",0)==1100 and d.nickname==example)
	var old_id=ui.market.shop.pending.id
	await ui.snap(prefix+"rename")
	await ui.tap_point(188,mid+302)
	assert(ui.modal=="nickname" and not ui.market.shop.confirm(old_id) and editor.field.text=="Luna7")
	assert(load_slot().data.nickname==example)
	await ui.tap_point(440,mid+240)
	assert(ui.modal=="checkout" and d.nickname==example)
	await ui.tap_point(471,mid+302)
	assert(ui.modal=="receipt" and d.nickname=="Luna7" and load_slot().data.nickname=="Luna7" and d.energy==42)
	await ui.tap_point(360,mid+251)
	ui.home()
	await ui.snap(prefix+"name-title")
	assert(ui.world.get_node("PlayerName").get_child(1).text==d.nickname)
	await ui.tap_point(360,57)
	assert(ui.modal=="nickname")
	assert(editor.field.text=="Luna7")
	await ui.tap_point(440,mid+240)
	assert(ui.section=="home" and ui.modal=="")
	ui.play()
	assert(d.nickname=="Luna7" and ui.hud.get_node("PlayerName").get_child(1).text==d.nickname)
	print("Free generated name, ASCII validation, canceled and confirmed 1100 KRW edits, re-entry passed")
	assert(ui.modal=="" and d.energy==42 and not load_slot().claim_intro())
	if us:
		assert(d.country==1 and d.lang==1 and d.beasts[4]==1 and d.companion==4)
		ui.atlas()
		ui.open_countries()
		assert(ui.country_menu.get_child(1).get_meta("country")==1)
		await ui.snap("usa-countries")
		ui.dismiss()
		assert(g.choose_language(0,0))
		var restored=load_slot()
		assert(restored.data.lang==0 and restored.data.country==0 and restored.data.companion==4)
		assert(restored.data.beasts[0]==0 and restored.data.beasts.count(0)==14)
		print("US first run, eagle only, free 30 throws, USA first in picker and saved override passed")
		ui.queue_free()
		await process_frame
		await process_frame
		quit()
		return
	ui.help_page()
	await create_timer(0.5).timeout
	await ui.tap_point(565,mid-298)
	await ui.snap(prefix+"replay")
	assert(ui.modal=="guide" and d.energy==42 and d.intro==Game.Intro.DONE)
	await ui.tap_point(360,mid+492)
	assert(ui.modal=="guide" and not g.claim_intro())
	ui.dismiss()
	for language in 11:
		d.lang=language
		ui.welcome.show_rules(true)
		await process_frame
		if language in [1,9]:await create_timer(0.86).timeout
		if language==1:await ui.snap(prefix+"rules-en")
		if language==9:await ui.snap(prefix+"rules-th")
		ui.dismiss()
	d.lang=0
	print("Guided roll, six move previews, capture, resume, 11 languages, replay and single 30-throw claim passed")
	for c in 12:
		if d.country!=c:assert(g.switch_country(c))
		ui.atlas()
		await process_frame
		var marks=ui.world.find_children("Capital","",true,false)
		assert(marks.size()==1 and is_instance_valid(load("res://art/flags/"+ui.Locale.REGIONS[c].to_lower()+".svg")))
		assert(marks[0] is TextureRect and marks[0].get_child_count()==0)
		assert(Game.CITIES[8*c+g.Region.CAPITALS[c]][0]==["서울","워싱턴 D.C.","도쿄","베이징","파리","런던","베를린","브라질리아","자카르타","멕시코시티","방콕","마닐라"][c])
		if c in [0,8]:await ui.snap(prefix+"capital"+str(c))
		if c==0:
			ui.open_countries()
			await ui.snap(prefix+"flags")
			ui.dismiss()
		if c==8:
			ui.preview(71)
			await ui.snap(prefix+"jakarta")
			ui.dismiss()
	print("All 12 flags and capitals passed")
	ui.queue_free()
	await process_frame
	await process_frame
	quit()
