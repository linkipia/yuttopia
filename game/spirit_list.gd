extends Control
## A single clipped grid. One gesture owns both drag and tap to avoid accidental
## purchases or details when the finger lifts over another card.
signal selected(index:int,scroll:float)
const COL=188
const ROW=228
const WIDTH=180
const HEIGHT=215
const DEAD_ZONE=12.0
var content
var thumb
var offset=0.0
var limit=0.0
var down=false
var touch_id=-1
var dragging=false
var start=Vector2.ZERO
var origin=0.0
var velocity=0.0
var last_ms=0
var held=-1

func build(count,initial):
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_STOP
	var total=ceilf(count/3.0)*ROW-5
	content=Control.new()
	content.mouse_filter=Control.MOUSE_FILTER_IGNORE
	content.size=Vector2(COL*3,total)
	add_child(content)
	limit=maxf(0,total-size.y)
	set_process(false)
	scroll_to(initial)

func scroll_to(value):
	offset=clampf(value,0,limit)
	content.position.y=-roundf(offset)
	if thumb and limit>0:thumb.position.y=(size.y-thumb.size.y)*offset/limit

func index_at(pos):
	if not Rect2(Vector2.ZERO,size).has_point(pos):return -1
	var x=floori(pos.x)
	var y=floori(pos.y+offset)
	var index=(y/ROW)*3+x/COL
	if x>=COL*3 or x%COL>=WIDTH or y%ROW>=HEIGHT or index>=content.get_child_count():return -1
	return index

func highlight(i):
	if held>=0:content.get_child(held).modulate=Color.WHITE
	held=i
	if held>=0:content.get_child(i).modulate=Color(0.84,0.92,1.0)

func _gui_input(event):
	# Touch is mapped to the same primary pointer as the rest of the game's HUD.
	if event is InputEventPanGesture:
		set_process(false)
		scroll_to(offset+event.delta.y*65)
		accept_event()
	elif event is InputEventScreenTouch:
		if event.pressed and touch_id==-1:
			touch_id=event.index
			begin_drag(event.position)
		elif not event.pressed and event.index==touch_id:
			touch_id=-1
			end_drag(event.position,event.canceled)
		accept_event()
	elif event is InputEventScreenDrag and event.index==touch_id:
		drag(event.position)
		accept_event()
	elif event is InputEventMouseButton and touch_id==-1:
		if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP] and event.pressed:
			set_process(false)
			scroll_to(offset+(108 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -108))
			accept_event()
			return
		if event.button_index!=MOUSE_BUTTON_LEFT:return
		accept_event()
		if event.pressed:begin_drag(event.position)
		else:end_drag(event.position,event.canceled)
	elif event is InputEventMouseMotion and down and touch_id==-1:
		drag(event.position)
		accept_event()

func begin_drag(pos):
	down=true
	dragging=false
	start=pos
	origin=offset
	velocity=0
	last_ms=Time.get_ticks_msec()
	set_process(false)
	highlight(index_at(start))

func drag(pos):
	if not down:return
	var delta_y=start.y-pos.y
	if not dragging and absf(delta_y)<DEAD_ZONE:return
	dragging=true
	highlight(-1)
	var last=offset
	scroll_to(origin+delta_y)
	var now=Time.get_ticks_msec()
	var speed=(offset-last)*1000.0/maxi(9,now-last_ms)
	velocity=lerpf(velocity,clampf(speed,-2600,2600),0.55)
	last_ms=now

func end_drag(pos,canceled):
	if not down:return
	down=false
	var pick=held
	highlight(-1)
	if canceled:return
	if not dragging and pick>=0 and start.distance_to(pos)<DEAD_ZONE and index_at(pos)==pick:
		selected.emit(pick,offset)
	elif dragging and Time.get_ticks_msec()-last_ms<100 and absf(velocity)>50:
		set_process(true)

func _process(delta):
	scroll_to(offset+velocity*delta)
	velocity*=exp(-7.0*delta)
	if absf(velocity)<16 or offset<=0 or offset>=limit:set_process(false)
