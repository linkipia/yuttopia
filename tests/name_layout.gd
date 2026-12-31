extends SceneTree

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("test")

func test():
	var ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	ui.game.demo=true
	var d=ui.d
	d.music=false
	d.sfx=false
	d.intro=ui.game.Intro.DONE
	d.starter_country=d.country
	d.turned=10
	d.lang=0
	ui.play()
	await create_timer(0.4).timeout
	await ui.tap_point(165,60)
	assert(ui.modal=="nickname" and d.nickname=="")
	var editor=ui.player_name
	var example="WWWWWWWWWWWWWWWWWW99"
	editor.field.text=example
	editor.fit_text(example)
	await ui.tap_point(441,ui.H/2+236)
	assert(d.nickname==example and ui.modal=="" and ui.market.shop.pending.is_empty())
	await ui.snap("name-twenty")
	for i in ui.Locale.CODES.size():
		d.lang=i
		for dest in ["home","board"]:
			ui.show_page(dest)
			await process_frame
			if dest=="home":
				assert(not ui.world.has_node("PlayerName"))
				continue
			var plate=ui.hud.get_node("PlayerName")
			var caption=plate.get_child(1)
			assert(caption.text==example)
			assert(plate.position.x+plate.size.x<600)
			var wide=caption.get_theme_font("font").get_string_size(example,HORIZONTAL_ALIGNMENT_LEFT,-1,caption.get_theme_font_size("font_size")).x
			assert(wide<=caption.size.x)
			editor.edit()
			assert(editor.field.max_length==20)
			editor.suggest()
			editor.submit()
			assert(ui.modal=="checkout")
			ui.market.cancel()
			ui.dismiss()
			assert(d.nickname==example and ui.market.shop.pending.is_empty())
	d.lang=0
	d.nickname="Sunny123"
	ui.board()
	await ui.snap("main-live")
	print("11 languages, free legacy setup, 20-character width, confirmation and cancel passed")
	await ui.exit_game()
