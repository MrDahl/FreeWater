extends Node3D
var materials = {}
var meshes = {}
var root: Node3D
var rng = RandomNumberGenerator.new()
var coast = PackedVector3Array([Vector3(-3,-4,6.6),Vector3(20,-12,4),Vector3(-25,7,5),Vector3(11,25,4),Vector3(-10,-29,5)])

func part(pos, size, tint, kind="box", rot=Vector3.ZERO):
	if not meshes.has(kind):
		var g
		if kind=="box":
			g=BoxMesh.new()
		else:
			g=CylinderMesh.new()
			g.radial_segments=7 if kind=="rock" else 16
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

func palm(p,h):
	for i in 5:
		part(p+Vector3(i*.106,.35+i*.61,0)*h,Vector3(.42-i*.032,.69,.38)*h,["975337","b46e40"][i%2],"rock",Vector3(0,0,-.17))
	for i in 9:
		var a=i*TAU/9
		var axis=Vector3(sin(a),0,cos(a))
		var c=["388c44","77bb32","a0cf40"][i%3]
		var tip=p+Vector3(.46,3.2,0)*h
		part(tip+axis*.65*h,Vector3(.64,.16,1.53)*h,c,"rock",Vector3(-.26,a,0))
		part(tip+(axis*1.78+Vector3.UP*.08)*h,Vector3(.49,.12,1.1)*h,c,"rock",Vector3(.55,a,0))
	for i in 3:
		part(p+Vector3(.26+.2*i,2.95,.23)*h,Vector3.ONE*.35*h,"844625","rock")

func house(p,roof,wall):
	part(p+Vector3(0,.95,0),Vector3(3.1,1.9,2.42),wall)
	for side in [-1,1]:
		part(p+Vector3(side*.86,2.18,0),Vector3(2.16,.22,3.13),roof,"box",Vector3(0,0,-side*.52))
		for j in 6:
			part(p+Vector3(side*.86,2.30,-1.47+j*.57),Vector3(2.14,.055,.065),"ffbd76","box",Vector3(0,0,-side*.52))
		part(p+Vector3(side*.99,1.05,1.24),Vector3(.63,.78,.08),"185366")
		part(p+Vector3(side*.99,1.05,1.3),Vector3(.064,.8,.08),"fff1c8")
		part(p+Vector3(side*1.48,.93,1.24),Vector3(.16,1.88,.16),"774733")
	part(p+Vector3(0,2.02,0),Vector3(2.3,.55,2.41),wall)
	part(p+Vector3(0,.8,1.24),Vector3(.82,1.62,.12),"644333")
	part(p+Vector3(.23,.66,1.32),Vector3.ONE*.12,"ffcc61")
	part(p+Vector3(.98,2.44,-.6),Vector3(.46,1.42,.51),"855548")
	for i in 9:
		part(p+Vector3(-1.36+i*.34,1.78,1.66),Vector3(.34,.1,.91),["fff6cd",roof][i%2],"box",Vector3(.23,0,0))

func island(x,z,r,home,area):
	var base=Vector3(x,0,z)
	var width=r*2.52 if home else r*2.03
	part(base,Vector3(width,1.06,2.04*r),"ffe3a2" if area!=2 else "eafaff","sand")
	part(base+Vector3(0,.65,-r*.18),Vector3(width*.87,.4,r*1.46),["a0d45c","72b76a","ccf3ff","d8ac58"][area],"sand")
	for i in 42:
		var a=rng.randf()*TAU
		if home and absf(a-PI)>1.67: continue
		var pos=base+Vector3(sin(a)*width*.46,.25,cos(a)*r*.94)
		var k=rng.randf_range(.33,1.67)
		part(pos,Vector3(k,k*.85,k*1.23),["69777b","91968a","c3bb97"][i%3],"rock",Vector3(.16,a,.13))
	for i in 22:
		var a=rng.randf()*TAU
		if home and cos(a)>.14: continue
		var pos=base+Vector3(sin(a)*width*.341,.87,cos(a)*r*.61)
		part(pos,Vector3(1.34,.83,1.1),["58a143","8ec13e","438a42"][i%3],"rock")
		part(pos+Vector3(.3,.4,.18),Vector3(.25,.23,.25),["ff9167","fff2a1"][i%2],"rock")
	for i in range(7 if home else 4):
		var a=1.42+i*.56 if home else i*1.66
		var pos=base+Vector3(sin(a)*width*.295,.85,cos(a)*r*.52)
		var h=rng.randf_range(.68,1.28)
		if area==0 or area==3: palm(pos,h)
		else:
			part(pos,Vector3(.37,2,.37),"99583e","post")
			for j in 3:
				part(pos+Vector3.UP*(1.46+j*.88)*h,Vector3(2.35-j*.44,2.6,2.35-j*.44)*h,"f1ffff" if area==2 and j else "23755a","cone")
	if not home: return
	for i in 17:
		part(Vector3(-3,.66,.2+i*.43),Vector3(2.37,.22,.405),["a65e35","cc8549","d79652"][i%3])
	for i in 5:
		for side in [-1,1]:
			var p=Vector3(-3+side*1.14,.47,.3+i*1.71)
			part(p,Vector3(.26,1.52,.26),"74422a","post")
			part(p+Vector3.UP*.6,Vector3(.3,.16,.3),"ffdda2","post")
	for i in 9:
		part(Vector3(-6+i*.81,.86,-2+sin(i*.67)),Vector3(.8,.08,.56),"e4c995","rock")
	for i in 3:
		var p=Vector3(-5.1-i*.66,.93,.01+i*.21)
		part(p,Vector3(.64,.85,.66),"ae663b","post")
		for y in [-.22,.22]:part(p+Vector3.UP*y,Vector3(.68,.09,.69),"48414a","post")
	person(Vector3(-3,.78,5.3),"e36333")
	part(Vector3(-3.78,1.97,4.7),Vector3(.07,2.5,.07),"68422f")
	part(Vector3(-3.78,3,4.7),Vector3(.85,.51,.08),"ffb12d")
	
func person(p,c):
	part(p+Vector3.UP*.38,Vector3(.56,.78,.5),c,"rock")
	part(p+Vector3.UP*.93,Vector3.ONE*.48,"eeaf71","post")
	part(p+Vector3.UP*1.15,Vector3(.87,.1,.87),"ffd877","post")
	part(p+Vector3.UP*1.26,Vector3(.51,.21,.51),"e5a041","post")

func populate(area,levels):
	root=self
	rng.seed=1234+area
	for i in coast.size():
		var v=coast[i]
		island(v.x,v.y,v.z,i==0,area)
	var lots=[Vector3(-3,.86,-4.65),Vector3(1,.86,-4),Vector3(-7,.86,-4)]
	for i in 3:
		var p=lots[i]
		if levels[i]==0:
			for k in 4:
				part(p+Vector3(1.42 if k%2 else -1.42,.38,1 if k<2 else -1),Vector3(.13,.74,.13),"875336")
			for k in 4:
				part(p+Vector3(0,.1,k*.3),Vector3(2.1,.19,.26),"c08448")
		elif i<2:
			house(p,["d04e30","197c85"][i],"ffe5a0")
		else:
			for k in 6:part(p+Vector3.UP*(.45+k*.87),Vector3(2.28-k*.17,.89,2.28-k*.17),["ffedce","c04429"][k%2],"post")
			part(p+Vector3.UP*5.7,Vector3(1.49,1.18,1.49),"ffda62","post")
			part(p+Vector3.UP*6.66,Vector3(2.23,1.09,2.23),"204d5e","cone")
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

func boat(node):
	root=node
	part(Vector3(0,.27,0),Vector3(1.36,.71,2.75),"143d58","hull")
	part(Vector3(0,.61,0),Vector3(1.44,.19,2.89),"fff6d5","hull")
	part(Vector3(0,.73,0),Vector3(1.52,.09,3.15),"bc7241","post")
	part(Vector3(0,.64,1.48),Vector3(.55,.84,.53),"233345")
	part(Vector3(0,1,-.69),Vector3(1.1,.57,.6),"e9fff9")
	part(Vector3(0,1.41,-.7),Vector3(1.08,.32,.13),"2a889f")
	person(Vector3(0,.74,.25),"f24e26")
	for side in [-1,1]:
		part(Vector3(side*.71,.96,.78),Vector3(.08,1.67,.08),"654339","post",Vector3(.39,0,-.47*side))
		part(Vector3(side*.72,.73,.01),Vector3(.33,.36,.33),"f25727","post")
