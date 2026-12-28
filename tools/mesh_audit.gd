extends SceneTree

func _initialize():
	var groups={}
	var savings=0
	var total=0
	for key in ["park","town","place_"]:
		var n=0
		var bytes=0
		for f in DirAccess.get_files_at("res://models"):
			if not f.begins_with(key) or not f.ends_with(".res"):continue
			var mesh=load("res://models/"+f)
			var ctx=HashingContext.new()
			ctx.start(HashingContext.HASH_SHA256)
			ctx.update(var_to_bytes(mesh.surface_get_arrays(0)))
			var id=ctx.finish().hex_encode()
			total+=1
			if groups.has(id):
				n+=1
				bytes+=FileAccess.open("res://models/"+f,FileAccess.READ).get_length()
			else:groups[id]=f
		print(key," identical arrays ",n," bytes ",bytes)
		savings+=bytes
	print("Total ",total," unique ",groups.size()," possible savings ",savings)
	quit()
