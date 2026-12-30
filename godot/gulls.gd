extends Node3D
# Gulls with lives of their own. Each has a stretch of sea or harbour that it keeps to,
# wherever the boat may be. They circle, come down to rest, and leave when he sails too close.
enum {FLY, LAND, SIT}
const SCARED=5.
const CRUISE=3.7
# Where each group belongs: middle of the circle, how wide, how high, and how many.
const FLOCKS=[
	[Vector3(-3,0,-1),6.5,8.5,3],
	[Vector3(15,0,13),6.,6.,3],
	[Vector3(-17,0,17),6.5,6.5,3],
	[Vector3(3,0,28),7.,6.,2]]
static var shapes={}
var birds=[]
var land
var taken=[] # Boats and logs, which are not for sitting on
var time=0.
var dice=RandomNumberGenerator.new()

func settle(shape,shadow,things=[]):
	land=shape
	taken=things
	dice.seed=61
	for flock in FLOCKS:
		for i in flock[3]:
			var b={"home":flock[0],"wide":flock[1]*dice.randf_range(.75,1.15),"high":flock[2]+dice.randf_range(-.8,1.),"way":1. if birds.size()%3 else -1.,"seed":dice.randf()*TAU,"state":FLY,"wait":dice.randf_range(4,26),"lean":0.,"flap":0.}
			var a=i*2.3+birds.size()
			b.pos=b.home+Vector3(cos(a)*b.wide,b.high,sin(a)*b.wide)
			b.face=a
			b.node=Node3D.new()
			add_child(b.node)
			b.flying=Node3D.new()
			b.node.add_child(b.flying)
			piece(b.flying,"body")
			b.wings=[]
			for side in [-1,1]:
				var wing=piece(b.flying,"wing")
				wing.scale.x=side
				b.wings.append(wing)
			b.resting=piece(b.node,"rest")
			b.resting.hide()
			b.spot=shadow.call(self)
			birds.append(b)
			# One of each group is already on the water when he arrives.
			if i==0 and flock!=FLOCKS[0]:
				b.goal=place(b)
				if b.goal!=null:
					b.pos=b.goal
					b.state=SIT
	show_all(0.)

# Open water near home. Null when there is none, and then it simply keeps flying.
func place(b):
	for tries in 12:
		var p=b.home+Vector3(dice.randf_range(-6,6),0,dice.randf_range(-6,6))
		if land.is_land(p,1.5):continue
		var free=not taken.any(func(q):return q.distance_to(p)<3.2)
		for other in birds:
			if other!=b and other.state!=FLY and other.get("goal")!=null and other.goal.distance_to(p)<1.3:free=false
		if free:return p
	return null

func animate(dt,boat):
	time+=dt
	for b in birds:
		b.wait-=dt
		var gap=Vector2(b.pos.x-boat.x,b.pos.z-boat.z).length()
		match b.state:
			FLY:
				# Aim a little ahead on its own circle.
				var out=b.pos-b.home
				var a=atan2(out.z,out.x)+b.way*.75
				var wide=b.wide+sin(time*.23+b.seed)
				steer(b,b.home+Vector3(cos(a)*wide,0,sin(a)*wide),CRUISE,1.7,dt)
				b.pos.y=move_toward(b.pos.y,b.high+.5*sin(time*.5+b.seed),dt*1.7)
				if b.wait<0:
					b.goal=place(b)
					if b.goal!=null and Vector2(b.goal.x-boat.x,b.goal.z-boat.z).length()>SCARED+3:b.state=LAND
					else:b.wait=dice.randf_range(3,8)
			LAND:
				var left=Vector2(b.goal.x-b.pos.x,b.goal.z-b.pos.z).length()
				steer(b,b.goal,clampf(left*.9,.5,CRUISE),lerpf(5.,1.8,clampf(left/7.,0,1)),dt)
				b.pos.y=move_toward(b.pos.y,minf(b.high,left*.62),dt*2.6)
				if gap<SCARED:leave(b,boat)
				elif left<.25 and b.pos.y<.3:
					b.state=SIT
					b.pos.y=0.
					b.wait=dice.randf_range(14,45)
			SIT:
				b.pos=b.goal+Vector3(.25*sin(time*.21+b.seed),.03*sin(time*1.9+b.seed),.2*cos(time*.17+b.seed))
				b.face+=dt*.12*sin(time*.3+b.seed)
				b.lean=0.
				if gap<SCARED or b.wait<0:leave(b,boat)
	show_all(dt)

# Up and away from the boat, and then home again.
func leave(b,boat):
	b.state=FLY
	b.wait=dice.randf_range(16,40)
	b.flap=2.2
	var away=Vector2(b.pos.x-boat.x,b.pos.z-boat.z)
	if away.length()<SCARED+.5:b.face=atan2(-away.x,-away.y)
	b.pos.y=maxf(b.pos.y,.15)

# Turns no faster than a bird can, and leans into the turn.
func steer(b,goal,speed,nimble,dt):
	var want=atan2(-(goal.x-b.pos.x),-(goal.z-b.pos.z))
	var turn=clampf(angle_difference(b.face,want),-nimble*dt,nimble*dt)
	if b.flap>1.:turn=0.
	b.face+=turn
	b.lean=lerpf(b.lean,clampf(turn/maxf(dt,.001)*.4,-.6,.6),minf(1,dt*3))
	b.pos+=Vector3(-sin(b.face),0,-cos(b.face))*speed*dt
	# Nobody flies through anybody else.
	for other in birds:
		if other==b or other.state==SIT:continue
		var gap=Vector3(b.pos.x-other.pos.x,0,b.pos.z-other.pos.z)
		if gap.length()<2.6 and gap.length()>.01:b.pos+=gap.normalized()*(2.6-gap.length())*dt

func show_all(dt):
	for b in birds:
		b.flap=maxf(0,b.flap-dt)
		var up=b.state!=SIT
		b.flying.visible=up
		b.resting.visible=not up
		b.node.position=b.pos
		b.node.rotation=Vector3(0,b.face,0)
		b.flying.rotation.z=b.lean
		if up:
			# Long glides, a few beats now and then, and hard work when it has to climb.
			var work=clampf(b.flap*2.,0,1) if b.flap>0 else smoothstep(.25,.7,sin(time*.55+b.seed*3.))
			if b.state==LAND and b.pos.y<1.5:work=1.
			var beat=.16+.1*sin(time*.8+b.seed)*(1-work)+work*.55*sin(time*(13. if b.flap>0 else 8.5)+b.seed)
			b.wings[0].rotation.z=-beat
			b.wings[1].rotation.z=beat
		# Its shadow on the water, smaller the higher it is.
		b.spot.visible=not land.is_land(b.pos,0.)
		b.spot.position=Vector3(b.pos.x+b.pos.y*.4,.035,b.pos.z-b.pos.y*.55)
		b.spot.rotation.y=b.face
		b.spot.scale=Vector3.ONE*clampf(1.05-b.pos.y*.05,.5,1.)

# ---- Shapes ----

func piece(node,kind):
	if not shapes.has(kind):shapes[kind]=call(kind)
	var o=MeshInstance3D.new()
	o.mesh=shapes[kind]
	node.add_child(o)
	return o

func body():
	var b=start()
	b.part(null,"ball",Vector3(0,0,.02),Vector3(.21,.19,.62),"f7f5ee")
	b.part(null,"ball",Vector3(0,.05,-.3),Vector3(.17,.17,.21),"fbfaf5")
	b.part(null,"cone",Vector3(0,.03,-.44),Vector3(.055,.15,.055),"eaa437",Vector3(-PI/2,0,0))
	b.part(null,"box",Vector3(0,.01,.38),Vector3(.2,.025,.2),"eef0ec")
	return finish(b)

func rest():
	var b=start()
	b.part(null,"ball",Vector3(0,.12,.04),Vector3(.3,.26,.62),"f7f5ee")
	b.part(null,"ball",Vector3(0,.19,.09),Vector3(.33,.15,.54),"bcc7ca")
	b.part(null,"box",Vector3(0,.19,.4),Vector3(.13,.05,.2),"3d464b")
	b.part(null,"ball",Vector3(0,.35,-.2),Vector3(.18,.2,.2),"fbfaf5")
	b.part(null,"ball",Vector3(0,.23,-.17),Vector3(.15,.24,.16),"fbfaf5")
	b.part(null,"cone",Vector3(0,.34,-.33),Vector3(.05,.13,.05),"eaa437",Vector3(-PI/2,0,0))
	for s in [-1,1]:b.part(null,"box",Vector3(s*.075,.38,-.255),Vector3(.02,.035,.035),"2a2e30")
	return finish(b)

func start():
	var b=preload("res://people_boats.gd").new()
	b.batches=[[[],[],[],[]],[[],[],[],[]]]
	return b
func finish(b):
	var mesh=b.bake()
	b.free()
	return mesh

# One long, narrow, bent wing: grey above, with a dark tip. The other one is its mirror.
func wing():
	var points=PackedVector3Array()
	var tints=PackedColorArray()
	var grey=Color("cdd6d8")
	var pale=Color("f4f4ef")
	var dark=Color("454e53")
	# front and back edge at the shoulder, the elbow, the hand and the tip
	var front=[Vector3(.05,.02,-.14),Vector3(.42,.1,-.23),Vector3(.8,.07,-.08),Vector3(1.04,.02,.13)]
	var back=[Vector3(.05,.02,.13),Vector3(.42,.1,.06),Vector3(.8,.07,.1),Vector3(1.04,.02,.15)]
	for i in 3:
		var a=grey if i<2 else dark
		for corner in [[front[i],grey if i<2 else dark],[front[i+1],a],[back[i+1],pale if i<2 else dark],[front[i],grey if i<2 else dark],[back[i+1],pale if i<2 else dark],[back[i],pale if i<2 else dark]]:
			points.append(corner[0])
			tints.append(corner[1])
	var up=PackedVector3Array()
	up.resize(points.size())
	up.fill(Vector3.UP)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=up
	arrays[Mesh.ARRAY_COLOR]=tints
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.surface_set_material(0,m)
	return mesh
