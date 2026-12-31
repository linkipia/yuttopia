extends SceneTree

const Match=preload("res://game/voyage.gd")
const Track=preload("res://game/track.gd")
var checks=0
var bad=0
func check(ok,msg):
	checks+=1
	if not ok:
		bad+=1
		if bad<7:push_error(msg)

func check_boards():
	var g=Match.new()
	g.start(true)
	var d=g.data
	var seen=[]
	for stage in 8:
		d.stage=stage
		var tiles=g.tiles()
		check(tiles.sticks not in seen and tiles.sticks.size()<=3,"Distinct throw tile layout")
		seen.append(tiles.sticks)
		var taken=[0,5,10,15]
		for kind in tiles:
			for p in tiles[kind]:
				check(p in range(1,29) and p not in taken,"Tile overlap")
				taken.append(p)
				var icon={"sticks":1,"blooms":3,"chests":2,"tolls":Track.TOLL_ICON}[kind]
				check(Track.mark(p,stage)==icon,"Board artwork agrees with rules")
				d.slots=[p-1,0,0,0]
				d.via=[-1,-1,-1,-1]
				if p>=20:
					var lane=0 if p<=24 else 1
					d.slots[0]=Match.DIAGS[lane][Match.DIAGS[lane].find(p)-1]
					d.via[0]=lane
				d.foes=[3,8,18]
				d.pending=1
				d.turn_rate=3
				d.coins=9999
				var start=d.slots[0]
				var result=g.move(0,p>=20 and (start in [5,10] or (start==22 and p==27)))
				check(result.p==p and result.toll==(kind=="tolls"),"Expected landing")
				match kind:
					"sticks":check(result.extra==1,"Stick reward")
					"blooms":check(result.petals==4,"Bloom reward")
					"chests":
						check(d.puzzle.size()==6,"Chest opens pairs")
						d.puzzle=[]
					"tolls":
						check(result.coins==-g.board_pay(100)*3 and d.coins==9999+result.coins,"Exact toll")
						check(not g.is_toll(p),"An occupied toll is hidden and free")
	d.stage=0
	g.recruit(7)
	d.slots=[8,8,0,0]
	d.foes=[3,11,18]
	d.pending=1
	d.coins=7
	check(g.toll_cost()==7 and g.move(0,false).coins==-7 and d.coins==0,"Toll capped by wallet")
	d.slots=[8,9,0,0]
	d.pending=1
	check(g.move(0,false).coins>0,"Stacking waives toll")
	d.slots=[8,0,0,0]
	d.foes[0]=9
	d.pending=1
	check(not g.is_toll(9) and g.move(0,false).coins>0,"Capture waives toll")

func _initialize():
	check_boards()
	var g=Match.new()
	g.start(true)
	var d=g.data
	g.claim_starter()
	g.unlock_country(0)
	d.slots=[0,4,11,16]
	check(g.toss() and d.pending==3 and d.energy==11,"First throw")
	check(not g.toss(),"Can't roll twice")
	check(g.move(0,false).rival==0 and d.free==1,"First catch")
	d.rotation=["vault"]
	check(g.mission("raid") and not g.mission("inspect"),"Mission locks")
	check(g.open_safe(0).first and g.open_safe(0).is_empty(),"No repeat pick")
	var loot={}
	for i in range(1,7):
		loot=g.open_safe(i)
		if d.raid<0:break
	check(loot.money>0 and g.open_safe(2).is_empty(),"Exactly one payout")
	check(g.toss() and d.energy==11,"Free toss")
	d.pending=1
	var r=g.move(0,false)
	check(r.joined and r.mult==2 and r.deed==2 and g.pair_count(1)==2,"Property set + stack")
	d.pending=1
	g.move(0,false)
	d.pending=3
	check(g.route(0,true).steps==[20,21,22],"Diagonal to center")
	check(g.route(0,false).steps==[6,7,8],"Outer road")
	g.move(0,true)
	check(d.slots[0]==22 and d.slots[1]==22 and d.tries==5,"Combo keeps runners together")
	while not d.puzzle.is_empty():
		var a=0
		while d.found.has(a):a+=1
		var b=d.puzzle.rfind(d.puzzle[a])
		g.pair(a,b)
	check(d.tries==0 and d.found.is_empty(),"Puzzle clear")
	d.pending=3
	check(g.route(0,true).steps==[27,28,0],"Fast way home")
	check(g.route(0,false).steps==[23,24,15],"Long diagonal")
	var before=d.flowers
	r=g.move(0,true)
	check(r.lap and d.laps==2 and g.group(0).size()==1,"Lap and split")
	check(r.petals==8 and d.flowers==before+8,"Lap blooms scale with stacked runners")
	check(d.notice.get("guarded",false) and d.guards==2 and not g.toss(),"Counter reported after three turns")
	g.acknowledge()
	d.pending=0
	check(g.options(0).is_empty(),"Home cannot move backwards")
	check(g.gift() and not g.gift(),"Daily gift")
	d.coins=999999
	for k in 5:
		while d.build[k]<5:
			if not g.buy(k):break
	check(g.travel() and d.stage==1 and d.lots.is_empty() and g.progress()==0,"Region change")
	d.slots[0]=19
	d.pending=1
	d.flowers=11
	r=g.move(0,false)
	check(r.lap and r.petals==4 and d.flowers==15 and g.flower_goal()==12,"Single lap can overflow the flower meter")
	check(g.flower_gift()==350 and d.flowers==3 and g.flower_gift()==0,"Opening a chest preserves overflow")
	d.flowers=3*g.flower_goal()
	check(g.flower_gift()==3*350 and d.flowers==0 and g.flower_gift()==0,"Exact multiples redeem every chest once")
	var energy=d.energy
	check(g.claim(4) and d.energy==energy and not g.claim(4),"Quest pays coins only once")
	d.energy=1
	d.last=int(Time.get_unix_time_from_system())-607
	g.refresh()
	check(d.energy==3,"Recharge")
	d.income=int(Time.get_unix_time_from_system())-40000
	check(g.collect()==480*5 and g.collect()==0,"Offline income cap")
	check(g.claim(1) and not g.claim(1),"Quest claimed once")
	var rolls=[0,0,0,0,0,0]
	d.pending=-1
	for i in 10000:
		d.energy=50
		if not g.toss():
			check(false,"No valid toss")
			break
		rolls[d.pending]+=1
		var candidates=[]
		for k in 4:
			if g.options(k).size()>0:candidates.append(k)
		if candidates.is_empty():
			check(false,"Dead end")
			break
		var k=candidates[g.rng.randi_range(0,candidates.size()-1)]
		var shortcut=g.options(k).size()==2 and g.rng.randf()<0.5
		var result=g.move(k,shortcut)
		check(not result.is_empty() and result.p in range(29) and d.coins>=0 and (result.coins<=0)==result.toll,"Move and signed payout")
		check(d.lots.size()<=16 and d.pending==-1,"Lot count")
		for p in d.foes:check(not d.slots.has(p) and d.foes.count(p)==1,"Rival placement")
		if d.parade>0:g.acknowledge()
		if not d.notice.is_empty():g.acknowledge()
		if d.raid!=-1:
			if g.rng.randi_range(0,1)==0:
				g.mission("raid")
				match d.encounter.round:
					"vault":
						for safe_id in 7:g.open_safe(safe_id)
					"drum":
						for beat in 3:g.tap_drum(beat)
					"wheel":g.spin_wheel()
					"hammer":g.strike(0.5)
			else:
				g.mission("inspect")
				g.inspect(g.rng.randi_range(0,4))
			check(d.npc.gold>=0 and d.npc.build.min()>=1 and d.npc.build.max()<=5,"Stable practice village")
		while not d.puzzle.is_empty():
			var available=[]
			for j in 6:
				if not d.found.has(j):available.append(j)
			g.pair(available[0],available[1])
		while d.flowers>=g.flower_goal():g.flower_gift()
	check(rolls.min()>0 and d.lots.size()==16,"All outcomes and lots")
	print("Rolls ",rolls," | checks ",checks," | failures ",bad)
	quit(1 if bad>0 else 0)

