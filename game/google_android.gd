extends RefCounted
## Godot 4.7 Java bridge. The export plugin supplies the AndroidX dependencies.
const GOOGLE="com.google.android.libraries.identity.googleid."
const CREDENTIALS="androidx.credentials."
var result:Callable
var cancellation
var proxy

func start(client_id,nonce,callback):
	if not Engine.has_singleton("AndroidRuntime") or not Engine.has_singleton("JavaClassWrapper"):return false
	var runtime=Engine.get_singleton("AndroidRuntime")
	var java=Engine.get_singleton("JavaClassWrapper")
	var activity=runtime.getActivity()
	var manager_class=java.wrap(CREDENTIALS+"CredentialManager")
	var option_class=java.wrap(GOOGLE+"GetSignInWithGoogleOption$Builder")
	var request_class=java.wrap(CREDENTIALS+"GetCredentialRequest$Builder")
	if not activity or not manager_class or not option_class or not request_class:return false
	var option=_builder(option_class,"GetSignInWithGoogleOption",[client_id])
	var request=_builder(request_class,"GetCredentialRequest",[])
	if not option or not request:return false
	var manager=manager_class.create(activity)
	var credential=option.setNonce(nonce).build()
	if not manager or not credential:return false
	var query=request.addCredentialOption(credential).build()
	var executor=java.wrap("androidx.core.content.ContextCompat").getMainExecutor(activity)
	cancellation=java.wrap("android.os.CancellationSignal").CancellationSignal()
	proxy=java.create_proxy(self,[CREDENTIALS+"CredentialManagerCallback"])
	if not query or not executor or not cancellation or not proxy:return false
	result=callback
	manager.getCredentialAsync(activity,query,cancellation,executor,proxy)
	return not java.get_exception()

func _builder(type_,outer,args):
	for name in ["Builder",outer+"$Builder"]:
		if type_.has_java_method(name):return type_.callv(name,args)
	return null

func onResult(response):
	var java=Engine.get_singleton("JavaClassWrapper")
	var token_class=java.wrap(GOOGLE+"GoogleIdTokenCredential")
	var credential=response.getCredential()
	if credential and credential.getType()==token_class.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL:
		var google=token_class.createFrom(credential.getData())
		if google:
			result.call_deferred(google.getIdToken(),"")
			return
	result.call_deferred("","error")

func onError(error):
	var kind=str(error.getType()) if error else ""
	result.call_deferred("","cancel" if kind.contains("CANCELLATION") else "error")

func cancel():
	if cancellation:cancellation.cancel()
	proxy=null
