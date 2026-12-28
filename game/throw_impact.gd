extends Control
## Draw behind the sticks. The popup owns the whole effect, including its tween.
const COLORS=["ffadaf","ffedab","87f6de","9fe8ff","ffdc59","ffbf57"]
var tint="ffffff"
var rank=0
var star:Texture2D
var progress=0.0:
	set(value):
		progress=value
		queue_redraw()

func play(result,pace,star_icon):
	rank=result
	star=star_icon
	tint=COLORS[result]
	create_tween().tween_property(self,"progress",1.0,(0.66 if rank>=4 else 0.5)*pace)

func _draw():
	if progress<=0.0 or progress>=1.0:return
	var bonus=rank>=4
	var p=1.0-pow(1.0-progress,3.0)
	var color=Color(tint)
	var reach=250+rank*14
	var radius=95+p*(reach-95)
	var fade=1.0-progress
	draw_circle(Vector2.ZERO,radius,Color(color,0.17*fade))
	draw_arc(Vector2.ZERO,radius,0,TAU,80,Color(color,0.9*fade*fade),3+10*fade,true)
	if bonus:
		draw_arc(Vector2.ZERO,radius*0.8,0,TAU,80,Color("fff6cb",0.67*fade),5*fade,true)
		var n=7 if rank==4 else 9
		for k in n:
			var angle=lerpf(-PI-0.42,0.42,k/float(n-1))
			var center=Vector2.from_angle(angle)*(radius-18+24*(k%2))
			var extent=Vector2.ONE*(53+17*(k%2))*sin(PI*sqrt(progress))
			draw_texture_rect(star,Rect2(center-extent/2,extent),false)
	var count=12+rank*2
	for i in count:
		var direction=Vector2.from_angle(TAU*(i+0.5)/count)
		if direction.y>0.61:continue
		var at=direction*(radius+15+(i%3)*16)
		var light=Color(Color.WHITE if i%2 else color,fade)
		if i%3==1 or (bonus and i%4==0):
			var s=(15+rank*2.0)*sin(PI*sqrt(progress))
			var spark=PackedVector2Array()
			for j in 8:
				spark.append(at+Vector2.from_angle(j*PI/4.0+progress*0.48)*s*(0.28 if j%2 else 1.0))
			draw_colored_polygon(spark,light)
		else:
			var tip=at+direction*(42+rank*6)*fade
			draw_line(at,tip,light,3+6*fade,true)
			draw_circle(tip+direction*14,4*fade,light)
