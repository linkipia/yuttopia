extends SceneTree

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("run")

func run():
	var ui=load("res://game/main.tscn").instantiate()
	root.add_child(ui)
	ui.d.music=true
	ui.d.sfx=false
	assert(ui.SONGS.size()==12)
	var unique={}
	for c in ui.SONGS.size():
		ui.d.country=c
		ui.start_music()
		await create_timer(0.84).timeout
		var song=ui.music.stream
		assert(song is AudioStreamOggVorbis and song.loop and ui.music.playing)
		assert(song.resource_path==ui.SONGS[c] and not unique.has(song.resource_path))
		unique[song.resource_path]=true
		assert(song.get_length()>60 and is_equal_approx(ui.music.volume_db,-12.5))
		# Mix through the actual decoder boundary without waiting for the whole song.
		var playback=song.instantiate_playback()
		playback.start(song.get_length()-0.18)
		var frames=playback.mix_audio(1.0,22050)
		assert(frames.size()==22050 and playback.get_loop_count()==1)
		var quiet=0
		var longest=0
		for sample in frames:
			quiet=quiet+1 if sample.length_squared()<0.0000001 else 0
			longest=maxi(longest,quiet)
		assert(longest<1100)
		playback.stop()
		print(c," ",song.resource_path," ",snappedf(song.get_length(),0.01),"s   quiet frames ",longest)
	ui.d.music=false
	ui.start_music()
	assert(ui.music.stream==null and not ui.music.playing)
	print("All 12 country loops, levels, mapping and mute passed.")
	OS.delay_msec(320)
	ui.exit_game()
