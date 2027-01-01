extends RefCounted
# The road through the game: chapters, upgrades and what each one asks for.
# Change the pace here. checks.gd plays the whole story many times and prints how long it takes.
const Weather=preload("res://weather.gd")
const Fish=preload("res://fish.gd")
const Gear=preload("res://gear.gd")
const Scrap=preload("res://scrap.gd")
const Daytime=preload("res://daytime.gd")
const Quests=preload("res://quests.gd")
const WAITING=["The white one","The red one","The third one"]
const SEA=4 # The last place in fish.gd
const DONE=6 # data.chapter after the ending
const CHAPTERS=["Log off","Forest Lake","Alder Brook","Mountain Lake","Mist Marsh","The Open Sea","Offline"]

# Each upgrade is a list of steps. The first step is what you start with.
const TRACKS={
	"bag":{"title":"Room for fish","steps":[
		{"name":"Two hands","coins":0,"wood":0,"value":5,"text":"Room for 5 fish"},
		{"name":"Plastic bag","coins":120,"wood":0,"value":8,"text":"Room for 8 fish. Rustles"},
		{"name":"Cooler bag","coins":400,"wood":0,"value":11,"text":"Room for 11 fish, and a sandwich"},
		{"name":"Backpack","coins":900,"wood":2,"value":15,"text":"Room for 15 fish"},
		{"name":"Picnic basket","coins":1700,"wood":5,"value":19,"text":"Room for 19 fish. No picnic"},
		{"name":"Duffel bag","coins":2800,"wood":5,"value":24,"text":"Room for 24 fish"},
		{"name":"Old chest","coins":4500,"wood":13,"value":29,"text":"Room for 29 fish"}]},
	"boat":{"title":"The boat","steps":[
		{"name":"Finn's old boat","coins":0,"wood":0,"value":7.0,"hold":2,"text":"She floats, mostly. Room for 2 fish"},
		{"name":"Patched hull","coins":650,"wood":8,"value":8.5,"hold":4,"text":"Faster hull, room for 2 more fish"},
		{"name":"Lake cruiser","coins":2600,"wood":12,"value":10.0,"hold":6,"text":"Stronger hull, room for 2 more fish"},
		{"name":"Sea cutter","coins":8500,"wood":18,"value":11.5,"hold":8,"text":"Offshore hull, room for 2 more fish"}]},
	"hut":{"title":"The hut","steps":[
		{"name":"Drafty hut","coins":0,"wood":0,"value":1.0,"text":"It leans a little to the left"},
		{"name":"Warm stove","coins":650,"wood":8,"value":1.25,"text":"Rested hands: bites come sooner"},
		{"name":"Proper home","coins":2900,"wood":13,"value":1.6,"text":"Well rested: bites come much sooner"}]},
	"work":{"title":"Workshop","steps":[
		{"name":"Not built","coins":0,"wood":0,"value":1,"text":"A pile of planks"},
		{"name":"Workshop","coins":1200,"wood":10,"value":2,"text":"Every bundle gives 2 wood"}]},
	"light":{"title":"Lighthouse","steps":[
		{"name":"Not built","coins":0,"wood":0,"value":1,"text":"A pile of bricks"},
		{"name":"Lighthouse","coins":3900,"wood":13,"value":2,"text":"Buyers find you: double prices"}]},
	# Built from scrap, once the workshop stands. parts is {number in scrap.gd: how many}.
	"fenders":{"title":"Around the boat","steps":[
		{"name":"Bare hull","coins":0,"wood":0,"value":1.0,"text":"Every big fish leaves a mark"},
		{"name":"Tyre fenders","coins":400,"wood":3,"parts":{4:3,3:2},"value":.5,"text":"Big fish do half the damage"},
		{"name":"Full tyre ring","coins":1950,"wood":5,"parts":{4:6,3:4},"value":.2,"text":"Big fish hardly leave a mark"}]},
	"sonar":{"title":"On the wheelhouse","steps":[
		{"name":"Nothing yet","coins":0,"wood":0,"value":0,"text":"Only his own two eyes"},
		{"name":"Homemade sonar","coins":800,"wood":1,"parts":{6:3,7:1,8:1,5:3},"value":4,"text":"Calls a big fish up from the deep"},
		{"name":"Deep sonar","coins":3250,"wood":3,"parts":{6:5,9:3,8:2,5:4},"value":10,"text":"Calls the biggest ones there are"}]},
	"lamp":{"title":"Over the water","steps":[
		{"name":"Nothing yet","coins":0,"wood":0,"value":0.0,"text":"It gets dark early"},
		{"name":"Bottle lantern","coins":260,"wood":1,"parts":{2:5,5:2},"value":3.0,"text":"Fish notice the float from farther away"}]},
	"lures":{"title":"In the tackle box","steps":[
		{"name":"Nothing yet","coins":0,"wood":0,"value":0.0,"text":"Bait is used at every bite"},
		{"name":"Tin can shiners","coins":260,"wood":0,"parts":{1:7},"value":.4,"text":"Bait often survives the bite"}]},
	"worms":{"title":"Behind the hut","steps":[
		{"name":"Nothing yet","coins":0,"wood":0,"value":0,"text":"A good spot in the shade"},
		{"name":"Boot garden","coins":130,"wood":1,"parts":{0:5},"value":3,"text":"3 free worms for every 10 fish you catch"}]},
}
const ORDER=["bag","boat","hut","work","light"]
const SCRAP=["fenders","sonar","lamp","lures","worms"]
# How heavy a fish each boat takes without trouble, in kg.
const TOUGH=[8.0,20.0,60.0,400.0]
# What you need before leaving each water, besides all eight species.
const NEEDS={
	1:{"bag":3,"boat":1},
	2:{"bag":4,"boat":2,"hut":1},
	3:{"bag":5,"rod":2,"work":1,"sonar":1},
	4:{"bag":6,"boat":3,"hut":2,"light":1,"rod":3,"fenders":1},
}

static func level(data,key):
	if key=="work":return data.levels[1]
	if key=="light":return data.levels[2]
	if key=="rod":return data.rods.max()
	return data.up.get(key,0)

static func step(data,key):
	return TRACKS[key].steps[level(data,key)]

static func next(data,key):
	var steps=TRACKS[key].steps
	var i=level(data,key)+1
	return steps[i] if i<steps.size() else null

static func value(data,key):
	return step(data,key).value

static func can_buy(data,key):
	var n=next(data,key)
	if n==null or data.coins<n.coins or data.wood<n.wood:return false
	if key in SCRAP and data.levels[1]==0:return false
	for i in n.get("parts",{}):
		if data.scrap[i]<n.parts[i]:return false
	return true

static func buy(data,key):
	if not can_buy(data,key):return false
	var n=next(data,key)
	data.coins-=n.coins
	data.wood-=n.wood
	for i in n.get("parts",{}):data.scrap[i]-=n.parts[i]
	if key=="work":data.levels[1]=1
	elif key=="light":data.levels[2]=1
	else:data.up[key]=data.up.get(key,0)+1
	return true

# Parts that are still missing for the next step of anything.
static func wanted(data):
	var list=Quests.scrap_wanted(data)
	for key in SCRAP:
		var n=next(data,key)
		if n==null:continue
		for i in n.parts:
			if data.scrap[i]<n.parts[i] and not list.has(i):list.append(i)
	return list

static func finds_scrap(data):
	return data.chapter>=Scrap.FROM_CHAPTER

# Damage from one hard run of a fish, as a share of the hull.
static func bump(data,weight):
	var heavy=weight/TOUGH[level(data,"boat")]
	# Repairs cost money, so an ordinary fish only scratches her. A monster still breaks her.
	return 0. if heavy<.3 else .16*pow(minf(heavy,4.)/4.,3.)*value(data,"fenders")

# Damage from running into somebody. The same for every boat, with or without tyres.
const KNOCK=.02
const PATCH_COINS=90 # For each percent

# What a patch does now, as [percent, coins, wood]. With too little money he mends what he can pay for.
static func patch(data):
	var percent=ceili(data.hull*100-.01)
	var now=mini(percent,int(data.coins/PATCH_COINS))
	return [now,now*PATCH_COINS,mini(ceili(now/25.),data.wood),percent]

static func room(data):
	return value(data,"bag") + (step(data,"boat").hold if data.boat else 0)

static func is_full(data):
	return data.bag.size()>=room(data)

# Waters open one chapter at a time.
static func is_open(data,area):
	return area==0 or data.get("open",false) or data.chapter>area

# Everything the next chapter asks for, as [text, done].
static func goals(data):
	var c=data.chapter
	if c==0:return [["Catch 3 fish from the pier",data.totals[0]>=3]]
	if c>=DONE:return [["%d of %d stars in the fish book"%[Fish.trophies(data.best),Fish.ALL_TROPHIES],Fish.trophies(data.best)==Fish.ALL_TROPHIES]]
	var area=c-1
	var found=Fish.known_in(area,data.journal)
	var list=[["%d of 8 species in %s"%[found,Fish.PLACES[area]],found==8],
		["%s: %d of 6 pieces"%[Quests.MAPS[area],Quests.bits(data.puzzle[area])],Quests.complete(data,area)]]
	if area==SEA:
		var missing=missing_gear(data)
		if missing!="":list.append([missing+", for the legends",false])
	for key in NEEDS.get(c,{}):
		var want=NEEDS[c][key]
		var title=Gear.RODS[want].name if key=="rod" else TRACKS[key].steps[want].name
		list.append([title,level(data,key)>=want])
	return list

static func ready(data):
	if data.chapter<1 or data.chapter>4:return false
	for g in goals(data):
		if not g[1]:return false
	return true

# One line that always says what to do next.
static func hint(data):
	var c=data.chapter
	if c==0:return "Slide from Cast to the water and let go.   %d of 3 fish"%mini(data.totals[0],3)
	if is_full(data):return "No room for more fish. Go to the hut and sell them."
	if c>=DONE:return "The big ones   •   %d of %d stars in the fish book"%[Fish.trophies(data.best),Fish.ALL_TROPHIES]
	if ready(data):return "Chapter %d is done. The next one starts in the hut."%c
	var line="Chapter %d"%c
	if next_legend(data)>=0:return line+"   •   %s waits far out at sea"%WAITING[next_legend(data)-5]
	for g in goals(data):
		if not g[1]:return line+"   •   "+("Next: " if not g[0].contains("species") else "")+g[0]
	return line

# Missing species grow more likely the longer you go without a new one.
# The three legends of the sea come one at a time, in order.
static func odds(data,area):
	var list=PackedFloat32Array()
	for id in 8:
		var chance=Fish.CHANCE[id]
		var caught=data.journal.has(Fish.info(area,id).name)
		if not caught:chance*=1.+.15*data.dry[area]
		if Fish.when(area,id)==Daytime.part(data.hour):chance*=Daytime.KEEN
		if Fish.likes(area,id)==data.get("weather",0):chance*=Weather.KEEN
		if id in Quests.fish_wanted(data,area):chance*=2.6
		# The legends never come by themselves. See next_legend.
		if area==SEA and id>=5:chance=0.
		list.append(chance)
	return list

# Show just the next missing item so the hut stays readable on a phone.
static func missing_gear(data):
	if level(data,"rod")<Gear.RODS.size()-1:return Gear.RODS[-1].name
	for key in ORDER+SCRAP:
		var upgrade=next(data,key)
		if upgrade!=null:return upgrade.name
	return ""

# Which legend waits far out at sea, or -1. They come in order, and only once.
static func next_legend(data):
	for id in [5,6,7]:
		var name=Fish.info(SEA,id).name
		if not data.journal.has(name):return id if may_meet(data,id) else -1
	return -1

static func may_meet(data,id):
	# The legends show themselves once the old chart of the deep is whole.
	if data.journal.has(Fish.info(SEA,id).name) or not Quests.complete(data,SEA) or missing_gear(data)!="":return false
	for before in range(0,id):
		if not data.journal.has(Fish.info(SEA,before).name):return false
	return true
