extends RefCounted
## Google OpenID Connect. The signing keys come only from Google's HTTPS JWKS endpoint.
const JWKS="https://www.googleapis.com/oauth2/v3/certs"

static func encode(bytes:PackedByteArray)->String:
	return Marshalls.raw_to_base64(bytes).replace("+","-").replace("/","_").replace("=","")

static func decode(value:String)->PackedByteArray:
	var base=value.replace("-","+").replace("_","/")
	return Marshalls.base64_to_raw(base+"=".repeat((4-base.length()%4)%4))

# Convert the public RSA components from JWK to the format accepted by CryptoKey.
static func _der(tag:int,bytes:PackedByteArray)->PackedByteArray:
	var n=bytes.size()
	var head=PackedByteArray([tag])
	if n<128:head.append(n)
	elif n<256:head.append_array(PackedByteArray([0x81,n]))
	else:head.append_array(PackedByteArray([0x82,n>>8,n&255]))
	return head+bytes

static func _integer(bytes:PackedByteArray)->PackedByteArray:
	if bytes[0]&128:bytes.insert(0,0)
	return _der(2,bytes)

static func _public_key(jwk):
	var n=decode(jwk.get("n",""))
	var e=decode(jwk.get("e",""))
	if n.size()<256 or n.size()>1024 or e.is_empty() or e.size()>8:return null
	var rsa=_der(48,_integer(n)+_integer(e))
	var algorithm="300d06092a864886f70d0101010500".hex_decode()
	var der=_der(48,algorithm+_der(3,PackedByteArray([0])+rsa))
	var pem="-----BEGIN PUBLIC KEY-----\n"+Marshalls.raw_to_base64(der)+"\n-----END PUBLIC KEY-----\n"
	var key=CryptoKey.new()
	return key if key.load_from_string(pem,true)==OK else null

static func subject(jwt:String,keys:Array,audience:String,nonce:String)->String:
	var parts=jwt.split(".")
	if audience=="" or nonce=="" or parts.size()!=3 or jwt.length()>16384:return ""
	var header=JSON.parse_string(decode(parts[0]).get_string_from_utf8())
	if not header is Dictionary or header.get("alg")!="RS256" or not header.get("kid") is String:return ""
	for jwk in keys:
		if not jwk is Dictionary or jwk.get("kid")!=header.kid or jwk.get("kty")!="RSA" or jwk.get("alg")!="RS256" or jwk.get("use")!="sig":continue
		var key=_public_key(jwk)
		var digest=(parts[0]+"."+parts[1]).sha256_buffer()
		if not key or not Crypto.new().verify(HashingContext.HASH_SHA256,digest,decode(parts[2]),key):return ""
		var claims=JSON.parse_string(decode(parts[1]).get_string_from_utf8())
		if not claims is Dictionary or claims.get("iss") not in ["accounts.google.com","https://accounts.google.com"]:return ""
		if claims.get("aud")!=audience or claims.get("nonce")!=nonce:return ""
		if float(claims.get("exp",0))<=Time.get_unix_time_from_system():return ""
		return claims.sub if claims.get("sub") is String else ""
	return ""
