extends RefCounted
# Joins the plain painted shapes directly under a node into one mesh, so a house, a pier
# or a boat is drawn in one go. Children that are not shapes stay as they are.
static var skins={}

static func join(node):
	var piles={}
	for o in node.get_children():
		if not o is MeshInstance3D or not o.material_override is StandardMaterial3D:continue
		if o.material_override.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:continue
		var bright=o.material_override.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED
		if not piles.has(bright):piles[bright]=[PackedVector3Array(),PackedVector3Array(),PackedColorArray(),PackedInt32Array()]
		var pile=piles[bright]
		var arrays=shape(o.mesh)
		var first=pile[0].size()
		var normal=o.transform.basis.inverse().transposed()
		# Transforming whole arrays at once is many times faster than one point at a time.
		pile[0].append_array(o.transform*arrays[Mesh.ARRAY_VERTEX])
		var turned=Transform3D(normal,Vector3.ZERO)*arrays[Mesh.ARRAY_NORMAL]
		for i in turned.size():turned[i]=turned[i].normalized()
		pile[1].append_array(turned)
		var tints=PackedColorArray()
		tints.resize(arrays[Mesh.ARRAY_VERTEX].size())
		tints.fill(o.material_override.albedo_color)
		pile[2].append_array(tints)
		var order=arrays[Mesh.ARRAY_INDEX].duplicate()
		for i in order.size():order[i]+=first
		pile[3].append_array(order)
		o.free()
	if piles.is_empty():return
	var mesh=ArrayMesh.new()
	for bright in piles:
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=piles[bright][0]
		arrays[Mesh.ARRAY_NORMAL]=piles[bright][1]
		arrays[Mesh.ARRAY_COLOR]=piles[bright][2]
		arrays[Mesh.ARRAY_INDEX]=piles[bright][3]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(mesh.get_surface_count()-1,skin(bright))
	var one=MeshInstance3D.new()
	one.mesh=mesh
	node.add_child(one)
	return one

static var shapes={}
static func shape(mesh):
	if not shapes.has(mesh):shapes[mesh]=mesh.surface_get_arrays(0)
	return shapes[mesh]

static func skin(bright):
	if not skins.has(bright):
		var m=StandardMaterial3D.new()
		m.roughness=.91
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=true
		if bright:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		skins[bright]=m
	return skins[bright]
