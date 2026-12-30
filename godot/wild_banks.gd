extends RefCounted

var scene
var lake
var dice=RandomNumberGenerator.new()

func populate(parent,area):
	scene=parent
	lake=scene.lake
	dice.seed=640+area
	if area==1:
		mill(Vector3(-4,.82,-1.7))
		cottage(Vector3(4,.82,-12),"7d5a48","b98b5e")
		meadow()
		field()
	elif area==2:
		peaks()
		cottage(Vector3(4,.82,-8.5),"eef4f7","8a6a50")
	elif area==3:
		cottage(Vector3(10,.82,-11),"66724a","7d6a50")
		for q in [Vector3(-4.6,.8,-9.4),Vector3(6.6,.8,-6.),Vector3(8.6,.75,.2)]:lamp(q)

# Snowy walls behind the lake, away from the water he has to see.
func peaks():
	for q in [Vector3(-2,.82,-12),Vector3(6,.82,-14),Vector3(-16,.82,-15),Vector3(17,.82,-10),Vector3(-30,.82,-12),Vector3(28,.82,-9),Vector3(-42,.82,2),Vector3(44,.82,6)]:
		peak(q,dice.randf_range(1.1,1.7))

func mill(p):
	scene.house(p,"843d2c","c18b51")
	# The wheel turns, so life.gd owns it. This is what it hangs on.
	scene.part(p+Vector3(1.9,.6,1.05),Vector3(.24,1.2,.24),"4c352a")
	for i in 3:
		scene.part(p+Vector3(-2.35+.55*(i%2),.24+.36*(i/2),1.5-.5*(i%2)),Vector3(.72,.42,.5),"e6dfc8","sand",Vector3(0,i*.7,0))
	scene.part(p+Vector3(-2.3,.42,.2),Vector3(.62,.84,.62),"8a6a4a","post")
	scene.part(p+Vector3(-2.3,.42,.2),Vector3(.66,.09,.66),"4b4f50","post")

func peak(p,h):
	scene.part(p+Vector3.UP*3.1*h,Vector3(8.7,6.9,8.7)*h,"687689","cone")
	scene.part(p+Vector3.UP*5.45*h,Vector3(3.35,2.59,3.35)*h,"edf4fa","cone")

func cottage(p,roof,wall):
	scene.house(p,roof,wall,true)
	stack(p+Vector3(2.2,0,.3))
	barrel(p+Vector3(-2.,0,1.1))

func barrel(p):
	scene.part(p+Vector3.UP*.42,Vector3(.6,.84,.6),"80603f","post")
	for y in [.18,.64]:scene.part(p+Vector3.UP*y,Vector3(.65,.07,.65),"4b4f50","post")

func stack(p):
	for i in 3:
		for j in 3-i:
			scene.part(p+Vector3((j-1+i*.5)*.34,.17+i*.29,0),Vector3(.32,1.,.32),"8a6242","post",Vector3(PI/2,0,0))
			scene.part(p+Vector3((j-1+i*.5)*.34,.17+i*.29,.51),Vector3(.26,.02,.26),"d4b68a","post",Vector3(PI/2,0,0))

func lamp(p):
	scene.part(p+Vector3.UP*.9,Vector3(.11,1.9,.11),"5a4632","box",Vector3(0,0,.05))
	scene.part(p+Vector3(.2,1.8,0),Vector3(.5,.08,.09),"5a4632")
	scene.part(p+Vector3(.4,1.5,0),Vector3(.22,.32,.22),"ffdb86","post")
	scene.part(p+Vector3(.4,1.7,0),Vector3(.32,.1,.32),"35494a","rock")

func fence(a,b):
	var d=b-a
	var count=ceili(d.length()/1.3)
	var turn=Vector3(0,-atan2(d.z,d.x),0)
	for i in count+1:scene.part(a+d*i/count+Vector3.UP*.45,Vector3(.13,1.,.13),"8a6a4a","box",Vector3(0,i*.3,.04*sin(i*3.)))
	for y in [.42,.76]:scene.part((a+b)/2+Vector3.UP*y,Vector3(d.length(),.09,.06),"a5835c","box",turn)

# Sheep behind a fence, up by the road.
func meadow():
	var c=[Vector3(-17,.82,-15),Vector3(-8.6,.82,-15),Vector3(-8.6,.82,-9),Vector3(-17,.82,-9)]
	for i in 4:
		if i==3:
			fence(c[2],Vector3(-11.4,.82,-9))
			fence(Vector3(-14.,.82,-9),c[3])
		else:fence(c[i-1],c[i]) if i>0 else fence(c[3],c[0])
	hay(Vector3(-10.2,.82,-13.6),.4)
	scene.part(Vector3(-15.4,1.,-14.2),Vector3(1.5,.36,.5),"7a583c")
	scene.part(Vector3(-15.4,1.15,-14.2),Vector3(1.36,.1,.38),"7fa6ad")

func hay(p,turn):
	scene.part(p+Vector3.UP*.55,Vector3(1.1,1.3,1.1),"d8b35c","post",Vector3(PI/2,turn,0))
	for s in [-1,1]:scene.part(p+Vector3(sin(turn)*.66*s,.55,cos(turn)*.66*s),Vector3(.7,.02,.7),"c39a45","post",Vector3(PI/2,turn,0))

# Pumpkins in rows, cut corn, and somebody who never moves.
func field():
	for z in 4:
		scene.part(Vector3(3.4,.83,16.8+z*1.4),Vector3(11.,.1,.8),"8a6a45")
		for i in 9:
			var p=Vector3(-1.6+i*1.25+.2*sin(z*5.+i*3.),.95,16.8+z*1.4)
			if (i+z)%3==2:
				for k in 5:scene.part(p+Vector3(.1*sin(k*2.4),.1,.12*cos(k*2.4)),Vector3(.22,.4,.12),"7f9a4c","cone",Vector3(.5*sin(k*2.4),k,.5*cos(k*2.4)))
				continue
			var s=dice.randf_range(.75,1.25)
			for k in 3:scene.part(p+Vector3(0,.12*s,0),Vector3(.62,.42,.36)*s,["e08a35","d97a2b","ea9a44"][k],"rock",Vector3(0,k*PI/3,0))
			scene.part(p+Vector3(0,.4*s,0),Vector3(.08,.18,.08),"6d7f3c")
	var p=Vector3(4.1,.82,18.9)
	scene.part(p+Vector3.UP*.95,Vector3(.12,2.,.12),"6e4c34")
	scene.part(p+Vector3.UP*1.35,Vector3(1.7,.11,.11),"6e4c34")
	scene.part(p+Vector3.UP*1.15,Vector3(.62,.8,.4),"55707a","sand")
	for s in [-1,1]:
		scene.part(p+Vector3(s*.55,1.35,0),Vector3(.55,.24,.26),"55707a")
		scene.part(p+Vector3(s*.9,1.3,0),Vector3(.18,.22,.1),"d8b35c","cone",Vector3(0,0,-s*1.5))
	scene.part(p+Vector3.UP*1.8,Vector3(.44,.46,.42),"dcb877","rock")
	scene.part(p+Vector3.UP*2.02,Vector3(.86,.07,.8),"8a5a34","post")
	scene.part(p+Vector3.UP*2.18,Vector3(.44,.32,.42),"8a5a34","sand")
	for q in [Vector3(-1.4,.82,22.6),Vector3(.3,.82,22.9),Vector3(8.6,.82,15.6)]:hay(q,q.x)
	fence(Vector3(-3,.82,15.3),Vector3(6.8,.82,15.3))
