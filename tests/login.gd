extends SceneTree
const Game=preload("res://game/voyage.gd")
const Account=Game.Account
const Identity=preload("res://game/google_identity.gd")
const Login=preload("res://game/google_login.gd")

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	call_deferred("run")

func launch():
	var game=Game.new()
	game.start()
	return game

func run():
	var first=launch()
	assert(not first.signed_in() and not first.save())
	assert(first.choose_language(0,0) and not FileAccess.file_exists(Game.SLOT))
	assert(not first.login({"provider":"guest","key":"../invalid"}))
	var guest=Account.guest()
	assert(guest!=Account.guest() and first.login(guest))
	assert(first.data.lang==0 and first.data.country==0 and first.data.intro==Game.Intro.WELCOME)
	assert(not first.login(Account.guest()))
	first.data.coins=3123
	assert(first.save())
	var again=launch()
	assert(again.account==guest and again.data.coins==3123)
	again.data.coins=4123
	assert(again.save())
	var file=FileAccess.open(first.slot,FileAccess.WRITE)
	file.close()
	assert(launch().data.coins==3123)
	file=FileAccess.open(Account.SESSION,FileAccess.WRITE)
	file.store_string("invalid")
	file.close()
	var next=launch()
	assert(not next.signed_in() and next.data.coins==750)
	var google=Account.google("test-subject-a")
	assert(next.login(google) and next.slot!=first.slot and next.data.coins==750)
	next.data.coins=9001
	assert(next.save() and launch().data.coins==9001)
	assert(not FileAccess.get_file_as_string(Account.SESSION).contains("test-subject"))
	assert(DirAccess.remove_absolute(Account.SESSION)==OK)
	var other=launch()
	assert(other.login(Account.google("test-subject-b")) and other.data.coins==750)
	assert(DirAccess.remove_absolute(Account.SESSION)==OK)
	var back=launch()
	assert(back.login(Account.google("test-subject-a")) and back.data.coins==9001)
	assert(DirAccess.remove_absolute(Account.SESSION)==OK)
	file=FileAccess.open(Game.SLOT,FileAccess.WRITE)
	file.store_var({"slots":[1,0,0,0],"coins":2345,"lang":0})
	file.close()
	var old=launch()
	assert(not old.signed_in() and old.login(Account.guest()) and old.data.coins==2345)
	assert(not FileAccess.file_exists(Game.SLOT) and launch().data.coins==2345)
	print("Account selection, isolation, damaged session, backup and guest migration passed")
	await test_google()
	quit()

func test_google():
	var login=Login.new()
	root.add_child(login)
	login.active=true
	login.nonce="test-nonce"
	login.client_id=ProjectSettings.get_setting("login/google/desktop_client_id")
	assert(login.client_id.ends_with(".apps.googleusercontent.com"))
	var url=login._authorize_url()
	assert(login.redirect.begins_with("http://127.0.0.1:") and login.server.get_local_port()>0)
	assert(url.contains("code_challenge_method=S256") and not url.contains(login.verifier))
	assert(login._callback("GET /?state=other&code=wrong HTTP/1.1").is_empty())
	assert(login._callback("GET /?state="+login.state+"&code=abc%2Fxyz HTTP/1.1").code=="abc/xyz")
	assert(login._callback("GET /?state="+login.state+"&error=access_denied HTTP/1.1").error=="access_denied")
	var browser=StreamPeerTCP.new()
	assert(browser.connect_to_host("127.0.0.1",login.server.get_local_port())==OK)
	for i in 80:
		browser.poll()
		if browser.get_status()==StreamPeerTCP.STATUS_CONNECTED:break
		await process_frame
	assert(browser.get_status()==StreamPeerTCP.STATUS_CONNECTED)
	var cancel_request="GET /?state="+login.state+"&error=access_denied HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n"
	var results=[]
	login.finished.connect(func(sub,reason):results.append([sub,reason]))
	assert(browser.put_data(cancel_request.to_utf8_buffer())==OK)
	login.deadline=Time.get_ticks_msec()+5000
	login.set_process(true)
	for i in 80:
		await process_frame
		if not results.is_empty():break
	assert(results==[["","cancel"]])
	assert(not login.server.is_listening() and not login.active and login.verifier=="")
	if "--google-keys" in OS.get_cmdline_user_args():
		var checked=[]
		login.active=true
		login._request(Identity.JWKS,func(response):
			for jwk in response.keys:
				assert(Identity._public_key(jwk)!=null)
				checked.append(jwk.kid))
		while login.http:
			OS.delay_msec(12)
			await process_frame
		assert(not checked.is_empty())
		print("Google signing public keys loaded over HTTPS")
		login.cancel()
	login.queue_free()
	# Sign an offline test response with a one-use key. No Google user is needed.
	var crypto=Crypto.new()
	var key=crypto.generate_rsa(2048)
	var pem=key.save_to_string(true).split("\n")
	var base64=""
	for line in pem:
		if not line.begins_with("-"):base64+=line.strip_edges()
	var der=Marshalls.base64_to_raw(base64)
	assert(der.slice(-5).hex_encode()=="0203010001")
	var jwk={"alg":"RS256","use":"sig","kty":"RSA","kid":"test","n":Identity.encode(der.slice(-261,-5)),"e":"AQAB"}
	var claims={"aud":"client","iss":"https://accounts.google.com","nonce":"unique","exp":Time.get_unix_time_from_system()+3600,"sub":"game-id"}
	var jwt=sign_token(key,claims)
	assert(Identity.subject(jwt,[jwk],"client","unique")=="game-id")
	assert(Identity.subject(jwt,[jwk],"wrong","unique")=="")
	assert(Identity.subject(jwt,[jwk],"client","wrong")=="")
	assert(Identity.subject(jwt,[],"client","unique")=="")
	claims.exp=1
	assert(Identity.subject(sign_token(key,claims),[jwk],"client","unique")=="")
	print("Google loopback, PKCE, state, cancellation, signed token, audience, nonce and expiry passed")

func sign_token(key,claims):
	var header={"alg":"RS256","kid":"test"}
	var message=Identity.encode(JSON.stringify(header).to_utf8_buffer())+"."+Identity.encode(JSON.stringify(claims).to_utf8_buffer())
	return message+"."+Identity.encode(Crypto.new().sign(HashingContext.HASH_SHA256,message.sha256_buffer(),key))
