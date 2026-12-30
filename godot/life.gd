extends Node3D
# Small things that move and mean nothing: smoke, ducks, birds, sheep, leaves, snow and mist.
# Nothing here can be caught, bumped into or missed.
const Builder=preload("res://people_boats.gd")
const Lakeside=preload("res://lakeside.gd")
# Houses with a fire inside: the top of the chimney, and the lit window.
const HOMES={
	1:[[Vector3(-3.02,4.1,-2.3),Vector3(-4,1.9,-.3)],[Vector3(4.98,4.1,-12.6),Vector3(4,1.9,-10.6)]],
	2:[[Vector3(4.98,4.1,-9.1),Vector3(4,1.9,-7.1)]],
	3:[[Vector3(10.98,4.1,-11.6),Vector3(10,1.9,-9.6)]]}
# Where ducks go round, as [centre, radius].
const DUCKS=[[Vector2(-15,13),2.6],[Vector2(-14,4.5),1.9],null,[Vector2(24,12),1.8],null]
const STREAM=[Vector2(-28,14),Vector2(-20,11),Vector2(-13,6),Vector2(-4,6.6),Vector2(5,5),Vector2(11,-1),Vector2(15,-7.6),Vector2(21,-7.6),Vector2(28,-3)]
const WHEEL=Vector3(-2.1,1.33,.03)
static var models={}
var area=0
var time=0.
var land
var smoke=[]
var ducks=[]
var birds=[]
var passing=Vector3.ZERO # Where the flock crosses. Chosen as it sets out, and then it keeps its course.
var gulls
var flutter=[]
var herd=[]
var drift=[] # Leaves on the brook
var mist=[]
var wheel
var falling
var flakes=[]
var hop
var hop_at=Vector3.ZERO
var hop_age=9.
var next_hop=6.
var dice=RandomNumberGenerator.new()

func arrive(where,shape):
	area=where
	land=shape
	for old in get_children():
		remove_child(old)
		old.queue_free()
	for list in [smoke,ducks,birds,flutter,herd,drift,mist,flakes]:list.clear()
	wheel=null
	falling=null
	dice.seed=77+area
	if area==0:
		plume(Lakeside.FIRE+Vector3(0,1.3,0),.6)
		plume(Vector3(-2.02,4.1,-5.6),.8)
	for home in HOMES.get(area,[]):plume(home[0],.8)
	if DUCKS[area]!=null:
		for i in 4:ducks.append(add("drake" if i==0 else ("duck" if i==1 else "duckling")))
	for i in [5,5,3,4,0][area]:birds.append(add("bird"))
	gulls=null
	if area==4:
		gulls=preload("res://gulls.gd").new()
		add_child(gulls)
		gulls.settle(land,func(node):return get_parent().world.float_shadow(node,Vector2(1.5,.9)),get_parent().people.spots+land.lake.supplies.map(func(s):return Vector3(s.x,0,s.y)))
	for i in [5,3,0,6,0][area]:
		var b=add("dragonfly" if area==3 or i%3==2 else ["butterfly","whitefly"][i%2])
		var p=Vector2(dice.randf_range(-13,16),dice.randf_range(-3,3) if area!=3 else dice.randf_range(0,14))
		flutter.append([b,Vector3(p.x,0,p.y),dice.randf()*TAU])
	match area:
		1:
			wheel=add("millwheel")
			wheel.position=WHEEL
			for i in 5:
				var s=add("sheep")
				s.position=Vector3(-15.6+i*1.5,.82,-13.4+3.1*(i%2)+.7*sin(i*3.))
				s.rotation.y=i*2.1
				herd.append([s,i*1.7])
			for i in 16:
				var l=add("leaf")
				l.scale=Vector3.ONE*(1.+.5*dice.randf())
				drift.append([l,i/16.,dice.randf_range(-1.1,1.1)])
		2:
			for i in 3:
				var s=add("goat")
				s.position=[Vector3(-7,0,-2.2),Vector3(-8.6,0,-3.4),Vector3(12.8,0,-1.6)][i]
				var shore=preload("res://shore.gd").new(land.lake)
				s.position.y=shore.height(Vector2(s.position.x,s.position.z))
				s.rotation.y=[.7,2.,-1.][i]
				herd.append([s,i*2.])
		3:
			for i in 7:
				var m=MeshInstance3D.new()
				m.mesh=QuadMesh.new()
				m.material_override=haze()
				m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(m)
				m.rotation=Vector3(-PI/2,0,0)
				m.scale=Vector3(17,8,1)
				mist.append([m,Vector3(-26+i*8.5,1.5+.1*i,2+(i*7)%19),i*1.3])
	if area in [1,2]:
		falling=MultiMeshInstance3D.new()
		var many=MultiMesh.new()
		many.transform_format=MultiMesh.TRANSFORM_3D
		many.use_colors=true
		many.mesh=QuadMesh.new()
		many.instance_count=ceili((34 if area==1 else 90)*preload("res://quality.gd").now().weather)
		falling.multimesh=many
		var m=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=true
		falling.material_override=m
		falling.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		falling.custom_aabb=AABB(Vector3(-80,-5,-80),Vector3(160,40,160))
		add_child(falling)
		for i in many.instance_count:
			flakes.append([dice.randf()*44-22,dice.randf()*13,dice.randf()*34-20,dice.randf()*TAU])
			many.set_instance_color(i,Color(["e39a3f","cf6b34","e8bf55","b5532f"][i%4]) if area==1 else Color("ffffff"))
	hop=add("fish")
	hop.hide()

func animate(dt,focus,busy):
	time+=dt
	for p in smoke:
		var rise=fposmod(time*.16+p[2],1.)
		var o=p[0]
		o.position=p[1]+Vector3(rise*1.5+.18*sin(time+p[2]*9.),rise*2.7,-rise*.3)
		o.scale=Vector3.ONE*p[3]*(.25+rise*.95)
		o.material_override.albedo_color.a=.42*sin(PI*minf(1.,rise*1.15+.08))*(1.-rise)
	for i in ducks.size():
		var c=DUCKS[area]
		var a=time*.13-i*.42
		var r=c[1]+.35*sin(time*.21+i)
		ducks[i].position=Vector3(c[0].x+cos(a)*r*1.35,.02+.02*sin(time*2.+i),c[0].y+sin(a)*r)
		var near=ducks[i].position-focus
		near.y=0
		if near.length()<3.2:ducks[i].position+=near.normalized()*(3.2-near.length())
		ducks[i].rotation.y=-a+PI+.15*sin(time*.7+i)
	if gulls:gulls.animate(dt,focus)
	# A flock crosses now and then, on a straight course of its own.
	var t=fposmod(time,46.)-14.
	if t<-1.:passing=focus
	for i in birds.size():
		var b=birds[i]
		var row=(i+1)/2
		b.position=passing+Vector3(-38+t*4.6-row*1.15,9.5+.15*sin(time*2.+i),5.-t*1.1+(row*.95 if i%2 else -row*.95))
		b.rotation.y=-PI/2-.24
		b.scale.y=.25+.75*sin(time*8.+i*.9)
		b.visible=t>-1. and t<20.
	for f in flutter:
		var a=time*.5+f[2]
		var p=f[1]+Vector3(sin(a)*2.2+sin(a*2.7),0,cos(a*.8)*1.6)
		f[0].position=p+Vector3.UP*(1.7+.3*sin(time*2.3+f[2]))
		f[0].rotation.y=a*2.
		f[0].scale.y=.2+absf(sin(time*11.+f[2]))
	for h in herd:
		var s=sin(time*.45+h[1])
		h[0].rotation.x=.16*smoothstep(.1,.5,s)+.012*sin(time*5.+h[1])*float(s>.4)
	if wheel:wheel.rotation.z=-time*.55
	for l in drift:
		var far=fposmod(l[1]+time*.011,1.)*(STREAM.size()-1)
		var k=mini(int(far),STREAM.size()-2)
		var q=STREAM[k].lerp(STREAM[k+1],far-k)
		l[0].position=Vector3(q.x,.045,q.y+l[2]+.2*sin(time*.6+l[1]*30.))
		l[0].rotation.y=time*.4+l[1]*20.
	for m in mist:
		m[0].position=m[1]+Vector3(sin(time*.09+m[2])*4.,0,sin(time*.06+m[2]*2.)*1.4)
	if falling:
		var many=falling.multimesh
		for i in flakes.size():
			var f=flakes[i]
			f[1]-=dt*(1.05 if area==1 else 1.5)*(.8+.4*sin(f[3]))
			if f[1]<0:f[1]+=13.
			var x=wrapf(f[0]-focus.x+.8*sin(time*.8+f[3]),-22,22)+focus.x
			var z=wrapf(f[2]-focus.z+.4*cos(time*.6+f[3]),-20,14)+focus.z
			var turn=Basis.from_euler(Vector3(time*1.7+f[3],time*.9+f[3]*2.,0)) if area==1 else Basis.from_euler(Vector3(-.75,-.33,0))
			many.set_instance_transform(i,Transform3D(turn.scaled(Vector3.ONE*(.19 if area==1 else .075+.03*sin(f[3]*5.))),Vector3(x,f[1]+.1,z)))
	leap(dt,focus,busy)

# A fish jumps somewhere in sight, only for the joy of it, and never while he has a line out.
func leap(dt,focus,busy):
	next_hop-=dt
	hop_age+=dt
	if next_hop<0:
		next_hop=dice.randf_range(7,15)
		if not busy:
			for tries in 8:
				var p=focus+Vector3(dice.randf_range(-15,15),0,dice.randf_range(-6,9))
				if p.distance_to(focus)<5. or land.is_land(p,1.6):continue
				hop_at=p
				hop_age=0.
				hop.rotation.y=dice.randf()*TAU
				splashed.emit(p)
				break
	hop.visible=hop_age<.75
	if hop.visible:
		var t=hop_age/.75
		hop.position=hop_at+hop.basis.z.normalized()*(t-.5)*-1.7+Vector3.UP*(sin(t*PI)*1.15-.1)
		hop.rotation.x=lerpf(.9,-.9,t)
		if t+dt/.75>=1.:splashed.emit(hop.position)
signal splashed(place)

func plume(p,size):
	for i in 6:
		var o=MeshInstance3D.new()
		o.mesh=SphereMesh.new()
		o.mesh.radial_segments=8
		o.mesh.rings=4
		var m=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color=Color("eef0ea")
		o.material_override=m
		o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(o)
		smoke.append([o,p,i/6.,size])

static var fog
func haze():
	if fog:return fog
	fog=ShaderMaterial.new()
	fog.shader=Shader.new()
	fog.shader.code="""
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
void fragment() {
	vec2 d = (UV - 0.5) * 2.0;
	float edge = max(0.0, 1.0 - dot(d, d));
	float wisp = 0.7 + 0.3 * sin(UV.x * 9.0 + TIME * 0.2 + 3.0 * sin(UV.y * 5.0));
	ALBEDO = vec3(0.86, 0.9, 0.85);
	ALPHA = edge * edge * wisp * 0.3;
}
"""
	return fog

# ---- Shapes, baked once ----

func add(kind):
	if not models.has(kind):
		var b=Builder.new()
		b.batches=[[[],[],[],[]],[[],[],[],[]]]
		call(kind,b)
		models[kind]=b.bake()
		b.free()
	var o=MeshInstance3D.new()
	o.mesh=models[kind]
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind in ["millwheel","sheep","goat"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
	return o

func waterfowl(b,k,body,head,wing):
	b.part(null,"ball",Vector3(0,.12,0)*k,Vector3(.36,.3,.62)*k,body)
	b.part(null,"ball",Vector3(0,.2,.05)*k,Vector3(.4,.2,.44)*k,wing)
	b.part(null,"cone",Vector3(0,.22,.36)*k,Vector3(.16,.26,.1)*k,body,Vector3(1.1,0,0))
	b.part(null,"ball",Vector3(0,.42,-.25)*k,Vector3(.22,.24,.24)*k,head)
	b.part(null,"box",Vector3(0,.4,-.4)*k,Vector3(.09,.04,.14)*k,"e8a23c")
func drake(b):waterfowl(b,1.,"cfc9b8","2f6a4e","8a7a66")
func duck(b):waterfowl(b,.95,"a88a62","8c6f4c","7d6446")
func duckling(b):waterfowl(b,.55,"e8c65a","efd06a","cfa646")

# Wings are a V. Squeezing it from above makes it flap.
func wings(b,span,deep,body,wing):
	b.part(null,"ball",Vector3.ZERO,Vector3(.16,.13,.6),body)
	for s in [-1,1]:
		b.part(null,"box",Vector3(s*span*.27,.14,0),Vector3(span*.56,.03,deep),wing,Vector3(0,s*.12,s*.5))
		b.part(null,"box",Vector3(s*span*.72,.3,.07),Vector3(span*.45,.025,deep*.66),wing,Vector3(0,s*.35,s*.18))
func bird(b):wings(b,.75,.24,"4d5a5c","5b696b")

func insect(b,wing,span):
	b.part(null,"box",Vector3(0,.0,0),Vector3(.035,.04,.26),"3f3a33")
	for s in [-1,1]:b.part(null,"box",Vector3(s*span*.5,.07,-.02),Vector3(span,.012,.19),wing,Vector3(0,0,s*.6))
func butterfly(b):insect(b,"ef9a3f",.19)
func whitefly(b):insect(b,"f7f1dc",.17)
func dragonfly(b):
	b.part(null,"box",Vector3(0,0,.1),Vector3(.04,.04,.5),"3d8a93")
	for z in [-.05,.07]:
		for s in [-1,1]:b.part(null,"box",Vector3(s*.2,.05,z),Vector3(.38,.01,.08),"cfe6e4",Vector3(0,s*z*3.,s*.3))

func leaf(b):
	b.part(null,"box",Vector3.ZERO,Vector3(.16,.015,.16),"dc8f3c",Vector3(0,PI/4,0))
	b.part(null,"box",Vector3(.1,.005,.1),Vector3(.14,.01,.02),"9b5a2c",Vector3(0,-PI/4,0))

func fish(b):
	b.part(null,"ball",Vector3.ZERO,Vector3(.17,.26,.7),"9fb4ad")
	b.part(null,"ball",Vector3(0,-.04,-.02),Vector3(.15,.2,.6),"e6e8dc")
	b.part(null,"cone",Vector3(0,0,.4),Vector3(.05,.3,.3),"7f948d",Vector3(-PI/2,0,0))

func sheep(b):
	for q in [[0,.62,0,.72],[0,.68,.28,.6],[0,.66,-.24,.58],[.12,.78,.05,.5],[-.12,.78,-.05,.5]]:
		b.part(null,"ball",Vector3(q[0],q[1],q[2]),Vector3(1.,.86,1.05)*q[3],"f1ead9")
	b.part(null,"ball",Vector3(0,.72,-.58),Vector3(.27,.32,.38),"5a4a40")
	b.part(null,"ball",Vector3(0,.86,-.48),Vector3(.32,.2,.28),"f1ead9")
	for s in [-1,1]:
		b.part(null,"ball",Vector3(s*.18,.78,-.5),Vector3(.2,.09,.1),"5a4a40",Vector3(0,0,-s*.4))
		for z in [-.24,.26]:b.part(null,"post",Vector3(s*.17,.18,z),Vector3(.1,.38,.1),"5a4a40")
func goat(b):
	b.part(null,"ball",Vector3(0,.68,.05),Vector3(.5,.52,.95),"d9d2c2")
	b.part(null,"ball",Vector3(0,.95,-.45),Vector3(.26,.3,.42),"d9d2c2")
	b.part(null,"cone",Vector3(0,.72,-.58),Vector3(.12,.26,.12),"f3efe2",Vector3(PI,0,0))
	for s in [-1,1]:
		b.part(null,"cone",Vector3(s*.08,1.22,-.34),Vector3(.08,.4,.08),"6f665a",Vector3(.6,0,0))
		for z in [-.24,.32]:b.part(null,"post",Vector3(s*.15,.24,z),Vector3(.1,.5,.1),"a79c88")

# The water wheel at Bram's mill.
func millwheel(b):
	b.part(null,"post",Vector3.ZERO,Vector3(.4,1.2,.4),"4c352a",Vector3(PI/2,0,0))
	for j in 12:
		var a=TAU*j/12.
		var way=Vector3(cos(a),sin(a),0)
		for z in [-.34,.34]:
			b.part(null,"box",way*.72+Vector3(0,0,z),Vector3(1.42,.1,.09),"7a563a",Vector3(0,0,a))
			b.part(null,"box",way.rotated(Vector3.BACK,TAU/24.)*1.33+Vector3(0,0,z),Vector3(.13,.76,.08),"94683f",Vector3(0,0,a+TAU/24.))
		b.part(null,"box",way*1.3,Vector3(.36,.07,.78),"a5774c",Vector3(0,0,a))
