extends Node3D
var materials = {}
var meshes = {}
var root: Node3D
var camp
var rng = RandomNumberGenerator.new()
var lake=preload("res://forest_lake.gd").new()

func is_land(p,margin=.5):return lake.is_land(p,margin)
func open_water(a,b):return lake.open_water(a,b)
func sail_target(p):return lake.sail_target(p)
func steer(next):return lake.steer(next)

func part(pos, size, tint, kind="box", rot=Vector3.ZERO):
	if not meshes.has(kind):
		var g
		if kind=="box":
			g=BoxMesh.new()
		else:
			g=CylinderMesh.new()
			g.radial_segments=7 if kind in ["rock","cone"] else 12
			g.height=1
			g.bottom_radius=.5
			g.top_radius={"cone":.01,"rock":.31,"sand":.43,"post":.5,"hull":.64}[kind]
		meshes[kind]=g
	if not materials.has(tint):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(tint)
		mat.roughness=.91
		materials[tint]=mat
	var obj=MeshInstance3D.new()
	root.add_child(obj)
	obj.mesh=meshes[kind]
	obj.material_override=materials[tint]
	obj.position=pos
	obj.rotation=rot
	obj.scale=size
	return obj

func house(p,roof,wall,warm=false,chimney=true):
	part(p+Vector3(0,.95,0),Vector3(3.1,1.9,2.42),wall)
	for side in [-1,1]:
		part(p+Vector3(side*.86,2.18,0),Vector3(2.16,.22,3.13),roof,"box",Vector3(0,0,-side*.52))
		for j in 6:
			part(p+Vector3(side*.86,2.30,-1.47+j*.57),Vector3(2.14,.055,.065),"baa082","box",Vector3(0,0,-side*.52))
		part(p+Vector3(side*.99,1.05,1.24),Vector3(.63,.78,.08),"ffd58a" if warm else "35525c")
		part(p+Vector3(side*.99,1.05,1.3),Vector3(.064,.8,.08),"fff1c8")
		part(p+Vector3(side*1.48,.93,1.24),Vector3(.16,1.88,.16),"774733")
	part(p+Vector3(0,2.02,0),Vector3(2.3,.55,2.41),wall)
	part(p+Vector3(0,.8,1.24),Vector3(.82,1.62,.12),"644333")
	part(p+Vector3(.23,.66,1.32),Vector3.ONE*.12,"ffcc61")
	if chimney:part(p+Vector3(.98,2.44,-.6),Vector3(.46,1.42,.51),"855548")
	for i in 12:
		part(p+Vector3(-1.42+i*.256,.96,1.215),Vector3(.028,1.88,.028),"765038")
	for i in 3:
		part(p+Vector3(0,.1+i*.11,1.8-i*.22),Vector3(1.25,.17,.4),"99734d")

func forest():
	# The bridge and the pier. Everything that grows is planted by flora.gd.
	for i in 13:
		var x=1.8+i*.38
		var h=.94+.4*sin(PI*i/12.)
		part(Vector3(x,h,-3.3),Vector3(.365,.17,1.72),["916b48","a87f54"][i%2])
		for side in [-1,1]:
			if i%3==0:part(Vector3(x,h+.23,-3.3+side*.78),Vector3(.14,1.68,.14),"63432e")
			part(Vector3(x,h+.93,-3.3+side*.78),Vector3(.42,.12,.12),"856243","box",Vector3(0,0,.24*cos(PI*i/12.)))
	for i in 17:
		part(Vector3(-3,.84,.2+i*.43),Vector3(2.36,.16,.414),["977050","aa835b","b39065"][i%3])
	for i in 5:
		for side in [-1,1]:
			var p=Vector3(-3+side*1.08,.54,.35+i*1.69)
			part(p,Vector3(.22,1.65,.22),"70492e","post")
			part(p+Vector3.UP*.61,Vector3(.26,.16,.26),"d4b68a","post")

func populate(area,levels,hut_level=0):
	root=self
	rng.seed=1234+area
	lake=preload("res://forest_lake.gd").new(area)
	if area==0:
		forest()
		buildings(levels,hut_level)
		camp=preload("res://lakeside.gd").new()
		camp.build(self)
	else:
		if area==4:preload("res://sea_coast.gd").new().populate(self)
		else:preload("res://wild_banks.gd").new().populate(self,area)
	sunken_logs()
	batch()
	var shore=preload("res://shore.gd").new(lake)
	shore.build(self)
	preload("res://flora.gd").new().populate(self,area,shore)
	if camp:camp.light(self)

func buildings(levels,hut_level):
	var lots=[Vector3(-3,.82,-5),Vector3(-7.3,.82,-5),Vector3(-11.5,.82,-5.7)]
	for i in 3:
		var p=lots[i]
		if levels[i]==0:
			for k in 4:
				part(p+Vector3(1.42 if k%2 else -1.42,.38,1 if k<2 else -1),Vector3(.13,.74,.13),"875336")
			for k in 4:
				part(p+Vector3(0,.1,k*.3),Vector3(2.1,.19,.26),"c08448")
		elif i==0:
			cabin(p,hut_level)
		elif i==1:
			house(p,"597069","b88a5b")
		else:
			for k in 6:part(p+Vector3.UP*(.45+k*.87),Vector3(2.28-k*.17,.89,2.28-k*.17),["e8d4b8","985947"][k%2],"post")
			part(p+Vector3.UP*5.7,Vector3(1.49,1.18,1.49),"ffda62","post")
			part(p+Vector3.UP*6.66,Vector3(2.23,1.09,2.23),"204d5e","cone")

func batch():
	# Group static objects by material and shape to keep mobile draw calls low.
	var batches={}
	for o in get_children():
		var key=[o.mesh,o.material_override]
		if not batches.has(key): batches[key]=[]
		batches[key].append(o.transform)
		o.free()
	for key in batches:
		var b=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=key[0]
		mm.instance_count=batches[key].size()
		for j in mm.instance_count: mm.set_instance_transform(j,batches[key][j])
		b.multimesh=mm
		b.material_override=key[1]
		add_child(b)

func cabin(p,level):
	house(p,["857b6c","9c6047","4d6f66"][level],["927b61","a97d57","bb9464"][level],level>0,level>0)
	if level==0:
		# Scrap tin over the leak and crossed boards over a cracked pane.
		for j in 3:
			part(p+Vector3(-.84,2.34,.42+j*.23),Vector3(1.13,.052,.21),"90958b" if j!=1 else "9b6849","box",Vector3(0,0,.52))
		for a in [-.58,.58]:
			part(p+Vector3(.99,1.05,1.36),Vector3(.82,.13,.06),"77563e","box",Vector3(0,0,a))
		return
	part(p+Vector3(.98,3.18,-.6),Vector3(.62,.14,.67),"573d34")
	for side in [-1,1]:
		part(p+Vector3(side*.99,1.05,1.31),Vector3(.68,.073,.06),"fff1c8")
		part(p+Vector3(side*.99,.6,1.36),Vector3(.82,.14,.28),"754d39")
	if level<2:return
	# A shallow covered porch with a clear path between the planters.
	for j in 6:
		part(p+Vector3(0,.15,1.33+.17*j),Vector3(3.43,.16,.16),"98704a")
	for side in [-1,1]:
		part(p+Vector3(1.52*side,1.,2.15),Vector3(.14,1.8,.14),"f2dcab")
		part(p+Vector3(1.08*side,.36,2.16),Vector3(.64,.27,.29),"9e4f32")
		for j in 3:
			var bud=p+Vector3(1.08*side+.18*(j-1),.59,2.16)
			part(bud,Vector3(.28,.29,.26),"68814b","rock")
			part(bud+Vector3.UP*.13,Vector3.ONE*.142,["efad4c","fae5c4","d97856"][j],"rock")
	part(p+Vector3(0,1.94,1.91),Vector3(3.77,.16,1.22),"426f66","box",Vector3(.21,0,0))
	part(p+Vector3(0,1.81,2.51),Vector3(3.8,.12,.1),"edcf93")

func boat(node,level):
	root=node
	var width=1.28+.07*level
	var length=2.68+.21*level
	var paint=["705041","416958","294f67","963e30"][level]
	part(Vector3(0,.26,0),Vector3(width,.68,length),paint,"hull")
	part(Vector3(0,.6,0),Vector3(width+.1,.19,length+.19),"d7bb8a" if level<2 else "fff6d5","hull")
	part(Vector3(0,.73,0),Vector3(width+.15,.09,length+.32),"a5774c","post")
	part(Vector3(0,.64,length*.52),Vector3(.49,.78,.47),"303c40")
	for side in [-1,1]:
		part(Vector3(side*width*.49,.81,0),Vector3(.09,.15,length*.55),paint)
		if level==0:
			part(Vector3(side*.56,.86,.08),Vector3(.068,.073,1.94),"584333","box",Vector3(0,.12*side,0))
			part(Vector3(side*.68,.86,.99),Vector3(.19,.084,.48),"825032","box",Vector3(0,.12*side,0))
	if level==0:
		part(Vector3(0,.84,-.81),Vector3(1.18,.12,.31),"65412e")
		return
	# The locker and its brass catch appear with the first extra storage.
	part(Vector3(0,.91,.89),Vector3(.84,.3,.49),paint)
	part(Vector3(0,1.09,.89),Vector3(.89,.08,.54),"e9d8b7")
	part(Vector3(0,1.,1.15),Vector3(.13,.14,.035),"dba13e")
	if level<2:return
	part(Vector3(0,1,-.77),Vector3(1.1,.57,.6),"efe6cc")
	part(Vector3(0,1.41,-.8),Vector3(1.08,.32,.13),"377489")
	for side in [-1,1]:
		part(Vector3(side*.75,.77,.07),Vector3(.27,.29,.27),"d97338","post")
	if level<3:return
	for side in [-1,1]:
		for z in [-1.34,-.67]:
			part(Vector3(side*.47,1.,z),Vector3(.052,.51,.052),"ddd4bd","post")
		part(Vector3(side*.47,1.26,-1.),Vector3(.062,.066,.78),"ddd4bd")
	part(Vector3(.56,1.53,.96),Vector3(.053,1.56,.053),"735442","post")
	part(Vector3(.56,2.13,1.2),Vector3(.05,.29,.48),"efab43")

# Everything here stays below y=0. These shapes have no collision or pickups.
func sunken_logs():
	for item in [[-6.7,3.6,.68],[5.3,2.1,-.82],[12.4,3.8,1.24],[-14.,6.4,1.1],[22.,21.,-.5],[0.,31.,1.4],[-20.,18.,.65]]:
		var center=Vector3(item[0],-.59,item[1])
		if is_land(center,.65):continue
		var axis=Vector3(sin(item[2]),0,cos(item[2]))
		var rot=Vector3(PI*.5,item[2],0)
		part(center,Vector3(.43,2.75,.43),"5d5543","post",rot)
		part(center+axis*1.38,Vector3(.33,.04,.33),"ab8c5c","post",rot)
		part(center-axis*.45,Vector3(.18,1.14,.18),"625442","post",Vector3(1.2,item[2]+.88,0))
