extends Node3D
# Tyres, sonar and lantern on the boat. Simple shapes that ChatGPT may replace.
var shown=[]

func fit(data):
	var now=[data.up.get("fenders",0),data.up.get("sonar",0),data.up.get("lamp",0)]
	if now==shown:return
	shown=now
	for old in get_children():
		remove_child(old)
		old.queue_free()
	if now[0]>0:
		for side in [-1,1]:
			for i in 3:tyre(Vector3(side*(.98-.1*absf(i-1)),.5,(i-1)*.95),side*(1.-.0*i)*PI/2,(i-1)*side*.22)
	if now[0]>1:
		for side in [-1,1]:tyre(Vector3(side*.42,.52,-1.72),side*PI/2,-side*1.05)
		tyre(Vector3(0,.52,-1.9),PI/2,PI/2)
	if now[1]>0:
		shape(BoxMesh.new(),Vector3(.3,1.68,-.6),Vector3(.34,.26,.3),"d3cbb2")
		shape(BoxMesh.new(),Vector3(.3,1.69,-.44),Vector3(.24,.17,.03),"74e0a8",true)
		shape(CylinderMesh.new(),Vector3(-.25,1.85,-.7),Vector3(.07,.36,.07),"4b575e")
		var dish=CylinderMesh.new()
		dish.top_radius=.5
		dish.bottom_radius=.12
		dish.height=.4
		shape(dish,Vector3(-.25,2.08,-.7),Vector3.ONE*(.5 if now[1]==1 else .8),"c4713a")
	if now[2]>0:
		shape(CylinderMesh.new(),Vector3(-.62,1.25,1.1),Vector3(.07,.6,.07),"5a3c28")
		shape(CylinderMesh.new(),Vector3(-.62,1.78,1.1),Vector3(.26,.2,.26),"5d8f72")
		shape(SphereMesh.new(),Vector3(-.62,1.78,1.1),Vector3(.32,.42,.32),"ffe08a",true)

func tyre(pos,lean,turn):
	var ring=TorusMesh.new()
	ring.inner_radius=.15
	ring.outer_radius=.34
	ring.rings=14
	ring.ring_segments=7
	var o=shape(ring,pos,Vector3.ONE,"2b2e30")
	o.rotation=Vector3(0,turn,lean)

func shape(mesh,pos,size,tint,bright=false):
	var o=MeshInstance3D.new()
	o.mesh=mesh
	o.position=pos
	o.scale=size
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(tint)
	m.roughness=.9
	if bright:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	o.material_override=m
	add_child(o)
	return o
