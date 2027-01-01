extends Node
## A local demonstration. The live board, RNG, inventory and turn stay untouched.
const INK="213853"
const MUTED="45627c"
const JADE="007969"
const MASKS=[2,6,7,15,0,1]
const PITCH=74
var ui
var cards=[]
var tiles=[]
var runner
var hint
var motion

func setup(parent,p):
	ui=parent
	ui.label(p,ui.t("윷놀이는 윷가락 네 개를 던지는 한국 놀이예요.","Yut is a Korean game played with four sticks."),23,137,578,45,28,MUTED)
	ui.label(p,ui.t("X가 보이는 윷을 세어 보세요.","Count the sticks showing X marks."),23,183,578,45,29,JADE)
	for j in MASKS.size():
		var mask=MASKS[j]
		var result=ui.game.throw_result(mask)
		var card=ui.group(p,29+191*(j%3),240+158*(j/3),183,147)
		var frame=ui.panel(card,0,0,183,147,"f2f6fa",24,"dae7ee",2,3)
		cards.append(frame)
		var graphic=ui.group(card,0,0,183,96)
		graphic.draw.connect(draw_sticks.bind(graphic,mask))
		var value="+%d"%result if result>0 else "-1"
		var txt=ui.game.text(ui.game.CAST[result])
		ui.label(card,txt,8,93,107,47,30,INK)
		ui.label(card,value,113,93,61,47,33,"c6463d" if result==0 else JADE)
		ui.hit(card,0,0,183,147,preview.bind(j),card).accessibility_name=txt+" "+value
	ui.label(p,ui.t("그림을 눌러 말의 움직임을 확인해요","Tap a picture to see how your piece moves"),24,558,576,46,26,MUTED)
	var board=ui.surface(p,29,612,566,182,"e0f4f2","a4e4dd",28)
	hint=ui.label(board,"",10,5,546,57,31,INK)
	for j in 7:
		var tile=ui.group(board,29+PITCH*j,92,64,64)
		var box=ui.panel(tile,0,0,64,64,"fffefa",19,"ffffff",3,4)
		tiles.append(box)
		if j==1:ui.label(tile,ui.t("출발","Home"),2,0,60,64,24,JADE)
		else:ui.label(tile,"-1" if j==0 else "+"+str(j-1),0,0,64,64,26,"c6463d" if j==0 else INK)
	runner=ui.icon(board,ui.portrait(ui.d.team[0]),98,78,74)
	var tips=[
		[30,ui.t("윷·모가 나오거나 주머니를 잡으면 한 번 더!","Roll Yut or Mo, or catch a pouch, to toss again!")],
		[9,ui.t("내 말끼리 만나면 업고 함께 움직여요.","Land on your own piece to move together.")],
		[5,ui.t("위쪽 모서리와 중앙에서 지름길을 골라요.","Take shortcuts at the top corners or the center.")]]
	for j in tips.size():
		var y=818+58*j
		ui.icon(p,tips[j][0],41,y-2,55)
		ui.label(p,tips[j][1],106,y,476,51,26,INK,"",0,0)
	preview(2)

func wood(c,r):
	var box=StyleBoxFlat.new()
	box.bg_color=Color(c)
	box.set_corner_radius_all(r)
	return box

func draw_sticks(canvas,mask):
	# Match the direction and X markings of the four 3D sticks.
	var rim=wood("bb6030",9)
	var flat_side=wood("ffe4ac",8)
	var round_side=wood("eb9036",8)
	var gleam=wood("ffc871",6)
	for j in 4:
		var x=29+j*33
		var flat=mask&(1<<j)
		canvas.draw_style_box(rim,Rect2(x,15,24,73))
		canvas.draw_style_box(flat_side if flat else round_side,Rect2(x+1,16,22,68))
		if flat:
			for y in [20,80]:canvas.draw_line(Vector2(x+4,y),Vector2(x+20,y),Color("e5a868"),2.5)
			for y in [31,50,69]:
				for sign_x in [-1,1]:
					var center=Vector2(x+12,y)
					var half=Vector2(sign_x*5,6)
					canvas.draw_line(center-half,center+half,Color("9d3220"),3.7,true)
		else:
			canvas.draw_style_box(gleam,Rect2(x+4,17,12,65))
			canvas.draw_line(Vector2(x+8,22),Vector2(x+8,66),Color("ffe6a6"),3,true)

func preview(j):
	if motion and motion.is_valid():motion.kill()
	var result=ui.game.throw_result(MASKS[j])
	for k in cards.size():
		var style=cards[k].get_theme_stylebox("panel")
		style.bg_color=Color("d2f8eb" if k==j else "f2f6fa")
		style.border_color=Color("00a68f" if k==j else "dae7ee")
		style.set_border_width_all(4 if k==j else 2)
	for k in tiles.size():light(k,false)
	var phrase=ui.t("앞으로 %d칸","Move forward %d")%result
	if result==0:phrase=ui.t("맨 왼쪽에만 X가 보이면 뒤로 1칸","Only the left stick shows X marks. Go back 1.")
	elif result==5:phrase=ui.t("X가 없으면 앞으로 5칸","No X marks. Move forward 5.")
	hint.text=ui.game.text(ui.game.CAST[result])+"  ·  "+phrase
	var font=ui.typeface(hint.text)
	var width=font.get_string_size(hint.text,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x
	hint.add_theme_font_size_override("font_size",clampi(floori(30*530/maxf(width,1.0)),15,30))
	var direction=1 if result else -1
	runner.position=Vector2(98,78)
	motion=runner.create_tween()
	motion.tween_interval(0.23)
	for i in maxi(1,result):
		var tile=1+direction*(i+1)
		var dest=24+tile*PITCH
		motion.tween_property(runner,"position",Vector2(dest-direction*PITCH*0.5,54),0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		motion.tween_property(runner,"position",Vector2(dest,78),0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		motion.tween_callback(light.bind(tile,true))

func light(k,on):
	var style=tiles[k].get_theme_stylebox("panel")
	style.bg_color=Color(("ffd5bf" if k==0 else "78ebc3") if on else "fffefa")
	style.border_color=Color(("f68361" if k==0 else "00ae94") if on else "ffffff")
