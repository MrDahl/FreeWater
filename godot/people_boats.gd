extends Node3D
# The three boats of a water, and the marks somebody wants scanned.
# Finds its own places, so the shore can change.
const Quests=preload("res://quests.gd")
const HOME=Vector3(1,0,6)
var spots=[]
var marks=[]
var boats=[]
var rings=[]
var signs=[]
var area=0
var clock=0.

func arrive(where,shape,data):
	area=where
	for old in get_children():
		remove_child(old)
		old.queue_free()
	boats=[]
	signs=[]
	rings=[]
	find_places(shape)
	land=shape
	drift=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
	spin=[0.,0.,0.]
	sore=[0.,0.,0.]
	rock=[0.,0.,0.]
	for who in 3:
		var node=Node3D.new()
		add_child(node)
		node.position=spots[who]
		node.rotation.y=[.6,-1.1,2.4][who]+where
		build(node,Quests.PEOPLE[where][who])
		boats.append(node)
		var smudge=get_parent().world.float_shadow(node,Vector2(4.,5.))
		smudge.position=Vector3(0,.03,0)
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
func find_places(shape):
	var dice=RandomNumberGenerator.new()
	dice.seed=4100+area
	var known=[HOME]
	var found=[]
	var room=9.
	for tries in 6000:
		if found.size()==6:break
		if tries%1000==999:room*=.8
		var p=Vector3(dice.randf_range(-30,30),0,dice.randf_range(-6,32))
		if p.distance_to(HOME)<room or p.length()>38 or shape.is_land(p,2.3):continue
		var fits=true
		for q in found+shape.lake.supplies.map(func(s):return Vector3(s.x,0,s.y)):
			if p.distance_to(q)<(room if q in found else 3.6):fits=false
		if not fits:continue
		for q in known:
			if p.distance_to(q)<24 and shape.open_water(q,p):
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
	glide(dt)
	for i in boats.size():
		boats[i].position.y=sin(clock*1.7+i*2.)*.05
		boats[i].rotation.z=sin(clock*1.3+i)*.035+sin(clock*9.)*.2*rock[i]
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

# ---- Bumping ----
# He can shove the others about, just because. They float off a little, turn, and say what they think.
const WORDS=["Oi!","Mind the paint!","Hello to you too.","That was my coffee.","Is this how they park in the city?","I was here first.","The sea is large, you know."]
const SHAPE={"row":[1.52,.95],"punt":[1.8,.76],"raft":[1.55,1.05],"steel":[1.72,.89],"trawler":[1.98,.98]}
var land
var drift=[] # How each boat is moving, and how fast it turns
var spin=[]
var sore=[] # Seconds until the same boat can be hit again
var rock=[]

# Half the size of a boat, seen from the side that dir points at.
static func girth(size,turn,dir):
	var ahead=absf(dir.dot(Vector3(sin(turn),0,cos(turn))))
	return size[0]*ahead+size[1]*sqrt(maxf(0.,1.-ahead*ahead))

# Moves a boat if there is water for it, and whoever is in its way.
func shift(i,to,deep=0):
	if land.is_land(to,1.3) or not land.lake.roams(to):return false
	for j in spots.size():
		var gap=spots[j]-to
		if j==i or gap.length()>=3.4:continue
		if deep>1 or not shift(j,to+gap.normalized()*3.4,deep+1):return false
		drift[j]=drift[i]*.6
	spots[i]=to
	return true

# The boat wants to be at p. Returns where it can be, and who was hit just now.
func meet(p,turn,size,speed,sailing):
	var hit=-1
	for i in spots.size():
		var gap=spots[i]-p
		gap.y=0
		if gap.length()<.01:gap=Vector3(0,0,.01)
		var dir=gap.normalized()
		var room=girth(size,turn,dir)+girth(SHAPE[Quests.PEOPLE[area][i].boat[0]],boats[i].rotation.y,dir)+.25
		var deep=room-gap.length()
		if deep<=0:continue
		if sailing:
			if sore[i]<=0:
				hit=i
				rock[i]=1.
			sore[i]=1.2
			drift[i]=dir*speed*.5
			# Hit off the middle, she turns.
			var side=Vector3(sin(turn),0,cos(turn)).cross(dir).y
			spin[i]=clampf(side*1.6,-1.,1.)
		var free=false
		for bend in [0.,.6,-.6,1.2,-1.2]:
			if shift(i,spots[i]+dir.rotated(Vector3.UP,bend)*deep):
				free=true
				break
		if not free:
			drift[i]=Vector3.ZERO
			p-=dir*deep
	return [p,hit]

func glide(dt):
	for i in spots.size():
		sore[i]=maxf(0,sore[i]-dt)
		rock[i]=move_toward(rock[i],0,dt*.7)
		if drift[i].length()>.05 and not shift(i,spots[i]+drift[i]*dt):drift[i]=Vector3.ZERO
		drift[i]*=exp(-1.5*dt)
		spin[i]*=exp(-1.3*dt)
		boats[i].rotation.y+=spin[i]*dt
		boats[i].position=spots[i]

# On an errand he sails round the others instead.
func give_way(p):
	for q in spots:
		if p.distance_to(q)<2.8 and p!=q:return q+(p-q).normalized()*2.8
	return p

# ---- Shapes ----
# Bake the coloured parts once per visitor. Moving the parent still rocks the
# entire craft, but a crate or a lock of hair costs no extra draw call.
const OAK="966542"
const ROPE="e5c592"
const MILK="f6ecd2"
const INK="29373a"
const RUST="c25335"
const GOLD="f2b842"
var models={}
var shapes={}
var batches=[]
var frame=Transform3D.IDENTITY

func paint(tint,bright=false):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(tint)
	m.roughness=.9
	if bright:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func geometry(kind):
	if shapes.has(kind):return shapes[kind]
	var mesh
	match kind:
		"box":mesh=BoxMesh.new()
		"ball":
			mesh=SphereMesh.new()
			mesh.radial_segments=9
			mesh.rings=4
		"ring":
			mesh=TorusMesh.new()
			mesh.outer_radius=.5
			mesh.inner_radius=.22
			mesh.rings=14
			mesh.ring_segments=7
		_:
			mesh=CylinderMesh.new()
			mesh.height=1
			mesh.bottom_radius=.5
			mesh.top_radius={"post":.5,"cone":.02,"hull":.64,"coat":.36}[kind]
			mesh.radial_segments=10
	shapes[kind]=mesh.get_mesh_arrays()
	return shapes[kind]

func part(_node,kind,pos,size,tint,turn=Vector3.ZERO,bright=false):
	var arrays=geometry(kind)
	var basis=frame.basis*Basis.from_euler(turn).scaled_local(size)
	var normal=basis.inverse().transposed()
	var batch=batches[int(bright)]
	var color=Color(tint)
	var first=batch[0].size()
	for v in arrays[Mesh.ARRAY_VERTEX]:batch[0].append(frame*pos+basis*v)
	for v in arrays[Mesh.ARRAY_NORMAL]:batch[1].append((normal*v).normalized())
	for i in arrays[Mesh.ARRAY_VERTEX].size():batch[2].append(color)
	for i in arrays[Mesh.ARRAY_INDEX]:batch[3].append(first+i)

func bake():
	var mesh=ArrayMesh.new()
	for i in batches.size():
		var b=batches[i]
		if b[0].is_empty():continue
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=PackedVector3Array(b[0])
		arrays[Mesh.ARRAY_NORMAL]=PackedVector3Array(b[1])
		arrays[Mesh.ARRAY_COLOR]=PackedColorArray(b[2])
		arrays[Mesh.ARRAY_INDEX]=PackedInt32Array(b[3])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var m=paint("ffffff",i==1)
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=true
		mesh.surface_set_material(mesh.get_surface_count()-1,m)
	batches.clear()
	return mesh

func build(node,person):
	var model=MeshInstance3D.new()
	node.add_child(model)
	if models.has(person.name):
		model.mesh=models[person.name]
		return
	batches=[[[],[],[],[]],[[],[],[],[]]]
	var hull=person.boat[0]
	var tint=person.boat[1]
	var loadout=person.boat[2]
	var deck={"row":.58,"punt":.53,"raft":.48,"steel":.72,"trawler":.84}[hull]
	var length={"row":3.05,"punt":3.6,"raft":3.1,"steel":3.45,"trawler":3.97}[hull]
	var width={"row":1.55,"punt":1.52,"raft":2.1,"steel":1.78,"trawler":1.96}[hull]
	if hull=="raft":
		for i in 5:
			part(node,"post",Vector3((i-2)*.42,.22,0),Vector3(.43,length,.43),[OAK,"b98556"][i%2],Vector3(PI/2,0,0))
		for z in [-1.17,1.17]:
			part(node,"box",Vector3(0,.43,z),Vector3(2.12,.1,.18),ROPE)
		var flag={"duck":RUST,"hives":GOLD,"goat":"638f88"}[loadout]
		part(node,"post",Vector3(.88,1.46,1.1),Vector3(.075,2.1,.075),OAK)
		part(node,"box",Vector3(.49,2.22,1.1),Vector3(.8,.52,.06),flag)
		part(node,"box",Vector3(.23,2.22,1.1),Vector3(.12,.54,.07),MILK)
	else:
		var form="box" if hull=="punt" else "hull"
		part(node,form,Vector3(0,deck*.35,0),Vector3(width*.79,deck,length*.79) if form=="hull" else Vector3(width,deck,length),tint)
		part(node,form,Vector3(0,deck-.09,0),Vector3(width*.8,.18,length*.8) if form=="hull" else Vector3(width,.18,length),MILK)
		part(node,"box" if hull=="punt" else "post",Vector3(0,deck,0),Vector3(width*.9,.09,length*.93),OAK)
		for side in [-1,1]:
			part(node,"box",Vector3(side*width*.43,deck+.1,0),Vector3(.12,.2,length*.96 if hull=="punt" else length*.49),tint)
			if hull=="row":
				part(node,"box",Vector3(0,deck+.12,side*.57),Vector3(1.34,.1,.22),ROPE)
				part(node,"post",Vector3(side*.93,deck,.16),Vector3(.077,1.22,.077),OAK,Vector3(.0,0,side*1.23))
				part(node,"box",Vector3(side*1.61,.34,.16),Vector3(.59,.09,.26),ROPE,Vector3(0,0,-side*.33))
		if hull=="punt":
			part(node,"post",Vector3(.68,1.32,-.69),Vector3(.08,2.62,.08),OAK,Vector3(.23,0,-.12))
		if hull in ["trawler","steel"]:
			var height=1.07 if hull=="trawler" else .76
			part(node,"box",Vector3(0,deck+height*.5,.92),Vector3(1.14,height,.87),MILK)
			part(node,"box",Vector3(0,deck+height-.25,.92),Vector3(1.16,.33,.89),"386272")
			part(node,"box",Vector3(0,deck+height,.92),Vector3(1.34,.13,1.08),tint)
			if hull=="trawler":
				part(node,"post",Vector3(.51,deck+1.48,1.15),Vector3(.15,1.,.15),INK)
				part(node,"post",Vector3(.51,deck+1.9,1.15),Vector3(.21,.17,.21),RUST)
	# Face the near bank, independent of which way the bow points.
	frame=Transform3D(Basis(Vector3.UP,-node.rotation.y-.32),Vector3(0,deck+.04,-.23 if hull in ["steel","trawler"] else 0.))
	figure(node,person.face,0.)
	frame=Transform3D.IDENTITY
	call(loadout,node,deck)
	model.mesh=bake()
	models[person.name]=model.mesh

# Seated, y is where the body would stand, and the seat is SEAT_HIGH above his heels.
const SEAT_HIGH=.425
# reach says where a hand should be, by side: {-1:left, 1:right}. The arm follows.
func figure(node,face,y,seated=false,reach={}):
	var skin=face[0]
	var hair=face[1]
	var coat=face[2]
	var flags=face[3].split(" ")
	if "braids" in flags:frame.basis=frame.basis.scaled_local(Vector3(.9,.83,.9))
	var head=Vector3(0,y+1.22,0)
	for s in [-1,1]:
		if seated:
			# Knees in front of the seat, heels on the ground, hands on his knees.
			part(node,"post",Vector3(s*.17,y+SEAT_HIGH+.1,.24),Vector3(.24,.52,.24),INK,Vector3(PI/2,0,0))
			part(node,"ball",Vector3(s*.17,y+SEAT_HIGH+.1,.5),Vector3(.245,.245,.245),INK)
			part(node,"post",Vector3(s*.17,y+.26,.5),Vector3(.22,.52,.22),INK)
			part(node,"ball",Vector3(s*.17,y+.07,.57),Vector3(.25,.16,.4),INK)
		else:part(node,"post",Vector3(s*.14,y+.2,0),Vector3(.22,.4,.26),INK)
		if seated or reach.has(s):
			var hand=Vector3(0,y,0)+reach.get(s,Vector3(s*.27,.7,.44))
			var shoulder=Vector3(s*.31,y+.9+(SEAT_HIGH-.255 if seated else 0.),.04)
			var span=hand-shoulder
			part(node,"post",(hand+shoulder)/2,Vector3(.19,span.length()+.06,.2),coat,Basis(Quaternion(Vector3.UP,-span.normalized())).get_euler())
			part(node,"ball",hand,Vector3.ONE*.2,skin)
			continue
		part(node,"post",Vector3(s*.36,y+.68,.05),Vector3(.19,.57,.21),coat,Vector3(-.25,0,s*.2))
		part(node,"ball",Vector3(s*.41,y+.43,.13),Vector3.ONE*.2,skin)
	if seated:
		y+=SEAT_HIGH-.255
		head.y+=SEAT_HIGH-.255
	part(node,"coat",Vector3(0,y+.65,0),Vector3(.76,.79,.64),coat)
	part(node,"post",Vector3(0,y+.99,0),Vector3(.66,.13,.61),GOLD if "captain" in flags else ROPE)
	part(node,"ball",head,Vector3(.61,.65,.59),skin)
	part(node,"ball",head+Vector3(0,.13,-.09),Vector3(.68,.55,.57),hair)
	for s in [-1,1]:
		var eye=head+Vector3(s*.119,.03,.267)
		if "glasses" in flags:part(node,"ball",eye,Vector3(.247,.222,.08),INK)
		part(node,"ball",eye+Vector3.BACK*.041,Vector3.ONE*.071,MILK if "glasses" in flags else INK)
		if "braids" in flags:
			for j in 4:part(node,"ball",head+Vector3(s*(.29+j*.046),.08-j*.15,0),Vector3.ONE*.21,hair if j<3 else RUST)
		if "moustache" in flags:part(node,"ball",head+Vector3(s*.1,-.073,.28),Vector3(.27,.115,.106),hair,Vector3(0,0,s*-.28))
	if "beard" in flags:part(node,"coat",head+Vector3(0,-.21,.14),Vector3(.48,.37,.45),hair,Vector3(PI,0,0))
	if "bun" in flags:part(node,"ball",head+Vector3(0,.41,-.17),Vector3.ONE*.38,hair)
	if "curls" in flags:
		for i in 8:part(node,"ball",head+Vector3(.28*cos(i*PI/4),.25,.25*sin(i*PI/4)),Vector3.ONE*.32,hair)
	if "hat" in flags:
		part(node,"post",head+Vector3.UP*.26,Vector3(1.06,.08,1.06),ROPE)
		part(node,"coat",head+Vector3.UP*.42,Vector3(.66,.28,.66),GOLD if coat=="c98a2e" else OAK)
	elif "chef" in flags:
		part(node,"post",head+Vector3.UP*.39,Vector3(.61,.4,.61),MILK)
		for i in 5:part(node,"ball",head+Vector3(.22*cos(i*TAU/5),.63,.22*sin(i*TAU/5)),Vector3.ONE*.41,"fff9eb")
	elif "beret" in flags:
		part(node,"ball",head+Vector3(.08,.33,0),Vector3(.9,.34,.83),"852e32",Vector3(0,0,.25))
		part(node,"post",head+Vector3.UP*.51,Vector3(.1,.14,.1),INK)
	elif "hood" in flags or "shawl" in flags:
		part(node,"ball",head+Vector3(0,.02,-.16),Vector3(.89,.98,.79),coat)
		part(node,"coat",head-Vector3.UP*.29,Vector3(.98,.31,.8),hair if "shawl" in flags else ROPE)
	elif "captain" in flags or "cap" in flags:
		part(node,"post",head+Vector3(0,.23,.17),Vector3(.7,.08,.56),INK)
		part(node,"hull",head+Vector3.UP*.35,Vector3(.63,.22,.59),MILK if "captain" in flags else coat)

func parcels(n,y):
	for q in [[-.2,.9,.5],[.25,1.,.38],[.05,1.05,.3]]:part(n,"box",Vector3(q[0],y+.2+(.35 if q[2]<.35 else 0.),q[1]),Vector3.ONE*q[2],"c49a63")
	part(n,"box",Vector3(-.2,y+.2,.9),Vector3(.08,.52,.52),"b4552e")
	for i in 3:
		part(n,"box",Vector3(.06,y+.82+i*.085,.92),Vector3(.74,.08,.56),MILK,Vector3(0,i*.16,0))
	part(n,"box",Vector3(.06,y+.9,.92),Vector3(.1,.34,.62),RUST)

func hives(n,y):
	for q in [[-.5,-.9],[.5,-.9],[-.5,.6]]:
		for k in 3:part(n,"post",Vector3(q[0],y+.14+k*.24,q[1]),Vector3(.62-k*.13,.22,.62-k*.13),["e0a636","f0c25a"][k%2])
	for x in [-.5,.5]:
		part(n,"box",Vector3(x,y+.27,-.63),Vector3(.26,.12,.08),INK)
		part(n,"cone",Vector3(x,y+.81,-.9),Vector3(.82,.31,.82),OAK)

func duck(n,y):
	part(n,"ball",Vector3(-.5,y+.22,-.95),Vector3(.42,.32,.56),"f6e9b0")
	part(n,"ball",Vector3(-.5,y+.65,-1.15),Vector3(.39,.39,.39),"3f6e4a")
	part(n,"cone",Vector3(-.5,y+.64,-1.39),Vector3(.1,.18,.12),"ef893b",Vector3(-PI/2,0,0))
	part(n,"ball",Vector3(-.5,y+.38,-.99),Vector3(.63,.5,.75),MILK)
	for s in [-1,1]:
		part(n,"ball",Vector3(-.5+s*.28,y+.4,-.92),Vector3(.19,.28,.49),"ce9a54")
	part(n,"post",Vector3(-.5,y+.77,-1.15),Vector3(.54,.075,.54),INK)
	part(n,"post",Vector3(-.5,y+.85,-1.15),Vector3(.43,.14,.43),MILK)

func sacks(n,y):
	for q in [[-.3,.9],[.3,1.],[0,1.35],[0,.95]]:part(n,"ball",Vector3(q[0],y+.22+(.36 if q==[0,.95] else 0.),q[1]),Vector3(.62,.46,.52),"e6dfc8")
	for x in [-.36,.36]:
		part(n,"coat",Vector3(x,y+.37,1.08),Vector3(.69,.75,.73),"e6d3ac")
		part(n,"post",Vector3(x,y+.69,1.08),Vector3(.47,.1,.49),OAK)
		part(n,"hull",Vector3(x,y+.81,1.08),Vector3(.4,.17,.4),MILK)

func easel(n,y):
	for s in [-1,1]:part(n,"post",Vector3(s*.3,y+.65,-1.1),Vector3(.06,1.4,.06),"8a6a4a",Vector3(.1,0,s*-.15))
	part(n,"box",Vector3(0,y+.95,-1.05),Vector3(1.18,.92,.06),"f6eedb")
	part(n,"box",Vector3(-.05,y+.9,-1.0),Vector3(.5,.2,.05),"85626f")
	for side in [-1,1]:
		part(n,"box",Vector3(0,y+.87,-1.05+side*.046),Vector3(.9,.28,.025),"57999c")
		part(n,"ball",Vector3(.22,y+1.17,-1.05+side*.052),Vector3(.26,.26,.04),GOLD)
	part(n,"box",Vector3(0,y+.49,-1.05),Vector3(1.29,.1,.27),OAK)

func teapot(n,y):
	part(n,"ball",Vector3(0,y+.4,.95),Vector3(.75,.65,.75),"b8452f")
	part(n,"cone",Vector3(.45,y+.5,.95),Vector3(.16,.5,.16),"b8452f",Vector3(0,0,-.9))
	part(n,"ball",Vector3(0,y+.78,.95),Vector3(.16,.16,.16),"ffd369")
	for i in 3:part(n,"ball",Vector3(.62+i*.06,y+.95+i*.28,.95),Vector3.ONE*(.18+.06*i),"f4f7f5")
	part(n,"post",Vector3(0,y+.76,.95),Vector3(.61,.1,.61),GOLD)
	for i in 6:
		var a=PI*i/5
		part(n,"ball",Vector3(-.34-.28*sin(a),y+.45+.24*cos(a),.95),Vector3.ONE*.2,RUST)

func shovel(n,y):
	part(n,"post",Vector3(-.5,y+.5,-1.),Vector3(.07,1.5,.07),"8a6a4a",Vector3(.5,0,.2))
	for q in [[-.2,-1.2],[.35,-1.05]]:part(n,"box",Vector3(q[0],y+.15,q[1]),Vector3(.4,.35,.4),"dff0f4",Vector3(0,q[0],0))
	part(n,"box",Vector3(-.34,y+1.27,-1.18),Vector3(.58,.65,.14),"7dabbc",Vector3(-.3,0,-.17))
	part(n,"box",Vector3(-.28,y+1.6,-1.27),Vector3(.66,.09,.16),MILK)
	part(n,"post",Vector3(.54,y+.38,-.93),Vector3(.52,.75,.52),"b0dce2")

func instruments(n,y):
	part(n,"post",Vector3(0,y+1.5,.8),Vector3(.07,1.6,.07),"4b575e")
	part(n,"cone",Vector3(0,y+2.2,.8),Vector3(1.24,.5,1.24),"d3cbb2",Vector3(PI,0,0))
	part(n,"box",Vector3(.35,y+.35,-1.),Vector3(.45,.4,.35),"d9a34a")
	part(n,"box",Vector3(0,y+.67,-1.04),Vector3(.85,.55,.31),INK)
	part(n,"box",Vector3(0,y+.67,-1.21),Vector3(.66,.36,.04),"82c9ad")
	part(n,"post",Vector3(0,y+2.31,.8),Vector3(.07,.53,.07),INK)
	part(n,"ball",Vector3(0,y+2.58,.8),Vector3.ONE*.23,RUST)

func goat(n,y):
	part(n,"box",Vector3(.1,y+.55,.75),Vector3(.42,.45,.85),"f3efe2")
	part(n,"box",Vector3(.1,y+.9,.51),Vector3(.3,.32,.36),"f3efe2")
	for s in [-1,1]:
		part(n,"cone",Vector3(.1+s*.09,y+1.2,.55),Vector3(.09,.34,.09),"8d866f",Vector3(.4,0,0))
		for z in [.45,1.05]:part(n,"box",Vector3(.1+s*.14,y+.17,z),Vector3(.1,.36,.1),"d8d2bd")
	for s in [-1,1]:
		part(n,"ball",Vector3(.1+s*.27,y+1.,.51),Vector3(.38,.16,.17),OAK)
	part(n,"post",Vector3(.1,y+.75,.54),Vector3(.49,.12,.43),RUST)
	part(n,"ball",Vector3(.1,y+.63,.33),Vector3.ONE*.21,GOLD)

func lanterns(n,y):
	for i in 4:
		var q=Vector3([-.55,.55,-.55,.55][i],y,[-1.4,-1.4,1.4,1.4][i])
		part(n,"post",q+Vector3.UP*.55,Vector3(.06,1.1,.06),"4a3a2c")
		part(n,"ball",q+Vector3.UP*1.2,Vector3(.42,.52,.42),"ffdb86",Vector3.ZERO,true)
		for h in [.93,1.46]:part(n,"post",q+Vector3.UP*h,Vector3(.48,.11,.48),OAK)
	for s in [-1,1]:part(n,"box",Vector3(0,y+1.57,s*1.4),Vector3(1.34,.08,.09),GOLD)

func frogs(n,y):
	for q in [[-.3,.8],[.3,.95],[0,1.2]]:
		part(n,"ball",Vector3(q[0],y+.18,q[1]),Vector3(.5,.46,.54),"7fae4a")
		for s in [-1,1]:part(n,"ball",Vector3(q[0]+s*.08,y+.33,q[1]-.08),Vector3.ONE*.1,"f3efe2")
		for s in [-1,1]:
			part(n,"ball",Vector3(q[0]+s*.14,y+.51,q[1]-.08),Vector3.ONE*.16,MILK)
			part(n,"ball",Vector3(q[0]+s*.14,y+.55,q[1]-.145),Vector3.ONE*.097,INK)
	part(n,"post",Vector3(0,y+.2,-.95),Vector3(1.05,.14,.83),"71915a")
	part(n,"ball",Vector3(0,y+.38,-.95),Vector3(.51,.32,.49),"f3aba3")

func nets(n,y):
	for s in [-1,1]:part(n,"ball",Vector3(s*.45,y+.2,-1.2),Vector3(.7,.4,.8),"6d7a5f")
	for i in 3:part(n,"ball",Vector3(-.5+i*.5,y+.42,-1.3),Vector3.ONE*.2,"c9703a")
	for i in 5:
		part(n,"post",Vector3(0,y+.47,-1.47+.16*i),Vector3(.084,1.34,.084),ROPE,Vector3(0,0,PI/2))
	part(n,"post",Vector3(.44,y+1.08,-1.16),Vector3(.09,1.93,.09),OAK)
	part(n,"box",Vector3(.09,y+1.85,-1.16),Vector3(.76,.38,.07),GOLD)

func pots(n,y):
	for q in [[-.4,-1.2,0],[.4,-1.2,0],[0,-1.2,.45]]:part(n,"box",Vector3(q[0],y+.22+q[2],q[1]),Vector3(.62,.42,.62),"a87f54")
	for x in [-.4,.4]:
		for z in [-1.52,-.88]:
			for i in range(-1,2):part(n,"box",Vector3(x+i*.17,y+.23,z),Vector3(.06,.43,.045),INK)
	for i in 3:part(n,"ball",Vector3((i-1)*.27,y+1.,-1.2),Vector3.ONE*.34,RUST if i!=1 else MILK)

func crates(n,y):
	part(n,"box",Vector3(-.2,y+.25,.95),Vector3(.6,.5,.6),"c49a63")
	part(n,"post",Vector3(.35,y+.22,.9),Vector3(.45,.42,.45),"8a9296")
	part(n,"ball",Vector3(.35,y+.45,.9),Vector3(.4,.16,.4),"d9643c")
	part(n,"post",Vector3(0,y+.43,-.93),Vector3(.85,.7,.85),INK)
	part(n,"post",Vector3(0,y+.82,-.93),Vector3(.94,.11,.94),"b5c5b7")
	part(n,"ball",Vector3(0,y+.95,-.93),Vector3.ONE*.24,RUST)

func beacon(n,y):
	part(n,"post",Vector3(0,y+1.25,.75),Vector3(.5,.5,.5),"b8452f")
	part(n,"ball",Vector3(0,y+1.65,.75),Vector3(.46,.5,.46),"ffe08a",Vector3.ZERO,true)
	part(n,"cone",Vector3(0,y+2.,.75),Vector3(.7,.35,.7),"33424c")
	for i in 4:
		part(n,"coat",Vector3(0,y+.15+i*.26,-1.),Vector3(.78-i*.075,.3,.78-i*.075),RUST if i%2 else MILK)
	part(n,"cone",Vector3(0,y+1.2,-1.),Vector3(.84,.34,.84),INK)
