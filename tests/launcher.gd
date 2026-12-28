extends SceneTree
## Simulate launcher masks and check the actual mipmaps in an exported Android APK.
const DP=["mdpi","hdpi","xhdpi","xxhdpi","xxxhdpi"]
const LAYERS=["icon","icon_background","icon_foreground","icon_monochrome"]
var zip=ZIPReader.new()

func asset(tag,density):
	var file:String="res/mipmap-"+DP[density]+"-v4/"+tag+".webp"
	assert(zip.file_exists(file),file)
	var data=zip.read_file(file)
	var img=Image.new()
	var err=img.load_webp_from_buffer(data) if data[0]==82 else img.load_png_from_buffer(data)
	assert(err==OK,file)
	var extent=[48,72,96,144,192][density] if tag=="icon" else [108,162,216,324,432][density]
	assert(img.get_size()==Vector2i(extent,extent),file)
	img.convert(Image.FORMAT_RGBA8)
	return img

func preview(layers):
	var sheet=Image.create(808,216,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("152945"))
	for n in 4:
		var image=layers[0].duplicate()
		if n>0:
			var themed=n==3
			var sky=layers[1].duplicate()
			var art=layers[3 if themed else 2].duplicate()
			var r=sky.get_width()/3
			var mid=sky.get_width()/2
			if themed:
				sky.fill(Color("ccecfb"))
				for j in art.get_height():
					for i in art.get_width():
						var col=Color("064a70")
						col.a=art.get_pixel(i,j).a
						art.set_pixel(i,j,col)
			sky.blend_rect(art,Rect2i(Vector2i.ZERO,art.get_size()),Vector2i.ZERO)
			image=sky.get_region(Rect2i(mid-r,mid-r,r*2,r*2))
			var power=4 if n==2 else 2
			for j in 2*r:
				for i in 2*r:
					if pow((i+0.5-r)/r,power)+pow((j+0.5-r)/r,power)>1:
						image.set_pixel(i,j,Color.TRANSPARENT)
		image.resize(176,176,Image.INTERPOLATE_LANCZOS)
		sheet.blend_rect(image,Rect2i(0,0,176,176),Vector2i(19+n*198,20))
	assert(sheet.save_png("res://review/launcher-058.png")==OK)

func _initialize():
	var path=ProjectSettings.get_setting("application/config/icon")
	assert(path=="res://art/icon.png")
	var layers=[]
	var args=OS.get_cmdline_user_args()
	if args.is_empty():
		for p in [path,"res://art/sky.svg","res://art/adaptive.png","res://art/mono.png"]:
			var img=Image.new()
			var data=FileAccess.get_file_as_bytes(p)
			var err=img.load_svg_from_buffer(data) if p.ends_with(".svg") else img.load_png_from_buffer(data)
			assert(err==OK,p)
			img.convert(Image.FORMAT_RGBA8)
			layers.append(img)
	else:
		assert(zip.open(args[0])==OK)
		for i in DP.size():
			for tag in LAYERS:
				var img=asset(tag,i)
				if i==4:layers.append(img)
		zip.close()
		print("All 20 APK launcher resources loaded")
	for n in [2,3]:
		var pic=layers[n]
		var farthest=0.0
		var clipped=0
		for j in pic.get_height():
			for i in pic.get_width():
				if pic.get_pixel(i,j).a<0.5:continue
				var dist=Vector2(i-215.5,j-215.5).length()
				farthest=maxf(dist,farthest)
				if dist>132:clipped+=1
		print(LAYERS[n]," maximum visible radius ",farthest," pixels beyond 132px circle ",clipped)
		assert(clipped==0,"Launcher art outside the adaptive icon safe area")
	preview(layers)
	print("Icon preview complete")
	quit()
