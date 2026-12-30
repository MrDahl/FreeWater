extends RefCounted
# The ground itself: a lake bed that rises into sand, and sand that rises into grass.
# Built from the same outline as sailing and casting, so what looks like land is land.
const Lake=preload("res://forest_lake.gd")
const CELL=Lake.CELL
const FIELD=Lake.FIELD
const FAR=10.
const TOP=.82
# sand, wet sand, grass, other grass, patches, lake bed
const TINTS=[
	["dcc49a","bfa67c","9db267","86a157","b3bd74","a39a73"],
	["d6b985","b2915f","aeac5e","8f9c55","cf9a4c","a08c5f"],
	["b4b8b6","8f979a","d9e2e7","c6d3dc","b3c0c7","7f8f94"],
	["9f9468","7d7551","83985f","6c8453","9aa669","5f6648"],
	["bfb59b","978f7b","8fa169","7a8e5c","a6ab7c","667473"]]
static var meshes={}
static var skin
var lake
var hills=FastNoiseLite.new()
var paths=[]
var calm=[] # Places that must stay level, as [centre, radius]

func _init(which):
	lake=which
	hills.seed=71+lake.area
	hills.frequency=.05
	match lake.area:
		0:
			paths=[[Vector2(-16,-.6),Vector2(-10,-1.6),Vector2(-5,-1.7),Vector2(-1,-2),Vector2(1.8,-3.3)],[Vector2(-3,1.4),Vector2(-3,-1.6),Vector2(-3,-3.4)],[Vector2(-5.9,-.4),Vector2(-4.6,-1.4)],[Vector2(6,-3.3),Vector2(8,-2.5),Vector2(10,-1.4),Vector2(15,-3),Vector2(24,-9)],[Vector2(-7.3,-3.2),Vector2(-7,-1.8)],[Vector2(-11.5,-3.6),Vector2(-10.6,-1.8)]]
			calm=[[Vector2(-5,-3),15.],[Vector2(8,-2),7.]]
		1:
			paths=[[Vector2(-30,-3),Vector2(-20,-5),Vector2(-12,-7),Vector2(-4,-4.6),Vector2(1,-8),Vector2(4,-10),Vector2(9,-15),Vector2(13,-22)],[Vector2(-4,-4.6),Vector2(-4,-.6)],[Vector2(-12,-7),Vector2(-13,-16)],[Vector2(-34,26),Vector2(-14,21),Vector2(0,19),Vector2(14,14),Vector2(34,10)]]
			calm=[[Vector2(-6,-6),13.],[Vector2(3,19),11.],[Vector2(4,-12),4.]]
		2:calm=[[Vector2(4,-8.5),5.]]
		3:
			paths=[[Vector2(-3,-14),Vector2(6,-9),Vector2(10,-9),Vector2(8.4,-3),Vector2(7,.4)]]
			calm=[[Vector2(10,-11),5.]]
		4:calm=[[Vector2(-2,-7),14.]]

# Metres to the water's edge. Positive on land, negative in the lake.
func reach(q):
	# Far from any shore the grid is close enough.
	var rough=lake.rough(q)
	if absf(rough)>3.6:return rough
	var near=FAR
	for i in lake.bank.size():
		near=minf(near,q.distance_to(Geometry2D.get_closest_point_to_segment(q,lake.bank[i-1],lake.bank[i])))
	return -near if Geometry2D.is_point_in_polygon(q,lake.outline) else near

# How wide the beach is here. Narrow where something is built close to the water.
func beach(q):
	if lake.area==4:return .7
	var wide=1.35+1.5*hills.get_noise_2d(q.x*2.2,q.y*2.2)
	if lake.area==0:
		wide=lerpf(.45,wide,smoothstep(2.5,6.,q.distance_to(Vector2(4,-3.3))))
		wide=minf(wide,lerpf(.95,2.,smoothstep(9.,16.,q.distance_to(Vector2(-4,1)))))
	return clampf(wide,.4,2.1)

func height(q,away=INF):
	if away==INF:away=reach(q)
	if away<=0:return maxf(-.86,away*.3)
	var wide=beach(q)
	var y=TOP*(.42*smoothstep(0.,wide*.75,away)+.58*smoothstep(wide*.65,wide+.55,away))
	var level=smoothstep(4.,11.,away)
	for c in calm:level*=smoothstep(c[1],c[1]+7.,q.distance_to(c[0]))
	# A hollow may never sink to the water, or a lake would show in the meadow.
	return y+level*maxf(-.1,.55+1.3*hills.get_noise_2d(q.x,q.y))*(1.8 if lake.area==2 else 1.)

func on_path(q):
	var near=9.
	for line in paths:
		for i in range(1,line.size()):near=minf(near,q.distance_to(Geometry2D.get_closest_point_to_segment(q,line[i-1],line[i])))
	return near

func build(scene):
	if not meshes.has(lake.area):meshes[lake.area]=ground()
	var o=MeshInstance3D.new()
	o.mesh=meshes[lake.area]
	if skin==null:
		skin=ShaderMaterial.new()
		skin.shader=preload("res://land.gdshader")
		skin.set_shader_parameter("grain",preload("res://quality.gd").grain())
	o.material_override=skin
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(o)

# Where the sun throws things: this far to the side for each metre up.
const SLANT=Vector2(.499,-.712)
# How high the crown sits, and how wide it is.
const CROWNS={"pine":[1.9,1.15],"spruce":[2.1,1.],"fir":[1.9,1.05],"birch":[3.1,1.25],"willow":[2.6,1.75],"green_oak":[2.9,1.6],"oak":[2.9,1.6],"alder":[2.9,1.6],"maple":[2.9,1.6],"bush":[.4,.95],"gold_bush":[.4,.95],"rock":[.3,1.1],"ice_rock":[.35,1.1],"boulder":[.9,1.9],"log":[.2,1.]}
const HOUSES=[[Vector2(-3,-5)],[Vector2(-4,-1.7),Vector2(4,-12)],[Vector2(4,-8.5)],[Vector2(10,-11)],[]]

# Soft shadows in the corners of the ground itself, kept in the alpha of its colours.
func shade(points,colours,nx):
	var stains=[]
	var beds=preload("res://flora.gd").plant(lake.area,self)
	for bed in beds:
		if not CROWNS.has(bed[0]):continue
		var crown=CROWNS[bed[0]]
		for place in beds[bed]:
			var k=place.basis.x.length()
			stains.append([Vector2(place.origin.x,place.origin.z)+SLANT*crown[0]*k,crown[1]*k])
	for q in HOUSES[lake.area]:
		for x in [-1.,1.]:stains.append([q+Vector2(x,0)+SLANT*1.3,2.5])
	for i in points.size():colours[i].a=1.
	for s in stains:
		var lo=Vector2i(((s[0]-Vector2.ONE*s[1]*1.5-FIELD.position)/CELL).floor())
		var hi=Vector2i(((s[0]+Vector2.ONE*s[1]*1.5-FIELD.position)/CELL).ceil())
		for z in range(maxi(0,lo.y),mini(points.size()/nx,hi.y+1)):
			for x in range(maxi(0,lo.x),mini(nx,hi.x+1)):
				var i=z*nx+x
				var d=Vector2(points[i].x,points[i].z).distance_to(s[0])/s[1]
				colours[i].a=minf(colours[i].a,lerpf(.52,1.,smoothstep(.45,1.45,d)))

func ground():
	var nx=int(FIELD.size.x/CELL)+1
	var nz=int(FIELD.size.y/CELL)+1
	var spots=PackedVector2Array()
	var away=PackedFloat32Array()
	spots.resize(nx*nz)
	away.resize(nx*nz)
	away.fill(FAR)
	for z in nz:
		for x in nx:
			var h=sin(x*127.1+z*311.7)*43758.5453
			var g=sin(x*269.5+z*183.3)*43758.5453
			spots[z*nx+x]=FIELD.position+Vector2(x+(h-floorf(h)-.5)*.55,z+(g-floorf(g)-.5)*.55)*CELL
	# Only the neighbourhood of each piece of shore needs measuring.
	for i in lake.bank.size():
		var a=lake.bank[i-1]
		var b=lake.bank[i]
		var box=Rect2(a,Vector2.ZERO).expand(b).grow(FAR).intersection(FIELD)
		var lo=Vector2i((box.position-FIELD.position)/CELL)
		var hi=Vector2i((box.end-FIELD.position)/CELL)
		for z in range(lo.y,mini(nz,hi.y+1)):
			for x in range(lo.x,mini(nx,hi.x+1)):
				var k=z*nx+x
				var gap=spots[k].distance_to(Geometry2D.get_closest_point_to_segment(spots[k],a,b))
				if gap<away[k]:away[k]=gap
	var tint=TINTS[lake.area].map(func(c):return Color(c))
	var points=PackedVector3Array()
	var colours=PackedColorArray()
	var normals=PackedVector3Array()
	var patches=FastNoiseLite.new()
	patches.seed=9
	patches.frequency=.11
	for k in spots.size():
		var q=spots[k]
		if Geometry2D.is_point_in_polygon(q,lake.outline):away[k]=-away[k]
		var d=away[k]
		var y=height(q,d)
		var c
		if d<0:c=tint[1].lerp(tint[5],smoothstep(.0,2.4,-d))
		else:
			var n=patches.get_noise_2d(q.x,q.y)
			c=tint[2].lerp(tint[3],smoothstep(-.25,.3,n))
			c=c.lerp(tint[4],smoothstep(.12,.42,patches.get_noise_2d(q.x*1.7+90,q.y*1.7))*.75)
			var wide=beach(q)
			c=tint[0].lerp(c,smoothstep(wide*.8,wide+.35,d+n*.8))
			c=tint[1].lerp(c,smoothstep(.0,.4,d))
			if not paths.is_empty() and d>.3:
				c=c.lerp(tint[0].darkened(.07),1.-smoothstep(.55,1.15,on_path(q)+n*.5))
		# A breath of variation, so no two facets are quite alike.
		c=c.lightened(.035*sin(k*12.9)) if sin(k*12.9)>0 else c.darkened(-.04*sin(k*12.9))
		# The rim runs far out of sight.
		var x=k%nx
		var z=k/nx
		if x==0:q.x-=60
		elif x==nx-1:q.x+=60
		if z==0:q.y-=60
		elif z==nz-1:q.y+=60
		points.append(Vector3(q.x,y,q.y))
		colours.append(c)
	for k in points.size():
		var x=k%nx
		var z=k/nx
		if x==0 or z==0 or x==nx-1 or z==nz-1:normals.append(Vector3.UP)
		else:normals.append((points[k+nx]-points[k-nx]).cross(points[k+1]-points[k-1]).normalized())
	lake.gaps[lake.area]=away
	shade(points,colours,nx)
	var order=PackedInt32Array()
	for z in nz-1:
		for x in nx-1:
			var k=z*nx+x
			if (x+z)%2:order.append_array([k,k+1,k+nx,k+1,k+nx+1,k+nx])
			else:order.append_array([k,k+1,k+nx+1,k,k+nx+1,k+nx])
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colours
	arrays[Mesh.ARRAY_INDEX]=order
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
