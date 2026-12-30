extends RefCounted
# Top views. Local -Z is the direction of travel. Each visitor shares one mesh
# with all other shadows of its species, even after returning to the sea.
var models={}
var vertices=PackedVector3Array()
var colours=PackedColorArray()
var motion=PackedVector2Array()

func dress(f,at_sea):
	var special=at_sea and f.id>=5
	f.body.visible=not special and not (f.has("skin") and f.skin.visible)
	f.tail.visible=not special
	if not special:
		if f.has("legend"):f.legend.hide()
		return
	if not f.has("legend"):
		f.legend=MeshInstance3D.new()
		f.legend.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.node.add_child(f.legend)
	if not models.has(f.id):models[f.id]=build(f.id)
	f.legend.mesh=models[f.id]
	f.legend.show()
	# Cancel the ordinary fish width. Keep its weight-derived length.
	f.legend.scale.x=1./f.kind.width

func build(id):
	match id:
		5:whale()
		6:kraken()
		7:sleeper()
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_COLOR]=colours
	arrays[Mesh.ARRAY_TEX_UV]=motion
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	vertices=PackedVector3Array()
	colours=PackedColorArray()
	motion=PackedVector2Array()
	var skin=ShaderMaterial.new()
	skin.shader=preload("res://legend_water.gdshader")
	skin.render_priority=-4
	mesh.surface_set_material(0,skin)
	return mesh

func point(p,tint,movement):
	vertices.append(Vector3(p.x,0,p.y))
	colours.append(Color(tint))
	motion.append(movement)

# Coordinates in hundredths of the animal's length. Mirror paired fins and wings.
func shape(coords,tint,side=1,bend=0.):
	var path=PackedVector2Array()
	for v in coords:path.append(Vector2(side*v[0],v[1])*.01)
	for i in Geometry2D.triangulate_polygon(path):
		var p=path[i]
		point(p,tint,Vector2(bend*maxf(0,p.y+.02),p.y*6.))

func eyes(x,z,r):
	for s in [-1,1]:
		shape([[x-r,z],[x,z-r],[x+r,z],[x,z+r]],"102b37",s)
		shape([[x-r*.72,z],[x,z-r*.6],[x+r*.72,z],[x,z+r*.6]],"ffdc84",s)

func whale():
	for s in [-1,1]:
		shape([[0,37],[17,32],[25,34],[13,44],[4,47],[0,44]],"749fa8",s,.09)
		shape([[9,-17],[24,-6],[29,5],[19,2],[8,-6]],"69929f",s)
	shape([[-11,-49],[10,-49],[16,-42],[17,-26],[14,-7],[5,26],[4,40],[-4,40],[-5,26],[-15,-8],[-17,-36]],"91b5bd",1,.09)
	shape([[-11,-46],[9,-46],[12,-39],[8,-13],[0,27],[-11,-12],[-14,-35]],"c5d6cd",1,.09)
	shape([[-10,-43],[5,-44],[-5,-38],[-12,-29]],"e3e7d9")
	shape([[0,-5],[6,9],[-2,5]],"658b97",1,.09)
	for z in [-32,-26,-20]:shape([[-8,z],[5,z+4],[0,z+4]],"77999d")
	eyes(14,-21,2.4)

# Tapered ribbons share vertices along each bend. A travelling wave grows
# towards the tip while the root stays attached to the mantle.
func arm(start,angle,curl,length,width,tint):
	var p=start
	var edge=Vector2.from_angle(angle).orthogonal()*width
	var a=p-edge
	var b=p+edge
	var last=Vector2.ZERO
	for i in range(1,19):
		var t=i/18.
		var dir=Vector2.from_angle(angle+curl*t*t)
		p+=dir*length/18.
		edge=dir.orthogonal()*width*(1.-t*.94)
		var m=Vector2(.035*t*t,angle+5.*t)
		point(a,tint,last)
		point(b,tint,last)
		point(p-edge,tint,m)
		point(b,tint,last)
		point(p+edge,tint,m)
		point(p-edge,tint,m)
		a=p-edge
		b=p+edge
		last=m

func kraken():
	for i in 8:
		var angle=i*TAU/8.+.17
		arm(Vector2.ZERO,angle,4.2 if i%2 else 3.4,.61-.04*(i%3),.059,["924955","b95f54"][i%2])
	shape([[-17,-6],[-12,-22],[0,-31],[12,-22],[17,-6],[12,9],[0,14],[-12,9]],"833f4c")
	shape([[-14,-7],[-10,-21],[0,-28],[7,-17],[2,5],[-10,7]],"c36c5b")
	shape([[-10,-14],[-2,-23],[-5,-12]],"e29572")
	eyes(9,-4,4.8)

func sleeper():
	for s in [-1,1]:
		shape([[5,-8],[27,-26],[53,-30],[43,-13],[51,0],[39,1],[39,15],[24,12],[13,26],[6,10]],"295964",s,.10)
		shape([[10,-5],[27,-24],[50,-29],[30,-15]],"73aa92",s)
		shape([[11,-4],[42,-12],[49,-1],[31,-6]],"528e80",s)
		shape([[12,0],[36,1],[38,12],[26,5]],"457d72",s,.10)
		shape([[7,-11],[13,2],[11,28],[4,35],[0,20]],"477a70",s,.10)
	for i in range(-3,4):
		arm(Vector2(i*.036,-.17),-PI*.5+i*.23,.7*sin(i*2.+1.),.32-.025*abs(i),.024,"73ab8e" if i%2 else "509080")
	shape([[-16,-12],[-12,-21],[0,-25],[12,-21],[16,-12],[12,3],[0,9],[-12,3]],"498373")
	shape([[-12,-12],[-9,-19],[0,-22],[9,-19],[3,1],[-6,1]],"83ae89")
	eyes(8,-16,4.4)
