extends Node3D
var cords=[]
var rod=[]
var bobber=Node3D.new()
var ring=MeshInstance3D.new()

func _init():
	add_child(bobber)
	for i in 3:
		var bead=stem(["e9d8b8","b74228","753326"][i],.145 if i<2 else .036)
		bead.reparent(bobber,false)
		bead.scale.y=.21
		bead.position.y=.21*i
	for i in 5: rod.append(stem("59402e",.046-i*.005))
	for i in 14: cords.append(stem("fff5d8",.018))
	var torus=TorusMesh.new()
	torus.inner_radius=.92
	torus.outer_radius=1.
	torus.rings=24
	torus.ring_segments=5
	ring.mesh=torus
	ring.material_override=paint("dce6d5")
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	hide()

func paint(tint):
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(tint)
	return mat

func stem(tint,radius):
	var s=MeshInstance3D.new()
	var g=CylinderMesh.new()
	g.radial_segments=6
	g.height=1.
	g.top_radius=radius
	g.bottom_radius=radius
	s.mesh=g
	s.material_override=paint(tint)
	s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	return s

func join(s,a,b):
	var d=b-a
	s.transform=Transform3D(Basis(Quaternion(Vector3.UP,d.normalized())).scaled_local(Vector3(1,d.length(),1)),(a+b)*.5)

func display(rig,hand):
	visible=rig.phase>=rig.Phase.FLIGHT
	if not visible:return
	var p=hand
	for i in 5:
		var q=p+rig.direction*.32+Vector3.UP*(.33-i*(.044+.09*rig.tension))
		join(rod[i],p,q)
		p=q
	var tip=p
	bobber.position=rig.float_pos+Vector3.UP*.1
	for i in 14:
		var u=(i+1)/14.
		var q=tip.lerp(bobber.position+Vector3.UP*.4,u)
		q.y-=u*(1-u)*1.3*(1-rig.tension)
		join(cords[i],p,q)
		p=q
	ring.visible=rig.phase!=rig.Phase.FLIGHT
	ring.position=rig.float_pos*Vector3(1,0,1)+Vector3.UP*.044
	var radius=.28+fmod(rig.clock,1.25)*.51
	ring.scale=Vector3(radius,.25,radius)
