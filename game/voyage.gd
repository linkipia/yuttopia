extends RefCounted
## Serializable local game state. Only legal actions are applied. A throw survives a restart.
const SLOT = "user://voyage_1.save"
const Account=preload("res://game/account.gd")
const DIAGS = [[5,20,21,22,23,24,15],[10,25,26,22,27,28,0]]
# Each stop has its own fixed layout so saved throws and previews always agree.
const BOARDS=[
	{"sticks":[4,14,27],"blooms":[2,7,12,17,21,26],"chests":[6,13,22,28],"tolls":[9]},
	{"sticks":[6,12,23],"blooms":[1,7,14,19,20,27],"chests":[4,9,16,22],"tolls":[13]},
	{"sticks":[2,16,25],"blooms":[4,6,11,17,22,28],"chests":[7,12,19,24],"tolls":[14,21]},
	{"sticks":[7,17,24],"blooms":[2,9,13,16,21,26],"chests":[4,11,20,27],"tolls":[12,23]},
	{"sticks":[9,21],"blooms":[4,6,13,17,23,28],"chests":[2,12,19,22],"tolls":[7,16,25]},
	{"sticks":[12,28],"blooms":[1,7,11,19,22,24],"chests":[4,9,14,26],"tolls":[6,17,20]},
	{"sticks":[4,25],"blooms":[2,9,12,16,20,27],"chests":[6,13,17,23],"tolls":[7,14,26,28]},
	{"sticks":[14,23],"blooms":[1,6,12,19,21,26],"chests":[4,9,16,22],"tolls":[7,13,17,27]}]
const PARADE_THROWS=3
const COATS = ["ffad35","ff7cac","fa5c41","54a2ff"]
const GOALS = [5,2,1,1,1]
const PAY = [150,250,300,250,400]
const Region = preload("res://game/regions.gd")
const Locale=preload("res://game/locale.gd")
const ROUTE={"flowers":0,"pending":-1,"free":0,"turn_rate":1,"mask":0,"stage":0,"build":[0,0,0,0,1],"finished":false,"lots":[],"foes":[3,8,18],"banked":0,"income":0}
const LOOT=[180,420,1000]
const MINIGAMES=["vault","wheel","drum","hammer"]
const WHEEL=[2,0,1,0,1,0,1,0]
const QUIET_MOVES=6
const AUTO_VISIT_CHANCE=0.4
const CITIES = Region.NAMES
# IDs 0–3 stay fixed for legacy saves and the Korean wardrobe.
const BEASTS = [
	["백호","White Tiger"],["청룡","Azure Dragon"],["주작","Vermilion Bird"],["현무","Black Turtle"],
	["흰머리수리","Bald Eagle"],["벚꽃 여우","Sakura Fox"],["대왕판다","Giant Panda"],
	["갈리아 수탉","Gallic Rooster"],["왕관 사자","Crowned Lion"],["검은숲 사슴","Forest Stag"],
	["재규어","Jaguar"],["코모도왕도마뱀","Komodo Dragon"],["아홀로틀","Axolotl"],
	["흰 코끼리","White Elephant"],["안경원숭이","Tarsier"]]
const MAX_LEVEL=10
const LEVEL_COST=[0,5,9,12,16,20,25,30,36,43]
const POWER=[10,1,1,20,20,15,20,30,1,20,60,25,15,20,1]
const TEAM_LIMIT=4
const LAP_THROWS=1
const CHEST_THROWS=1
# Each finisher contributes once. Coins use the stage and paid throw rate.
# Flower, star, guard and throw awards are independent of the throw rate.
const LAP_REWARDS=[
	["coins",50],["energy",1],["flowers",2],["coins",65],["coins",84],
	["flowers",3],["coins",40],["coins",70],["stars",1],["flowers",2],
	["coins",60],["guards",1],["flowers",3],["coins",55],["stars",1]]
const LAP_ICONS={"coins":0,"energy":1,"flowers":3,"guards":18,"stars":13}
const NAME_LIMIT=20
const TRAIN_MIN=3
const TRAIN_MAX=8
# Keep previously saved step numbers stable.
enum Intro { WELCOME, THROW, MOVE, REWARD, DONE, RULES }
const INTRO_GIFT=30
const SHOW_RULES_IN_KOREA=true
# Default for a new profile. Saved choices and the Device language button take precedence.
const START_LANGUAGE=1 # English
const START_COUNTRY=1 # USA
const GUIDE = [5,10,15]
const HANDLES=["player","Momo","Haru","Rio","Sunny","Aria","Joon","Bori","Lumi","Hana",
	"Nico","Yuna","Kiki","Theo","Dara","Tori","Luna","Elio","Milo","Nari","Min","Bao",
	"Jade","Maya","Kota","Lily","Luca","Jojo","Ari","Noel","Mochi","Alma","Sky","Sora",
	"Yul","Tala","Poppy","Kian","Zoe","Riku","Benji","Kai","Kaya","Faye","Suki","Miso"]
const MAX_GUARD = 3
const CAP=20
const RATES=[1,3,5,10]
const CAST = [["빽도","Back Do"],["도","Do"],["개","Gae"],["걸","Geol"],["윷","Yut"],["모","Mo"]]
var data = {
	"country":START_COUNTRY,"rotation":[],"last_raid":"","quiet":0,"journeys":{},"finished":false,
	"lang":START_LANGUAGE, "music":true, "sfx":true, "fast":false, "coins":750, "energy":12, "free":0,
	"rate":1, "turn_rate":1, "outfits":[false,false,false,false], "worn":[false,false,false,false],
	"tour_points":0, "gold_pass":false, "claimed_tiers":[], "packs":[], "reserve":0, "strategy":0,
	"stage":0, "build":[0,0,0,0,1], "flowers":0, "gifts":0, "turned":0, "pending":-1,
	"mask":0, "slots":[0,0,0,0], "via":[-1,-1,-1,-1], "foes":[3,8,18],
	"laps":0, "tags":0, "day":"", "claimed":[false,false,false,false,false], "quests":[0,0,0,0,0],
	"last":0, "gift":false, "raid":-1, "events":[], "income":0, "puzzle":[], "found":[], "tries":0,
	"revenge":[], "visit":0, "reward":0, "lots":[], "banked":0,
	"passes":1,"guards":2,"counter":0,"notice":{},"visits":0,"blocked":0,
	"npc":{"build":[3,4,4,3,5],"gold":4600,"nick":"Duri","city":1,"spirit":0,"last_seen":0},"encounter":{},"log":[],
	"starter_country":-1,"training_day":"","guard_claimed":0,"intro":Intro.WELCOME,"nickname":"",
	"parade":0,"royals":0,"stars":2,"beasts":[1,0,0,0],"companion":0,
	"team":[],"spirit_ticket":false}
var demo = false
var account={}
var slot=""
var recovered_backup=false
var rng = RandomNumberGenerator.new()
var training=[]
var trained=0

func start(testing=false):
	demo=testing
	rng.randomize()
	if demo:
		rng.seed=77
		data.intro=Intro.DONE
		data.lang=0
		data.country=0
	else:
		var saved=Account.current()
		if not saved.is_empty() and _restore(Account.slot(saved)):
			account=saved
			slot=Account.slot(account)
			return
	_normalize(false)

func signed_in():
	return demo or not account.is_empty()

func login(identity):
	if signed_in() or not Account.valid(identity):return false
	var profile=get_script().new()
	profile.slot=Account.slot(identity)
	var existing=FileAccess.file_exists(profile.slot) or FileAccess.file_exists(profile.slot+".bak")
	# Only the first guest on an upgraded device can inherit its old offline progress.
	var migrate=not existing and identity.provider=="guest" and (FileAccess.file_exists(SLOT) or FileAccess.file_exists(SLOT+".bak"))
	if existing or migrate:
		if not profile._restore(SLOT if migrate else profile.slot):return false
	else:
		for field in ["lang","country","music","sfx","fast"]:profile.data[field]=data[field]
		profile._normalize(false)
	profile.account=identity
	if not existing and not profile.save():return false
	if not Account.remember(identity):return false
	if migrate:
		for path in [SLOT,SLOT+".bak"]:
			if FileAccess.file_exists(path):DirAccess.rename_absolute(path,path+".imported")
	# UI modules hold references to this dictionary from title setup onwards.
	data.clear()
	data.merge(profile.data)
	account=identity.duplicate()
	slot=profile.slot
	recovered_backup=profile.recovered_backup
	return true

func _restore(source):
	for path in [source,source+".bak"]:
		if not FileAccess.file_exists(path):continue
		var f=FileAccess.open(path,FileAccess.READ)
		if not f or f.get_length()<8:continue
		var v=f.get_var(false)
		if not v is Dictionary or not v.get("slots") is Array or v.slots.size()!=4:continue
		recovered_backup=path!=source
		data.merge(v,true)
		if not v.has("intro"):data.intro=Intro.DONE
		if not v.has("team"):
			data.team=[]
			data.spirit_ticket=data.intro==Intro.DONE
		if not v.has("country"):data.country=0
		if data.lang not in range(Locale.CODES.size()):data.lang=START_LANGUAGE
		data.stage=posmod(int(data.stage),Region.PER)
		data.country=clampi(int(data.country),0,Region.COUNTRIES.size()-1)
		_normalize(not v.has("starter_country"))
		return true
	return false

func _normalize(legacy):
	normalize_spirits(legacy)
	normalize_team()
	# Normalize the selection and any paused bonuses from builds with 20x/50x.
	data.rate=saved_rate(data.rate)
	data.turn_rate=saved_rate(data.turn_rate)
	for route in data.journeys.values():
		route.turn_rate=saved_rate(route.get("turn_rate",1))
	if data.encounter.has("rate"):data.encounter.rate=saved_rate(data.encounter.rate)
	# Keep existing buildings, balance and hidden prizes when resuming an older visit.
	if not data.npc.has("nick"):
		data.npc.merge({"nick":"Duri","city":1,"spirit":0,"last_seen":int(Time.get_unix_time_from_system())-64800})
	# A v0.1.0 capture is a valid, unspent visit. Keep the rest of the save intact.
	if data.raid>=0 and data.encounter.is_empty():begin_visit()
	refresh()

func representative(country):
	return 0 if country==0 else country+3

func homeland(i):
	return maxi(0,i-3)

func unlock_country(country):
	# Completing Korea also unlocks all three other original guardians.
	var ids=range(4) if country==0 else [representative(country)]
	for i in ids:
		if data.beasts[i]==0:recruit(i,false)

func normalize_team():
	# Positions belong to seats, so replacing a spirit preserves the route in every country.
	var valid=[]
	for i in data.team:
		if i in range(BEASTS.size()) and data.beasts[i]>0 and i not in valid:valid.append(i)
		if valid.size()==TEAM_LIMIT:break
	if valid.is_empty():valid.append(data.companion)
	if data.starter_country>=0:
		for i in BEASTS.size():
			if valid.size()==TEAM_LIMIT:break
			if data.beasts[i]>0 and i not in valid:valid.append(i)
	data.team=valid
	if data.companion not in valid:data.companion=valid[0]
	for state in [data]+data.journeys.values():
		if not state.has("slots") or not state.has("via"):continue
		for i in range(valid.size(),TEAM_LIMIT):
			state.slots[i]=0
			state.via[i]=-1
		# A saved Back Do may have depended on a retired runner.
		if state.get("pending",-1)==0 and state.slots.max()==0:state.pending=1

func recruit(i,focus=true):
	data.beasts[i]=maxi(1,data.beasts[i])
	if i not in data.team and data.team.size()<TEAM_LIMIT:
		data.team.append(i)
	if focus and i in data.team:data.companion=i

func redeem_spirit(i):
	if not data.spirit_ticket or data.intro!=Intro.DONE or locked():return false
	if i not in range(BEASTS.size()) or data.beasts[i]!=0:return false
	data.spirit_ticket=false
	recruit(i)
	save()
	return true

func substitute(i,seat):
	if locked() or seat not in range(data.team.size()) or i in data.team:return false
	if i not in range(BEASTS.size()) or data.beasts[i]<1:return false
	for state in data.journeys.values():
		if state.get("pending",-1)>=0:return false
	data.team[seat]=i
	data.companion=i
	save()
	return true

func normalize_spirits(legacy):
	var original=data.beasts
	data.beasts=[]
	for i in BEASTS.size():
		var lv=int(original[i]) if i<original.size() else 0
		if i<4 and data.outfits[i]:lv=maxi(lv,1)
		data.beasts.append(clampi(lv,0,MAX_LEVEL))
	if legacy:
		data.starter_country=data.country
		var id=representative(data.country)
		data.beasts[id]=maxi(1,data.beasts[id])
	if data.starter_country<0:
		preview_starter()
	else:
		var id=representative(clampi(data.starter_country,0,Region.COUNTRIES.size()-1))
		data.beasts[id]=maxi(1,data.beasts[id])
		if data.companion not in range(BEASTS.size()) or data.beasts[data.companion]<1:data.companion=id
	# Reserve the old companion's seat before granting any missing country rewards.
	if data.team.is_empty():data.team=[data.companion]
	for c in Region.COUNTRIES.size():
		if completed_count(c)==Region.PER:unlock_country(c)

func preview_starter():
	# The title screen can be saved while choosing a language, before first PLAY.
	if data.starter_country>=0:return
	if data.companion in range(BEASTS.size()) and data.beasts[data.companion]==1:
		data.beasts[data.companion]=0
	data.companion=representative(data.country)
	data.beasts[data.companion]=maxi(1,data.beasts[data.companion])
	data.team=[data.companion]

func claim_starter():
	if data.starter_country>=0:return -1
	data.starter_country=data.country
	save()
	return data.companion

func save():
	if demo or account.is_empty():return false
	var f=FileAccess.open(slot+".tmp",FileAccess.WRITE)
	if not f:return false
	f.store_var(data)
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	if not ok:return false
	if not recovered_backup and FileAccess.file_exists(slot):
		if DirAccess.rename_absolute(slot,slot+".bak")!=OK:return false
	if DirAccess.rename_absolute(slot+".tmp",slot)!=OK:return false
	recovered_backup=false
	return true

func refresh():
	var now=int(Time.get_unix_time_from_system())
	var day=Time.get_date_string_from_system()
	if data.day!=day:
		data.day=day
		data.claimed=[false,false,false,false,false]
		data.quests=[0,0,0,0,0]
		data.gift=false
	if data.energy>=CAP or data.last<=0 or now<data.last:
		data.last=now
	else:
		var steps=floori((now-data.last)/300.0)
		if steps>0:
			data.energy=min(CAP,data.energy+steps)
			data.last+=300*steps
	if data.income==0: data.income=now
	if data.visit==0 or now<data.visit:data.visit=now
	if now-data.visit>=21600 and can_counter():
		retaliate(now)
		save()

func accruing():
	var interval=clampi(floori((Time.get_unix_time_from_system()-data.income)/60.0),0,480)
	return interval*(progress()+data.stage*5)

func income():
	return data.banked+accruing()

func collect():
	var payout=income()
	if payout<=0:return 0
	data.income=int(Time.get_unix_time_from_system())
	data.coins+=payout
	data.banked=0
	save()
	return payout

func time_left():
	var s=clampi(300-int(Time.get_unix_time_from_system())+data.last,0,300)
	return "%d:%02d" % [floori(s/60.0),s%60]

func lvl():
	return data.country*Region.PER+data.stage

func choose_language(lang,country):
	if lang not in range(Locale.CODES.size()) or country not in range(Region.COUNTRIES.size()):return false
	if country!=data.country and not switch_country(country,true):return false
	data.lang=lang
	preview_starter()
	save()
	return true

func switch_country(index,language_change=false):
	if data.intro in [Intro.THROW,Intro.MOVE,Intro.REWARD,Intro.RULES]:return false
	if index not in range(Region.COUNTRIES.size()) or index==data.country:return false
	if locked() and not (language_change and data.pending!=-1 and data.raid<0 and data.puzzle.is_empty() and data.notice.is_empty() and data.parade==0):return false
	if not language_change:claim_starter()
	var route={}
	for field in ROUTE:route[field]=data[field]
	data.journeys[data.country]=route
	var next=data.journeys.get(index,ROUTE).duplicate(true)
	data.journeys.erase(index)
	for field in ROUTE:data[field]=next.get(field,ROUTE[field])
	# Keep the initial tutorial setup when choosing a language before the first game.
	if not language_change or data.intro!=Intro.WELCOME:
		data.slots=[0,0,0,0]
		data.via=[-1,-1,-1,-1]
		# A saved Back Do turns into Do when no runner can go backwards.
		if data.pending==0:data.pending=1
	if data.income==0:data.income=int(Time.get_unix_time_from_system())
	data.country=index
	if not language_change:save()
	return true

func completed_count(country):
	var route=data if data.country==country else data.journeys.get(country,ROUTE)
	var full=route.build==[5,5,5,5,5]
	return Region.PER if route.finished else mini(Region.PER,route.stage+int(full))

func city_cost(stage):
	var total=0
	for i in 5:
		for tier in 5:
			if stage==0 and i==4 and tier==0:continue
			total+=price_at(stage,i,tier)
	return total

func board_pay(base,stage=-1):
	return floori(base*Region.BOARD_PAY[data.stage if stage<0 else stage]/100.0)

func visit_pay(base):
	return floori(base*Region.VISIT_PAY[data.stage]/100.0)

func tiles():
	return BOARDS[data.stage]

func is_toll(p):
	# Only a visible arrow charges the player. Captures and stacks take priority.
	return p in tiles().tolls and p not in data.foes and p not in data.slots

func toll_cost():
	return mini(data.coins,board_pay(100)*data.turn_rate)

func price_at(stage,i,tier):
	var base=roundi((100+40*i+tier*80)*Region.COST[stage])
	return base-floori(base*power(8)/100.0)

func destination(i):
	return text(CITIES[i])+"  ·  "+text(Region.DISTRICTS[i])

func building(i):
	return text(Region.BUILDINGS[lvl()][i])

func text(pair):
	return Locale.translate(pair,data.lang)

func progress():
	return data.build.reduce(func(a,b):return a+b,0)

func cost(i):
	return price_at(data.stage,i,data.build[i])

func buy(i):
	if i<0 or i>=5 or data.build[i]>=5 or data.coins<cost(i): return false
	data.coins-=cost(i)
	data.banked+=accruing()
	data.income=int(Time.get_unix_time_from_system())
	data.build[i]+=1
	data.quests[1]+=1
	if data.stage==Region.PER-1 and progress()==25:unlock_country(data.country)
	save()
	return true

func travel():
	if progress()!=25 or data.finished:return false
	# Redeem full chests at this stage’s price before advancing. Carry all spare petals.
	_credit_chests()
	data.coins+=income()
	data.income=int(Time.get_unix_time_from_system())
	data.banked=0
	if data.stage==Region.PER-1:
		data.finished=true
		unlock_country(data.country)
	else:
		data.lots=[]
		data.stage+=1
		data.build=[0,0,0,0,0]
	data.energy+=1
	data.stars+=3
	data.guards=MAX_GUARD
	data.coins+=250*(1+data.stage)
	save()
	return true

func mission_reward(i):
	return boosted(PAY[i]*(data.stage+1),13)

func daily_reward():
	return boosted(300*(data.stage+1),7)

func claim(i):
	if i<0 or i>=5 or data.claimed[i] or data.quests[i]<GOALS[i]:return false
	data.claimed[i]=true
	data.coins+=mission_reward(i)
	save()
	return true

func gift():
	if data.gift:return false
	data.gift=true
	data.guards=min(MAX_GUARD,data.guards+1)
	data.energy+=3
	data.coins+=daily_reward()
	save()
	return true

static func saved_rate(value):
	var v=mini(int(value),RATES[-1])
	return v if v in RATES else 1

func set_rate(value):
	if value not in RATES or locked():return false
	data.rate=value
	save()
	return true

func next_cost():
	return 0 if data.free else data.rate

func affordable(reserve=0):
	return data.energy>=maxi(0,reserve)+next_cost()

func begin_intro():
	if data.intro!=Intro.WELCOME or data.turned>0 or locked():return false
	data.intro=Intro.RULES if data.country!=0 or SHOW_RULES_IN_KOREA else Intro.THROW
	save()
	return true

func finish_rules():
	if data.intro!=Intro.RULES:return false
	data.intro=Intro.THROW
	save()
	return true

func suggested_name(previous=""):
	var name_=""
	while name_=="" or name_ in [previous,data.nickname,data.npc.nick]:
		name_=HANDLES.pick_random()+str(randi_range(1000,9999))
	return name_

func valid_name(value):
	if typeof(value)!=TYPE_STRING or value.is_empty() or value.length()>NAME_LIMIT:return false
	for c in value.to_utf8_buffer():
		if not (c>=48 and c<=57 or c>=65 and c<=90 or c>=97 and c<=122):return false
	return true

func set_first_name(value):
	if data.intro!=Intro.DONE or data.nickname!="" or not valid_name(value):return false
	data.nickname=value
	save()
	return true

func claim_intro(value=""):
	if data.intro!=Intro.REWARD or not valid_name(value):return false
	data.nickname=value
	data.intro=Intro.DONE
	data.energy+=INTRO_GIFT
	data.spirit_ticket=true
	save()
	return true

func toss(reserve=0):
	refresh()
	var practice=data.intro==Intro.THROW
	if locked() or data.intro in [Intro.RULES,Intro.REWARD] or (not practice and not affordable(reserve)):return false
	claim_starter()
	# All free rolls keep the paid rate that earned them. The rate of a move
	# is snapshotted so reopening or changing a selection cannot change its prize.
	if practice:
		data.turn_rate=1
		data.intro=Intro.MOVE
	elif data.free>0:data.free-=1
	else:
		data.turn_rate=data.rate
		if data.energy>=CAP:data.last=int(Time.get_unix_time_from_system())
		data.energy-=data.turn_rate
	# The first tutorial roll demonstrates a capture. Then flip four independent sticks.
	data.mask=7 if practice or data.turned==0 else rng.randi_range(0,15)
	data.pending=throw_result(data.mask)
	if data.pending==0 and data.slots.max()==0:
		data.pending=1
	if data.pending>=4: data.free+=1
	data.turned+=1
	data.quests[0]+=1
	save()
	return true

static func throw_result(mask):
	if mask==0:return 5
	if mask==1:return 0
	var flat=0
	for i in 4:flat+=(mask>>i)&1
	return flat

func group(i):
	if i not in range(data.team.size()):return []
	var arr=[i]
	var p=data.slots[i]
	if p!=0:
		for j in data.team.size():
			if i!=j and data.slots[j]==p:arr.append(j)
	arr.sort()
	return arr

func multiplier(n):
	return [0,1,2,3,5][n]

func options(i):
	if data.pending<0 or i not in range(data.team.size()) or group(i)[0]!=i:return []
	var p=data.slots[i]
	if data.pending==0:return [] if p==0 else [false]
	return [false,true] if p in [5,10,22] else [false]

func route(i,shortcut):
	if i not in range(data.team.size()):return {}
	var p=data.slots[i]
	var via=data.via[i]
	var steps=[]
	if data.pending==0:
		if p>=20 or (p==15 and via==0):
			var track=DIAGS[via]
			p=track[track.find(p)-1]
		else:p-=1
		return {"steps":[p],"via":via if p>=20 else -1,"lap":false}
	if p==5 or p==10:
		via=(0 if p==5 else 1) if shortcut else -1
	elif p==22:via=1 if shortcut else 0
	elif p<20:via=-1
	for step in data.pending:
		if via!=-1:
			var lane=DIAGS[via]
			p=lane[lane.find(p)+1]
			if p<20 and step<data.pending-1:via=-1
		else:p=(p+1)%20
		steps.append(p)
		if p==0:break
	return {"steps":steps,"via":via,"lap":p==0}

func pair_count(index):
	var first=floori(index*0.5)*5+1+(index%2)*2
	return int(data.lots.has(first))+int(data.lots.has(first+1))

func lap_reward(id,level,rate=-1):
	var kind=LAP_REWARDS[id][0]
	var amount=LAP_REWARDS[id][1]*level
	if kind=="coins":amount=board_pay(amount)*(data.turn_rate if rate<0 else rate)
	return {"id":id,"kind":kind,"amount":amount}

func finishers(runners):
	var awards=[]
	for seat in runners:
		var id=data.team[seat]
		var bonus=lap_reward(id,data.beasts[id])
		# The Komodo guardian converts excess shields to stars, including at the cap.
		if bonus.kind=="guards":
			var room=MAX_GUARD-data.guards
			var overflow=maxi(0,bonus.amount-room)
			bonus.amount-=overflow
			if overflow:
				data.stars+=overflow
				awards.append({"id":id,"kind":"stars","amount":overflow})
		if bonus.amount>0:
			data[bonus.kind]+=bonus.amount
			awards.append(bonus)
	return awards

func move(i,shortcut):
	var practice=data.intro==Intro.MOVE
	if practice and i!=0:return {}
	if not options(i).has(shortcut):return {}
	var path=route(i,shortcut)
	var g=group(i)
	var p=path.steps.back()
	var board=tiles()
	var toll=is_toll(p)
	var joined=p!=0 and p in data.slots.slice(0,data.team.size())
	var rival=data.foes.find(p)
	for j in g:
		data.slots[j]=p
		data.via[j]=path.via
	if joined:
		for j in group(i):data.via[j]=path.via
		data.quests[3]+=1
	var riders=g if p==0 else group(i)
	var mult=multiplier(riders.size())
	var spirits=[]
	for seat in riders:spirits.append(data.team[seat])
	var coins=80+10*max(1,data.pending)
	var deed=0
	if p>0 and p<20 and p%5!=0:
		var district=floori(p/5.0)*2+int(p%5>=3)
		if not data.lots.has(p):
			data.lots.append(p)
			deed=pair_count(district)
			if deed==2:coins+=200
		else:
			coins+=60*pair_count(district)
			deed=3
	var petals=1
	var extra=0
	if p in board.blooms:petals+=3+(power(2) if 2 in spirits else 0)
	var guard=p in GUIDE and data.guards<MAX_GUARD
	if guard:data.guards+=1
	if p in board.sticks:extra+=1
	if p in board.chests:coins+=230
	var awards=[]
	if path.lap:
		data.laps+=g.size()
		data.quests[4]+=g.size()
		petals+=3
		coins+=420
		extra+=LAP_THROWS
		data.passes+=1
		data.stars+=1
		awards=finishers(g)
	var quiet=data.quiet>0
	if quiet:data.quiet-=1
	if rival!=-1:
		if 10 in spirits:coins+=power(10)
		data.free+=1
		if not practice and not quiet and (data.tags==0 or rng.randf()<AUTO_VISIT_CHANCE):
			data.raid=rival
			begin_visit()
		else:
			# Keep playing. Captures still earn the extra throw, coins and a star.
			coins+=240
			data.stars+=1
		data.tags+=1
		data.quests[2]+=1
		var next=rng.randi_range(1,28)
		while data.foes.has(next) or data.slots.has(next):next=rng.randi_range(1,28)
		data.foes[rival]=next
	if p in board.chests and rival==-1:
		data.puzzle=[0,0,3,3,14,14]
		for j in range(5,0,-1):
			var k=rng.randi_range(0,j)
			var a=data.puzzle[j]
			data.puzzle[j]=data.puzzle[k]
			data.puzzle[k]=a
		data.tries=5
		data.found=[]
	if toll:
		coins=-toll_cost()
	else:
		coins=board_pay(coins*mult)
		if 0 in spirits:coins=boosted(coins,0)
		if mult>1 and 6 in spirits:coins=boosted(coins,6)
		if p>=20 and 9 in spirits:coins=boosted(coins,9)
		coins*=data.turn_rate
	data.tour_points+=data.turn_rate
	if joined and group(i).size()==4:
		data.royals+=1
		data.parade=board_pay(1500)*data.turn_rate
		data.coins+=data.parade
		data.stars+=4
		data.energy+=PARADE_THROWS
	data.coins+=coins
	data.energy+=extra
	data.flowers+=petals*mult
	if practice:data.intro=Intro.REWARD
	data.pending=-1
	if data.counter>0:
		data.counter-=1
		if data.counter==0:
			if can_counter():retaliate(int(Time.get_unix_time_from_system()))
			else:data.counter=1
	save()
	return {"p":p,"deed":deed,"path":path.steps,"g":g,"mult":mult,"coins":coins,"toll":toll,"extra":extra,"rival":rival,"joined":joined,"lap":path.lap,"petals":petals*mult,"guard":guard,"awards":awards}

func locked():
	return data.pending!=-1 or data.raid!=-1 or not data.puzzle.is_empty() or data.parade>0 or not data.notice.is_empty()

func talent(i):
	return data.beasts[i] if i in data.team else 0

func power(i):
	return talent(i)*POWER[i]

func boosted(amount,i):
	return amount+floori(amount*power(i)/100.0)

func price(i):
	if i not in range(BEASTS.size()) or data.beasts[i]>=MAX_LEVEL:return 0
	return LEVEL_COST[data.beasts[i]]

func evolve(i):
	var cost_stars=price(i)
	if locked() or cost_stars<=0 or data.stars<cost_stars:return false
	data.stars-=cost_stars
	data.beasts[i]+=1
	if i in data.team:data.companion=i
	save()
	return true

func accompany(i):
	if locked() or i not in range(BEASTS.size()) or data.beasts[i]==0:return false
	if i not in data.team and data.team.size()>=TEAM_LIMIT:return false
	recruit(i)
	save()
	return true

func training_ready():
	return data.training_day!=Time.get_date_string_from_system()

func training_length():
	# Daily training is shared by all countries. Count each completed map once.
	var length=TRAIN_MIN
	for c in Region.COUNTRIES.size():
		length+=completed_count(c)
		if length>=TRAIN_MAX:return TRAIN_MAX
	return length

func start_training():
	if not training_ready():return false
	training=[]
	trained=0
	# Keep practice independent of the board RNG.
	for j in training_length():training.append(randi_range(0,2))
	return true

func train(index):
	if not training_ready() or trained>=training.size() or index not in range(3):return -1
	if training[trained]!=index:
		trained=0
		return 0
	trained+=1
	if trained<training.size():return trained
	training.clear()
	data.training_day=Time.get_date_string_from_system()
	if data.guards<MAX_GUARD:
		data.guards+=1
		data.stars+=2
	else:data.stars+=3
	save()
	return trained

func guard_stamps():
	return maxi(0,data.blocked-3*data.guard_claimed)

func claim_guard():
	var sets=floori(guard_stamps()/3.0)
	if sets<=0:return false
	data.guard_claimed+=sets
	data.energy+=sets
	data.stars+=sets*3
	save()
	return true

func guard_log(kind,amount,detail=-1):
	var entry=[kind,amount,detail]
	if kind in ["raid","inspect","repel"]:
		entry.append_array([data.npc.nick,data.npc.city,data.npc.spirit])
	data.log.push_front(entry)
	if data.log.size()>8:data.log.pop_back()

func can_counter():
	if data.intro in [Intro.THROW,Intro.MOVE,Intro.REWARD,Intro.RULES] or (data.intro==Intro.WELCOME and data.turned==0):return false
	return data.notice.is_empty() and data.pending==-1 and data.raid<0 and data.puzzle.is_empty() and data.parade==0

func retaliate(now):
	data.visit=now
	data.counter=0
	var safe=data.guards>0
	var amount=0
	if safe:
		data.guards-=1
		data.blocked+=1
		amount=boosted(120*(data.stage+1),11)
		data.coins+=amount
	else:
		# Take from uncollected earnings only. Neither wallet nor building levels can fall.
		var unclaimed=income()
		amount=mini(floori(unclaimed*0.2),150*(1+data.stage))
		if amount>0:
			data.banked=unclaimed-amount
			data.income=now
	data.notice={"guarded":safe,"amount":amount}
	guard_log("guard" if safe else "loss",amount)

func acknowledge():
	if data.parade>0:data.parade=0
	else:data.notice={}
	save()

func shuffled(values):
	var a=values.duplicate()
	for j in range(a.size()-1,0,-1):
		var k=rng.randi_range(0,j)
		var old=a[j]
		a[j]=a[k]
		a[k]=old
	return a

func dispatch():
	if locked() or data.passes<=0:return false
	data.passes-=1
	data.raid=3
	begin_visit()
	save()
	return true

func begin_visit():
	data.encounter={"mode":"","bonus":data.revenge.has(data.raid),"rate":data.turn_rate if data.raid<3 else 1}
	pick_rival()
	data.visits+=1
	data.quiet=QUIET_MOVES

func pick_rival():
	var previous=data.npc
	var city=rng.randi_range(0,CITIES.size()-1)
	if previous.get("last_seen",0)>0 and city==previous.city:
		city=(city+rng.randi_range(1,CITIES.size()-1))%CITIES.size()
	var nick=HANDLES[rng.randi_range(0,HANDLES.size()-1)]+str(rng.randi_range(10,999))
	while nick in [previous.nick,data.nickname]:nick+="x"
	var spirit=rng.randi_range(0,BEASTS.size()-1)
	if spirit==previous.spirit:spirit=(spirit+1)%BEASTS.size()
	var levels=[]
	for i in 5:levels.append(rng.randi_range(2,5))
	# The amount shown is in the same coins as the award, including any multiplier.
	var balance=payout(maxi(LOOT.max(),attack_base(levels.max(),3)))+visit_pay(rng.randi_range(550,8900))
	data.npc={"nick":nick,"city":city,"spirit":spirit,"build":levels,"gold":balance,
		"last_seen":int(Time.get_unix_time_from_system())-rng.randi_range(3600,172799)}
	var shields=shuffled([0,1,2,3,4]).slice(0,2)
	data.encounter.merge({"vault":shuffled([0,0,0,0,1,1,1,1,2,2,2,2]),"opened":[],"target":-1,
		"shields":shields,"hint":shields[0]},true)

func find_rival():
	# The pass, catch bonus, rate and encounter cooldown belong to the visit.
	if data.raid<0 or data.encounter.get("mode","")!="":return false
	pick_rival()
	save()
	return true

func rival_hours():
	return maxi(1,floori((Time.get_unix_time_from_system()-data.npc.last_seen)/3600.0))

func rival_title():
	var location=text(Region.DISTRICTS[1]) if data.npc.city==1 else text(CITIES[data.npc.city])
	return text(["%s 님의 %s","%s’s %s"])%[data.npc.nick,location]

func mission(kind):
	if data.raid<0 or kind not in ["raid","inspect"] or data.encounter.mode!="":return false
	data.encounter.mode=kind
	if kind=="raid" and not data.encounter.has("jars"):
		if data.rotation.is_empty():
			data.rotation=shuffled(MINIGAMES)
			if data.rotation[0]==data.last_raid:data.rotation.push_back(data.rotation.pop_front())
		var e=data.encounter
		data.last_raid=data.rotation.pop_front()
		e.round=data.last_raid
		match e.round:
			"wheel":e.segment=rng.randi_range(0,WHEEL.size()-1)
			"drum":
				e.beats=[rng.randi_range(0,2),rng.randi_range(0,2),rng.randi_range(0,2)]
				e.taps=[]
			"hammer":e.center=rng.randf_range(0.29,0.71)
	save()
	return true

func in_round(id):
	return data.raid>=0 and data.encounter.mode=="raid" and data.encounter.get("round","vault")==id

func spin_wheel():
	if not in_round("wheel"):return {}
	return prize_for(WHEEL[data.encounter.segment])

func tap_drum(i):
	if not in_round("drum") or i not in range(3):return {}
	var e=data.encounter
	e.taps.append(i)
	if e.taps.size()<e.beats.size():
		save()
		return {"first":true}
	var points=0
	for step in e.beats.size():
		if e.taps[step]==e.beats[step]:points+=1
	return prize_for(maxi(0,points-1))

func strike(position):
	if not in_round("hammer") or not is_finite(position) or position<0.0 or position>1.0:return {}
	var distance=absf(position-data.encounter.center)
	return prize_for(2 if distance<=0.085 else 1 if distance<=0.225 else 0)

func prize_for(index):
	var id=data.encounter.round
	var result=settle("raid",LOOT[index],index)
	result.round=id
	return result

func open_safe(i):
	if data.raid<0 or i not in range(12):return {}
	var e=data.encounter
	if not in_round("vault") or not e.has("vault") or i in e.opened:return {}
	e.opened.append(i)
	var prize=e.vault[i]
	var count=0
	for key in e.opened:
		if e.vault[key]==prize:count+=1
	if count==3:return settle("raid",LOOT[prize],prize)
	save()
	return {"first":true,"detail":prize}

# Only unfinished visits from 0.3 and earlier still use jars.
func open_jar(i):
	if data.raid<0 or i not in range(5):return {}
	var e=data.encounter
	if e.mode!="raid" or not e.has("jars") or i in e.opened:return {}
	e.opened.append(i)
	if e.opened.size()==1:
		# One of the two highlighted jars contains the largest remaining amount.
		var others=shuffled([0,1,2,3,4])
		others.erase(i)
		var best=others[0]
		for k in others:
			if e.jars[k]>e.jars[best]:best=k
		others.erase(best)
		e.clues=[best,others[0]]
		save()
		return {"first":true,"amount":e.jars[i]}
	var coins=e.jars[i]+e.jars[e.opened[0]]
	return settle("raid",coins,i)

func select_target(i):
	if data.raid<0 or i not in range(5):return false
	var e=data.encounter
	if e.mode!="inspect" or e.get("target",-1)>=0:return false
	e.target=i
	e.reels=[rng.randi_range(0,2),rng.randi_range(0,2),rng.randi_range(0,2)]
	save()
	return true

func attack_base(level,matches):
	return 240+level*85+[0,0,170,650][matches]

func attack_value(i,matches):
	return attack_base(data.npc.build[i],matches)

func inspect(i):
	if data.raid<0 or i not in range(5) or data.encounter.mode!="inspect":return {}
	var e=data.encounter
	if e.get("target",-1)<0:select_target(i)
	if e.target!=i:return {}
	var shield=i in e.shields
	var matches=1
	for symbol in e.reels:matches=maxi(matches,e.reels.count(symbol))
	var base=120 if shield else attack_value(i,matches)
	if not shield:data.npc.build[i]=maxi(0,data.npc.build[i]-1)
	var r=settle("repel" if shield else "inspect",base,i)
	r.matches=matches
	return r

func payout(base):
	var e=data.encounter
	var money=visit_pay(base)*(2 if e.bonus else 1)
	money=boosted(money,3)
	return money*e.get("rate",1)

func settle(kind,base,detail):
	var bonus=data.encounter.bonus
	var money=payout(base)
	data.npc.gold=maxi(0,data.npc.gold-money)
	data.coins+=money
	data.stars+=1
	data.revenge.erase(data.raid)
	guard_log(kind,money,detail)
	data.raid=-1
	data.encounter={}
	if data.counter==0:data.counter=3
	save()
	return {"kind":kind,"money":money,"bonus":bonus,"first":false,"detail":detail}

func pair(a,b):
	if a==b or data.found.has(a) or data.found.has(b) or data.puzzle.is_empty():return -1
	if data.puzzle[a]==data.puzzle[b]:
		data.found.append_array([a,b])
	data.tries-=1
	var payout=0
	if data.tries<=0 or data.found.size()==6:
		payout=boosted(board_pay(100*data.found.size()+100),12)*data.turn_rate
		data.coins+=payout
		data.puzzle=[]
		data.found=[]
		data.tries=0
	save()
	return payout

func flower_goal():
	return Region.BLOOM_GOALS[data.stage]

func flower_reward():
	return boosted(Region.BLOOM_GOLD[data.stage],5)

func chests_ready():
	return int(data.flowers/flower_goal())

func flower_gift():
	var cash=_credit_chests()
	if cash>0:save()
	return cash

# Travel settles any unclaimed chests at the old stage's price in its own save.
func _credit_chests():
	var chests=chests_ready()
	if chests<=0:return 0
	data.flowers-=chests*flower_goal()
	data.gifts+=chests
	data.energy+=CHEST_THROWS*chests
	var cash=flower_reward()*chests
	data.coins+=cash
	return cash
