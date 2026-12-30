extends RefCounted
# Build the camp before batching. Only the firelight moves.
const FIRE = Vector3(-5.95,.82,-.36)
const BARK = "70492e"
const OAK = "a87f54"
const CUT = "d4b68a"
const IRON = "35494a"
var land
var flames = []

func build(scene):
	land = scene
	campfire()
	stack(Vector3(-.72,.82,-4.78))
	signpost(Vector3(-1.72,.82,-.94))
	tackle(Vector3(-3.64,.92,4.35))
	lamp(Vector3(-3.34,.92,2.52))
	chair(Vector3(-4.55,.82,-1.55),-.85)
	bench(Vector3(-.95,.82,-3.35))
	barrel(Vector3(-5.05,.82,-3.95))
	shovel(Vector3(-1.32,.82,-3.62))
	hull(Vector3(-10.95,.82,1.56),-1.10,false)
	hull(Vector3(9.42,.82,.16),1.75,true)

func beam(a,b,width,height,color):
	var span = b-a
	var plank = land.part((a+b)*.5,Vector3(width,height,span.length()+.018),color)
	plank.rotation = Vector3(-atan2(span.y,Vector2(span.x,span.z).length()),atan2(span.x,span.z),0)

func hull(center,yaw,canoe):
	# A broad transom for the skiff and two raised, narrow tips for the canoe.
	var frame = Transform3D(Basis(Vector3.UP,yaw),center)
	var widths = [.035,.43,.54,.56,.54,.43,.035] if canoe else [.46,.64,.73,.75,.66,.42,.045]
	var step = .77 if canoe else .67
	var planks = ["b69c76","e5d6b3","9f5341"] if canoe else [BARK,"916b48",CUT]
	for i in 6:
		var z = step*(i-3)
		var rise = .22 if canoe and i==0 else 0.
		var bow = .22 if i==5 else 0.
		var width = (widths[i]+widths[i+1])*.5
		land.part(frame*Vector3(0,.068,z+step*.5),Vector3(width*1.52,.13,step+.02),BARK,"box",Vector3(0,yaw,0))
		for side in [-1,1]:
			for j in 3:
				var spread = (.76+.12*j)*side
				var y = .14+.209*j
				var a = frame*Vector3(widths[i]*spread,y+rise,z)
				var b = frame*Vector3(widths[i+1]*spread,y+bow,z+step)
				beam(a,b,.12,.225,planks[j])
		if i in [1,3,5]:
			land.part(frame*Vector3(0,.465,z),Vector3(widths[i]*1.86,.084,.29),OAK,"box",Vector3(0,yaw,0))
	if not canoe:
		land.part(frame*Vector3(0,.32,-3*step),Vector3(.92,.62,.11),OAK,"box",Vector3(0,yaw,0))
	beam(frame*Vector3(-.32,.68,-1.15),frame*Vector3(.29,.68,.94),.068,.068,CUT)
	beam(frame*Vector3(.29,.68,.94),frame*Vector3(.44,.68,1.46),.226,.075,OAK)

# The green chair that Finn says he found.
func chair(p,yaw):
	var frame=Transform3D(Basis(Vector3.UP,yaw),p)
	var turn=Vector3(0,yaw,0)
	land.part(frame*Vector3(0,.52,0),Vector3(.72,.07,.62),"4f7a52","box",turn)
	land.part(frame*Vector3(0,.95,-.34),Vector3(.72,.78,.07),"5b8a5c","box",turn+Vector3(-.16,0,0))
	for side in [-1,1]:
		beam(frame*Vector3(side*.36,.02,.32),frame*Vector3(side*.36,1.34,-.42),.06,.06,IRON)
		beam(frame*Vector3(side*.36,.02,-.34),frame*Vector3(side*.36,.78,.34),.06,.06,IRON)
		beam(frame*Vector3(side*.4,.8,-.3),frame*Vector3(side*.4,.8,.36),.12,.06,"4f7a52")

func bench(p):
	land.part(p+Vector3.UP*.45,Vector3(1.35,.09,.42),OAK)
	for side in [-1,1]:land.part(p+Vector3(side*.52,.21,0),Vector3(.11,.42,.36),BARK)

func barrel(p):
	land.part(p+Vector3.UP*.45,Vector3(.68,.9,.68),"80603f","post")
	for y in [.2,.7]:land.part(p+Vector3.UP*y,Vector3(.73,.07,.73),IRON,"post")
	land.part(p+Vector3.UP*.9,Vector3(.56,.03,.56),"5d8a94","post")

func shovel(p):
	beam(p+Vector3(0,.15,.1),p+Vector3(.1,1.55,-.12),.05,.05,OAK)
	land.part(p+Vector3(0,.16,.12),Vector3(.26,.36,.05),"8a9296","box",Vector3(-.15,0,0))

func stack(base):
	for i in 3:
		for j in 4-i:
			var p = base+Vector3((j-1.5+i*.5)*.321,.17+i*.282,.042*sin(i+3*j))
			land.part(p,Vector3(.31,1.1,.31),BARK,"post",Vector3(PI/2,0,0))
			land.part(p+Vector3.BACK*.554,Vector3(.25,.023,.25),CUT,"post",Vector3(PI/2,0,0))

func signpost(p):
	land.part(p+Vector3.UP*.88,Vector3(.15,1.76,.15),BARK)
	for side in [-1,1]:
		var board = p+Vector3(.19*side,1.3+.23*side,.12)
		land.part(board,Vector3(1.11,.36,.094),OAK)
		land.part(board+Vector3(.55*side,0,0),Vector3(.25,.25,.09),OAK,"box",Vector3(0,0,PI/4))
		land.part(board+Vector3(0,0,.056),Vector3(.44,.175,.038),BARK,"post",Vector3(PI/2,0,0))
		land.part(board+Vector3(-.26*side,0,.056),Vector3(.22,.2,.04),BARK,"cone",Vector3(0,0,-side*PI/2))

func tackle(p):
	land.part(p+Vector3.UP*.17,Vector3(.83,.34,.49),"436a64")
	land.part(p+Vector3.UP*.35,Vector3(.86,.06,.52),CUT)
	land.part(p+Vector3(0,.59,-.29),Vector3(.85,.48,.073),"436a64","box",Vector3(-.22,0,0))
	land.part(p+Vector3(0,.24,.25),Vector3(.14,.16,.03),IRON)
	for i in 4:
		land.part(p+Vector3((i-1.5)*.185,.4,0),Vector3(.11,.105,.32),["b65035","efc75c","517685","f3e5c4"][i],"post",Vector3(PI/2,0,0))

func lamp(p):
	land.part(p+Vector3.UP,Vector3(.14,2,.14),BARK)
	land.part(p+Vector3(-.28,1.92,0),Vector3(.92,.12,.14),OAK)
	var hook = p+Vector3(-.56,1.84,0)
	land.part(hook-Vector3.UP*.15,Vector3(.038,.33,.038),IRON)
	land.part(hook-Vector3.UP*.48,Vector3(.24,.33,.24),"ffdb86","post")
	for y in [.29,.68]:
		land.part(hook-Vector3.UP*y,Vector3(.34,.09,.34),IRON,"rock")

func campfire():
	land.part(FIRE,Vector3(1.44,.095,1.44),"57473c","post")
	for i in 11:
		var pos = FIRE+Vector3(.71,.117,0).rotated(Vector3.UP,i*TAU/11)
		land.part(pos,Vector3(.44,.29+.065*sin(i),.38),["808177","999279","736c5f"][i%3],"rock",Vector3(.1,i,.06))
	for i in 5:
		var yaw = i*TAU/5
		var axis = Vector3(-.79,.61,0).rotated(Vector3.UP,yaw)
		var p = FIRE+Vector3(.29,.337,0).rotated(Vector3.UP,yaw)
		land.part(p,Vector3(.21,.98,.21),BARK,"post",Vector3(0,yaw,.91))
		land.part(p-axis*.49,Vector3(.17,.02,.17),CUT,"post",Vector3(0,yaw,.91))
	for side in [-1,1]:
		land.part(FIRE+Vector3(side*1.29,.21,0),Vector3(.43,1.47,.43),OAK,"post",Vector3(PI/2,0,0))
		land.part(FIRE+Vector3(side*1.29,.21,.74),Vector3(.36,.03,.36),CUT,"post",Vector3(PI/2,0,0))

func light(scene):
	for i in 5:
		var color = "ffd369" if i%2 else "ef893b"
		var flame = scene.part(FIRE,Vector3.ONE,color,"cone")
		flame.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flames.append(flame)
	animate(0.)

func animate(time):
	for i in flames.size():
		var phase = i*2.51+time*5.
		var height = .84+.19*sin(phase)+.12*sin(phase*1.73)
		flames[i].scale = Vector3(.35,height,.34)
		flames[i].position = FIRE+Vector3(.17,.31+height*.5,0).rotated(Vector3.UP,i*TAU/5)
		flames[i].rotation.z = .18*sin(phase*.68)
