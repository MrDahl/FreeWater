extends Node3D
# What he has hung on the boat himself, and what the big fish have done to it.
# Everything is baked into one mesh, and only made again when something changes.
const Builder=preload("res://people_boats.gd")
const TYRE="2b2e30"
const ROPE="d9c08e"
const BRASS="dba13e"
var shown=[]
var model=MeshInstance3D.new()
var hull # Sinks and leans a little when hurt

func _init():
	add_child(model)

# 0 is whole, 3 is hardly floating.
static func harm(damage):
	return 0 if damage<.2 else (1 if damage<.45 else (2 if damage<.75 else 3))

func fit(data):
	var level=data.up.get("boat",0)
	var now=[level,data.up.get("fenders",0),data.up.get("sonar",0),data.up.get("lamp",0),harm(data.hull)]
	if now==shown:return
	shown=now
	var b=Builder.new()
	b.batches=[[[],[],[],[]],[[],[],[],[]]]
	# The rim is an ellipse. The same numbers as in scenery.gd.
	var rim=Vector2(.64*(1.38+.07*level),.64*(2.87+.21*level))
	if now[1]>0:tyres(b,rim,now[1])
	if now[2]>0:sonar(b,now[2],level)
	if now[3]>0:lantern(b,rim)
	if now[4]>0:damage(b,rim,now[4],level)
	model.mesh=b.bake()
	b.free()
	if hull:
		hull.rotation.z=[0.,.015,.045,.085][now[4]]
		hull.position.y=[0.,-.02,-.06,-.12][now[4]]
	rotation.z=hull.rotation.z if hull else 0.
	position.y=hull.position.y if hull else 0.

# A place on the rim, and the way out from it. The motor has the stern to itself.
func edge(rim,angle):
	var p=Vector3(sin(angle)*rim.x,0,-cos(angle)*rim.y)
	return [p,Vector3(sin(angle)/rim.x,0,-cos(angle)/rim.y).normalized()]

func tyres(b,rim,level):
	var angles=[.95,1.6,2.25] if level==1 else [.3,.86,1.36,1.84,2.36]
	for side in [-1,1]:
		for a in angles:
			var e=edge(rim,a*side)
			var p=e[0]+e[1]*.1+Vector3.UP*.4
			var turn=Basis(Quaternion(Vector3.UP,e[1])).get_euler()
			b.part(null,"ring",p,Vector3(.68,.62,.68),TYRE,turn)
			b.part(null,"box",p+Vector3.UP*.37-e[1]*.07,Vector3(.07,.32,.07),ROPE,Vector3(0,atan2(e[1].x,e[1].z),0))

func sonar(b,level,boat):
	# On the roof when there is one, otherwise on a box in the bow.
	var y=1.6 if boat>1 else 1.18
	if boat<2:b.part(null,"box",Vector3(0,.95,-.72),Vector3(.5,.4,.4),"966542")
	b.part(null,"box",Vector3(.24,y+.14,-.74),Vector3(.44,.34,.3),"d3cbb2")
	b.part(null,"box",Vector3(.24,y+.15,-.58),Vector3(.33,.23,.03),"74e0a8",Vector3.ZERO,true)
	b.part(null,"box",Vector3(.24,y+.15,-.56),Vector3(.03,.23,.02),"d8ffe4",Vector3(0,0,-.7),true)
	b.part(null,"post",Vector3(-.24,y+.2,-.76),Vector3(.08,.5,.08),"4b575e")
	var wide=.62 if level==1 else .95
	b.part(null,"cone",Vector3(-.24,y+.52,-.76),Vector3(wide,.34,wide),"c4713a",Vector3(PI,0,0))
	b.part(null,"ball",Vector3(-.24,y+.72,-.76),Vector3.ONE*.14,"ffd369",Vector3.ZERO,true)
	if level>1:
		# Two loudspeakers that sing to whatever is down there.
		for s in [-1,1]:
			b.part(null,"box",Vector3(s*.56,.98,.42),Vector3(.26,.4,.3),"3a4448")
			b.part(null,"ball",Vector3(s*.7,1.,.42),Vector3(.07,.24,.22),"c9cfc8")

func lantern(b,rim):
	var x=-rim.x*.72
	b.part(null,"post",Vector3(x,1.35,1.),Vector3(.08,1.2,.08),"5a3c28")
	b.part(null,"box",Vector3(x-.17,1.93,1.),Vector3(.44,.07,.08),"5a3c28")
	var hook=Vector3(x-.33,1.62,1.)
	b.part(null,"post",hook+Vector3.UP*.22,Vector3(.1,.16,.1),"5d8f72")
	b.part(null,"ball",hook,Vector3(.34,.46,.34),"ffe08a",Vector3.ZERO,true)
	for y in [-.2,.17]:b.part(null,"post",hook+Vector3.UP*y,Vector3(.28,.06,.28),BRASS)

# Bites in the rim, sprung planks, and then water in the bottom.
func damage(b,rim,level,boat):
	var places=[[.7,1],[2.0,-1],[1.35,-1],[2.3,1],[.35,-1],[1.5,1]].slice(0,level*2)
	for i in places.size():
		var e=edge(rim,places[i][0]*places[i][1])
		var yaw=atan2(e[1].x,e[1].z)
		b.part(null,"box",e[0]*.97+Vector3.UP*.72,Vector3(.44,.2,.24),"2a211b",Vector3(0,yaw,0))
		for k in 3:
			b.part(null,"box",e[0]+Vector3(0,.84+.05*k,0)+Vector3(cos(yaw),0,-sin(yaw))*(.17*(k-1)),Vector3(.09,.36+.08*(k%2),.05),["e2c08d","c79b66","efd4a6"][k],Vector3(.5,yaw,(k-1)*.55))
	if level<2:return
	var y=.785 if level==2 else .84
	b.part(null,"post",Vector3(0,y,.05),Vector3(rim.x*(1.1 if level==2 else 1.4),.03,rim.y*(.95 if level==2 else 1.35)),"6fa9b8")
	# A bucket, for the look of it.
	b.part(null,"coat",Vector3(rim.x*.34,1.,.36),Vector3(.36,.34,.36),"8a9296",Vector3(PI,0,.25))
	b.part(null,"post",Vector3(rim.x*.34-.04,1.16,.36),Vector3(.3,.03,.3),"6fa9b8",Vector3(0,0,.25))
