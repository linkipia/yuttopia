extends RefCounted
## A local profile selector. It never grants access to a remote account.
const SESSION="user://login.json"

static func guest():
	return {"provider":"guest","key":Crypto.new().generate_random_bytes(32).hex_encode()}

static func google(subject:String):
	if subject.is_empty() or subject.length()>255:return {}
	return {"provider":"google","key":("google:"+subject).sha256_text()}

static func valid(account):
	if not account is Dictionary or account.get("provider") not in ["google","guest"]:return false
	var key=account.get("key")
	return key is String and key.length()==64 and key.is_valid_hex_number(false) and key==key.to_lower() and key[0] not in ["+","-"]

static func slot(account):
	return "user://%s_%s.save"%[account.provider,account.key] if valid(account) else ""

static func current():
	if not FileAccess.file_exists(SESSION):return {}
	var f=FileAccess.open(SESSION,FileAccess.READ)
	if not f or f.get_length()>512:return {}
	var json=JSON.new()
	if json.parse(f.get_as_text())!=OK:return {}
	var account=json.data
	if not valid(account):return {}
	return {"provider":account.provider,"key":account.key}

static func remember(account):
	if not valid(account):return false
	var f=FileAccess.open(SESSION+".tmp",FileAccess.WRITE)
	if not f:return false
	f.store_string(JSON.stringify({"provider":account.provider,"key":account.key}))
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	return ok and DirAccess.rename_absolute(SESSION+".tmp",SESSION)==OK
