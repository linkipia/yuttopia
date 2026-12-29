extends RefCounted
## Local checkout prototype. No billing SDK, network or ad tracking.
const CHARGES=[[30,1100],[100,3300],[300,8800],[1000,25000]]
const STYLES=[
	["선비 백호","Scholar Tiger",2200],["황금 청룡","Golden Dragon",5500],
	["벚꽃 주작","Spring Phoenix",3300],["선장 현무","Captain Turtle",3300]]
const PACKS=[
	["첫 여행 꾸러미","First journey",1100,{"energy":50,"stars":6,"passes":2}],
	["도깨비 보따리","Goblin bundle",3300,{"energy":90,"stars":18,"passes":6}],
	["왕의 행차 세트","Royal parade",9900,{"energy":300,"stars":48,"passes":12}]]
const PASS_COST=5900
const SPIRIT_COST=1100
const RENAME_COST=1100
# Append only. Saved claim IDs use twice the tier index plus the bonus flag.
# Each row holds points, item, free quantity and bonus quantity.
const TIERS=[
	[5,"stars",1,3],[15,"passes",1,3],[30,"energy",2,8],[60,"stars",2,6],[100,"energy",3,20],
	[120,"stars",2,5],[140,"passes",1,3],[160,"energy",3,10],[180,"stars",3,8],[200,"energy",5,22],
	[220,"passes",2,4],[240,"stars",4,10],[260,"energy",4,12],[280,"passes",2,5],[300,"energy",8,30]]
const ICONS={"stars":13,"passes":32,"energy":30,"guards":18,"income":0}
const ADS=["energy","passes","guards","income"]
var game
var d
var pending={}
var sequence=0

func _init(run):
	game=run
	d=run.data

func item_name(key):
	return game.text({"stars":["신수 별","Stars"],"passes":["방문권","Visits"],"energy":["윷","Throws"],
		"guards":["해태","Guard"],"income":["마을 수익","Town income"]}[key])

func ad_value(i):
	return [5,1,1,game.income()*2][i]

func available(kind,i):
	match kind:
		"rename":return d.intro==game.Intro.DONE and d.nickname!="" and i!=d.nickname and game.valid_name(i)
		"charge":return i in range(CHARGES.size())
		"spirit":return not game.locked() and i in range(game.BEASTS.size()) and d.beasts[i]==0
		"skin":return not game.locked() and i in range(4) and not d.outfits[i]
		"pack":return not game.locked() and i in range(PACKS.size()) and not d.packs.has(i)
		"pass":return i==0 and not d.gold_pass
		"ad":return i in range(4) and (i!=2 or d.guards<game.MAX_GUARD) and (i!=3 or game.income()>0)
	return false

func price(kind,i):
	match kind:
		"rename":return RENAME_COST
		"charge":return CHARGES[i][1]
		"spirit":return SPIRIT_COST
		"skin":return STYLES[i][2]
		"pack":return PACKS[i][2]
		"pass":return PASS_COST
	return 0

func offer(kind,i):
	cancel()
	if not available(kind,i):return -1
	sequence+=1
	pending={"kind":kind,"index":i,"id":sequence}
	return sequence

func cancel():
	pending={}

func equip(i,on):
	if game.locked() or i not in range(4) or not d.outfits[i] or d.beasts[i]==0:return false
	d.worn[i]=on
	game.recruit(i)
	game.save()
	return true

func grant_skin(i):
	d.outfits[i]=true
	d.worn[i]=true
	game.recruit(i)

func confirm(id):
	if pending.is_empty() or pending.id!=id:return false
	var kind=pending.kind
	var i=pending.index
	cancel()
	if not available(kind,i):return false
	if kind!="rename":game.claim_starter()
	match kind:
		"rename":d.nickname=i
		"ad":
			if i==3:
				d.coins+=game.income()*2
				d.banked=0
				d.income=int(Time.get_unix_time_from_system())
			else:d[ADS[i]]+=ad_value(i)
		"charge":d.energy+=CHARGES[i][0]
		"spirit":game.recruit(i)
		"skin":grant_skin(i)
		"pack":
			var items=PACKS[i][3]
			for key in items:d[key]+=items[key]
			d.packs.append(i)
		"pass":d.gold_pass=true
	game.save()
	return true

func earned(i,gold):
	return i in range(TIERS.size()) and d.tour_points>=TIERS[i][0] and (not gold or d.gold_pass) and not d.claimed_tiers.has(i*2+int(gold))

func claim_all():
	var result={}
	for i in TIERS.size():
		for gold in [false,true]:
			if not earned(i,gold):continue
			var key=TIERS[i][1]
			var n=TIERS[i][2+int(gold)]
			d[key]+=n
			d.claimed_tiers.append(i*2+int(gold))
			result[key]=result.get(key,0)+n
	if not result.is_empty():game.save()
	return result
