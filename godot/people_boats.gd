extends Node3D
# The three boats of a water, and the marks somebody wants scanned.
# Finds its own places, so the shore can change. ChatGPT may restyle every shape here.
const Quests=preload("res://quests.gd")
const HOME=Vector3(1,0,6)
var spots=[]
var marks=[]
var boats=[]
var rings=[]
var signs=[]
var area=0
var clock=0.

func arrive(where,land,data):
	area=where
	for old in get_children():
		remove_child(old)
		old.queue_free()
	boats=[]
	signs=[]
	rings=[]
	find_places(land)
	for who in 3:
		var node=Node3D.new()
		add_child(node)
		node.position=spots[who]
		node.rotation.y=[.6,-1.1,2.4][who]+where
		build(node,Quests.PEOPLE[where][who])
		boats.append(node)
		var sign=Label3D.new()
		sign.font_size=150
		sign.outline_size=40
		sign.pixel_size=.011
		sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		sign.no_depth_test=true
		add_child(sign)
		signs.append(sign)
	for i in 3:
		var ring=MeshInstance3D.new()
		ring.mesh=TorusMesh.new()
		ring.mesh.outer_radius=1.
		ring.mesh.inner_radius=.88
		ring.mesh.ring_segments=4
		ring.material_override=paint("7ff0c0",true)
		add_child(ring)
		ring.position=marks[i]+Vector3.UP*.06
		rings.append(ring)
	refresh(data)

# Open water that can be reached from the landing in a few straight legs.
func find_places(land):
	var dice=RandomNumberGenerator.new()
	dice.seed=4100+area
	var known=[HOME]
	var found=[]
	var room=9.
	for tries in 6000:
		if found.size()==6:break
		if tries%1000==999:room*=.8
		var p=Vector3(dice.randf_range(-30,30),0,dice.randf_range(-6,32))
		if p.distance_to(HOME)<room or p.length()>38 or land.is_land(p,2.3):continue
		var fits=true
		for q in found+land.lake.supplies.map(func(s):return Vector3(s.x,0,s.y)):
			if p.distance_to(q)<(room if q in found else 3.6):fits=false
		if not fits:continue
		for q in known:
			if p.distance_to(q)<24 and land.open_water(q,p):
				found.append(p)
				known.append(p)
				break
	spots=found.slice(0,3)
	marks=found.slice(3,6)

func refresh(data):
	var scanning=Quests.scanner(data,area)>=0
	for i in rings.size():rings[i].visible=scanning and not Quests.scanned(data,area,i)
	for who in signs.size():
		signs[who].visible=data.boat and data.chapter>0 and Quests.current(data,area,who)!=null
		var ready=Quests.done(data,area,who)
		signs[who].text="?" if ready else ("…" if Quests.active(data,area,who) else "!")
		signs[who].modulate=Color("8fe0a0") if ready else Color("ffd23f")
		signs[who].outline_modulate=Color("2c3a30")

func animate(dt):
	clock+=dt
	for i in boats.size():
		boats[i].position.y=sin(clock*1.7+i*2.)*.05
		boats[i].rotation.z=sin(clock*1.3+i)*.035
		signs[i].position=boats[i].position+Vector3.UP*(3.5+.15*sin(clock*3+i))
	for i in rings.size():
		var k=1.1+fmod(clock*.7+i*.3,1.)*1.1
		rings[i].scale=Vector3(k,.4,k)

func near(p,reach):
	for i in spots.size():
		if spots[i].distance_to(p)<reach:return i
	return -1

func mark_near(p,data,reach=3.2):
	if Quests.scanner(data,area)<0:return -1
	for i in marks.size():
		if marks[i].distance_to(p)<reach and not Quests.scanned(data,area,i):return i
	return -1

# Boats keep a polite distance.
func give_way(p):
	for q in spots:
		if p.distance_to(q)<2.3 and p!=q:return q+(p-q).normalized()*2.3
	return p

# ---- Shapes ----

func paint(tint,bright=false):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(tint)
	m.roughness=.9
	if bright:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func part(node,kind,pos,size,tint,turn=Vector3.ZERO,bright=false):
	var o=MeshInstance3D.new()
	match kind:
		"box":o.mesh=BoxMesh.new()
		"ball":
			o.mesh=SphereMesh.new()
			o.mesh.radial_segments=9
			o.mesh.rings=5
		_:
			o.mesh=CylinderMesh.new()
			o.mesh.height=1
			o.mesh.bottom_radius=.5
			o.mesh.top_radius={"post":.5,"cone":.02,"hull":.66}[kind]
			o.mesh.radial_segments=10
	o.material_override=paint(tint,bright)
	node.add_child(o)
	o.position=pos
	o.scale=size
	o.rotation=turn
	return o

func build(node,person):
	var hull=person.boat[0]
	var tint=person.boat[1]
	var deck=.55
	match hull:
		"row":
			part(node,"hull",Vector3(0,.25,0),Vector3(1.25,.65,2.7),tint)
			part(node,"hull",Vector3(0,.56,0),Vector3(1.36,.1,2.85),"d4b68a")
			part(node,"post",Vector3(0,.6,0),Vector3(1.36,.06,2.9),"8a6a4a")
			for s in [-1,1]:part(node,"post",Vector3(s*1.2,.6,.2),Vector3(.09,1.6,.09),"a87f54",Vector3(.2,0,s*1.25))
		"punt":
			part(node,"box",Vector3(0,.25,0),Vector3(1.4,.45,3.6),tint)
			part(node,"box",Vector3(0,.5,0),Vector3(1.25,.06,3.4),"b8925f")
			part(node,"post",Vector3(.85,1.5,-1.1),Vector3(.08,3.,.08),"8a6a4a",Vector3(.15,0,-.12))
		"raft":
			for i in 5:part(node,"post",Vector3((i-2)*.42,.25,0),Vector3(.42,2.9,.42),["946c49","a57a52"][i%2],Vector3(PI/2,0,0))
			for z in [-1.,1.]:part(node,"box",Vector3(0,.48,z),Vector3(2.1,.09,.2),"d9b27a")
			part(node,"post",Vector3(.8,1.6,1.),Vector3(.09,2.3,.09),"8a6a4a")
			part(node,"box",Vector3(.42,2.45,1.),Vector3(.75,.5,.04),tint)
			deck=.5
		"steel":
			part(node,"hull",Vector3(0,.3,0),Vector3(1.5,.8,3.1),tint)
			part(node,"hull",Vector3(0,.68,0),Vector3(1.6,.1,3.25),"c3c9c4")
			part(node,"box",Vector3(0,1.15,.75),Vector3(1.05,.95,.9),"e6e4dc")
			part(node,"box",Vector3(0,1.3,.28),Vector3(.8,.36,.05),"2a889f")
			deck=.72
		"trawler":
			part(node,"hull",Vector3(0,.4,0),Vector3(1.8,1.,3.9),tint)
			part(node,"hull",Vector3(0,.88,0),Vector3(1.92,.14,4.1),"e6dfc8")
			part(node,"box",Vector3(0,1.55,.95),Vector3(1.2,1.25,1.1),"e9f0ea")
			part(node,"box",Vector3(0,1.8,.38),Vector3(.95,.4,.05),"2a889f")
			part(node,"post",Vector3(0,2.7,.95),Vector3(.12,1.4,.12),"5a3c28")
			part(node,"post",Vector3(0,2.6,.2),Vector3(.07,2.,.07),"5a3c28",Vector3(1.1,0,0))
			deck=.95
	figure(node,person.face,deck)
	call(person.boat[2],node,deck)

func figure(node,face,y):
	var z=-.15
	part(node,"post",Vector3(0,y+.42,z),Vector3(.5,.75,.42),face[2])
	part(node,"ball",Vector3(0,y+1.05,z),Vector3(.46,.5,.46),face[0])
	var extras=face[3].split(" ")
	if extras.has("beard"):part(node,"ball",Vector3(0,y+.93,z-.13),Vector3(.38,.34,.28),face[1])
	if extras.has("hat"):
		part(node,"post",Vector3(0,y+1.24,z),Vector3(.8,.06,.8),"8b733b")
		part(node,"post",Vector3(0,y+1.38,z),Vector3(.44,.26,.44),"a58a4a")
	elif extras.has("captain") or extras.has("cap") or extras.has("chef"):
		part(node,"post",Vector3(0,y+1.32,z),Vector3(.5,.22 if not extras.has("chef") else .42,.5),"f3efe2" if not extras.has("cap") else Color(face[2]).lightened(.1).to_html(false))
	else:part(node,"ball",Vector3(0,y+1.15,z+.05),Vector3(.52,.44,.5),face[1] if not extras.has("hood") else face[2])

func parcels(n,y):
	for q in [[-.2,.9,.5],[.25,1.,.38],[.05,1.05,.3]]:part(n,"box",Vector3(q[0],y+.2+(.35 if q[2]<.35 else 0.),q[1]),Vector3.ONE*q[2],"c49a63")
	part(n,"box",Vector3(-.2,y+.2,.9),Vector3(.08,.52,.52),"b4552e")
func hives(n,y):
	for q in [[-.5,-.9],[.5,-.9],[-.5,.6]]:
		for k in 3:part(n,"post",Vector3(q[0],y+.14+k*.24,q[1]),Vector3(.62-k*.13,.22,.62-k*.13),["e0a636","f0c25a"][k%2])
func duck(n,y):
	part(n,"ball",Vector3(-.5,y+.22,-.95),Vector3(.42,.32,.56),"f6e9b0")
	part(n,"ball",Vector3(-.5,y+.48,-1.15),Vector3(.26,.26,.26),"3f6e4a")
	part(n,"cone",Vector3(-.5,y+.46,-1.34),Vector3(.1,.18,.12),"ef893b",Vector3(-PI/2,0,0))
func sacks(n,y):
	for q in [[-.3,.9],[.3,1.],[0,1.35],[0,.95]]:part(n,"ball",Vector3(q[0],y+.22+(.36 if q==[0,.95] else 0.),q[1]),Vector3(.62,.46,.52),"e6dfc8")
func easel(n,y):
	for s in [-1,1]:part(n,"post",Vector3(s*.3,y+.65,-1.1),Vector3(.06,1.4,.06),"8a6a4a",Vector3(.1,0,s*-.15))
	part(n,"box",Vector3(0,y+.95,-1.05),Vector3(.85,.65,.06),"f6eedb")
	part(n,"box",Vector3(-.05,y+.9,-1.0),Vector3(.5,.2,.05),"85626f")
func teapot(n,y):
	part(n,"ball",Vector3(0,y+.4,.95),Vector3(.75,.65,.75),"b8452f")
	part(n,"cone",Vector3(.45,y+.5,.95),Vector3(.16,.5,.16),"b8452f",Vector3(0,0,-.9))
	part(n,"ball",Vector3(0,y+.78,.95),Vector3(.16,.16,.16),"ffd369")
	for i in 3:part(n,"ball",Vector3(.62+i*.06,y+.95+i*.28,.95),Vector3.ONE*(.18+.06*i),"f4f7f5")
func shovel(n,y):
	part(n,"post",Vector3(-.5,y+.5,-1.),Vector3(.07,1.5,.07),"8a6a4a",Vector3(.5,0,.2))
	for q in [[-.2,-1.2],[.35,-1.05]]:part(n,"box",Vector3(q[0],y+.15,q[1]),Vector3(.4,.35,.4),"dff0f4",Vector3(0,q[0],0))
func instruments(n,y):
	part(n,"post",Vector3(0,y+1.5,.8),Vector3(.07,1.6,.07),"4b575e")
	part(n,"cone",Vector3(0,y+2.2,.8),Vector3(.7,.3,.7),"d3cbb2",Vector3(PI,0,0))
	part(n,"box",Vector3(.35,y+.35,-1.),Vector3(.45,.4,.35),"d9a34a")
func goat(n,y):
	part(n,"box",Vector3(.1,y+.55,.75),Vector3(.42,.45,.85),"f3efe2")
	part(n,"box",Vector3(.1,y+.9,.28),Vector3(.3,.32,.36),"f3efe2")
	for s in [-1,1]:
		part(n,"cone",Vector3(.1+s*.09,y+1.2,.36),Vector3(.09,.34,.09),"8d866f",Vector3(.4,0,0))
		for z in [.45,1.05]:part(n,"box",Vector3(.1+s*.14,y+.17,z),Vector3(.1,.36,.1),"d8d2bd")
func lanterns(n,y):
	for i in 4:
		var q=Vector3([-.55,.55,-.55,.55][i],y,[-1.4,-1.4,1.4,1.4][i])
		part(n,"post",q+Vector3.UP*.55,Vector3(.06,1.1,.06),"4a3a2c")
		part(n,"ball",q+Vector3.UP*1.2,Vector3(.3,.38,.3),"ffdb86",Vector3.ZERO,true)
func frogs(n,y):
	for q in [[-.3,.8],[.3,.95],[0,1.2]]:
		part(n,"ball",Vector3(q[0],y+.18,q[1]),Vector3(.34,.26,.36),"7fae4a")
		for s in [-1,1]:part(n,"ball",Vector3(q[0]+s*.08,y+.33,q[1]-.08),Vector3.ONE*.1,"f3efe2")
func nets(n,y):
	for s in [-1,1]:part(n,"ball",Vector3(s*.45,y+.2,-1.2),Vector3(.7,.4,.8),"6d7a5f")
	for i in 3:part(n,"ball",Vector3(-.5+i*.5,y+.42,-1.3),Vector3.ONE*.2,"c9703a")
func pots(n,y):
	for q in [[-.4,-1.2,0],[.4,-1.2,0],[0,-1.2,.45]]:part(n,"box",Vector3(q[0],y+.22+q[2],q[1]),Vector3(.62,.42,.62),"a87f54")
func crates(n,y):
	part(n,"box",Vector3(-.2,y+.25,.95),Vector3(.6,.5,.6),"c49a63")
	part(n,"post",Vector3(.35,y+.22,.9),Vector3(.45,.42,.45),"8a9296")
	part(n,"ball",Vector3(.35,y+.45,.9),Vector3(.4,.16,.4),"d9643c")
func beacon(n,y):
	part(n,"post",Vector3(0,y+1.25,.75),Vector3(.5,.5,.5),"b8452f")
	part(n,"ball",Vector3(0,y+1.65,.75),Vector3(.46,.5,.46),"ffe08a",Vector3.ZERO,true)
	part(n,"cone",Vector3(0,y+2.,.75),Vector3(.7,.35,.7),"33424c")
