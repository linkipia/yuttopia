extends SceneTree
const Game=preload("res://game/voyage.gd")
const Shop=preload("res://game/market.gd")
const LANG=[0,1,2,3,4,1,5,6,7,8,9,10]

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	for c in 12:
		for choice in Game.BEASTS.size():
			var game=Game.new()
			game.start(true)
			var d=game.data
			d.intro=Game.Intro.WELCOME
			assert(game.choose_language(LANG[c],c))
			var first=game.representative(c)
			assert(game.claim_starter()==first and d.team==[first] and d.beasts.count(0)==14)
			assert(not game.redeem_spirit(choice))
			assert(game.begin_intro() and game.finish_rules() and game.toss())
			for i in range(1,4):
				assert(game.options(i)==[] and game.group(i)==[] and game.move(i,false)=={})
			assert(game.move(0,false).rival==0 and game.claim_intro("Traveler99"))
			assert(d.team==[first] and d.spirit_ticket and d.energy==42)
			assert(not game.redeem_spirit(first) and not game.redeem_spirit(-1))
			assert(not game.redeem_spirit(15) and d.spirit_ticket)
			if first==choice:continue
			var money=d.coins
			assert(game.redeem_spirit(choice) and d.beasts[choice]==1)
			assert(d.coins==money and d.team==[first,choice] and d.slots==[3,0,0,0])
			assert(not game.redeem_spirit((choice+1)%15) and not d.spirit_ticket)
			assert(game.choose_language(0,0) and game.choose_language(LANG[c],c))
			assert(d.team==[first,choice] and d.slots[0]==(3 if c==0 else 0) and d.beasts.count(0)==13)
			assert(not game.claim_intro("Again") and game.claim_starter()==-1)
	print("12 solo starters and all 168 legal ticket picks, no duplicate gifts")
	for id in Game.BEASTS.size():
		for level in range(1,11):
			for stage in [0,7]:
				check_bonus(id,level,stage)
	print("300 level and stage specific lap bonuses, repeat protection, Back Do")
	check_team()
	print("Four-way lap, reserves, outfit, country swap, reload passed")
	quit()

func check_bonus(id,level,stage):
	var game=Game.new()
	game.start(true)
	var d=game.data
	d.team=[id]
	d.beasts[id]=level
	d.companion=id
	d.stage=stage
	d.turn_rate=10
	d.guards=2
	d.slots[0]=19
	d.pending=1
	var before=d.duplicate(true)
	var r=game.move(0,false)
	assert(r.lap and r.g==[0] and r.awards.size()>=1)
	assert(r.extra==1)
	var paid={"coins":r.coins,"energy":1,"stars":1,"flowers":4,"guards":0}
	for item in r.awards:
		assert(item.id==id and item.amount>0)
		paid[item.kind]+=item.amount
	for field in paid:assert(d[field]-before[field]==paid[field])
	assert(d.passes==before.passes+1 and d.laps==1 and d.guards<=game.MAX_GUARD)
	if id==11:assert(d.guards==3 and d.stars-before.stars==level)
	if id==4:assert(d.coins-before.coins==10*(game.board_pay(510)+game.board_pay(84*level)))
	if id==1:assert(d.energy-before.energy==level+1)
	if id==14:assert(d.stars-before.stars==1+level)
	var once=d.duplicate(true)
	assert(game.move(0,false)=={} and d==once)
	d.slots[0]=1
	d.pending=0
	var back=game.move(0,false)
	assert(not back.lap and back.awards.is_empty() and d.laps==1)

func check_team():
	var game=Game.new()
	game.start(true)
	var d=game.data
	game.demo=false
	assert(game.login(Game.Account.guest()))
	game.data.intro=Game.Intro.DONE
	assert(game.claim_starter()==0)
	var vendor=Shop.new(game)
	for i in [1,2,14,8]:
		var order=vendor.offer("spirit",i)
		assert(order>0 and vendor.confirm(order))
	assert(d.team==[0,1,2,14] and d.beasts[8]==1 and game.power(8)==0)
	d.stars=100
	assert(game.evolve(8) and d.beasts[8]==2 and game.power(8)==0)
	assert(not game.substitute(0,1) and not game.substitute(3,1))
	d.slots=[19,19,19,19]
	d.pending=2
	game.save()
	assert(not game.substitute(8,2) and not game.evolve(1))
	assert(game.options(1)==[] and game.move(1,false)=={})
	var r=game.move(0,false)
	assert(r.lap and r.mult==5 and d.laps==4 and d.slots==[0,0,0,0])
	assert(r.awards.size()==4 and d.guards==2 and d.energy==14 and d.flowers==22)
	var loaded=Game.new()
	loaded.start()
	assert(loaded.data.team==d.team and loaded.data.coins==d.coins and loaded.data.laps==4)
	assert(loaded.move(0,false)=={})
	d.slots[2]=20
	d.via[2]=0
	assert(game.switch_country(3) and game.substitute(8,2))
	assert(game.power(2)==0 and game.power(8)==2)
	assert(game.switch_country(0) and d.team==[0,1,8,14] and d.slots[2]==0 and d.via[2]==-1)
	assert(vendor.confirm(vendor.offer("skin",3)) and d.worn[3] and 3 not in d.team)
	var last=Game.new()
	last.start()
	assert(last.data.team==d.team and last.data.via==d.via and last.power(3)==0)
	last.data.slots=[0,0,0,0]
	last.data.pending=1
	assert(last.move(1,false).coins==last.board_pay(90))
