extends RefCounted
# Trees, bushes, rocks and flowers. Every kind is one baked mesh, drawn many times.
const Quality=preload("res://quality.gd")
static var meshes={}
static var leaf_skin
var points=PackedVector3Array()
var normals=PackedVector3Array()
var colours=PackedColorArray()
var swings=PackedVector2Array()
var beds={}

# ---- Planting ----

# Each kind is split into squares of the map, so whatever is out of sight costs nothing.
const PLOT=30.
const FLAT=["grass","dry_grass","flowers","leaves","pads","lily","weed","pebbles","fern","snow_grass","cattail"]

# Too low for anyone to miss their shadow.
const LOW=["bush","gold_bush","rock","ice_rock","stump","log"]

func put(kind,p,size=1.,turn=0.,lean=0.):
	var bed=[kind,Vector2i(floori(p.x/PLOT),floori(p.z/PLOT))]
	if not beds.has(bed):beds[bed]=[]
	beds[bed].append(Transform3D(Basis.from_euler(Vector3(lean,turn,0)).scaled(Vector3.ONE*size),p))

func grow(scene):
	var plenty=Quality.now().plants
	if leaf_skin==null:
		leaf_skin=ShaderMaterial.new()
		leaf_skin.shader=preload("res://foliage.gdshader")
	for bed in beds:
		var kind=bed[0]
		# On a slower phone there is less grass, but every tree still stands.
		var few=beds[bed].size() if not kind in FLAT else ceili(beds[bed].size()*plenty)
		if not meshes.has(kind):meshes[kind]=bake(kind)
		var many=MultiMesh.new()
		many.transform_format=MultiMesh.TRANSFORM_3D
		many.mesh=meshes[kind]
		many.instance_count=few
		for i in many.instance_count:many.set_instance_transform(i,beds[bed][i])
		var o=MultiMeshInstance3D.new()
		o.multimesh=many
		o.material_override=leaf_skin
		if kind in FLAT or kind in LOW:o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scene.add_child(o)

func bake(kind):
	points=PackedVector3Array()
	normals=PackedVector3Array()
	colours=PackedColorArray()
	swings=PackedVector2Array()
	call(kind)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colours
	arrays[Mesh.ARRAY_TEX_UV]=swings
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

# ---- Shapes ----

static func rnd(n):
	var v=sin(n*91.73+4.7)*4375.85
	return v-floorf(v)

# Closed shapes give a middle, and get one side facing out. Leaves and blades get two.
# The camera always looks down, so what faces the ground is left out.
func tri(a,b,c,tint,swing=[0.,0.,0.],middle=null,round=0.,thin=false):
	var n=(c-a).cross(b-a).normalized()
	var turned=middle!=null and n.dot((a+b+c)/3.-middle)<0
	if turned:n=-n
	if not thin and n.y<-.78:return
	var corners=[0,2,1] if turned else [0,1,2]
	for side in 2 if thin else 1:
		for i in corners:
			var v=[a,b,c][i]
			points.append(v)
			normals.append(n if middle==null else n.lerp((v-middle).normalized(),round).normalized())
			colours.append(tint[i] if tint is Array else tint)
			swings.append(Vector2(swing[i],0))
		corners=[corners[0],corners[2],corners[1]]

# A tapered log between two points.
func limb(a,b,ra,rb,tint,sides=6,swing=0.):
	var up=(b-a).normalized()
	var side=up.cross(Vector3.FORWARD if absf(up.z)<.9 else Vector3.RIGHT).normalized()
	var other=up.cross(side)
	for i in sides:
		var u=i*TAU/sides
		var v=(i+1)*TAU/sides
		var du=side*cos(u)+other*sin(u)
		var dv=side*cos(v)+other*sin(v)
		var c=Color(tint).darkened(.1*rnd(i+ra*7.))
		var axis=(a+b)/2.
		tri(a+du*ra,b+du*rb,b+dv*rb,c,[0.,swing,swing],axis)
		tri(a+du*ra,b+dv*rb,a+dv*ra,c,[0.,swing,0.],axis)
		if rb>.03:tri(b,b+dv*rb,b+du*rb,Color(tint).lightened(.18),[swing,swing,swing],axis)

const PHI=1.618034
const ICO=[[-1,PHI,0],[1,PHI,0],[-1,-PHI,0],[1,-PHI,0],[0,-1,PHI],[0,1,PHI],[0,-1,-PHI],[0,1,-PHI],[PHI,0,-1],[PHI,0,1],[-PHI,0,-1],[-PHI,0,1]]
const FACES=[[0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],[1,5,9],[5,11,4],[11,10,2],[10,7,6],[7,1,8],[3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],[4,9,5],[2,4,11],[6,2,10],[8,6,7],[9,8,1]]

# A lump of leaves, stone or moss. Light from above is painted in.
func lump(middle,size,low,high,fine=true,rough=.16,swing=0.,round=.55,key=0.):
	var ends=[]
	for v in ICO:ends.append(Vector3(v[0],v[1],v[2]).normalized())
	for f in FACES:
		var a=ends[f[0]]
		var b=ends[f[1]]
		var c=ends[f[2]]
		var list=[[a,b,c]]
		if fine and Quality.now().detail:
			var ab=(a+b).normalized()
			var bc=(b+c).normalized()
			var ca=(c+a).normalized()
			list=[[a,ab,ca],[ab,b,bc],[ca,bc,c],[ab,bc,ca]]
		for t in list:
			var p=[]
			var tint=[]
			var s=[]
			for v in t:
				var bump=1.+rough*(rnd(v.x*3.1+v.y*7.7+v.z*13.3+key)*2.-1.)
				p.append(middle+v*bump*size)
				tint.append(Color(low).lerp(Color(high),smoothstep(-.7,.85,v.y+.25*(rnd(v.x*5.+v.z*9.+key)-.5))))
				s.append(swing*(.75+.25*v.y))
			tri(p[0],p[1],p[2],tint,s,middle,round)

# One skirt of a conifer, with a ragged hem.
func skirt(y,high,wide,low,top,swing,key):
	var sides=11
	for i in sides:
		var p=[]
		for k in [i,i+.5,i+1]:
			var a=k*TAU/sides
			var far=k==i+.5
			var r=wide*((1. if far else .8)+.13*rnd(roundf(k*2.)+key))
			p.append(Vector3(cos(a)*r,y-(.17 if far else 0.)*wide*.6,sin(a)*r))
		var tip=Vector3(0,y+high,0)
		var hem=Color(low).lightened(.05*rnd(i+key))
		tri(tip,p[1],p[0],[Color(top),hem,Color(low)],[swing,swing*.8,swing*.8],Vector3(0,y,0),.3)
		tri(tip,p[2],p[1],[Color(top),Color(low),hem],[swing,swing*.8,swing*.8],Vector3(0,y,0),.3)

func conifer(low,top,tiers,wide,tall,snow=false):
	limb(Vector3.ZERO,Vector3(0,1.3,0),.2,.15,"6e4c34",7)
	for i in tiers:
		var t=i/float(tiers)
		var w=wide*(1.-t*.78)
		var y=.75+tall*t*.86
		skirt(y,tall*.34,w,Color(low).lerp(Color(top),t*.6),Color(top),.015+.05*t,i*17)
		if snow:skirt(y+tall*.09,tall*.27,w*.72,"d9e6ec","f4f8fa",.015+.05*t,i*17+5)

func pine():conifer("3f6248","648a56",5,1.28,3.9)
func spruce():conifer("355746","557b54",6,1.02,4.6)
func fir():conifer("2f5557","4d7771",5,1.12,3.9,true)

func blade(root,way,high,wide,low,top,swing):
	var side=Vector3(-way.z,0,way.x).normalized()*wide
	var mid=root+way*.35+Vector3.UP*high*.6
	var tip=root+way+Vector3.UP*high
	tri(root-side,root+side,mid,[Color(low),Color(low),Color(top)],[0.,0.,swing*.4],root-Vector3.UP*2,.8,true)
	tri(mid-side*.5,mid+side*.5,tip,[Color(top),Color(top),Color(top).lightened(.08)],[swing*.4,swing*.4,swing],root-Vector3.UP*2,.8,true)

func tuft(low,top,count,high,wide):
	for i in count:
		var a=i*2.4
		blade(Vector3(cos(a),0,sin(a))*.07*(1+i%3),Vector3(cos(a),0,sin(a))*(.1+.17*rnd(i)),high*(.6+.4*rnd(i+3)),wide,low,top,.05)
func grass():tuft("6f8c4a","a3bd68",9,.5,.035)
func dry_grass():tuft("94873f","d2b965",10,.6,.035)
func snow_grass():tuft("7f8f7e","c3cbb0",7,.45,.03)
func weed():tuft("3f5f4e","5f8560",7,.62,.05)
func fern():
	for i in 7:
		var a=i*TAU/7
		blade(Vector3.ZERO,Vector3(cos(a),0,sin(a))*.55,.42,.11,"587a40","8cab56",.05)

func flowers():
	tuft("6f8c4a","9bb765",5,.32,.03)
	for i in 5:
		var a=i*2.4+.6
		var p=Vector3(cos(a),0,sin(a))*(.12+.05*i)
		var high=.34+.13*rnd(i)
		limb(p,p+Vector3.UP*high,.012,.012,"7f9b51",3,.05)
		lump(p+Vector3.UP*(high+.03),Vector3(.075,.05,.075),["e6a04a","f2efe2","e6a04a","c97b8f","f2efe2"][i],["f5c865","ffffff","f5c865","e6a7b5","ffffff"][i],false,.1,.05,.3,i)

func bush():
	for i in 4:
		var a=i*1.7
		lump(Vector3(cos(a)*.42,.42+.12*(i%2),sin(a)*.36),Vector3(.56,.5,.54)*(1.-.1*i),"53743f","95b35c",true,.14,.025,.5,i*3.)
func gold_bush():
	for i in 4:
		var a=i*1.7
		lump(Vector3(cos(a)*.42,.4+.12*(i%2),sin(a)*.36),Vector3(.54,.47,.52)*(1.-.1*i),["9b5f33","a8742f","86722f","9b5f33"][i],["dd9a4b","e4b850","c1a94c","d8874a"][i],true,.14,.025,.5,i*3.)

func birch():
	limb(Vector3.ZERO,Vector3(.08,2.1,0),.13,.095,"ece8dc",7)
	limb(Vector3(.08,2.1,0),Vector3(.02,3.3,.04),.095,.05,"ece8dc",6,.02)
	for i in 7:
		var a=i*2.3
		var y=.35+i*.3
		var p=Vector3(.04*y+cos(a)*.105,y,sin(a)*.105)
		lump(p,Vector3(.055,.025,.055),"3b362f","3b362f",false,.1,0.,0.,i)
	limb(Vector3(.07,1.9,0),Vector3(.7,2.7,.1),.05,.03,"dcd7c8",5,.02)
	limb(Vector3(.07,1.75,0),Vector3(-.65,2.55,-.15),.05,.03,"dcd7c8",5,.02)
	for q in [[.05,3.7,.05,1.02],[.78,3.0,.14,.72],[-.74,2.85,-.18,.74],[.1,2.95,.62,.62]]:
		lump(Vector3(q[0],q[1],q[2]),Vector3(1.,.98,1.)*q[3],"6d8f45","b3cb69",true,.13,.06,.5,q[1])

func broadleaf(shades):
	limb(Vector3.ZERO,Vector3(.1,1.5,.04),.24,.17,"6a4a34",7)
	limb(Vector3(.1,1.45,.04),Vector3(.75,2.35,.2),.12,.07,"6a4a34",5,.01)
	limb(Vector3(.1,1.45,.04),Vector3(-.6,2.4,-.2),.12,.07,"6a4a34",5,.01)
	var i=0
	for q in [[0,3.35,0,1.12],[.95,2.75,.25,.82],[-.9,2.8,-.2,.86],[.15,2.6,.85,.76],[-.2,2.7,-.85,.74]]:
		lump(Vector3(q[0],q[1],q[2]),Vector3(1.,.88,1.)*q[3],shades[i%shades.size()][0],shades[i%shades.size()][1],true,.15,.05,.5,i*5.) if i<3 else lump(Vector3(q[0],q[1],q[2]),Vector3(1.,.88,1.)*q[3],shades[i%shades.size()][0],shades[i%shades.size()][1],false,.12,.05,.6,i*5.)
		i+=1
func alder():broadleaf([["a0662f","d9a552"],["ab7a35","dfbd62"],["935434","c98249"]])
func maple():broadleaf([["8c4a33","bf6d49"],["9b5835","cf8a53"]])
func oak():broadleaf([["7c7f36","bdb452"],["8d8a3a","d0b955"],["6d7c3a","a6b157"]])
func green_oak():broadleaf([["52703f","89a45a"],["5a7843","96ad61"]])

func willow():
	limb(Vector3(0,0,0),Vector3(.12,1.1,0),.3,.2,"6d4c36",7)
	limb(Vector3(.12,1.05,0),Vector3(.55,2.2,.15),.16,.09,"6d4c36",6)
	limb(Vector3(.12,1.05,0),Vector3(-.45,2.3,-.1),.16,.09,"6d4c36",6)
	for i in 5:
		var a=i*TAU/5+.4
		limb(Vector3(cos(a),0,sin(a))*.5+Vector3.DOWN*.03,Vector3(cos(a)*.14,.34,sin(a)*.14),.05,.1,"6d4c36",4)
	var i=0
	for q in [[0,3.25,0,1.15],[.98,2.75,.3,.78],[-.98,2.8,-.1,.82],[.1,2.65,.95,.76],[-.1,2.7,-.9,.74]]:
		var m=Vector3(q[0],q[1],q[2])
		lump(m,Vector3(1.,.82,1.)*q[3],"657f49","9fb668",true,.1,.05,.6,i*5.)
		var count=8 if i==0 else 13
		for k in count:
			var a=k*TAU/count+i
			var out=Vector3(cos(a),0,sin(a))
			var top=m+out*q[3]*.86+Vector3.DOWN*.12
			var long=(1.15+1.05*rnd(k*3+i*11))*(1. if i else .7)
			var side=Vector3(-out.z,0,out.x)*(.15+.07*rnd(k))
			var end=top+out*.1+Vector3.DOWN*long
			tri(top-side,top+side,end+side*.35,[Color("7f9f52"),Color("8bab59"),Color("a0bd63")],[.05,.05,.17],m,.6,true)
			tri(top-side,end+side*.35,end-side*.35,[Color("7f9f52"),Color("a0bd63"),Color("94b25c")],[.05,.17,.17],m,.6,true)
		i+=1

func rock():
	lump(Vector3(0,.3,0),Vector3(.95,.72,.82),"77797a","b0b1ab",true,.17,0.,.12,3.)
	lump(Vector3(-.12,.72,-.05),Vector3(.62,.33,.52),"7d9148","a9ba62",false,.12,0.,.3,8.)
	lump(Vector3(.95,.14,.35),Vector3(.38,.3,.35),"74777a","a6a8a4",false,.17,0.,.12,5.)
func pebbles():
	for i in 5:
		var a=i*2.1
		lump(Vector3(cos(a)*(.2+.12*i),.03,sin(a)*(.2+.1*i)),Vector3(.13,.08,.11)*(1.+.5*rnd(i)),"85868a","b9b8b1",false,.2,0.,.1,i)
func boulder():
	lump(Vector3(0,.8,0),Vector3(1.5,1.6,1.3),"6f7376","acaea9",true,.16,0.,.1,2.)
	lump(Vector3(1.25,.4,.4),Vector3(.85,.85,.8),"74777a","b2b3ad",true,.17,0.,.1,6.)
	lump(Vector3(-.1,1.95,-.1),Vector3(.95,.5,.85),"7f934a","adbd66",false,.13,0.,.3,1.)
func ice_rock():
	lump(Vector3(0,.35,0),Vector3(1.,.85,.9),"6d7b88","a3b1bb",true,.17,0.,.1,3.)
	lump(Vector3(-.05,.88,0),Vector3(.78,.36,.68),"dbe7ee","f6fafc",false,.1,0.,.4,8.)

func stump():
	limb(Vector3.ZERO,Vector3(0,.42,0),.34,.27,"7a583c",8)
	for i in 3:lump(Vector3(.33*cos(i),.1+.1*i,.33*sin(i)),Vector3(.12,.05,.12),"b5643b","e09a5c",false,.05,0.,.4,i)
func log():
	limb(Vector3(-1.1,.22,0),Vector3(1.1,.24,.15),.24,.21,"76563d",8)
	limb(Vector3(.3,.35,.05),Vector3(.65,.75,.2),.07,.04,"76563d",5)
	lump(Vector3(-.4,.42,0),Vector3(.45,.1,.2),"7d9148","a9ba62",false,.1,0.,.4,2.)

func cattail():
	for i in 7:
		var a=i*2.4
		blade(Vector3(cos(a),0,sin(a))*.12,Vector3(cos(a),0,sin(a))*(.12+.2*rnd(i)),1.25*(.7+.3*rnd(i)),.045,"66803f","9db75d",.07)
	for i in 3:
		var p=Vector3([-.1,.12,.02][i],0,[.05,.1,-.13][i])
		var high=1.25+.25*i
		limb(p,p+Vector3.UP*high,.016,.014,"8a9a55",4,.06)
		limb(p+Vector3.UP*high,p+Vector3.UP*(high+.34),.055,.05,"7d4b2c",6,.06)

func pads():
	for i in 5:
		var a=i*2.5
		pad(Vector3(cos(a)*(.25+.17*i),.02+.004*i,sin(a)*(.25+.15*i)),.27+.09*rnd(i),a)
func pad(p,r,turn):
	for k in 9:
		var u=turn+.25+k*(TAU-.5)/9
		var v=turn+.25+(k+1)*(TAU-.5)/9
		tri(p,p+Vector3(cos(v)*r,.012,sin(v)*r),p+Vector3(cos(u)*r,.012,sin(u)*r),[Color("8fb04f"),Color("7ea24a"),Color("7ea24a")],[0.,0.,0.],p-Vector3.UP*3,1.,true)
func lily():
	pads()
	for ring in 2:
		for i in 7:
			var a=i*TAU/7+ring*.4
			var out=Vector3(cos(a),0,sin(a))
			var side=Vector3(-out.z,0,out.x)*.06
			var p=Vector3(.1,.05,.06)
			var tip=p+out*(.24-.09*ring)+Vector3.UP*(.12+.1*ring)
			tri(p-side,tip,p+side,[Color("e8a9bd"),Color("fdf3f3"),Color("e8a9bd")],[0.,0.,0.],p-Vector3.UP,.6,true)
	lump(Vector3(.1,.12,.06),Vector3(.05,.05,.05),"f2bf4c","ffd97a",false,.1)

# Fallen leaves on the ground, in the colours of the trees above.
func leaves():
	for i in 14:
		var p=Vector3(rnd(i)*2.4-1.2,.03,rnd(i+40)*2.4-1.2)
		var a=rnd(i+9)*TAU
		var s=.07+.05*rnd(i+5)
		var c=Color(["cf7a38","e0a445","b5532f","d9bd55"][i%4])
		var u=Vector3(cos(a),0,sin(a))*s
		var v=Vector3(-u.z,.02,u.x)*.7
		tri(p-u,p+v,p+u,c,[0.,0.,0.],p-Vector3.UP*3,1.,true)
		tri(p-u,p+u,p-v,c.darkened(.1),[0.,0.,0.],p-Vector3.UP*3,1.,true)
