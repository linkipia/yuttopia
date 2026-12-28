extends SceneTree
const Main=preload("res://game/main.gd")

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("test")

func test():
	assert(Main.clock_text(0,0)=="AM 12:00")
	assert(Main.clock_text(9,32)=="AM 09:32")
	assert(Main.clock_text(11,59)=="AM 11:59")
	assert(Main.clock_text(12,0)=="PM 12:00")
	assert(Main.clock_text(13,4)=="PM 01:04")
	assert(Main.clock_text(23,59)=="PM 11:59")
	var ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	var g=ui.game
	var d=ui.d
	g.demo=true
	d.intro=g.Intro.DONE
	d.starter_country=d.country
	d.music=false
	d.sfx=false
	d.lang=0
	d.stage=1
	d.nickname="Sunny123"
	d.energy=42
	d.turned=8
	d.coins=7497
	ui.play()
	await create_timer(0.6).timeout
	var tag="clock-"+str(int(ui.H))
	var now=Time.get_time_dict_from_system()
	ui.board_clock.text="--"
	await create_timer(1.2).timeout
	now=Time.get_time_dict_from_system()
	assert(ui.board_clock.text==Main.clock_text(now.hour,now.minute))
	print("System time ",ui.board_clock.text," layout ",ui.H)
	await ui.snap(tag+"-la")
	ui.board_clock.text=Main.clock_text(9,32)
	ui.ticked=0
	await ui.snap(tag+"-sample")
	d.lang=1
	ui.controls()
	await ui.snap(tag+"-en")
	if "--all" in OS.get_cmdline_user_args():
		var min_size=100
		for c in 12:
			d.country=c
			for k in 8:
				d.stage=k
				for lang in 11:
					d.lang=lang
					var container=ui.lower
					ui.clear(container)
					ui.board_location(ui.tab_top-201)
					assert(container.get_child_count()==4 and container.get_child(0)==ui.board_clock)
					assert(ui.board_clock.get_theme_font_size("font_size")>=40)
					var title=container.get_child(1)
					var image=container.get_child(3)
					assert(title.text.begins_with(g.text(g.CITIES[g.lvl()])))
					assert(image.texture.resource_path.ends_with("/"+g.Locale.REGIONS[c].to_lower()+".svg"))
					assert(image.position.x>=176 and title.position.x+title.size.x<=548,title.text+" x "+str(title.position.x)+" / "+str(title.size.x))
					assert(image.position.x+image.size.x<title.position.x)
					min_size=mini(min_size,title.get_theme_font_size("font_size"))
				await process_frame
		print("Checked 1056 country, destination and language combinations. Minimum title font size ",min_size)
	d.lang=0
	d.country=0
	d.stage=0
	ui.board()
	await ui.snap(tag+"-kr")
	d.pending=3
	ui.controls()
	assert(ui.board_clock==null)
	d.pending=-1
	ui.controls()
	assert(is_instance_valid(ui.board_clock))
	ui.atlas()
	assert(ui.board_clock==null)
	print("Clock, flags and turn transitions passed")
	await ui.exit_game()
