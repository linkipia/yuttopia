extends SceneTree
## Package one mascot at the project and Android launcher densities.
const ORIGINAL="res://tools/launcher/hori.png"
const SKY="res://art/sky.svg"
const THEME="res://tools/launcher/themed.svg"

func svg(path,scale=1.0):
	var img=Image.new()
	assert(img.load_svg_from_string(FileAccess.get_file_as_string(path),scale)==OK)
	return img

func png(img,path):
	assert(img.save_png("res://"+path)==OK)

func sprite(src,n):
	var icon=src.duplicate()
	icon.resize(n,n,Image.INTERPOLATE_LANCZOS)
	return icon

func overlay(canvas,front,shift=Vector2i.ZERO):
	var offset=(canvas.get_size()-front.get_size())/2 + shift
	canvas.blend_rect(front,Rect2i(Vector2i.ZERO,front.get_size()),offset)

func _initialize():
	var source=Image.load_from_file(ORIGINAL)
	assert(source and source.get_width()==source.get_height() and source.detect_alpha()!=Image.ALPHA_NONE)
	source.convert(Image.FORMAT_RGBA8)
	var front=Image.create(432,432,false,Image.FORMAT_RGBA8)
	overlay(front,sprite(source,236),Vector2i(2,-3))
	png(front,"art/adaptive.png")
	var mono=sprite(svg(THEME,3.0),432)
	png(mono,"art/mono.png")
	var xml=FileAccess.get_file_as_string(SKY).replace('viewBox="0 0 432 432"','viewBox="72 72 288 288"')
	xml=xml.replace('<rect width="432" height="432"','<rect x="72" y="72" width="288" height="288" rx="56"')
	var main=Image.new()
	assert(main.load_svg_from_string(xml,3.0)==OK)
	overlay(main,sprite(source,1280))
	png(sprite(main,512),"art/icon.png")
	print("Launcher source ",source.get_size()," adaptive ",front.get_used_rect()," themed ",mono.get_used_rect())
	quit()
