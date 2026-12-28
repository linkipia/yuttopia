extends RefCounted
const STRIPES=["fc5167","ff9837","30bbf8","8155ec","ff6aa7","05c899","6170fb","f59e15"]
const V=preload("res://game/voyage.gd")
const TOLL_ICON=72
static func spot(i:int)->Vector3:
	if i<20:
		var t=(i%5)/5.0
		var corners=[Vector3(4.15,0,4.15),Vector3(4.15,0,-4.15),Vector3(-4.15,0,-4.15),Vector3(-4.15,0,4.15)]
		return corners[i/5].lerp(corners[(i/5+1)%4],t)
	var path=V.DIAGS[0 if i<=24 else 1]
	return spot(path.front()).lerp(spot(path.back()),path.find(i)/6.0)

static func mark(i,stage):
	var board=V.BOARDS[stage]
	if i==0:return 4
	if i in V.GUIDE:return 18
	if i in board.tolls:return TOLL_ICON
	if i in board.chests:return 2
	if i in board.blooms:return 3
	if i in board.sticks:return 1
	return 0

static func district(i):
	if i>=20 or i%5==0:return -1
	return (i/5 as int)*2+int(i%5>=3)

static func inland(i):
	return [Vector3.LEFT,Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD][int(i/5)]

