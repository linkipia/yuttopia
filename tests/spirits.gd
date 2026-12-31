extends SceneTree
const Game=preload("res://game/voyage.gd")
const Shop=preload("res://game/market.gd")
const Sanctuary=preload("res://game/sanctuary.gd")
const Locale=preload("res://game/locale.gd")
const LANG=[0,1,2,3,4,1,5,6,7,8,9,10]

func _initialize():
	if not OS.get_user_data_dir().replace("\\","/").contains("/.source/save-test-"):
		quit(2)
		return
	for key in Locale.SpiritWords.PACK:
		var options=Locale.SpiritWords.PACK[key]
		assert(options.size()==9)
		for s in options:
			assert(not s.is_empty() and s.count("%d")==key.count("%d") and s.count("%%")==key.count("%%"))
	for c in 12:
		var game=Game.new()
		game.start(true)
		var d=game.data
		var id=game.representative(c)
		assert(game.choose_language(0,0))
		assert(game.choose_language(LANG[c],c))
		assert(game.claim_starter()==id and d.companion==id and d.beasts.count(0)==14)
		assert(game.choose_language(2,2) and game.claim_starter()==-1)
		assert(d.beasts.count(0)==14 and d.beasts[id]==1)
		var other=Game.new()
		other.start(true)
		other.choose_language(LANG[(c+1)%12],(c+1)%12)
		other.claim_starter()
		assert(other.switch_country(c))
		var route=other.data
		assert(route.beasts[id]==0)
		route.coins=100000000
		for stage in 8:
			assert(route.stage==stage and route.beasts[id]==0)
			assert(other.training_length()==mini(3+stage,8))
			for tile in 5:
				while route.build[tile]<5:assert(other.buy(tile))
			assert(route.beasts[id]==int(stage==7))
			assert(other.training_length()==mini(4+stage,8))
			assert(other.travel())
			assert(other.training_length()==mini(4+stage,8))
		assert(route.finished and not other.travel() and route.beasts[id]==1)
		if c==0:assert(route.beasts.slice(0,4)==[1,1,1,1])
		assert(other.accompany(id) and other.evolve(id))
		other.unlock_country(c)
		assert(route.beasts[id]==2)
	print("12 starter choices and 96 town completions passed")
	for i in Game.BEASTS.size():
		var g=Game.new()
		g.start(true)
		if i==0:g.choose_language(1,1)
		g.claim_starter()
		var d=g.data
		var shop=Shop.new(g)
		d.stars=10000
		assert(not g.evolve(i) and not g.accompany(i) and g.price(i)==0)
		assert(shop.price("spirit",i)==1100)
		var token=shop.offer("spirit",i)
		shop.cancel()
		assert(not shop.confirm(token) and d.beasts[i]==0)
		token=shop.offer("spirit",i)
		assert(shop.confirm(token) and not shop.confirm(token) and d.companion==i)
		assert(shop.offer("spirit",i)<0 and d.beasts[i]==1)
		# Exercise the new spirit's own move in slot 0.
		d.team.reverse()
		for level in range(1,11):
			assert(g.talent(i)==level and g.power(i)==Game.POWER[i]*level)
			for lang in Locale.CODES.size():
				d.lang=lang
				assert(not g.text(Game.BEASTS[i]).is_empty())
				assert(str(g.power(i)) in (g.text(Sanctuary.SKILLS[i])%g.power(i)))
			check_effect(g,i,level)
			if level==10:break
			var cost=g.price(i)
			d.stars=cost-1
			assert(not g.evolve(i) and d.beasts[i]==level)
			d.stars=cost
			assert(g.evolve(i) and d.stars==0)
		assert(not g.evolve(i) and d.beasts[i]==10 and g.price(i)==0)
		assert(g.accompany(0 if i!=0 else 4) and g.power(i)==Game.POWER[i]*10)
		g.recruit(8 if i!=8 else 7,false)
		assert(g.substitute(7 if i!=7 else 8,0)==false)
		g.recruit(9 if i!=9 else 10,false)
		g.recruit(12 if i!=12 else 13,false)
		assert(g.substitute(12 if i!=12 else 13,0) and g.power(i)==0)
		assert(not g.accompany(-1) and not g.evolve(15) and shop.offer("spirit",15)<0)
	print("15 purchase paths, 150 gameplay bonus checks, 11 language packs passed")
	check_guard()
	check_training_progress()
	check_save()
	print("Daily practice, defense rewards, country and legacy saves passed")
	quit()

func check_effect(g,i,n):
	var d=g.data
	d.slots=[0,4,0,0]
	d.foes=[6,8,18]
	d.via=[-1,-1,-1,-1]
	d.pending=1
	d.lots=[]
	match i:
		0:assert(g.move(0,false).coins==36+floori(36*n/10.0))
		1:
			d.slots[0]=19
			var before=d.energy
			assert(g.move(0,false).awards[0].amount==n and d.energy==before+n+1)
		2:
			d.pending=2
			assert(g.move(0,false).petals==4+n)
		3:
			d.encounter={"bonus":false}
			assert(g.payout(100)==80+16*n)
		4:
			d.slots[0]=19
			var before=d.coins
			var r=g.move(0,false)
			assert(r.coins==g.board_pay(510) and d.coins-before==r.coins+g.board_pay(84*n))
		5:
			d.flowers=g.flower_goal()
			assert(g.flower_gift()==150+floori(22.5*n))
			d.flowers=2*g.flower_goal()
			assert(g.flower_gift()==2*(150+floori(22.5*n)) and d.flowers==0)
		6:
			d.slots[1]=1
			var team_pay=g.boosted(72,0)
			assert(g.move(0,false).coins==team_pay+floori(team_pay*n/5.0))
		7:
			d.gift=false
			var before=d.coins
			assert(g.gift() and d.coins-before==300+90*n)
		8:
			d.coins=1000
			d.build[0]=0
			var before=d.coins
			assert(g.buy(0) and before-d.coins==120-floori(1.2*n))
		9:
			d.slots[0]=5
			assert(g.move(0,true).coins==36+floori(36*n/5.0))
		10:
			d.foes[0]=1
			d.quiet=1
			assert(g.move(0,false).coins==g.board_pay(330+60*n))
		11:
			d.guards=1
			g.retaliate(int(Time.get_unix_time_from_system()))
			assert(d.notice.amount==120+30*n)
			g.acknowledge()
		12:
			d.puzzle=[1,1,2,2,3,3]
			d.tries=1
			assert(g.pair(0,1)==120+18*n)
		13:
			d.claimed[0]=false
			d.quests[0]=5
			var before=d.coins
			assert(g.claim(0) and d.coins-before==150+30*n)
		14:
			d.slots[0]=19
			var before=d.stars
			assert(g.move(0,false).lap and d.stars==before+1+n)
	d.pending=-1

func check_guard():
	var g=Game.new()
	g.start(true)
	var d=g.data
	assert(g.train(0)==-1 and g.start_training())
	assert(g.train((g.training[0]+1)%3)==0 and d.stars==2)
	for id in g.training.duplicate():assert(g.train(id)>0)
	assert(d.stars==4 and d.guards==3 and not g.start_training() and g.train(0)==-1)
	d.training_day="yesterday"
	assert(g.start_training())
	for id in g.training.duplicate():assert(g.train(id)>0)
	assert(d.stars==7 and d.guards==3)
	d.blocked=8
	assert(g.claim_guard() and d.stars==13 and d.energy==14 and g.guard_stamps()==2)
	assert(not g.claim_guard() and d.stars==13 and d.energy==14)

func check_training_progress():
	var g=Game.new()
	g.start(true)
	var d=g.data
	d.coins=100000000
	for cleared in 10:
		var count=mini(3+cleared,8)
		assert(g.training_length()==count and g.start_training())
		var sequence=g.training.duplicate()
		assert(sequence.size()==count)
		var stars=d.stars
		for j in count-1:
			assert(g.train(sequence[j])==j+1 and g.training_ready() and d.stars==stars)
		assert(g.train((sequence.back()+1)%3)==0 and d.stars==stars)
		assert(g.start_training() and g.training.size()==count)
		for j in count:
			assert(g.train(g.training[j])==j+1)
		assert(d.stars>stars and not g.start_training() and g.train(0)==-1)
		d.training_day=""
		for b in 5:
			while d.build[b]<5:assert(g.buy(b))
		assert(g.training_length()==mini(4+cleared,8))
		assert(g.switch_country(cleared+1))
		assert(g.training_length()==mini(4+cleared,8))
	print("Daily sequences 3 to 8 passed across countries, including final-step errors and single payout")

func check_save():
	var g=Game.new()
	g.start(true)
	g.demo=false
	assert(g.login(Game.Account.guest()))
	g.data.intro=Game.Intro.DONE
	g.choose_language(1,5)
	var resumed=Game.new()
	resumed.start()
	assert(resumed.data.country==5 and resumed.claim_starter()==8 and resumed.data.beasts.count(0)==14)
	var shop=Shop.new(resumed)
	assert(shop.confirm(shop.offer("spirit",14)))
	resumed.data.stars=500
	for k in 9:assert(resumed.evolve(14))
	assert(resumed.choose_language(2,2))
	resumed.data.blocked=3
	assert(resumed.claim_guard() and resumed.start_training())
	for id in resumed.training.duplicate():assert(resumed.train(id)>0)
	var result=Game.new()
	result.start()
	assert(result.data.beasts.count(0)==13 and result.data.beasts[14]==10 and result.data.companion==14)
	assert(result.claim_starter()==-1 and not result.claim_guard() and not result.start_training())
	var old={"slots":[0,4,11,16],"country":3,"lang":3,"beasts":[3,0,2,0],"companion":2,"outfits":[false,false,true,false],"worn":[false,false,true,false],"journeys":{4:{"finished":true,"build":[5,5,5,5,5],"stage":7}}}
	var f=FileAccess.open(g.slot,FileAccess.WRITE)
	f.store_var(old)
	f.close()
	var migrated=Game.new()
	migrated.start()
	var d=migrated.data
	assert(d.beasts.slice(0,4)==old.beasts and d.companion==2 and d.worn==old.worn)
	assert(d.beasts[6]==1 and d.beasts[7]==1 and d.beasts.count(0)==11)
	assert(migrated.claim_starter()==-1 and migrated.choose_language(1,1) and d.beasts[4]==0)
	assert(migrated.training_length()==8)
