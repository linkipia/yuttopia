extends SceneTree
const Run=preload("res://game/voyage.gd")
func _initialize():
	for scenario in 2:
		var left=[]
		var first=[]
		var cities=[]
		var depleted=0
		for j in 500:
			var game=Run.new()
			game.start(true)
			game.rng.seed=100000+j
			var d=game.data
			if scenario:game.gift()
			var reach=101
			for n in 100:
				if not game.toss():
					assert(d.energy==0 and d.free==0)
					depleted+=1
					break
				var choices=[]
				for k in 4:
					if game.options(k).size()>0:choices.append(k)
				var runner=0 if n==0 else choices[game.rng.randi_range(0,choices.size()-1)]
				var shortcut=game.options(runner).size()>1 and game.rng.randf()<0.5
				game.move(runner,shortcut)
				if d.parade>0:game.acknowledge()
				if not d.notice.is_empty():game.acknowledge()
				if d.raid>=0:
					game.mission("raid")
					match d.encounter.round:
						"vault":
							for k in 7:game.open_safe(k)
						"drum":
							for k in 3:game.tap_drum(game.rng.randi_range(0,2))
						"wheel":game.spin_wheel()
						"hammer":game.strike(game.rng.randf())
				while d.puzzle.size()>0:
					var available=[]
					for i in 6:
						if not d.found.has(i):available.append(i)
					game.pair(available[0],available[1])
				if scenario:
					while d.flowers>=game.flower_goal():game.flower_gift()
					for i in 5:game.claim(i)
				while true:
					var cheapest=-1
					for i in 5:
						if d.build[i]<5 and (cheapest==-1 or game.cost(i)<game.cost(cheapest)):cheapest=i
					if cheapest<0:
						if d.stage==0:reach=n+1
						game.travel()
					elif not game.buy(cheapest):break
			first.append(reach)
			left.append(d.energy)
			cities.append(d.stage)
		first.sort()
		left.sort()
		cities.sort()
		print("gifts_chests_quests=",scenario," runs=500; energy exhausted before 100=",depleted,"; at end energy min,Q1,middle,Q3,max=",[left[0],left[125],left[249],left[250],left[375],left[499]],"; first city turns middle=",[first[249],first[250]],"; cities done middle=",[cities[249],cities[250]])
	quit()
