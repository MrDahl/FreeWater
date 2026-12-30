extends RefCounted
# How ordinary fish look from above. A species he has never caught is only a shadow.
# Once it is in the book he recognises it, and it shows its colours.
const Fish=preload("res://fish.gd")
# Half the width along the body, from the nose to the root of the tail.
const LINE=[[-.5,.0],[-.44,.07],[-.33,.13],[-.18,.165],[0.,.165],[.18,.125],[.34,.07],[.46,.035]]
var shapes={}
var shade

func dress(f,known):
	var skin=f.get("skin")
	if not known:
		if skin:skin.hide()
		f.body.show()
		f.tail.material_override=f.body.material_override
		return
	if skin==null:
		skin=MeshInstance3D.new()
		skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.node.add_child(skin)
		f.skin=skin
	var key=f.kind.name
	if not shapes.has(key):shapes[key]=[body(f.kind),plain(f.kind.side.lerp(f.kind.back,.35))]
	skin.mesh=shapes[key][0]
	f.tail.material_override=shapes[key][1]
	f.body.hide()
	skin.show()

func plain(colour):
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color=Color(under(colour),.92)
	return m

# Everything is a little cooler and paler under water.
func under(c):
	return c.lerp(Color("86a3a0"),.24).lightened(.06)

func body(kind):
	var points=PackedVector3Array()
	var tints=PackedColorArray()
	var add=func(list,colours):
		for i in 3:
			points.append(list[i])
			tints.append(colours[i])
	var dark=Color(.03,.13,.2,.26)
	var back=Color(under(kind.back),.95)
	var side=Color(under(kind.side),.95)
	# Its shadow on the bottom, then fins, then the fish.
	for layer in 2:
		var move=Vector3(.34,-.02,.2) if layer==0 else Vector3.ZERO
		for s in [-1,1]:
			var fin=[Vector3(s*.13,0,-.2),Vector3(s*.3,0,-.02),Vector3(s*.13,0,-.04)]
			add.call(fin.map(func(v):return v+move),[dark,dark,dark] if layer==0 else [side,side.lightened(.15),side])
			for i in LINE.size()-1:
				var a=Vector3(s*LINE[i][1],0,LINE[i][0])
				var b=Vector3(s*LINE[i+1][1],0,LINE[i+1][0])
				var am=Vector3(0,.02,LINE[i][0])
				var bm=Vector3(0,.02,LINE[i+1][0])
				if layer==0:
					add.call([am+move,a+move,b+move],[dark,dark,dark])
					add.call([am+move,b+move,bm+move],[dark,dark,dark])
				else:
					add.call([am,a,b],[back,side,side])
					add.call([am,b,bm],[back,side,back])
		if layer==1:
			for s in [-1,1]:
				var e=Vector3(s*.075,.025,-.4)
				add.call([e+Vector3(-.018,0,0),e+Vector3(.018,0,.0),e+Vector3(0,0,-.04)],[Color("1c2426"),Color("1c2426"),Color("1c2426")])
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_COLOR]=tints
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	if shade==null:
		shade=StandardMaterial3D.new()
		shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		shade.vertex_color_use_as_albedo=true
		shade.vertex_color_is_srgb=true
		shade.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,shade)
	return mesh
