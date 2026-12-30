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

func take(slot,workshop,now):
	if wood.get(slot,0)>now:return 0
	wood[slot]=now+WOOD_DELAY
	# Two larger logs and two smaller ones. Five wood is reachable on day one.
	return 2 if workshop or slot%2==0 else 1

func refresh(logs,boat,now):
	if now<next_check:return
	next_check=now+1.
	for i in logs.size():
		if not logs[i].visible and wood.get(i,0)<=now and logs[i].position.distance_to(boat.position)>3.:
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
		f.returns=saved[4]
		f.shy=0.
		f.node.visible=f.returns<=now
		rod.dress(f)
