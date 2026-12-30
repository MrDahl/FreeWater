extends RefCounted
# Per-water depletion times use offline wall time so closed-app time counts.
const WOOD_DELAY = 15 * 60
const FISH_DELAY = 120
var wood := {}
var fish := []
var next_check := 0.0

func enter(data,area):
	if not data.waters.has(area):
		data.waters[area]={"wood":{},"fish":[]}
	wood=data.waters[area].wood
	fish=data.waters[area].fish
	next_check=0

# A deadline beyond one full delay means the device clock went backwards.
static func waiting(deadline,now,delay):
	return deadline>now and deadline<=now+delay

static func wood_ready(timers,slot,now):
	if waiting(timers.get(slot,0),now,WOOD_DELAY):return false
	timers.erase(slot)
	return true

func take(slot,workshop,now):
	if not wood_ready(wood,slot,now):return 0
	wood[slot]=now+WOOD_DELAY
	# Two larger logs and two smaller ones. Five wood is reachable on day one.
	return 2 if workshop or slot%2==0 else 1

func refresh(logs,boat,now):
	if waiting(next_check,now,1.):return
	next_check=now+1.
	for i in logs.size():
		if not logs[i].visible and wood_ready(wood,i,now) and logs[i].position.distance_to(boat.position)>3.:
			logs[i].show()

func store_school(school):
	fish.clear()
	for f in school:
		fish.append([f.id,f.weight,f.pos,f.anchor,f.get("returns",0.)])

func restore_school(rod,home,now):
	if fish.size()!=rod.school.size():
		rod.restock(home)
		for f in rod.school:f.returns=0.
		return
	rod.reset()
	for i in fish.size():
		var saved=fish[i]
		var f=rod.school[i]
		f.id=saved[0]
		f.kind=rod.Fish.info(rod.water,f.id)
		f.weight=saved[1]
		f.pos=saved[2]
		f.anchor=saved[3]
		# He was far out when he left. The fish are where he is now.
		if rod.water==4 and f.pos.distance_to(home)>46.:rod.place(f,home,4.,34.)
		f.returns=saved[4] if waiting(saved[4],now,FISH_DELAY) else 0.
		f.shy=0.
		f.node.visible=f.returns<=now
		rod.dress(f)
