extends RefCounted
# Decides what grows where. Tall trees keep back from any bank he would look across,
# so nothing hides a boat, a fish or a float.
const Greenery=preload("res://greenery.gd")
# kind: how common, height for keeping clear views, least and most metres from the water, size
const WOODS=[
	{"pine":[9,5.,2.6],"spruce":[4,5.6,3.],"birch":[4,4.6,2.2],"willow":[1.2,3.9,1.3],"green_oak":[2,4.3,2.6]},
	{"alder":[8,4.3,1.8],"maple":[4,4.3,2.2],"oak":[4,4.3,2.4],"birch":[3,4.6,2.2],"pine":[1.5,5.,5.],"willow":[1.,3.9,1.3]},
	{"fir":[10,5.,2.4]},
	{"willow":[7,3.9,1.1],"green_oak":[2,4.3,2.5],"birch":[1.5,4.6,2.2]},
	{"spruce":[6,5.6,6.],"pine":[3,5.,6.]}]
const SMALL=[
	{"grass":26,"flowers":5,"bush":5,"rock":2,"fern":4,"log":.4,"stump":.6,"boulder":.5},
	{"grass":12,"dry_grass":14,"leaves":20,"gold_bush":5,"rock":2.,"flowers":2,"stump":1,"log":.8,"fern":2,"boulder":.4},
	{"snow_grass":8,"ice_rock":5,"boulder":0},
	{"grass":18,"fern":9,"bush":5,"flowers":2,"log":1.6,"stump":1,"rock":1.5},
	{"grass":16,"rock":2,"flowers":1}]
var dice=RandomNumberGenerator.new()
var shore
var green=Greenery.new()
# Kept open for buildings, camp and fields, as rectangles on the map.
const OPEN=[
	[Rect2(-15,-8.4,17.5,11),Rect2(1.2,-6,6,6),Rect2(7.2,-1.6,4.6,4)],
	[Rect2(-8.6,-5.4,10,7.5),Rect2(-17,-15,9,7),Rect2(-3,15.5,13,7),Rect2(1.4,-14.5,5.4,5.5)],
	[Rect2(1.2,-11.5,5.8,7)],
	[Rect2(7.4,-13.8,5.4,6)],
	[Rect2(-16,-13,25,16)]]

# Planting is worked out once for each water, and remembered.
static var planted={}

static func plant(area,where):
	if not planted.has(area):
		var garden=load("res://flora.gd").new()
		garden.plan(area,where)
		planted[area]=garden.green.beds
	return planted[area]

func populate(scene,area,where):
	green.beds=plant(area,where)
	green.grow(scene)

func plan(area,where):
	shore=where
	dice.seed=300+area
	var clumps=FastNoiseLite.new()
	clumps.seed=5+area
	clumps.frequency=.085
	var trees=[]
	var spread=[2.1,2.1,2.3,2.4,2.4][area]
	for tries in 3400:
		var q=Vector2(dice.randf_range(-78,78),dice.randf_range(-34,58))
		if is_open(q,area,1.2):continue
		if clumps.get_noise_2d(q.x,q.y)<dice.randf_range(-.55,.12):continue
		var d=shore.reach(q)
		if d<1.1 or shore.on_path(q)<1.5:continue
		var kind=pick(WOODS[area])
		var facts=WOODS[area][kind]
		if d<facts[2] or shore.height(q,d)<.55:continue # No trees in the wet hollows by the shore
		var size=dice.randf_range(.78,1.22)
		if hides(q,facts[1]*size):continue
		var free=true
		for t in trees:
			if absf(t.x-q.x)<spread and t.distance_to(q)<spread*size:
				free=false
				break
		if not free:continue
		trees.append(q)
		green.put(kind,at(q,d),size,dice.randf()*TAU)
	for tries in [2200,2500,1200,2000,1200][area]:
		var q=Vector2(dice.randf_range(-74,74),dice.randf_range(-30,54))
		var d=shore.reach(q)
		if d<.9:continue
		var kind=pick(SMALL[area])
		if d<shore.beach(q)+.3 and not kind in ["rock","ice_rock","leaves"]:kind="pebbles"
		if shore.on_path(q)<1.:
			if not kind in ["leaves","pebbles"]:continue
		if is_open(q,area,0.) and not kind in ["grass","flowers","leaves","dry_grass","pebbles"]:continue
		if area==4 and is_open(q,area,0.):continue
		# Not up through the boats on the beach.
		if area==0 and (q.distance_to(Vector2(-10.95,1.56))<2.3 or q.distance_to(Vector2(9.42,.16))<2.5):continue
		green.put(kind,at(q,d),dice.randf_range(.75,1.3),dice.randf()*TAU)
	edge(area)

func at(q,d):
	return Vector3(q.x,shore.height(q,d)-.02,q.y)

func is_open(q,area,margin):
	for r in OPEN[area]:
		if r.grow(margin).has_point(q):return true
	return false

# The camera looks north and down, so a tree covers what lies behind it.
func hides(q,high):
	for k in [.45,.85]:
		if Geometry2D.is_point_in_polygon(q+Vector2(-.34,-1.).normalized()*high*k,shore.lake.outline):return true
	return false

func pick(table):
	var sum=0.
	for k in table:sum+=table[k][0] if table[k] is Array else table[k]
	var roll=dice.randf()*sum
	for k in table:
		roll-=table[k][0] if table[k] is Array else table[k]
		if roll<=0:return k
	return table.keys()[0]

# Rushes, lilies and stones along the waterline, in clusters with open water between.
func edge(area):
	var lake=shore.lake
	var walk=0.
	var clump=FastNoiseLite.new()
	clump.seed=40+area
	clump.frequency=.13
	for i in lake.bank.size():
		var a=lake.bank[i-1]
		var way=(lake.bank[i]-a)
		var inward=way.normalized().rotated(PI*.5)
		for j in ceili(way.length()/.8):
			walk+=.8
			var foot=a+way*(j+.5)/ceili(way.length()/.8)
			if absf(foot.x)>76 or foot.y>58:continue
			var n=clump.get_noise_1d(walk)
			var near_pier=area==0 and Rect2(-6.5,-6,14.5,10).has_point(foot)
			if near_pier or area==4 or area==2 and n<.1:
				if dice.randf()<.35:wet("pebbles",foot+inward*dice.randf_range(.1,1.),-.0)
				continue
			if n>.12 and area!=2:
				if dice.randf()<.75:wet("cattail",foot+inward*dice.randf_range(.1,.55),.1)
				if dice.randf()<.38:wet("lily" if dice.randf()<.45 else "pads",foot+inward*dice.randf_range(1.,2.),null)
			elif n<-.22:
				wet("ice_rock" if area==2 else "rock",foot+inward*dice.randf_range(-.4,.5),0.,dice.randf_range(.4,.85))
			elif dice.randf()<.5:wet("pebbles",foot+inward*dice.randf_range(-.6,1.3),0.)
			if dice.randf()<.3:wet("weed",foot+inward*dice.randf_range(1.1,3.),0.)

func wet(kind,q,lift,size=0.):
	for deck in shore.lake.decks:
		if deck.grow(.7).has_point(q):return
	var y=.0 if lift==null else shore.height(q)+lift
	if lift==null and shore.reach(q)>-.8:return
	green.put(kind,Vector3(q.x,y,q.y),size if size>0 else dice.randf_range(.8,1.2),dice.randf()*TAU)
