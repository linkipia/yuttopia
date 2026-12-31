extends Node
## Browser OAuth + PKCE on desktop, Credential Manager on Android.
signal finished(subject,reason)
const Identity=preload("res://game/google_identity.gd")
const AndroidSignIn=preload("res://game/google_android.gd")
const AUTH_URL="https://accounts.google.com/o/oauth2/v2/auth"
const TOKEN_URL="https://oauth2.googleapis.com/token"
var active=false
var client_id=""
var nonce=""
var state=""
var verifier=""
var redirect=""
var deadline=0
var server=TCPServer.new()
var peer:StreamPeerTCP
var peer_deadline=0
var request_line=""
var http:HTTPRequest
var android

func _ready():
	set_process(false)

func begin():
	if active:return
	active=true
	var mobile=OS.has_feature("android")
	var setting="android_web_client_id" if mobile else "desktop_client_id"
	client_id=ProjectSettings.get_setting("login/google/"+setting,"").strip_edges()
	if not client_id.ends_with(".apps.googleusercontent.com") or client_id.contains(" "):
		_finish("setup")
		return
	deadline=Time.get_ticks_msec()+180000
	nonce=Crypto.new().generate_random_bytes(32).hex_encode()
	set_process(true)
	if mobile:
		android=AndroidSignIn.new()
		if not android.start(client_id,nonce,_android_result.bind(nonce)):_finish("setup")
	else:
		var url=_authorize_url()
		if url.is_empty() or OS.shell_open(url)!=OK:_finish("error")

func _authorize_url():
	if server.listen(0,"127.0.0.1")!=OK:return ""
	redirect="http://127.0.0.1:%d/"%server.get_local_port()
	state=Crypto.new().generate_random_bytes(32).hex_encode()
	verifier=Identity.encode(Crypto.new().generate_random_bytes(48))
	return AUTH_URL+"?"+HTTPClient.new().query_string_from_dict({
		"client_id":client_id,"redirect_uri":redirect,"response_type":"code","scope":"openid",
		"state":state,"nonce":nonce,"code_challenge":Identity.encode(verifier.sha256_buffer()),
		"code_challenge_method":"S256","prompt":"select_account","access_type":"online"})

func _process(_delta):
	var now=Time.get_ticks_msec()
	if now>=deadline:
		_finish("timeout")
		return
	if not server.is_listening():return
	if not peer:
		if not server.is_connection_available():return
		peer=server.take_connection()
		peer_deadline=now+3000
		request_line=""
	peer.poll()
	if peer.get_status()!=StreamPeerTCP.STATUS_CONNECTED or now>peer_deadline:
		peer=null
		return
	var size=peer.get_available_bytes()
	if not size:return
	request_line+=peer.get_string(mini(size,8192))
	if request_line.length()>8192:
		peer=null
		return
	if not request_line.contains("\r\n\r\n"):return
	var params=_callback(request_line.get_slice("\r\n",0))
	if params.is_empty():
		peer.disconnect_from_host()
		peer=null
		return
	peer.put_data(("HTTP/1.1 200 OK\r\nContent-Type: text/plain; charset=utf-8\r\nCache-Control: no-store\r\n"+
		"Connection: close\r\n\r\nYutTopia - You can close this tab and return to the game.").to_utf8_buffer())
	_close_browser_listener()
	if params.has("error"):
		_finish("cancel" if params.error=="access_denied" else "error")
		return
	var fields={"grant_type":"authorization_code","code":params.code,"client_id":client_id,
		"code_verifier":verifier,"redirect_uri":redirect}
	var secret=OS.get_environment("YUTTOPIA_GOOGLE_DESKTOP_SECRET")
	if not secret.is_empty():fields.client_secret=secret
	_request(TOKEN_URL,_exchanged,HTTPClient.new().query_string_from_dict(fields))

func _callback(line:String):
	if state.is_empty() or not line.begins_with("GET /?"):return {}
	var params={}
	for pair in line.get_slice(" ",1).trim_prefix("/?").split("&"):
		var name=pair.get_slice("=",0)
		if params.has(name):return {}
		params[name]=pair.get_slice("=",1).uri_decode()
	if params.get("state")!=state or (not params.has("error") and params.get("code","")==""):return {}
	return params

func _request(url,callback,body=""):
	http=HTTPRequest.new()
	add_child(http)
	http.timeout=18
	http.max_redirects=0
	http.body_size_limit=65536
	http.request_completed.connect(_response.bind(http,callback),CONNECT_ONE_SHOT)
	var headers=PackedStringArray()
	if body!="":headers.append("Content-Type: application/x-www-form-urlencoded")
	if http.request(url,headers,HTTPClient.METHOD_POST if body!="" else HTTPClient.METHOD_GET,body)!=OK:_finish("error")

func _response(result,status,_headers,body,source,callback):
	if not active or source!=http:return
	http.queue_free()
	http=null
	if result!=HTTPRequest.RESULT_SUCCESS or status!=200:
		var reason="network" if result!=HTTPRequest.RESULT_SUCCESS else "http"
		if status in [400,401]:
			var failure=JSON.new()
			if failure.parse(body.get_string_from_utf8())==OK and failure.data is Dictionary:
				if failure.data.get("error") in ["invalid_client","invalid_grant","invalid_request"]:
					reason=failure.data.error
				if "client_secret" in str(failure.data.get("error_description","")):reason="client_secret_required"
		_finish(reason)
		return
	var payload=JSON.parse_string(body.get_string_from_utf8())
	if payload is Dictionary:callback.call(payload)
	else:_finish("error")

func _android_result(token,reason,attempt):
	if not active or nonce!=attempt:return
	if reason!="":_finish(reason)
	else:_exchanged({"id_token":token})

func _exchanged(payload):
	if not payload.get("id_token") is String or payload.id_token.is_empty():
		_finish("error")
		return
	_request(Identity.JWKS,_verify.bind(payload.id_token))

func _verify(payload,token):
	var sub=Identity.subject(token,payload.get("keys",[]),client_id,nonce)
	_finish("error" if sub.is_empty() else "",sub)

func cancel():
	_finish("cancel")

func _close_browser_listener():
	server.stop()
	peer=null
	request_line=""
	state=""

func _finish(reason,subject=""):
	if not active:return
	active=false
	set_process(false)
	_close_browser_listener()
	if http:
		http.cancel_request()
		http.queue_free()
		http=null
	if android:
		android.cancel()
		android=null
	verifier=""
	nonce=""
	finished.emit(subject,reason)

func _exit_tree():
	cancel()
