@tool
extends EditorPlugin

class SignInExport extends EditorExportPlugin:
	func _get_name():
		return "YutTopiaGoogleSignIn"

	func _supports_platform(platform):
		return platform is EditorExportPlatformAndroid

	func _get_android_dependencies(_platform,_debug):
		return PackedStringArray([
			"androidx.credentials:credentials:1.5.0",
			"androidx.credentials:credentials-play-services-auth:1.5.0",
			"com.google.android.libraries.identity.googleid:googleid:1.1.1"])

var exporter=SignInExport.new()

func _enter_tree():
	add_export_plugin(exporter)

func _exit_tree():
	remove_export_plugin(exporter)
