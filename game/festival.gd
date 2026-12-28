extends Node
## Short, local alternatives to the matching vault. No second entry cost.
const BLUE="122953"
const GOLD="ffca47"
const CREAM="fff3c7"
const PRIZES=[0,39,38]
const COLORS=["ffb5a1","84e6d3","c3bcff"]
var ui
var game
var d
var wheel
var wheel_icons=[]
var buttons=[]
var beats=[]
var prompt
var drum_memory=[]
var marker
var direction=1.0
var position=0.0
var hammer
var spin_button
var stage

func setup(parent):
	ui=parent
	game=ui.game
	d=game.data

func t(a,b):
	return game.text([a,b])

func title(id):
	match id:
		"wheel":return t("행운의 돌림판","Lucky wheel")
		"drum":return t("도깨비 장단","Drum echo")
		"hammer":return t("금빛 방망이","Golden strike")
	return t("도깨비의 보물 금고","Goblin vault")

func show_round():
	var id=d.encounter.round
	var p=ui.dialog("raid",title(id),1010,false)
	stage=p
	ui.panel(p,22,138,580,837,"112451",35,"d78b38",6,8)
	var glow={"wheel":"185e91","drum":"593d82","hammer":"107377"}[id]
	ui.grad(p,28,176,568,242,"112451",glow)
	ui.grad(p,28,418,568,358,glow,"112451")
	for i in 3:
		var slot=ui.group(p,40+i*183,702,177,86)
		ui.panel(slot,0,0,177,86,COLORS[i],24,"ffffff99",3,3)
		ui.icon(slot,PRIZES[i],6,11,64)
		ui.label(slot,"+"+ui.countstr(game.payout(game.LOOT[i])),68,5,101,75,30,BLUE)
	match id:
		"wheel":show_wheel(p)
		"drum":show_drums(p)
		"hammer":show_hammer(p)

func show_wheel(p):
	ui.panel(p,82,180,460,460,"5271bd",230,"c1e5ff",6,8)
	wheel=ui.group(p,312,410,0,0)
	wheel_icons.clear()
	var count=game.WHEEL.size()
	for j in count:
		var mid=TAU*j/count-PI/2
		var prize=game.WHEEL[j]
		var shape=Polygon2D.new()
		var points=PackedVector2Array([Vector2.ZERO])
		for i in 17:points.push_back(Vector2.from_angle(mid+(i/16.0-0.5)*TAU/count)*209)
		shape.polygon=points
		shape.color=Color(COLORS[prize])
		wheel.add_child(shape)
		var v=Vector2.from_angle(mid)
		var spoke=Line2D.new()
		spoke.points=PackedVector2Array([Vector2.ZERO,points[1]])
		spoke.default_color=Color("fff8ec")
		spoke.width=4
		spoke.antialiased=true
		wheel.add_child(spoke)
		var n=ui.icon(wheel,PRIZES[prize],v.x*144-46,v.y*144-46,92)
		n.pivot_offset=Vector2(46,46)
		wheel_icons.append(n)
	for j in 24:
		var v=Vector2.from_angle(j*TAU/24)*217
		ui.panel(p,307+v.x,405+v.y,10,10,"fffbea" if j%2 else "99f5ef",5)
	ui.panel(p,242,340,140,140,"263a71",70,"fff8ec",7,4)
	ui.icon(p,16,250,346,124)
	var pin=Polygon2D.new()
	pin.polygon=PackedVector2Array([Vector2(273,160),Vector2(351,160),Vector2(312,231)])
	pin.color=Color(GOLD)
	p.add_child(pin)
	ui.panel(p,293,154,38,38,"ff4b54",19,CREAM,4)
	ui.label(p,t("화살표가 가리키는 보물을 받아요","Win the prize under the pointer"),35,632,554,59,29,CREAM,BLUE,4)
	spin_button=ui.action(p,t("돌리기!","Spin!"),89,820,446,116,spin,"orange",44,13)

func rotate_wheel(angle):
	wheel.rotation=angle
	for token in wheel_icons:token.rotation=-angle

func spin():
	if ui.busy or not game.in_round("wheel"):return
	ui.busy=true
	spin_button.modulate=Color("c9ada5")
	var turns=5.0-d.encounter.segment/float(game.WHEEL.size())
	var pace=0.59 if d.fast or ui.pilot.active else 1.0
	ui.sfx("cast",1.18)
	var tw=wheel.create_tween()
	tw.tween_method(rotate_wheel,0.0,TAU*turns,2.55*pace).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	var ticks=wheel.create_tween()
	for t in [0.09,0.09,0.09,0.11,0.12,0.14,0.17,0.23,0.31,0.48]:
		ticks.tween_interval(t*pace)
		ticks.tween_callback(ui.sfx.bind("tap",1.26,-9))
	await tw.finished
	await finish(game.spin_wheel())

func show_drums(p):
	buttons.clear()
	beats.clear()
	drum_memory.clear()
	prompt=ui.label(p,t("순서를 기억하세요!","Remember the order!"),39,164,546,67,36,CREAM,BLUE,5)
	for j in 3:
		var cell=ui.group(p,99+j*148,259,128,105)
		ui.panel(cell,0,0,128,105,"1a1c48",25,"cd8aee",4,6)
		beats.append(cell)
		var b=ui.face(p,45+180*j,434,174,220,["red","green","blue"][j],33)
		ui.icon(b,42,11,15,152)
		ui.label(b,str(j+1),15,143,144,64,42,CREAM,BLUE,5)
		ui.hit(b,0,0,174,220,tap.bind(j),null,false)
		buttons.append(b)
	ui.action(p,t("한 번 더 듣기","Replay"),117,823,390,110,listen,"blue",36,42)
	listen()

func pulse(j):
	var b=buttons[j]
	b.pivot_offset=b.size*0.5
	b.scale=Vector2.ONE*1.11
	b.modulate=Color(1.4,1.4,1.0)
	var tw=b.create_tween().set_parallel()
	tw.tween_property(b,"scale",Vector2.ONE,0.245).set_trans(Tween.TRANS_BACK)
	tw.tween_property(b,"modulate",Color.WHITE,0.288)
	ui.sfx("hop",[0.70,1.05,1.52][j],-0.6)

func write_beat(index,j,right=true):
	var cell=beats[index]
	ui.clear(cell)
	ui.panel(cell,0,0,128,105,["bd3447","0b935b","1372bf"][j],25,GOLD if right else "fe5455",6)
	ui.label(cell,str(j+1) if right else "×",0,0,128,105,58,CREAM,BLUE,6)

func listen():
	if ui.busy or not game.in_round("drum"):return
	ui.busy=true
	var e=d.encounter
	drum_memory.clear()
	prompt.text=t("순서를 기억하세요!","Remember the order!")
	for cell in beats:cell.modulate=Color("ffffff46")
	await ui.delay(0.47)
	for k in 3:
		var j=e.beats[k]
		drum_memory.append(j)
		pulse(j)
		write_beat(k,j)
		beats[k].modulate=Color.WHITE
		await ui.delay(0.56)
		beats[k].modulate=Color("ffffff46")
	await ui.delay(0.23)
	for k in 3:
		var cell=beats[k]
		cell.modulate=Color.WHITE
		ui.clear(cell)
		ui.panel(cell,0,0,128,105,"171e46",25,"cf92ff",4)
		if k<e.taps.size():write_beat(k,e.taps[k],e.taps[k]==e.beats[k])
		else:ui.label(cell,"?",0,0,128,105,49,"dfb8ff",BLUE,4)
	prompt.text=t("같은 순서로 북을 쳐요!","Tap the drums in order!")
	ui.busy=false

func tap(i):
	if ui.busy or not game.in_round("drum"):return
	var step=d.encounter.taps.size()
	var correct=i==drum_memory[step]
	var r=game.tap_drum(i)
	if r.is_empty():return
	pulse(i)
	write_beat(step,i,correct)
	if not r.first:await finish(r)

func show_hammer(p):
	ui.label(p,t("보석 구간에 맞춰 쳐요!","Strike in the gem zone!"),42,173,540,65,37,CREAM,BLUE,5)
	ui.panel(p,181,256,262,251,"083955",121,"36c3ad",6)
	hammer=ui.icon(p,40,183,231,267)
	hammer.pivot_offset=Vector2(116,215)
	hammer.rotation=-0.4
	var center=d.encounter.center
	ui.panel(p,54,540,516,106,"0a2044",34,GOLD,5)
	ui.panel(p,72,554,480,78,COLORS[0],25)
	ui.panel(p,72+(center-0.225)*480,554,216,78,COLORS[1],17)
	ui.panel(p,72+(center-0.085)*480,554,81.6,78,COLORS[2],10)
	for side in [-1,1]:
		ui.icon(p,39,44+480*(center+side*0.155),564,56)
	ui.icon(p,38,39+480*center,560,66)
	marker=ui.group(p,72,527,0,0)
	ui.panel(marker,-6,0,12,131,"ffffff",5,BLUE,2,3)
	for y in [-9,113]:ui.panel(marker,-14,y,28,28,GOLD,14,CREAM,4)
	position=0.0
	direction=1.0
	ui.action(p,t("내리치기!","Strike!"),89,820,446,116,strike,"orange",43,40)

func _process(delta):
	if ui.busy or ui.modal!="raid" or not game.in_round("hammer") or not is_instance_valid(marker):return
	position+=delta*direction*0.88
	if position>=1.0 or position<=0.0:
		direction*=-1
		position=clampf(position,0,1)
	marker.position.x=72+position*480
	hammer.rotation=lerpf(-0.63,0.15,position)

func strike():
	if ui.busy or not game.in_round("hammer"):return
	var r=game.strike(position)
	if r.is_empty():return
	ui.busy=true
	ui.sfx("cast",0.85)
	var tw=hammer.create_tween()
	tw.tween_property(hammer,"rotation",1.12,0.155).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw.finished
	ui.sfx("hop",0.72)
	await finish(r)

func finish(r):
	ui.busy=true
	ui.sfx("spark",1.13)
	var coin=ui.icon(stage,PRIZES[r.detail],213,334,198)
	ui.enter(coin)
	ui.burst(Vector2(360,ui.H/2-80),PRIZES[r.detail],18)
	await ui.delay(0.86)
	ui.busy=false
	ui.visit_result(r)

func autoplay():
	match d.encounter.round:
		"wheel":spin()
		"hammer":strike()
		"drum":
			var step=d.encounter.taps.size()
			if step<drum_memory.size():tap(drum_memory[step])
