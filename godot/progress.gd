extends RefCounted
# The road through the game: chapters, upgrades and what each one asks for.
# Change the pace here. checks.gd plays the whole story many times and prints how long it takes.
const Fish=preload("res://fish.gd")
const Gear=preload("res://gear.gd")
const SEA=4 # The last place in fish.gd
const DONE=6 # data.chapter after the ending
const CHAPTERS=["Log off","Forest Lake","Alder Brook","Mountain Lake","Mist Marsh","The Open Sea","Offline"]

# Each upgrade is a list of steps. The first step is what you start with.
const TRACKS={
	"bag":{"title":"Room for fish","steps":[
		{"name":"Backpack","coins":0,"wood":0,"value":10,"text":"Room for 10 fish"},
		{"name":"Duffel bag","coins":700,"wood":6,"value":20,"text":"Room for 20 fish"},
		{"name":"Old chest","coins":3000,"wood":14,"value":40,"text":"Room for 40 fish"}]},
	"boat":{"title":"The boat","steps":[
		{"name":"Finn's old boat","coins":0,"wood":0,"value":7.0,"text":"She floats, mostly"},
		{"name":"Patched hull","coins":500,"wood":6,"value":8.5,"text":"Faster, and dry inside"},
		{"name":"Lake cruiser","coins":2500,"wood":12,"value":10.0,"text":"Built for cold, rough water"},
		{"name":"Sea cutter","coins":9000,"wood":20,"value":11.5,"text":"Ready for the open sea"}]},
	"hut":{"title":"The hut","steps":[
		{"name":"Drafty hut","coins":0,"wood":0,"value":1.0,"text":"It leans a little to the left"},
		{"name":"Warm stove","coins":500,"wood":6,"value":1.25,"text":"Rested hands: bites come sooner"},
		{"name":"Proper home","coins":3000,"wood":14,"value":1.6,"text":"Well rested: bites come much sooner"}]},
	"work":{"title":"Workshop","steps":[
		{"name":"Not built","coins":0,"wood":0,"value":1,"text":"A pile of planks"},
		{"name":"Workshop","coins":900,"wood":8,"value":2,"text":"Every bundle gives 2 wood"}]},
	"light":{"title":"Lighthouse","steps":[
		{"name":"Not built","coins":0,"wood":0,"value":1,"text":"A pile of bricks"},
		{"name":"Lighthouse","coins":4000,"wood":16,"value":2,"text":"Buyers find you: double prices"}]},
}
const ORDER=["bag","boat","hut","work","light"]
# What you need before leaving each water, besides all eight species.
const NEEDS={
	1:{"boat":1},
	2:{"boat":2,"hut":1},
	3:{"bag":1,"rod":2},
	4:{"bag":2,"boat":3,"hut":2,"work":1,"light":1,"rod":3},
}

static func level(data,key):
	if key=="work":return data.levels[1]
	if key=="light":return data.levels[2]
	if key=="rod":return data.rods.max()
	return data.up[key]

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
	return n!=null and data.coins>=n.coins and data.wood>=n.wood

static func buy(data,key):
	if not can_buy(data,key):return false
	var n=next(data,key)
	data.coins-=n.coins
	data.wood-=n.wood
	if key=="work":data.levels[1]=1
	elif key=="light":data.levels[2]=1
	else:data.up[key]+=1
	return true

static func room(data):
	return value(data,"bag")

static func is_full(data):
	return data.bag.size()>=room(data)

# Waters open one chapter at a time.
static func is_open(data,area):
	return area==0 or data.get("open",false) or data.chapter>area

# Everything the next chapter asks for, as [text, done].
static func goals(data):
	var c=data.chapter
	if c==0:return [["Catch 3 fish from the pier",data.totals[0]>=3]]
	if c>=DONE:return [["Nothing left to do but fish",true]]
	var area=c-1
	var found=Fish.known_in(area,data.journal)
	var list=[["%d of 8 species in %s"%[found,Fish.PLACES[area]],found==8]]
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
	if c>=DONE:return ""
	if ready(data):return "Chapter %d is done. The next one starts in the hut."%c
	var line="Chapter %d"%c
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
		if area==SEA and id>=5 and not may_meet(data,id):chance=0.
		list.append(chance)
	return list

static func may_meet(data,id):
	if data.journal.has(Fish.info(SEA,id).name):return false
	for before in range(0,id):
		if not data.journal.has(Fish.info(SEA,before).name):return false
	return true
