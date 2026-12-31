extends SceneTree
## Opt-in user-assisted test. Never writes an identity or any tokens to disk.
func _initialize():
	if not "--live-login" in OS.get_cmdline_user_args() or not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("check")

func check():
	var login=preload("res://game/google_login.gd").new()
	root.add_child(login)
	login.finished.connect(func(subject,reason):
		if subject.is_empty():
			print("Google sign-in incomplete: ",reason)
			quit(1)
		else:
			var account=preload("res://game/account.gd")
			assert(account.valid(account.google(subject)))
			print("Google sign-in and account key validated, no profile saved")
			quit())
	login.begin()
