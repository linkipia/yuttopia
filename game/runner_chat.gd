extends Node
## Cosmetic taps use no turns, saved progress or gameplay RNG.
const LINES=[
	[["어흥! 아, 간지러!","Rawr! That tickles!"],["내가 먼저 갈래!","Me first!"],["이번엔 모다, 어흥!","Give me a Mo!"]],
	[["당근은 챙겼지?","Got my carrots?"],["깡총! 한 번 더!","Hop! One more!"],["두 귀로 듣고 있어!","I’m all ears!"]],
	[["쉿, 지름길 찾았어!","Psst! A shortcut!"],["내 꼬리도 한 칸이야?","Does my tail count?"],["나 잡아 봐라!","Catch me if you can!"]],
	[["한 바퀴 돌고 낮잠!","One lap, then a nap!"],["꿀 냄새가 나는데?","Do I smell honey?"],["나도 업어 줘…","Carry me too…"]]]
const TAPS=3
const GAP_MS=2200
var ui
var last=-1
var last_ms=0
var taps=0
var previous=[-1,-1,-1,-1]
var bubble

func setup(parent):
	ui=parent

func reset():
	taps=0
	last=-1
	hide_bubble()

func hide_bubble():
	if is_instance_valid(bubble):
		bubble.hide()
		bubble.queue_free()
	bubble=null

func pat(i,point):
	if ui.section!="board" or ui.busy or ui.modal!="" or ui.pilot.active or ui.game.locked():return
	var now=Time.get_ticks_msec()
	if last!=i or now-last_ms>GAP_MS:
		taps=0
		hide_bubble()
	last=i
	last_ms=now
	taps+=1
	ui.table.pat(i)
	ui.sfx("hop",[1.08,1.29,1.17,0.82][i]+0.07*taps,-8)
	if taps<TAPS:return
	taps=0
	# Use a mix of universal lines plus a species-specific line where it fits.
	var id=ui.d.team[i]
	var pool=[LINES[0][1],LINES[1][1],LINES[2][0],LINES[2][2],LINES[3][0],LINES[3][2]]
	if id in [0,8,10]:pool.append(LINES[0][0])
	if id in [5,9]:pool.append(LINES[1][2])
	if id in [5,8,9,10,14]:pool.append(LINES[2][1])
	var index=randi_range(0,pool.size()-1)
	if index==previous[i]:index=(index+1)%pool.size()
	previous[i]=index
	say(i,point,ui.game.text(pool[index]))

func say(i,point,words):
	hide_bubble()
	var w=clampf(ui.typeface(words).get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,31).x+103,222,425)
	var h=79
	var x=clampf(point.x-w*0.5,12,708-w)
	var below=point.y+ui.table_y-ui.top<365
	var y=point.y+67 if below else point.y-89-h
	var tip=clampf(point.x-x,32,w-32)
	bubble=ui.group(ui.choice_layer,x,y,w,h)
	var edge="57304a"
	var fill="fff9dd"
	ui.panel(bubble,0,4,w,h,"763f4b",31,"",0,5)
	ui.panel(bubble,0,0,w,h,fill,31,edge,4)
	var tail_y=0 if below else h
	var side=-1 if below else 1
	for inset in [0,1]:
		var triangle=Polygon2D.new()
		var radius=21-5*inset
		var base=tail_y-side*(4+inset)
		triangle.polygon=PackedVector2Array([Vector2(tip-radius,base),Vector2(tip,tail_y+side*(21-6*inset)),Vector2(tip+radius,base)])
		triangle.color=Color(fill if inset else edge)
		bubble.add_child(triangle)
	ui.panel(bubble,11,10,59,59,ui.game.COATS[i],30,"ffffff",3)
	ui.icon(bubble,ui.portrait(ui.d.team[i]),14,11,54)
	ui.label(bubble,words,77,0,w-92,h,31,edge)
	bubble.pivot_offset=Vector2(tip,tail_y)
	bubble.scale=Vector2.ONE*0.45
	var anim=bubble.create_tween()
	anim.tween_property(bubble,"scale",Vector2.ONE,0.23).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	anim.tween_interval(2.15)
	anim.tween_property(bubble,"modulate:a",0.0,0.25)
	anim.tween_callback(bubble.queue_free)
