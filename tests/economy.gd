extends SceneTree
const Game=preload("res://game/voyage.gd")

# Compare stage costs against active x1 play. No shop, passive income or daily gifts.
func _initialize():
	var g=Game.new()
	var total=0
	var prior=0
	for stage in 8:
		var durations=[]
		for sample in 120:
			g=Game.new()
			g.start(true)
			g.rng.seed=34910+sample
			var d=g.data
			d.stage=stage
			d.coins=0
			d.energy=10000
			d.turned=1
			d.tags=1
			if stage!=0:d.build=[0,0,0,0,0]
			for turn in 500:
				assert(g.toss())
				var choices=[]
				for i in 4:
					if g.options(i).size():choices.append(i)
				var runner=choices[g.rng.randi_range(0,choices.size()-1)]
				g.move(runner,g.options(runner).size()>1 and g.rng.randf()<0.5)
				if d.parade:g.acknowledge()
				if not d.notice.is_empty():g.acknowledge()
				if d.raid>=0:
					assert(g.mission("raid"))
					match d.encounter.round:
						"vault":
							for k in 7:g.open_safe(k)
						"drum":
							for k in 3:g.tap_drum(k)
						"wheel":g.spin_wheel()
						"hammer":g.strike(g.rng.randf())
				while d.puzzle.size():
					var available=[]
					for i in 6:
						if not d.found.has(i):available.append(i)
					g.pair(available[0],available[1])
				while d.flowers>=g.flower_goal():g.flower_gift()
				if d.coins>=g.city_cost(stage):
					durations.append(turn+1)
					break
		durations.sort()
		assert(durations.size()==120)
		total+=g.city_cost(stage)
		var base=g.board_pay(100)
		assert(base>prior and base*2==g.visit_pay(100))
		prior=base
		print("stage ",stage+1," cost ",g.city_cost(stage)," base ",base," x1 moves Q1/median/Q3 ",[durations[30],durations[60],durations[90]])
	assert(total==1882863 and g.city_cost(0)==9888 and g.city_cost(7)==632400)
	print("Cost total ",total)
	quit()
