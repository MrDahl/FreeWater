extends Node3D
# What stands on the stage in each scene, built from the same houses, people, trees and boats as the game.
# Every scene is a function with its own name. shots: where the camera stands, what it looks at, and its angle.
# A scene that is shown twice in a row uses the next shot, so the camera moves on.
const Scenery=preload("res://scenery.gd")
const Lakeside=preload("res://lakeside.gd")
const Greenery=preload("res://greenery.gd")
const Builder=preload("res://people_boats.gd")
const Angler=preload("res://angler.gd")
const Finn=preload("res://finn.gd")
const Boss=preload("res://boss.gd")
const Weld=preload("res://weld.gd")
const Fish=preload("res://fish.gd")
const Style=preload("res://ui_style.gd")
const OLD=["e7aa78","c9cac4","59677a","beard"] # Before he found the yellow coat
const GIRL=["f0c3a0","8a4a2e","5f93a8","braids"]
var stage
var data
var kit=Scenery.new()
var plants=Greenery.new()
var env=Environment.new()
var sun=DirectionalLight3D.new()
var shots=[]
var acts=[] # Things that move: each gets the time
var dice=RandomNumberGenerator.new()
static var puff_art

func _init():
	add_child(kit)
	add_child(sun)
	kit.root=kit

func shot(n):
	return shots[n%shots.size()]

func play(time,_dt):
	for act in acts:act.call(time)

func build(name):
	dice.seed=name.hash()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("10191c")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	var world=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	sun.shadow_enabled=true
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=46.
	sun.shadow_bias=.06
	sun.shadow_normal_bias=1.6
	sun.shadow_opacity=.72
	light("f1f6f4",.8,"fff0d4",1.2,Vector3(-.8,.6,0))
	call(name)
	Weld.join(kit)
	plants.grow(self)

# ---- Light and air ----

func light(around,much,tint,bright,turn):
	env.ambient_light_color=Color(around)
	# The shapes are painted in light colours, so daylight is kept low enough to see them.
	env.ambient_light_energy=much*(.72 if bright>.6 else 1.)
	sun.light_color=Color(tint)
	sun.light_energy=bright*(.66 if bright>.6 else 1.)
	sun.rotation=turn

func haze(color,from,to,much=1.):
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_light_color=Color(color)
	env.fog_depth_begin=from
	env.fog_depth_end=to
	env.fog_density=much*.72
	env.fog_sun_scatter=0.

func sky(top,low,horizon,options={}):
	var o=MeshInstance3D.new()
	o.mesh=QuadMesh.new()
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m=ShaderMaterial.new()
	m.shader=preload("res://stage_sky.gdshader")
	m.render_priority=-100
	m.set_shader_parameter("top",Color(top))
	m.set_shader_parameter("low",Color(low))
	m.set_shader_parameter("horizon",horizon)
	for key in options:m.set_shader_parameter(key,Color(options[key]) if key=="sun_color" else options[key])
	o.material_override=m
	o.extra_cull_margin=16000.
	add_child(o)
	# It always fills the picture, whatever the camera does.
	acts.append(func(_t):
		var cam=stage.cam
		var far=230.
		var high=cam.size/cam.near*far
		var wide=high*stage.size.x/maxf(1,stage.size.y)
		m.set_shader_parameter("wide",stage.size.x/maxf(1,stage.size.y))
		# The colours and the sun follow the real horizon, however the camera is held.
		var ahead=-cam.global_basis.z*Vector3(1,0,1)
		var line=clampf(cam.unproject_position(cam.global_position+ahead.normalized()*500.).y/maxf(1,stage.view.size.y),.06,1.3)
		m.set_shader_parameter("horizon",line)
		if options.has("sun"):m.set_shader_parameter("sun",Vector2(options.sun.x,options.sun.y/horizon*line))
		o.mesh.size=Vector2(wide,high)*1.01
		o.global_transform=Transform3D(cam.global_basis,cam.global_position-cam.global_basis.z*far+cam.global_basis.y*cam.frustum_offset.y/cam.near*far))

func water(near,far,options={}):
	var o=MeshInstance3D.new()
	o.mesh=PlaneMesh.new()
	o.mesh.size=Vector2(260,200)
	if options.has("swell"):
		o.mesh.subdivide_width=110
		o.mesh.subdivide_depth=90
	o.position.z=options.get("z",-60.)
	var m=ShaderMaterial.new()
	m.shader=preload("res://stage_water.gdshader")
	m.set_shader_parameter("near_color",Color(near))
	m.set_shader_parameter("far_color",Color(far))
	for key in options:
		if key!="z":m.set_shader_parameter(key,Color(options[key]) if key=="shine" else options[key])
	o.material_override=m
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
	return o

func lamp(p,color,bright,far,flicker=0.):
	var o=OmniLight3D.new()
	o.position=p
	o.light_color=Color(color)
	o.light_energy=bright
	o.omni_range=far
	add_child(o)
	if flicker>0:acts.append(func(t):o.light_energy=bright*(1.+flicker*(sin(t*9.)*.5+sin(t*14.3+1.)*.3+sin(t*23.)*.2)))
	return o

# A soft round spot that always faces the camera: light, smoke, mist, snow.
func spot(p,size,color,alpha,add=false,stretch=Vector2.ONE):
	if puff_art==null:
		puff_art=GradientTexture2D.new()
		puff_art.fill=GradientTexture2D.FILL_RADIAL
		puff_art.fill_from=Vector2(.5,.5)
		puff_art.fill_to=Vector2(.5,0)
		puff_art.width=64
		puff_art.height=64
		var g=Gradient.new()
		g.offsets=PackedFloat32Array([0.,.35,.7,1.])
		g.colors=PackedColorArray([Color(1,1,1,1),Color(1,1,1,.62),Color(1,1,1,.17),Color(1,1,1,0)])
		puff_art.gradient=g
	var o=MeshInstance3D.new()
	o.mesh=QuadMesh.new()
	o.mesh.size=stretch
	o.scale=Vector3.ONE*size
	o.position=p
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale=true
	m.disable_fog=add
	m.albedo_texture=puff_art
	m.albedo_color=Color(color,alpha)
	o.material_override=m
	add_child(o)
	return o

func halo(p,size,color="ffc46b",alpha=.5):
	var o=spot(p,size,color,alpha,true)
	acts.append(func(t):o.scale=Vector3.ONE*size*(1.+.04*sin(t*7.+p.x)))

func smoke(p,color="f4f1ea",alpha=.34,size=.5):
	for i in 7:
		var o=spot(p,size,color,0.)
		acts.append(func(t):
			var k=fposmod(t*.13+i/7.,1.)
			o.position=p+Vector3(k*k*1.5+.16*sin(t*.8+i*2.),k*3.6,0)
			o.scale=Vector3.ONE*size*(.5+k*2.6)
			o.material_override.albedo_color.a=alpha*smoothstep(0.,.15,k)*(1.-k))

func sparks(p,n=12):
	for i in n:
		var o=spot(p,.07,"ffb35a",1.,true)
		acts.append(func(t):
			var k=fposmod(t*(.28+.05*(i%4))+i*.37,1.)
			o.position=p+Vector3(sin(i*2.4+k*5.)*.35*(.3+k),.5+k*3.,cos(i*1.7+k*4.)*.3)
			o.material_override.albedo_color.a=(1.-k)*.95)

func snow(n,box,middle):
	for i in n:
		var a=Vector3(dice.randf(),dice.randf(),dice.randf())
		var o=spot(Vector3.ZERO,.09+.07*dice.randf(),"ffffff",.85)
		acts.append(func(t):o.position=middle+Vector3((fposmod(a.x+t*.012,1.)-.5)*box.x+.3*sin(t*.7+i),(fposmod(a.y-t*.05,1.)-.5)*box.y,(a.z-.5)*box.z))

func fireflies(n,box,middle,color="e8f08a"):
	for i in n:
		var a=Vector3(dice.randf()-.5,dice.randf()-.5,dice.randf()-.5)*box+middle
		var o=spot(a,.16,color,.8,true)
		acts.append(func(t):
			o.position=a+Vector3(sin(t*.4+i*2.),.5*sin(t*.6+i),cos(t*.33+i*3.))*.6
			o.material_override.albedo_color.a=.9*maxf(0,sin(t*1.1+i*1.9)))

func mist(list,color="eef1e6",alpha=.3):
	for i in list.size():
		var q=list[i]
		var o=spot(Vector3(q[0],q[1],q[2]),q[3],color,alpha,false,Vector2(3.6,.8))
		acts.append(func(t):o.position.x=q[0]+1.6*sin(t*.11+i*1.7))

func flock(p,n=5,color="3b4a52"):
	var group=[]
	for i in n:
		var b=Node3D.new()
		add_child(b)
		for s in [-1,1]:
			var w=MeshInstance3D.new()
			w.mesh=BoxMesh.new()
			w.mesh.size=Vector3(.62,.03,.16)
			w.position.x=.3*s
			var m=StandardMaterial3D.new()
			m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color=Color(color)
			w.material_override=m
			var arm=Node3D.new()
			arm.add_child(w)
			b.add_child(arm)
		group.append(b)
	acts.append(func(t):
		for i in n:
			var row=(i+1)/2
			group[i].position=p+Vector3(fposmod(t*.9,60.)-row*1.1,.25*sin(t*.7+i),(row if i%2 else -row)*.9)
			for k in 2:group[i].get_child(k).rotation.z=(.18+.4*sin(t*6.+i))*(1 if k else -1))

# ---- Land ----

static func grain(x,z):
	return sin(x*.9+z*.37)*.5+sin(x*.31-z*.83+1.7)*.5

# A piece of land from a height for every point, with a colour for every point.
func land(rect,step,high,tint,flat=false):
	var cols=int(rect.size.x/step)+1
	var rows=int(rect.size.y/step)+1
	var points=PackedVector3Array()
	var normals=PackedVector3Array()
	var tints=PackedColorArray()
	var order=PackedInt32Array()
	for j in rows:
		for i in cols:
			var x=rect.position.x+i*step
			var z=rect.position.y+j*step
			if i>0 and i<cols-1 and j>0 and j<rows-1:
				x+=step*.34*sin(i*12.9+j*78.2)
				z+=step*.34*sin(i*39.3+j*11.1)
			var y=high.call(x,z)
			points.append(Vector3(x,y,z))
			var e=step*.5
			normals.append(Vector3(high.call(x-e,z)-high.call(x+e,z),2*e,high.call(x,z-e)-high.call(x,z+e)).normalized())
			tints.append(tint.call(x,y,z).darkened(.13))
	for j in rows-1:
		for i in cols-1:
			var a=j*cols+i
			order.append_array([a,a+1,a+cols,a+1,a+cols+1,a+cols])
	var o=MeshInstance3D.new()
	var mesh=ArrayMesh.new()
	if flat:
		# Sharp facets, for rock and mountains
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for k in order.size()/3:
			var mid=(tints[order[k*3]]+tints[order[k*3+1]]+tints[order[k*3+2]])/3.
			for c in 3:
				st.set_color(mid)
				st.add_vertex(points[order[k*3+c]])
		st.generate_normals()
		mesh=st.commit()
	else:
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=points
		arrays[Mesh.ARRAY_NORMAL]=normals
		arrays[Mesh.ARRAY_COLOR]=tints
		arrays[Mesh.ARRAY_INDEX]=order
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	o.mesh=mesh
	o.material_override=Weld.skin(false)
	add_child(o)
	return o

# A bank that rises from the water in front of shore_z, with sand, grass and darker patches.
func bank(shore,grass="8fa955",dark="6c8c48",sand="d9c08a",rect=Rect2(-46,-46,92,64),rise=.5):
	return land(rect,.85,func(x,z):
		var d=shore.call(x,z)
		return clampf(d*.3,-1.2,rise)+maxf(0,d-4.)*.035+.12*grain(x*.8,z*.8)*clampf(d*.5,0,1),
	func(x,_y,z):
		var d=shore.call(x,z)
		var g=Color(grass).lerp(Color(dark),smoothstep(-.2,.9,grain(x*.55,z*.6)))
		return Color(sand).lerp(g,smoothstep(.7,2.4,d+.5*grain(x*2.,z*2.))))

func hills(z,high,color,wide=150.,bumps=.06,seed_=1.,foot=-1.):
	var c=Color(color)
	return land(Rect2(-wide/2,z-16,wide,22),2.6,func(x,w):
		var k=clampf(1.-absf(w-z)/15.,0,1)
		return foot+(high*(.45+.35*sin(x*bumps+seed_)+.2*sin(x*bumps*2.7+seed_*3.)))*smoothstep(0.,1.,k),
	func(x,y,w):return c.lerp(c.lightened(.16),smoothstep(-1.,high,y)).darkened(.06*grain(x*.3,w*.4)))

func peaks(list,snow_from=.5):
	for q in list:
		var high=q[2]
		var wide=q[3]
		land(Rect2(q[0]-wide,q[1]-wide,wide*2,wide*2),wide/6.5,func(x,z):
			var d=Vector2(x-q[0],z-q[1]).length()/wide
			var ridge=.16*sin(atan2(z-q[1],x-q[0])*5.+q[0])*d
			return high*maxf(-.05,pow(maxf(0,1.-d+ridge),1.25))*(1.+.06*grain(x*1.3,z*1.3)),
		func(x,y,z):
			var line=snow_from+.09*grain(x*1.1,z*.9)
			return Color("f3f7fa") if y/high>line else Color("6f8296").lerp(Color("8fa1b1"),clampf(y/high*1.4,0,1)),true)

func wood(kinds,list,size=1.):
	for i in list.size():
		var q=list[i]
		plants.put(kinds[i%kinds.size()],Vector3(q[0],q[1],q[2]),size*(.85+.35*Greenery.rnd(i*3.7+q[0])),i*2.4)

func scatter(kind,n,rect,high,size=1.,where=Callable()):
	for i in n*3:
		if n<=0:return
		var x=dice.randf_range(rect.position.x,rect.end.x)
		var z=dice.randf_range(rect.position.y,rect.end.y)
		if where.is_valid() and not where.call(x,z):continue
		n-=1
		plants.put(kind,Vector3(x,high.call(x,z) if high is Callable else high,z),size*dice.randf_range(.8,1.25),dice.randf()*TAU)

# ---- People and things ----

func group(p=Vector3.ZERO,turn=Vector3.ZERO,size=1.):
	var o=Node3D.new()
	o.position=p
	o.rotation=turn
	o.scale=Vector3.ONE*size
	add_child(o)
	return o

# Builds into a node of its own, and joins it into one mesh.
func inside(node,make):
	var before=kit.root
	kit.root=node
	make.call()
	kit.root=before
	Weld.join(node)
	return node

func breathe(node,phase=0.):
	var at=node.scale
	acts.append(func(t):node.scale=at*Vector3(1.,1.+.012*sin(t*1.7+phase),1.))

func someone(face,p,turn,size=1.,more=Callable(),seated=false,reach={}):
	var o=MeshInstance3D.new()
	var b=Builder.new()
	b.batches=[[[],[],[],[]],[[],[],[],[]]]
	b.figure(null,face,0.,seated,reach)
	if more.is_valid():more.call(b)
	o.mesh=b.bake()
	b.free()
	add_child(o)
	o.position=p
	o.rotation.y=turn
	o.scale=Vector3.ONE*size
	breathe(o,p.x)
	return o

func finn(p,turn,more=Callable(),seated=false,reach={}):
	var o=MeshInstance3D.new()
	o.mesh=Finn.shape(seated,reach)
	add_child(o)
	o.position=p
	o.rotation.y=turn
	breathe(o,1.3)
	if more.is_valid():inside(o,more)
	return o

# The old man in the yellow coat. With a rod, or with his hands where they are wanted.
func man(p,turn,options={}):
	var o=Angler.new()
	o.bare=options.get("bare",false)
	add_child(o)
	o.setup(kit)
	o.set_seated(options.get("seated",false))
	if options.get("log",false):o.sit_low()
	o.pose(p,Vector3(sin(turn),0,cos(turn)),options.get("pull",0.))
	if options.has("rod"):rod(o,options.rod,options.get("line",null))
	else:hands(o,options.get("left",Vector3(-.37,o.torso.position.y-.02,.14)),options.get("right",Vector3(.37,o.torso.position.y-.02,.14)))
	breathe(o,2.1)
	return o

func hands(o,left,right):
	o.grip.hide()
	for i in 2:
		var hand=[left,right][i]
		var shoulder=o.torso.transform*Vector3(.255*(i*2-1),.442,0)
		var span=hand-shoulder
		o.arms[i].transform=Transform3D(Basis(Quaternion(Vector3.UP,span.normalized())).scaled_local(Vector3(.208,span.length(),.208)),(hand+shoulder)*.5)
		kit.root=o
		kit.part(hand,Vector3(.18,.18,.18),"e7aa78","post")
		kit.root=kit

func stick(a,b,r1,color,parent=null,r2=-1.,bright=false):
	var o=MeshInstance3D.new()
	var mesh=CylinderMesh.new()
	mesh.bottom_radius=r1
	mesh.top_radius=r1 if r2<0 else r2
	mesh.height=1.
	mesh.radial_segments=8
	o.mesh=mesh
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.roughness=.9
	if bright:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	o.material_override=m
	(parent if parent else self).add_child(o)
	var span=b-a
	o.transform=Transform3D(Basis(Quaternion(Vector3.UP,span.normalized())).scaled_local(Vector3(1,span.length(),1)),(a+b)/2)
	return o

# A rod from his hands, a line, and a float on the water at a point of the scene.
func rod(o,tip,end):
	var hand=o.grip.position
	var a=hand+Vector3(0,-.1,-.2)
	var last=a
	for i in 5:
		var t=(i+1)/5.
		var p=a.lerp(tip,t)+Vector3.UP*.22*sin(PI*t)
		stick(last,p,.045-.007*i,["5b3420","7a4a2c","b9793d","c98a4a","d9a05e"][i],o,.038-.007*i)
		last=p
	if end==null:return
	var from=o.transform*tip
	var line=stick(from,end,.011,"f7f3e6",null,-1.,true)
	line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cork=group(end)
	inside(cork,func():
		kit.part(Vector3(0,.05,0),Vector3(.2,.14,.2),"f6efe0","post")
		kit.part(Vector3(0,.15,0),Vector3(.2,.12,.2),"d45339","sand"))
	rings(end)
	acts.append(func(t):cork.position.y=end.y+.03*sin(t*2.))

func rings(p,size=1.,color="ffffff"):
	for i in 2:
		var o=MeshInstance3D.new()
		o.mesh=TorusMesh.new()
		o.mesh.outer_radius=1.
		o.mesh.inner_radius=.94
		o.mesh.ring_segments=4
		var m=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color=Color(color,.5)
		o.material_override=m
		o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(o)
		o.position=p+Vector3.UP*.03
		acts.append(func(t):
			var k=fposmod(t*.35+i*.5,1.)
			o.scale=Vector3(k,.12,k)*size*1.3+Vector3.ONE*.01
			m.albedo_color.a=.5*(1.-k))

func boat(p,turn,level,bob=.05):
	var o=group(p,Vector3(0,turn,0))
	inside(o,func():kit.boat(o,level))
	acts.append(func(t):
		o.position.y=p.y+bob*sin(t*1.4+p.x)
		o.rotation.z=bob*.6*sin(t*1.1+p.z))
	return o

# Puts somebody in a boat, so that he rocks with it.
func aboard(ship,who):
	remove_child(who)
	ship.add_child(who)

func neighbour(area,who,p,turn):
	var b=Builder.new()
	var o=group(p,Vector3(0,turn,0))
	b.build(o,preload("res://quests.gd").PEOPLE[area][who])
	b.free()
	acts.append(func(t):
		o.position.y=p.y+.05*sin(t*1.3+p.x)
		o.rotation.z=.03*sin(t*1.1+p.z))
	return o

func campfire(p,size=1.):
	var o=group(p,Vector3.ZERO,size)
	var camp=Lakeside.new()
	var hold=Node3D.new()
	hold.position=-Lakeside.FIRE
	o.add_child(hold)
	camp.land=kit
	inside(hold,camp.campfire)
	kit.root=hold
	camp.light(kit)
	kit.root=kit
	acts.append(func(t):camp.animate(t))
	lamp(p+Vector3(0,1.3,.2),"ff9a45",3.4,11.,.22)
	halo(p+Vector3(0,.9,.3),6.,"ff9440",.34)
	sparks(p+Vector3(0,.3,0))

func suitcase(p,turn=.3):
	inside(group(p,Vector3(0,turn,0)),func():
		kit.part(Vector3(0,.32,0),Vector3(.86,.58,.28),"8a4f30")
		kit.part(Vector3(0,.32,0),Vector3(.88,.07,.3),"c9a45a")
		for x in [-.27,.27]:kit.part(Vector3(x,.32,0),Vector3(.07,.6,.3),"5f341f")
		kit.part(Vector3(0,.68,0),Vector3(.3,.06,.07),"5f341f"))

func legend(id,p,turn,size,fury=0.,afloat=true,mug=false):
	var o=Boss.new()
	o.mug=mug
	add_child(o)
	o.become(id)
	o.scale=Vector3.ONE*size
	o.position=p
	o.rotation.y=turn
	o.up=1.
	o.want=1.
	o.fury=fury
	o.foam.visible=afloat
	var last=[0.]
	acts.append(func(t):
		o.animate(clampf(t-last[0],0,.1))
		last[0]=t)
	return o

func board_of(words,p,size,color="f3ecd8",turn=Vector3.ZERO,parent=null,font=Style.HEAD):
	var l=Label3D.new()
	l.text=words
	l.font=font
	l.font_size=96
	l.pixel_size=size/96.
	l.modulate=Color(color)
	l.outline_size=0
	l.shaded=true
	l.double_sided=false
	l.position=p
	l.rotation=turn
	(parent if parent else self).add_child(l)
	return l

# ---- Prologue ----

func office(night=true):
	kit.part(Vector3(0,-.1,-1),Vector3(16,.2,10),"343a4c" if night else "a98a66")
	kit.part(Vector3(0,1.02,-1.1),Vector3(4.6,.13,1.35),"8a6446")
	for x in [-2.1,2.1]:kit.part(Vector3(x,.5,-1.1),Vector3(.12,1.,1.1),"2c2f3a")

func chair(p,turn,free=false):
	var o=group(p,Vector3(0,turn,0))
	inside(o,func():
		for i in 5:kit.part(Vector3(sin(i*TAU/5)*.26,.08,cos(i*TAU/5)*.26),Vector3(.1,.08,.56),"2b303b","box",Vector3(0,i*TAU/5,0))
		kit.part(Vector3(0,.36,0),Vector3(.1,.55,.1),"59616f","post")
		kit.part(Vector3(0,.66,0),Vector3(.82,.15,.78),"4d5a70")
		kit.part(Vector3(0,1.24,-.37),Vector3(.76,.95,.13),"566480","box",Vector3(-.12,0,0))
		for s in [-1,1]:kit.part(Vector3(s*.44,.9,-.02),Vector3(.08,.07,.5),"2b303b"))
	if free:
		var note=group(Vector3(0,1.3,-.27),Vector3(-.12,0,.06))
		remove_child(note)
		o.add_child(note)
		inside(note,func():kit.part(Vector3.ZERO,Vector3(.5,.34,.02),"fbf3d8"))
		board_of("FREE",Vector3(0,0,.02),.2,"b4452e",Vector3.ZERO,note)
	return o

func monitor(p,turn,lit=true):
	var o=group(p,Vector3(0,turn,0))
	inside(o,func():
		kit.part(Vector3(0,.06,-.05),Vector3(.44,.05,.3),"2b303b")
		kit.part(Vector3(0,.26,-.08),Vector3(.1,.4,.08),"2b303b")
		kit.part(Vector3(0,.78,0),Vector3(1.34,.86,.1),"20242e"))
	if not lit:return o
	shine_box(Vector3(0,.78,.055),Vector3(1.22,.74,.02),"16303c",o)
	for i in 9:
		var wide=dice.randf_range(.16,.62)
		var x=-.52+.09*(i*7%4)
		shine_box(Vector3(x+wide/2,1.07-i*.073,.07),Vector3(wide,.026,.01),["7fe0c4","f2c56b","8fb9f0","e88f7a"][(i*5)%4],o)
	Weld.join(o)
	return o

func shine_box(p,size,color,parent=null):
	var o=MeshInstance3D.new()
	o.mesh=BoxMesh.new()
	o.mesh.size=size
	o.position=p
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=Color(color)
	o.material_override=m
	(parent if parent else self).add_child(o)
	return o

func skyline(z):
	var lit=group() # All the windows in one go
	for i in 30:
		var x=(i-15)*1.75+dice.randf_range(-.4,.4)
		var far=z-dice.randf()*14
		var high=dice.randf_range(5,15)
		var w=dice.randf_range(1.5,2.6)
		kit.part(Vector3(x,high/2-7,far),Vector3(w,high,1.6),["2a3450","323d5c","26304a"][i%3])
		for a in 4:
			for b in int(high*1.5):
				if dice.randf()<.36:shine_box(Vector3(x+(a-1.5)*w*.22,high-7.3-b*.62,far+.82),Vector3(w*.12,.28,.02),"ffd27a" if dice.randf()<.75 else "9fd0e0",lit)
	Weld.join(lit)

func city():
	light("6f7fb0",.42,"8fa6e0",.35,Vector3(-.6,2.6,0))
	sky("0f1630","3a3f68",.7,{"stars":.5,"clouds":.25,"sun":Vector2(.2,.14),"sun_color":"e8ecff","sun_size":.03,"glow":.16})
	office()
	skyline(-14.)
	# A tall window with the whole town behind it
	kit.part(Vector3(0,.35,-3.2),Vector3(16,.9,.3),"3a4056")
	kit.part(Vector3(0,5.3,-3.2),Vector3(16,1.6,.3),"3a4056")
	for x in [-5.2,-2.6,0,2.6,5.2]:kit.part(Vector3(x,2.7,-3.2),Vector3(.14,4.4,.16),"262b3b")
	for i in 3:monitor(Vector3((i-1)*1.36,1.08,-1.35+.16*absi(i-1)),-(i-1)*.34)
	kit.part(Vector3(0,1.1,-.72),Vector3(.95,.05,.3),"20242e")
	for i in 3:kit.part(Vector3(1.62+.24*i,1.19,-.75-.2*(i%2)),Vector3(.17,.22,.17),["e6dfc8","b8452f","e6dfc8"][i],"post")
	kit.part(Vector3(-1.9,1.14,-.8),Vector3(.5,.1,.36),"e9d8b0","box",Vector3(0,.3,0))
	chair(Vector3(0,0,.55),PI)
	someone(OLD,Vector3(0,.31,.5),PI,1.,Callable(),true,{-1:Vector3(-.22,.84,.6),1:Vector3(.22,.84,.6)})
	lamp(Vector3(0,2.,-.5),"7fd8cf",2.2,4.5,.03)
	lamp(Vector3(-3.5,2.6,1.5),"5068b0",.8,8.)
	halo(Vector3(0,1.9,-1.1),4.2,"5fc4c0",.2)
	shots=[[Vector3(2.5,3.,6.2),Vector3(0,1.9,-1.2),38.]]

func screen():
	light("5f7088",.34,"a9bede",.28,Vector3(-.5,.3,0))
	kit.part(Vector3(0,2,-6),Vector3(24,12,.2),"1a2130")
	kit.part(Vector3(0,.5,-.4),Vector3(9,.16,2.4),"5b4436")
	# The frame of one large screen. He looks back from inside it.
	for s in [-1,1]:
		kit.part(Vector3(s*2.05,2.15,-.7),Vector3(.16,2.7,.22),"2c3342")
		kit.part(Vector3(0,2.15+s*1.3,-.7),Vector3(4.26,.16,.22),"2c3342")
	kit.part(Vector3(0,.72,-.8),Vector3(1.3,.1,.6),"2c3342")
	kit.part(Vector3(0,.9,-.9),Vector3(.3,.4,.12),"2c3342")
	someone(OLD,Vector3(0,.05,-2.2),0.,1.62)
	kit.part(Vector3(0,2.15,-4.),Vector3(4.2,2.7,.1),"0a1018")
	var glass=shine_box(Vector3(0,2.15,-.68),Vector3(3.98,2.48,.02),"0a131c")
	glass.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.material_override.albedo_color.a=.42
	# The cursor is still blinking.
	var mark=shine_box(Vector3(-1.72,3.14,-.66),Vector3(.09,.18,.02),"8fe0cf")
	acts.append(func(t):mark.visible=fposmod(t,1.1)<.6)
	lamp(Vector3(0,2.6,.2),"9fc4dc",2.4,4.6)
	lamp(Vector3(2.6,3.2,-2.),"5d7fb0",1.3,5.)
	kit.part(Vector3(2.75,.8,-.2),Vector3(.34,.44,.34),"b8452f","post")
	kit.part(Vector3(-2.9,.64,-.1),Vector3(.8,.1,.6),"d9cfae","box",Vector3(0,.3,0))
	shots=[[Vector3(.5,2.7,5.4),Vector3(0,2.,-.8),36.]]

func boxes():
	light("efe4d2",.62,"ffdca4",.95,Vector3(-.62,-.9,0))
	kit.part(Vector3(0,-.1,0),Vector3(18,.2,12),"b08a60")
	for i in 14:kit.part(Vector3(-8.5+i*1.3,.004,0),Vector3(.03,.01,12),"94714b")
	kit.part(Vector3(0,3.,-4.1),Vector3(18,6.2,.2),"e6d9bd")
	kit.part(Vector3(0,.16,-3.96),Vector3(18,.32,.08),"f6eedb")
	# A large, clean window and its light on the floor
	shine_box(Vector3(-2.9,2.75,-3.98),Vector3(2.9,2.5,.05),"cfe6ec")
	for x in [-4.4,-2.9,-1.4]:kit.part(Vector3(x,2.75,-3.9),Vector3(.13,2.75,.16),"fbf6e8")
	for y in [1.42,2.75,4.08]:kit.part(Vector3(-2.9,y,-3.9),Vector3(3.1,.13,.16),"fbf6e8")
	var pool=shine_box(Vector3(-1.3,.012,-.9),Vector3(3.4,.01,2.9),"ffe9b4")
	pool.rotation.y=.25
	pool.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	pool.material_override.albedo_color.a=.35
	# Pale squares where pictures used to hang
	for q in [[1.2,3.1,.9,1.2],[2.7,2.9,1.2,.9],[4.6,3.2,.8,1.]]:kit.part(Vector3(q[0],q[1],-3.98),Vector3(q[2],q[3],.03),"f3ead3")
	for b in [[2.3,0,-2.5,1.5,1.1],[3.9,0,-2.3,1.3,1.3],[2.4,1.1,-2.5,1.2,.9],[5.2,0,-1.6,1.1,.9],[3.8,1.3,-2.4,.9,.7],[1.35,0,-1.4,.9,.7]]:
		var at=Vector3(b[0],b[1]+b[4]/2,b[2])
		var turn=Vector3(0,.2*sin(b[0]*3.+b[1]),0)
		kit.part(at,Vector3(b[3],b[4],b[3]*.85),"c99c62","box",turn)
		kit.part(at+Vector3.UP*(b[4]/2),Vector3(b[3]*.16,.02,b[3]*.87),"e6c892","box",turn)
		kit.part(at,Vector3(b[3]*.16,b[4]*.99,b[3]*.87),"dcb981","box",turn)
	chair(Vector3(-2.2,0,-.5),.7,true)
	someone(OLD,Vector3(.15,0,-.3),.5)
	suitcase(Vector3(1.05,0,.35),.5)
	for i in 16:
		var a=Vector3(dice.randf_range(-3.5,1),dice.randf_range(.5,3.4),dice.randf_range(-3,0))
		var o=spot(a,.05,"fff3cf",.55,true)
		acts.append(func(t):o.position=a+Vector3(.3*sin(t*.2+i),.25*sin(t*.16+i*2.),0))
	shots=[[Vector3(1.,2.7,8.),Vector3(.5,1.55,-1.4),36.]]

func road():
	light("e8ecdc",.62,"ffd79a",1.35,Vector3(-.5,1.1,0))
	sky("6fa9c4","ffe3ae",.52,{"sun":Vector2(.74,.38),"sun_color":"fff0c0","sun_size":.05,"glow":.75,"clouds":.8})
	haze("f3dcae",14,90,.8)
	var high=func(x,z):return .8*sin(x*.13+1.)+.7*sin(z*.17+x*.06)+maxf(0,-z-8)*.05
	var way=func(z):return 1.1*sin(z*.16+.4)+.2
	land(Rect2(-50,-50,100,66),.9,func(x,z):return high.call(x,z)-.14*(1.-smoothstep(1.1,1.9,absf(x-way.call(z)))),func(x,_y,z):
		var g=Color("9fb55a").lerp(Color("76974b"),smoothstep(-.2,.9,grain(x*.4,z*.5)))
		return Color("e3c68c").lerp(g,smoothstep(.95,1.7,absf(x-way.call(z))+.16*grain(x*3,z*3))))
	hills(-58,13,"7fa08c",190,.07,2.)
	hills(-74,20,"9db5ac",220,.05,5.)
	var trees=[]
	for q in [[-7,-4],[-9,-9],[-5.4,-13],[6.4,-7],[9,-3],[8,-14],[-13,-5],[13,-9],[-12,-16],[4.6,-17],[16,-15],[-17,-11],[-4.4,-20],[11,-22]]:trees.append([q[0],high.call(q[0],q[1])-.05,q[1]])
	wood(["pine","spruce","birch","green_oak"],trees,1.05)
	scatter("grass",90,Rect2(-14,-16,28,22),high,1.,func(x,z):return absf(x-way.call(z))>1.5)
	scatter("flowers",46,Rect2(-9,-9,18,14),high,1.,func(x,z):return absf(x-way.call(z))>1.5)
	# The bus drives on without him.
	var z0=-9.
	var bus=group(Vector3(way.call(z0),high.call(way.call(z0),z0)-.06,z0),Vector3(0,.25,0),1.1)
	inside(bus,func():
		kit.part(Vector3(0,.95,0),Vector3(1.5,1.25,3.),"c9523a")
		kit.part(Vector3(0,1.62,0),Vector3(1.4,.2,2.9),"fbeed0")
		for s in [-1,1]:
			for i in 3:kit.part(Vector3(s*.76,1.2,-.95+i*.9),Vector3(.03,.42,.66),"bfe0e4")
			for w in [-1,1]:kit.part(Vector3(s*.66,.32,w*.95),Vector3(.56,.2,.56),"2b2b2b","post",Vector3(0,0,PI/2))
		kit.part(Vector3(0,1.2,1.51),Vector3(1.15,.44,.03),"bfe0e4")
		for s in [-1,1]:kit.part(Vector3(s*.55,.62,1.51),Vector3(.2,.14,.04),"ffd27a"))
	acts.append(func(t):
		var z=z0-t*.5
		bus.position=Vector3(way.call(z),high.call(way.call(z),z)-.06+.02*sin(t*13.),z))
	smoke(Vector3(way.call(z0)+.6,high.call(0,z0)+.4,z0+1.6),"e6d3a6",.2,.4)
	# And the sign that he followed
	kit.part(Vector3(2.9,high.call(2.9,-.3)+.8,-.3),Vector3(.12,1.9,.12),"6d4b30")
	var sign=group(Vector3(2.9,high.call(2.9,-.3)+1.45,-.2),Vector3(0,-.2,.05))
	inside(sign,func():kit.part(Vector3.ZERO,Vector3(1.75,.46,.08),"c89a62"))
	board_of("FREEWATER",Vector3(0,0,.05),.26,"4a2f1c",Vector3.ZERO,sign)
	var x=way.call(1.2)
	man(Vector3(x,high.call(x,1.2)-.12,1.2),.25,{"right":Vector3(.4,.72,.1)})
	suitcase(Vector3(x+.52,high.call(x,1.2)-.1,1.35),.9)
	flock(Vector3(-22,9,-30))
	shots=[[Vector3(-.6,2.9,8.6),Vector3(.8,1.7,-1.),36.]]

# ---- Forest Lake ----

# The place he comes to: the hut, the trees and the lake. The water lies in front and to the right.
func lakeside(level,evening=false):
	if evening:
		light("e0dcd6",.6,"ffcf90",1.25,Vector3(-.42,.95,0))
		sky("7fb0c0","ffdca0",.5,{"sun":Vector2(.2,.4),"sun_color":"fff0c4","sun_size":.045,"glow":.7,"clouds":.8})
		water("3f7480","ffdba6",{"shine":"ffdf9a","lamp":Vector2(-30,-60),"lamp_wide":5.,"shine_amount":.7,"reach":46.})
		haze("f6dcb0",16,95,.75)
	else:
		light("eef4f0",.66,"fff0cf",1.3,Vector3(-.85,-.6,0))
		sky("5fa3c4","e6f1e4",.5,{"sun":Vector2(.86,.16),"sun_color":"fffbe2","sun_size":.03,"glow":.45,"clouds":1.})
		water("3a7f8c","bfe0dc",{"shine":"fffbe6","lamp":Vector2(20,-60),"lamp_wide":6.,"shine_amount":.35,"reach":46.})
		haze("dbeae2",20,105,.7)
	var shore=func(x,z):return -z*.9-x*.62+1.9+.7*sin(x*.5)+.5*sin(z*.7+1.)
	bank(shore)
	hills(-60,15,"86a98f",200,.06,1.)
	hills(-76,22,"a5c0b6",230,.05,4.)
	var high=func(x,z):
		var d=shore.call(x,z)
		return clampf(d*.3,-1.2,.5)+maxf(0,d-4.)*.035+.1*grain(x*.8,z*.8)
	var trees=[]
	for q in [[-8.8,-4],[-7.4,-8],[-4.6,-9.5],[-1.6,-10.5],[1.8,-11],[-11,-7],[-10.5,-1.5],[5.,-13],[-13,-4],[-3,-13.5],[-8,-13],[1.,-15],[8.6,-17],[-16,-9],[-13,-14],[4.,-18],[12,-22],[-6,-18]]:trees.append([q[0],high.call(q[0],q[1])-.05,q[1]])
	wood(["pine","green_oak","spruce","birch","pine"],trees,1.02)
	scatter("grass",70,Rect2(-11,-9,16,13),high,1.,func(x,z):return shore.call(x,z)>2.2)
	scatter("flowers",36,Rect2(-9,-6,12,10),high,1.,func(x,z):return shore.call(x,z)>2.4)
	scatter("cattail",13,Rect2(-4,-5,13,11),-.15,1.,func(x,z):return absf(shore.call(x,z)+.2)<.5 and absf(x-.6)>2.4)
	scatter("pads",8,Rect2(-2,-5,13,11),0.,1.,func(x,z):return shore.call(x,z)<-1. and shore.call(x,z)>-3.6)
	for q in [[-5.6,1.9,1.],[2.7,-4.4,.8],[6.4,-8.2,1.1]]:plants.put("rock",Vector3(q[0],high.call(q[0],q[1])-.1,q[1]),q[2],q[0])
	# It leans a little to the left, until somebody takes care of it.
	var house=group(Vector3(-3.9,high.call(-3.9,-3.6)-.1,-3.6),Vector3(0,.42,.055 if level==0 else 0.))
	inside(house,func():kit.cabin(Vector3.ZERO,level))
	return high

func hut():
	var high=lakeside(0)
	man(Vector3(-.9,high.call(-.9,-.5),-.5),2.6+.6)
	suitcase(Vector3(-.2,high.call(-.2,-.3),-.3),.6)
	flock(Vector3(-20,9,-34))
	shots=[[Vector3(3.,2.7,8.6),Vector3(-1.5,2.1,-2.4),36.],[Vector3(.6,2.1,5.8),Vector3(-2.2,1.5,-3.),35.]]

func planks(from,to,wide,posts=true):
	var n=int(from.distance_to(to)/.44)
	var way=(to-from).normalized()
	var turn=atan2(way.x,way.z)
	var side=Vector3(way.z,0,-way.x)
	for i in n:
		var p=from.lerp(to,(i+.5)/n)
		kit.part(p,Vector3(wide,.13,.4),["977050","aa835b","b39065"][i%3],"box",Vector3(0,turn,0))
		if posts and i%4==1:
			for s in [-1,1]:
				kit.part(p+side*s*wide*.47+Vector3.DOWN*.35,Vector3(.2,1.5,.2),"70492e","post")
				kit.part(p+side*s*wide*.47+Vector3.UP*.43,Vector3(.24,.12,.24),"d4b68a","post")

func pier():
	light("e6dcd4",.58,"ffc98a",1.35,Vector3(-.36,2.4,0))
	sky("6f9fb8","ffd6a0",.47,{"sun":Vector2(.3,.38),"sun_color":"fff2cc","sun_size":.055,"glow":.85,"clouds":.9})
	water("3c6c7a","ffd3a0",{"shine":"ffe2a4","lamp":Vector2(-15,-60),"lamp_wide":5.,"shine_amount":.9,"reach":48.})
	haze("ffdcb0",14,80,.8)
	hills(-44,8,"6f9488",170,.08,2.)
	hills(-62,16,"9db3ac",210,.05,6.)
	var far=[]
	for i in 26:far.append([-34+i*2.7,.4,-33-3*sin(i*1.9)])
	land(Rect2(-60,-42,120,13),1.6,func(x,z):return clampf((-z-31+sin(x*.3))*.4,-1,1.2),func(_x,_y,_z):return Color("7f9c62"))
	wood(["pine","spruce","green_oak"],far,1.1)
	planks(Vector3(7.5,.72,1.2),Vector3(-.3,.72,-1.2),2.1)
	man(Vector3(.1,.78,-1.05),-1.95,{"seated":true,"rod":Vector3(0,1.75,2.5),"line":Vector3(-4.6,0,-3.2)})
	kit.part(Vector3(1.7,.95,-.2),Vector3(.5,.32,.34),"436a64","box",Vector3(0,.3,0))
	kit.part(Vector3(1.35,.87,-1.05),Vector3(.44,.17,.28),"e0a65e","box",Vector3(0,.5,0))
	scatter("cattail",9,Rect2(3,-4.6,5,2),-.1)
	scatter("pads",7,Rect2(-7,-8,14,5),0.)
	mist([[-6,.4,-16,5.],[7,.5,-20,6.],[0,.4,-25,7.],[-14,.5,-22,6.]],"fff0d8",.34)
	flock(Vector3(-16,7,-28))
	shots=[[Vector3(2.6,2.5,6.6),Vector3(-1.,1.9,-1.6),37.]]

# Two old men in front of the hut. It has been repaired by the time of the last chapters.
func talk_by_hut(more=Callable(),reach={}):
	var high=lakeside(1)
	man(Vector3(-.65,high.call(-.65,.3),.3),.85)
	finn(Vector3(1.05,high.call(1.05,.15)+.02,.15),-.55,more,false,reach)
	smoke(Vector3(-2.75,3.9,-4.5))
	kit.part(Vector3(-1.9,high.call(-1.9,-.9)+.45,-.9),Vector3(.68,.9,.68),"80603f","post")
	for y in [.2,.7]:kit.part(Vector3(-1.9,high.call(-1.9,-.9)+y,-.9),Vector3(.73,.07,.73),"35494a","post")
	shots=[[Vector3(1.6,2.1,6.4),Vector3(-.1,1.7,-.4),33.],[Vector3(2.9,1.8,4.4),Vector3(.4,1.72,-.1),34.]]

func visit():talk_by_hut()

func rake():
	# The other rod: short, dark, and with a hook like a bent question
	var held=func():
		kit.part(Vector3(-.46,.8,.3),Vector3(.085,1.6,.085),"3a4a50","post")
		kit.part(Vector3(-.46,.42,.3),Vector3(.13,.42,.13),"6d4b30","post")
		for i in 7:
			var a=PI+i*PI/6.
			kit.part(Vector3(-.46+.2+.2*cos(a),1.6-.2*sin(a),.3),Vector3(.08,.13,.08),"9fb0b4","post",Vector3(0,0,a))
	talk_by_hut(held,{-1:Vector3(-.46,.82,.3)})
	shots=[[Vector3(2.,1.9,5.),Vector3(.25,1.7,0),34.],[Vector3(2.1,1.8,3.9),Vector3(.6,1.75,.1),35.]]

func letter():
	var held=func():
		kit.part(Vector3(-.12,.92,.5),Vector3(.52,.4,.02),"fffaf0","box",Vector3(-.55,0,.04))
		kit.part(Vector3(-.12,.94,.512),Vector3(.36,.022,.02),"8a7c64","box",Vector3(-.55,0,.04))
		kit.part(Vector3(-.16,1.01,.475),Vector3(.26,.022,.02),"8a7c64","box",Vector3(-.55,0,.04))
		kit.part(Vector3(.04,.82,.57),Vector3(.1,.1,.02),"b8352f","box",Vector3(-.55,0,.5))
	talk_by_hut(held,{-1:Vector3(-.38,.84,.51)})
	# The open envelope, and what was in it
	var at=Vector3(-1.9,1.44,-.9)
	kit.part(at+Vector3(0,-.0,0),Vector3(.6,.03,.6),"80603f","post")
	kit.part(at+Vector3(-.05,.04,.02),Vector3(.5,.03,.32),"efe0bb","box",Vector3(0,.4,0))
	for i in 6:kit.part(at+Vector3(.16+.05*(i%2),.05+.035*i,-.1),Vector3(.15,.03,.15),"f2b844","post")
	shots=[[Vector3(1.9,1.9,4.9),Vector3(.1,1.68,-.1),34.],[Vector3(.6,1.95,3.6),Vector3(.6,1.65,.1),33.]]

func first_boat():
	var high=lakeside(0)
	planks(Vector3(-.6,.62,-1.),Vector3(4.2,.62,1.8),1.5)
	var ship=boat(Vector3(4.9,0,-.4),-.9,0)
	stick(Vector3(3.9,1.05,1.),Vector3(4.6,.85,.4),.025,"d9c79a")
	finn(Vector3(1.9,.7,.55),1.05)
	man(Vector3(.5,.7,-.25),1.1)
	ship.scale=Vector3.ONE*1.05
	high.call(0,0)
	shots=[[Vector3(4.2,2.9,8.2),Vector3(2.6,1.15,-.2),34.]]

# ---- The other waters ----

func brook():
	stream(false)
	man(Vector3(2.3,.52,.6),-1.35,{"rod":Vector3(0,2.5,2.1),"line":Vector3(-2.2,.02,.2)})
	shots=[[Vector3(2.2,2.5,8.),Vector3(.1,1.9,-1.),37.],[Vector3(5.2,2.1,4.4),Vector3(.9,1.6,-.4),35.]]

func stream(quiet):
	light("f2e6cc",.64,"ffd184",1.4,Vector3(-.62,.85,0))
	sky("8fbccb","ffe9ba",.5,{"sun":Vector2(.25,.24),"sun_color":"fff5d0","sun_size":.035,"glow":.7,"clouds":.7})
	haze("f8dfa6",12,62,.8)
	var mid=func(z):return 1.5*sin(z*.17)-.55*sin(z*.4)-1.
	var wide=func(z):return 2.3+.5*sin(z*.5)-clampf(-z*.02,0,.8)
	water("3f8d86","cfe6cf",{"shine":"fff4c8","lamp":Vector2(-6,-50),"lamp_wide":4.,"shine_amount":.6,"reach":34.})
	var far=func(x,z):return absf(x-mid.call(z))-wide.call(z)
	var high=func(x,z):
		var d=far.call(x,z)
		return clampf(d*.5,-1,.52)+maxf(0,d-1.5)*.1+.1*grain(x,z)*clampf(d,0,1)
	land(Rect2(-34,-46,68,60),.8,high,func(x,_y,z):
		var d=far.call(x,z)
		return Color("d6b97e").lerp(Color("c2a64c").lerp(Color("94953f"),smoothstep(-.3,.9,grain(x*.5,z*.6))),smoothstep(.25,1.1,d+.3*grain(x*2,z*2))))
	hills(-48,10,"b99f62",170,.07,3.)
	hills(-62,17,"c7b88c",200,.05,1.)
	var trees=[]
	for q in [[-6,-2.4],[-8,-6],[-5.4,-9],[6.8,-4.6],[7.6,-8],[5.,-12],[-9.5,-11],[9.6,-4.4],[-11,-3],[11,-11],[-5,-15],[6.4,-17],[-9,-18],[13,-17],[-14,-13]]:trees.append([q[0],high.call(q[0],q[1])-.05,q[1]])
	wood(["alder","maple","alder","oak","birch"],trees,1.05)
	scatter("dry_grass",80,Rect2(-9,-12,18,16),high,1.,func(x,z):return far.call(x,z)>.5)
	scatter("leaves",30,Rect2(-8,-9,17,13),func(x,z):return high.call(x,z)+.02,1.,func(x,z):return far.call(x,z)>.7)
	scatter("fern",14,Rect2(-8,-9,17,13),high,1.,func(x,z):return far.call(x,z)>.9)
	for q in [[-2.6,-1.6,.55],[.4,-4.2,.7],[-1.8,-7.6,.6],[-3.6,1.4,.7]]:plants.put("rock",Vector3(q[0],-.16,q[1]),q[2],q[0]*3)
	# Leaves let go, one at a time.
	for i in 9:
		var a=Vector3(dice.randf_range(-6,6),0,dice.randf_range(-7,1))
		var o=group()
		var tint=["cf7a38","e0a445","b5532f"][i%3]
		inside(o,func():kit.part(Vector3.ZERO,Vector3(.17,.015,.12),tint))
		acts.append(func(t):
			var k=fposmod(t*.09+i*.13,1.)
			o.position=a+Vector3(sin(t*1.3+i)*.5+k*1.2,5.-k*5.2,0)
			o.rotation=Vector3(t*1.7+i,t+i,sin(t*2.)))
	if quiet:rings(Vector3(-1.4,0,-.4),1.4)

func girl():
	stream(true)
	someone(GIRL,Vector3(1.55,.42,-.35),-.15,.92,func(b):
		# Her shoes, hanging from her hand by the laces
		b.part(null,"post",Vector3(.42,.31,.14),Vector3(.03,.16,.03),"f3e6cf")
		for s in [-1,1]:b.part(null,"box",Vector3(.42+s*.07,.21,.15),Vector3(.11,.1,.24),"b8352f"))
	man(Vector3(3.1,.58,.3),-1.05)
	shots=[[Vector3(1.6,2.,5.9),Vector3(1.75,1.65,-.4),36.]]

func mountain():
	light("dfeaf5",.66,"fff2dc",1.3,Vector3(-.6,.85,0))
	sky("4f8fc4","e9f3f8",.5,{"sun":Vector2(.2,.13),"sun_color":"fffdf0","sun_size":.028,"glow":.45,"clouds":.7})
	water("2f74a0","cfe3ee",{"shine":"ffffff","lamp":Vector2(-14,-60),"lamp_wide":6.,"shine_amount":.45,"reach":44.})
	haze("dfeaf2",26,130,.72)
	peaks([[-27,-50,27,24],[4,-62,38,31],[34,-52,29,25],[-54,-62,31,27],[60,-62,30,27]],.42)
	land(Rect2(-70,-46,140,18),1.5,func(x,z):return clampf((-z-31.5+1.6*sin(x*.25))*.4,-1,1.8),func(x,_y,z):return Color("eaf1f5").lerp(Color("bccbd4"),smoothstep(0,1,grain(x*.4,z*.5))))
	var trees=[]
	for i in 34:trees.append([-46+i*2.8,.5,-35-2.4*sin(i*2.1)])
	wood(["fir","fir","spruce"],trees,1.15)
	var ship=boat(Vector3(0,0,-1.),1.9,1)
	var who=man(Vector3(0,.84,-.25),1.25,{"rod":Vector3(.3,2.1,2.3)})
	aboard(ship,who)
	who.pose(Vector3(0,.78,-.3),Vector3(.2,0,1),0.)
	# Something large turns over in its sleep.
	for q in [[2.6,-.0,1.6,1.],[-3.4,0,.4,.55],[-2.3,0,1.5,.4],[4.9,0,-2.3,.45]]:shade_fish(q)
	snow(54,Vector3(20,10,14),Vector3(0,4,-3))
	shots=[[Vector3(-.8,3.6,8.),Vector3(.3,2.4,-3.),38.],[Vector3(5.6,1.5,6.4),Vector3(0,2.7,-3.),40.]]

func shade_fish(q):
	var o=MeshInstance3D.new()
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line=[[-.5,0],[-.4,.08],[-.2,.15],[.05,.15],[.25,.08],[.4,.03],[.56,.15]]
	for i in line.size()-1:
		for v in [[line[i][0],-line[i][1]],[line[i+1][0],-line[i+1][1]],[line[i][0],line[i][1]],[line[i][0],line[i][1]],[line[i+1][0],-line[i+1][1]],[line[i+1][0],line[i+1][1]]]:st.add_vertex(Vector3(v[0],0,v[1]))
	o.mesh=st.commit()
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.albedo_color=Color(.04,.16,.26,.5)
	o.material_override=m
	add_child(o)
	o.scale=Vector3.ONE*q[3]*3.2
	acts.append(func(t):
		o.position=Vector3(q[0]+.7*sin(t*.16+q[2]),.02,q[2])
		o.rotation.y=.25+.25*sin(t*.3+q[0]))

func marsh():
	light("c6d2bc",.62,"f1e6b4",.75,Vector3(-.7,.8,0))
	sky("7c9486","dbe0bf",.56,{"sun":Vector2(.68,.24),"sun_color":"fbf6d6","sun_size":.035,"glow":.5,"clouds":.5})
	water("46634f","c9d2b2",{"shine":"ffe9a8","lamp":Vector2(1.2,-4.),"lamp_wide":2.6,"shine_amount":.55,"reach":30.})
	haze("cfd8bd",7,40,.95)
	for q in [[-7.5,-5,4.],[7.6,-6.6,4.2],[-3.4,-14,4.6],[12,-14,5.],[-14,-13,5.],[4.,-21,6.]]:
		land(Rect2(q[0]-q[2],q[1]-q[2],q[2]*2,q[2]*2),.6,func(x,z):return .45-Vector2(x-q[0],z-q[1]).length()/q[2]*.95+.1*grain(x*2,z*2),func(x,_y,z):return Color("7c8a4f").lerp(Color("5f7343"),smoothstep(-.3,.8,grain(x,z))))
	wood(["willow"],[[-7.6,.3,-5.2],[7.9,.3,-7.],[-3.6,.3,-14.4],[12,.3,-14],[-13.6,.3,-13],[4,.3,-21]],1.25)
	scatter("cattail",26,Rect2(-11,-10,22,11),-.1,1.05,func(x,z):return absf(x)>3.2)
	scatter("lily",7,Rect2(-6,-4,12,6),0.,1.1,func(x,_z):return absf(x)>1.9)
	scatter("pads",16,Rect2(-9,-9,18,11),0.,1.2,func(x,_z):return absf(x)>1.9)
	var ship=boat(Vector3(.2,0,-1.3),.75,1)
	aboard(ship,man(Vector3(0,.78,-.1),0.,{}))
	ship.get_child(ship.get_child_count()-1).rotation.y=.2
	# The lantern in the bow
	var pole=group(Vector3(0,.7,1.15))
	remove_child(pole)
	ship.add_child(pole)
	inside(pole,func():
		kit.part(Vector3(0,.75,0),Vector3(.08,1.6,.08),"5a3c28","post")
		kit.part(Vector3(0,1.5,.2),Vector3(.07,.07,.5),"5a3c28")
		for y in [1.02,1.4]:kit.part(Vector3(0,y,.4),Vector3(.3,.07,.3),"35494a","rock"))
	shine_box(Vector3(0,1.2,.4),Vector3(.2,.3,.2),"ffe39a",pole)
	lamp(Vector3(1.2,2.1,-.2),"ffc46b",2.4,7.,.08)
	halo(Vector3(1.25,1.95,-.15),3.4,"ffc46b",.5)
	mist([[-5,.5,-7,4.],[5,.6,-9,5.],[0,.4,-12,6.],[-9,.5,-3,3.4],[8,.4,-2,3.2],[2,.25,1.6,2.6]],"e9eedb",.36)
	fireflies(16,Vector3(16,3,10),Vector3(0,1.8,-4))
	shots=[[Vector3(2.,2.6,7.4),Vector3(.3,1.5,-1.8),35.],[Vector3(-3.2,2.1,5.8),Vector3(.5,1.5,-1.8),35.]]

func bench():
	light("b79c86",.42,"ffd9a0",.5,Vector3(-1.,.5,0))
	kit.part(Vector3(0,2.5,-1.7),Vector3(14,6,.2),"7a5a41")
	for i in 11:kit.part(Vector3(0,.2+i*.48,-1.59),Vector3(14,.03,.02),"5f4431")
	kit.part(Vector3(0,.95,-.5),Vector3(9,.18,2.1),"a87c50")
	for i in 5:kit.part(Vector3(0,1.045,-1.4+i*.42),Vector3(9,.006,.025),"86603c")
	kit.part(Vector3(0,.4,.5),Vector3(9,.95,.12),"5f4230")
	# Tools on the wall
	for i in 4:
		var x=-3.5+i*.52
		kit.part(Vector3(x,2.9,-1.55),Vector3(.09,.8,.07),"9a6a42")
		kit.part(Vector3(x,3.36,-1.55),[Vector3(.42,.17,.14),Vector3(.2,.34,.06),Vector3(.3,.12,.1),Vector3(.16,.42,.05)][i],"8c9ba0")
	kit.part(Vector3(3.1,3.,-1.45),Vector3(2.4,.09,.42),"8f6845")
	for i in 5:kit.part(Vector3(2.2+i*.44,3.25,-1.42),Vector3(.3,.42,.3),["6f9a52","b8452f","d9a34a","4f8a9a","c98a5a"][i],"post")
	# The machine: a screen with a green ring, built into half a radio
	var box=group(Vector3(0,1.04,-.75))
	inside(box,func():
		kit.part(Vector3(0,.55,0),Vector3(1.7,1.1,.7),"5d7480")
		kit.part(Vector3(0,1.12,0),Vector3(1.78,.07,.78),"c9a45a")
		kit.part(Vector3(-.3,.6,.35),Vector3(.96,.84,.06),"2c3a40")
		for i in 3:kit.part(Vector3(.56,.84-.27*i,.38),Vector3(.18,.07,.18),["f2b844","e6dfc8","d3603f"][i],"post",Vector3(PI/2,0,0))
		kit.part(Vector3(.62,1.6,-.1),Vector3(.035,1.,.035),"c9cfd0","post",Vector3(0,0,-.25))
		kit.part(Vector3(.745,2.08,-.1),Vector3(.11,.11,.11),"d3603f","post"))
	shine_box(Vector3(-.3,1.64,-.365),Vector3(.84,.72,.02),"10382f")
	for i in 3:
		var o=MeshInstance3D.new()
		o.mesh=TorusMesh.new()
		o.mesh.outer_radius=1.
		o.mesh.inner_radius=.9
		o.mesh.ring_segments=4
		var m=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color=Color("7ff0b0")
		o.material_override=m
		o.rotation.x=PI/2
		o.position=Vector3(-.3,1.64,-.345)
		add_child(o)
		acts.append(func(t):
			var k=fposmod(t*.45+i/3.,1.)
			o.scale=Vector3(k,.1,k)*.33+Vector3.ONE*.01
			m.albedo_color.a=1.-k)
	halo(Vector3(-.3,1.64,-.2),1.5,"6ff0b0",.28)
	# What came up from the bottom
	var tyre=MeshInstance3D.new()
	tyre.mesh=TorusMesh.new()
	tyre.mesh.outer_radius=.62
	tyre.mesh.inner_radius=.32
	var rubber=StandardMaterial3D.new()
	rubber.albedo_color=Color("2f3336")
	tyre.material_override=rubber
	tyre.position=Vector3(-2.15,1.56,-1.1)
	tyre.rotation=Vector3(PI/2-.22,0,0)
	add_child(tyre)
	boot(Vector3(-1.55,1.04,-.1),.5)
	for i in 3:
		kit.part(Vector3(1.55+.33*i,1.24,-.55-.25*(i%2)),Vector3(.28,.4,.28),["c9cfd0","b8452f","c9cfd0"][i],"post")
		kit.part(Vector3(1.55+.33*i,1.25,-.55-.25*(i%2)),Vector3(.285,.18,.285),["d3603f","f2d9a0","4f8a9a"][i],"post")
	kit.part(Vector3(2.75,1.3,-.9),Vector3(.72,.5,.44),"3a4248")
	for s in [-1,1]:kit.part(Vector3(2.75+s*.2,1.59,-.9),Vector3(.1,.1,.1),["d3603f","c9cfd0"][int(s>0)],"post")
	kit.part(Vector3(.95,1.07,.1),Vector3(.62,.04,.44),"3d8a5c","box",Vector3(0,.4,0))
	for i in 5:kit.part(Vector3(.78+.09*i,1.11,.04+.06*(i%2)),Vector3(.07,.05,.09),"24302c" if i%2 else "f2b844","box",Vector3(0,.4,0))
	# The snail that came with it
	kit.part(Vector3(-.75,1.1,.18),Vector3(.3,.08,.12),"d9b98a","post",Vector3(0,.2,0))
	kit.part(Vector3(-.78,1.2,.18),Vector3(.1,.2,.2),"a8603a","post",Vector3(0,0,PI/2))
	# The lamp above it all
	stick(Vector3(0,6,-.4),Vector3(0,3.75,-.4),.02,"2b2420")
	kit.part(Vector3(0,3.62,-.4),Vector3(1.1,.34,1.1),"2f7a72","cone")
	shine_box(Vector3(0,3.44,-.4),Vector3(.26,.12,.26),"fff0bd")
	lamp(Vector3(0,3.1,-.1),"ffd6a0",1.7,6.5,.03)
	halo(Vector3(0,3.35,-.3),2.6,"ffcf87",.5)
	shots=[[Vector3(.7,2.7,4.9),Vector3(.1,1.85,-.8),36.],[Vector3(.1,2.2,2.9),Vector3(-.1,1.7,-.8),35.]]

func boot(p,turn,size=1.):
	inside(group(p,Vector3(0,turn,0),size),func():
		kit.part(Vector3(0,.34,-.1),Vector3(.3,.62,.3),"7a4f33","post")
		kit.part(Vector3(0,.13,.1),Vector3(.3,.2,.58),"7a4f33")
		kit.part(Vector3(0,.03,.1),Vector3(.33,.06,.62),"3d2a1e")
		kit.part(Vector3(0,.63,-.1),Vector3(.34,.08,.34),"96683f","post"))

func fire():
	night_camp()
	shots=[[Vector3(.3,2.6,8.4),Vector3(0,1.35,-.6),35.],[Vector3(2.9,1.9,5.6),Vector3(-.2,1.2,-.4),33.]]

func night_camp(guest=false):
	light("5c74a8",.5,"a9c0f0",.5,Vector3(-.75,2.5,0))
	sky("0c1533","39497c" if not guest else "35486a",.52,{"stars":1.1,"clouds":.35,"sun":Vector2(.82,.15),"sun_color":"fdf3d2","sun_size":.042,"glow":.3,"crescent":1.})
	water("152c44","3f5580",{"shine":"ffab5c","lamp":Vector2(.4,-3.),"lamp_wide":2.2,"shine_amount":.75,"reach":46.})
	haze("2c3a66",16,90,.7)
	var shore=func(_x,z):return (z+5.4)*.8+.6*sin(_x*.6)
	bank(shore,"54704a","3f5a40","8a7a5c",Rect2(-34,-9,68,22))
	hills(-46,9,"1f3148",180,.07,2.)
	hills(-60,16,"2b3d5e",210,.05,5.)
	var trees=[]
	for q in [[-9.6,-3],[-11.4,-.6],[-8.4,-4.3],[9.2,-3],[11,-1.2],[12.6,-3.4],[-13,-3.8],[14.4,.4],[-14.6,1.]]:trees.append([q[0],.55,q[1]])
	wood(["spruce","pine"],trees,1.05)
	var far=[]
	for i in 22:far.append([-32+i*3.1,.2,-33-2*sin(i*1.7)])
	land(Rect2(-50,-42,100,12),1.8,func(x,z):return clampf((-z-31.5+sin(x*.3))*.4,-1,1),func(_x,_y,_z):return Color("2c4438"))
	wood(["spruce","pine"],far,1.1)
	scatter("grass",40,Rect2(-9,-3.5,18,8),.5)
	var house=group(Vector3(-5.9,.45,-2.5),Vector3(0,.55,0))
	inside(house,func():kit.cabin(Vector3.ZERO,1))
	lamp(Vector3(-4.6,1.7,-.4),"ffb860",1.1,4.5)
	smoke(Vector3(-5.3,3.9,-3.3),"8f9bc0",.3)
	campfire(Vector3(0,.5,-.2))
	# The logs are .43 thick and lie 1.29 from the fire. They sit on top, with their heels on the ground.
	man(Vector3(-1.29,.9,-.12),1.4,{"seated":true,"log":true,"left":Vector3(-.2,.42,.42),"right":Vector3(.22,.42,.42)})
	finn(Vector3(1.29,.5,-.14),-1.38,Callable(),true)
	kit.part(Vector3(-.95,.66,.95),Vector3(.2,.24,.2),"e6dfc8","post")
	fireflies(9,Vector3(16,2.4,6),Vector3(0,1.7,-1.5),"d8f090")

# ---- Freewater ----

func town(names=5,last=false):
	light("eee2d2",.66,"ffd9a2",1.3,Vector3(-.66,-.75,0))
	sky("77b0c8","ffe6bd",.5,{"sun":Vector2(.84,.24),"sun_color":"fff3cf","sun_size":.035,"glow":.6,"clouds":1.})
	water("3a7c8a","cfe4da",{"shine":"fff0c4","lamp":Vector2(20,-50),"lamp_wide":5.,"shine_amount":.45,"reach":40.})
	haze("f4e2c2",20,90,.7)
	hills(-44,12,"8fae8e",190,.07,3.)
	land(Rect2(-30,-26,60,22),1.5,func(x,z):return .7+clampf((-z-10)*.14,0,2.)+.1*grain(x,z),func(x,_y,z):return Color("a3b266").lerp(Color("8a9f57"),smoothstep(-.2,.8,grain(x*.6,z*.6))))
	# The quay
	kit.part(Vector3(0,.2,-4.6),Vector3(60,1.1,5.),"9c8d76")
	for i in 40:kit.part(Vector3(-20+i*1.02,.76,-2.35),Vector3(.96,.12,.5),["977050","aa835b"][i%2])
	for i in 11:kit.part(Vector3(-15+i*3.,.55,-2.05),Vector3(.24,1.5,.24),"6d4b30","post")
	for i in 9:
		var x=-15.5+i*3.5
		if i in [5]:continue
		gabled(Vector3(x,.75,-7.8-.5*(i%2)),["c9523a","f0e2c0","5f86a8","e0a84a","8aa56a","d9765a","efe0c4","6f9a9a","c98a5a"][i],2.6+.35*(i%3),["6a4a3c","4f5f68","7a5040"][i%3])
	for x in [-7.4,-5.2,9.4]:
		kit.part(Vector3(x,1.9,-3.),Vector3(.1,2.4,.1),"35494a","post")
		kit.part(Vector3(x,3.15,-3.),Vector3(.3,.12,.3),"35494a","post")
		shine_box(Vector3(x,2.98,-3.),Vector3(.2,.24,.2),"ffe7a6")
	wood(["birch","green_oak","birch"],[[-12.5,.9,-11.6],[2.2,1.,-10.6],[13,.9,-11],[-3.,1.2,-13.5],[7.5,1.3,-14]],.95)
	neighbour(0,0,Vector3(-4.6,0,-.2),1.25)
	boat(Vector3(-8.6,0,-.7),1.7,1)
	# The board with the names
	var b=group(Vector3(3.55,.8,-3.1),Vector3(0,-.16,0))
	inside(b,func():
		for s in [-1,1]:kit.part(Vector3(s*1.42,1.5,0),Vector3(.17,3.,.17),"4a2f1e")
		kit.part(Vector3(0,1.9,0),Vector3(2.9,2.1,.12),"6d4a30")
		kit.part(Vector3(0,1.9,.05),Vector3(2.62,1.84,.06),"33261c")
		for s in [-1,1]:kit.part(Vector3(s*.82,3.16,0),Vector3(1.86,.13,.62),"8a4a34","box",Vector3(0,0,-s*.3)))
	board_of("LEGENDS OF FREEWATER",Vector3(0,2.6,.09),.2,"f2c56b",Vector3.ZERO,b)
	var who=["E. Strand   1871","The Holm sisters   1889","Old Aksel   1904","P. Brandt   1921","Nobody knows   1938"]
	for i in names:board_of(who[i],Vector3(0,2.31-i*.24,.09),.16,"f0e6cc",Vector3.ZERO,b,Style.HEAVY)
	if last:board_of("the one in the yellow coat",Vector3(0,1.1,.09),.12,"ffd772",Vector3.ZERO,b,Style.HEAVY)
	else:inside(b,func():kit.part(Vector3(0,1.06,.085),Vector3(1.9,.018,.01),"8f7b58"))
	return b

func gabled(p,color,high,roof):
	var o=group(p)
	inside(o,func():
		kit.part(Vector3(0,high/2,0),Vector3(2.6,high,2.6),color)
		for s in [-1,1]:
			kit.part(Vector3(s*.74,high+.55,0),Vector3(1.85,.16,2.9),roof,"box",Vector3(0,0,-s*.78))
			for y in [.0,1.15]:
				if y>0 and high<2.8:continue
				kit.part(Vector3(s*.68,1.2+y,1.31),Vector3(.52,.64,.05),"ffe2a0" if (s+y)>.5 else "bfd9dc")
				kit.part(Vector3(s*.68,.86+y,1.34),Vector3(.64,.07,.1),"fbf3e0")
		for k in 5:kit.part(Vector3(0,high+.12+k*.24,0),Vector3(2.3-k*.48,.25,2.55),color)
		kit.part(Vector3(0,.55,1.31),Vector3(.58,1.1,.06),"5f3f2c")
		kit.part(Vector3(.8,high+1.15,-.6),Vector3(.34,.9,.34),"8a5548"))

func harbour():
	town()
	neighbour(3,2,Vector3(6.9,0,-.2),-1.2)
	man(Vector3(1.55,.82,-2.55),.95+1.9)
	shots=[[Vector3(1.2,2.9,6.8),Vector3(2.,2.,-3.4),36.],[Vector3(2.2,2.4,2.9),Vector3(3.3,2.3,-3.4),35.]]

func board():
	town(5,true)
	man(Vector3(2.05,.82,-2.1),2.6)
	shots=[[Vector3(2.4,2.5,3.4),Vector3(3.3,2.25,-3.2),35.]]

func quay():
	town()
	# The baker's bin, and the sign from the school
	var b=group(Vector3(-1.35,.8,-2.6))
	inside(b,func():
		kit.part(Vector3(0,.5,0),Vector3(.72,1.,.72),"3e7a72","post")
		for y in [.16,.82]:kit.part(Vector3(0,y,0),Vector3(.77,.07,.77),"2c5a54","post")
		kit.part(Vector3(0,1.02,0),Vector3(.78,.06,.78),"f2b844","post")
		kit.part(Vector3(0,1.04,0),Vector3(.62,.05,.62),"1d2c2a","post"))
	boot(Vector3(-1.3,1.55,-2.55),2.4,.8)
	var s=group(Vector3(.45,.8,-2.7),Vector3(0,.08,.03))
	inside(s,func():
		for x in [-.85,.85]:kit.part(Vector3(x,.85,-.04),Vector3(.12,1.8,.1),"6d4b30")
		kit.part(Vector3(0,1.35,0),Vector3(2.15,1.05,.08),"fbf3dc")
		kit.part(Vector3(0,1.35,-.02),Vector3(2.27,1.17,.06),"4f8a9a"))
	board_of("THE FISH LIVE HERE.",Vector3(0,1.63,.05),.2,"2f625c",Vector3.ZERO,s)
	board_of("BOOTS DO NOT.",Vector3(0,1.38,.05),.2,"c9402a",Vector3.ZERO,s)
	var fish=Sprite3D.new()
	fish.texture=Style.icon("fish")
	fish.pixel_size=.0042
	fish.position=Vector3(0,1.07,.06)
	s.add_child(fish)
	someone(GIRL,Vector3(-2.5,.8,-2.5),.5,.8)
	someone(["e7b48c","8a5a34","f3efe2","chef moustache"],Vector3(-3.5,.8,-3.1),.6)
	shots=[[Vector3(-.5,2.3,3.4),Vector3(-.6,1.75,-2.8),35.]]

func seat():
	town()
	var b=group(Vector3(-1.,.8,-3.2),Vector3(0,.12,0))
	inside(b,func():
		for i in 3:
			kit.part(Vector3(0,.52,-.16+i*.22),Vector3(2.5,.08,.19),["a87c50","c09a68","8f6845"][i])
			kit.part(Vector3(0,.82+i*.23,-.38-.03*i),Vector3(2.5,.19,.07),["c09a68","8f6845","a87c50"][i],"box",Vector3(-.13,0,0))
		for s in [-1,1]:
			kit.part(Vector3(s*1.05,.26,.05),Vector3(.1,.52,.55),"35494a")
			kit.part(Vector3(s*1.05,.85,-.44),Vector3(.1,.9,.08),"35494a","box",Vector3(-.13,0,0))
		kit.part(Vector3(0,1.06,-.355),Vector3(1.2,.3,.03),"f2c25a","box",Vector3(-.13,0,0)))
	board_of("FOR THE MAN WHO TOOK",Vector3(0,1.11,-.335),.085,"4a3212",Vector3(-.13,0,0),b,Style.HEAVY)
	board_of("IT ALL UP AGAIN",Vector3(0,1.01,-.322),.085,"4a3212",Vector3(-.13,0,0),b,Style.HEAVY)
	man(Vector3(1.05,.82,-2.35),-2.5)
	for x in [-2.7,.95]:
		kit.part(Vector3(x,1.05,-3.5),Vector3(.5,.5,.5),"b06a44","post")
		plants.put("flowers",Vector3(x,1.28,-3.5),1.3,x)
		plants.put("flowers",Vector3(x+.1,1.25,-3.4),1.1,x+2)
	shots=[[Vector3(.6,2.2,2.9),Vector3(-.4,1.6,-3.),35.]]

# ---- The sea ----

func sea():
	light("e6d6cc",.6,"ffc27c",1.25,Vector3(-.3,2.75,0))
	sky("4f7fa4","ffcf96",.5,{"sun":Vector2(.5,.44),"sun_color":"fff0c2","sun_size":.07,"glow":1.,"clouds":1.})
	water("24566f","ffc894",{"shine":"ffe09a","lamp":Vector2(0,-70),"lamp_wide":6.,"shine_amount":1.,"reach":60.,"swell":.13})
	var ship=boat(Vector3(-.6,.1,-1.),2.55,3,.13)
	aboard(ship,man(Vector3(0,.82,.15),0.))
	flock(Vector3(-18,7,-26),7)
	wakes(ship)
	shots=[[Vector3(2.2,1.9,8.),Vector3(-.2,2.,-2.),38.],[Vector3(-4.2,1.4,6.),Vector3(-.2,2.,-3.),39.]]

func wakes(ship):
	for s in [-1,1]:
		for i in 4:
			var o=spot(Vector3.ZERO,.6,"ffffff",.4)
			o.material_override.billboard_mode=BaseMaterial3D.BILLBOARD_DISABLED
			o.rotation.x=-PI/2
			acts.append(func(t):
				var k=fposmod(t*.3+i*.25,1.)
				o.position=ship.transform*Vector3(s*(.5+k*1.3),0,-1.3-k*3.)
				o.position.y=.16
				o.scale=Vector3.ONE*(.5+k*1.5)
				o.material_override.albedo_color.a=.42*(1.-k))

func whale():
	light("dfe8ea",.62,"fff0d6",1.15,Vector3(-.7,.65,0))
	sky("7fa4b8","eef0e4",.5,{"sun":Vector2(.24,.2),"sun_color":"fffbe6","sun_size":.03,"glow":.5,"clouds":1.1})
	water("2f6a88","cddfe2",{"shine":"ffffff","lamp":Vector2(-12,-60),"lamp_wide":6.,"shine_amount":.45,"reach":50.,"swell":.07})
	haze("dfe8e6",18,90,.7)
	legend(5,Vector3(3.3,.2,-2.6),2.05,.82)
	var ship=boat(Vector3(-3.5,.05,.9),1.15,3,.09)
	aboard(ship,man(Vector3(.15,.82,.1),.55,{"left":Vector3(-.25,1.05,.55),"right":Vector3(.3,1.15,.6)}))
	flock(Vector3(-16,8,-24),4,"f3f3ee")
	shots=[[Vector3(-.4,2.9,9.4),Vector3(.1,1.9,-1.4),37.],[Vector3(-2.8,2.1,6.8),Vector3(-.9,2.,-1.2),37.]]

func kraken():
	light("d3b9c4",.54,"ffb083",1.15,Vector3(-.5,.75,0))
	sky("41385c","f0a377",.5,{"sun":Vector2(.2,.4),"sun_color":"ffe2b4","sun_size":.05,"glow":.8,"clouds":1.1})
	water("2b4766","e59c7c",{"shine":"ffc79a","lamp":Vector2(-18,-60),"lamp_wide":6.,"shine_amount":.7,"reach":50.,"swell":.08})
	haze("c98a7a",20,90,.6)
	legend(6,Vector3(2.1,-.1,-2.8),PI-.25,.9)
	# One more arm, and it is holding his hat up to the light.
	var b=Boss.Builder.new()
	b.arm([Vector3(1.,-.7,-.6),Vector3(-.3,.2,1.),Vector3(-1.1,1.5,1.5),Vector3(-1.35,2.7,1.3),Vector3(-1.05,3.25,1.1)],.42,.13,Color("b4473d"),Color("7c2a2c"),.12,1.,10,20)
	var o=MeshInstance3D.new()
	o.mesh=b.done()
	var skin=ShaderMaterial.new()
	skin.shader=preload("res://boss.gdshader")
	o.material_override=skin
	add_child(o)
	var hat=group(Vector3(-.98,3.42,1.1),Vector3(.3,0,-.25),1.05)
	inside(hat,func():
		kit.part(Vector3.ZERO,Vector3(.96,.105,.92),"c79844","rock")
		kit.part(Vector3(0,.11,0),Vector3(.626,.222,.59),"dcb15d","sand")
		kit.part(Vector3(0,.05,0),Vector3(.635,.076,.61),"64603b","post"))
	acts.append(func(t):hat.rotation.y=.9*sin(t*.5))
	var ship=boat(Vector3(-2.9,.05,1.5),1.25,3,.1)
	aboard(ship,man(Vector3(0,.82,.1),.35,{"bare":true,"right":Vector3(.34,1.35,.45)}))
	shots=[[Vector3(-1.,3.,9.4),Vector3(.1,2.2,-.8),37.]]

func tales():
	# Under the keel of a small boat, in the last light from above
	light("4f86a0",.5,"9fd0dc",.7,Vector3(-1.4,0,0))
	sky("7fb6c0","081a26",.95,{"sun":Vector2(.5,-.02),"sun_color":"e9fff4","sun_size":.0,"glow":1.,"clouds":0.})
	haze("0d2836",8,46,.97)
	var roof=water("9fd4d2","3d7c8c",{"shine":"ffffff","shine_amount":0.,"z":-30.,"reach":40.})
	roof.position.y=7.6
	roof.rotation.x=PI
	var hull=group(Vector3(0,7.25,-7),Vector3(0,1.2,0),1.5)
	inside(hull,func():kit.boat(hull,2))
	acts.append(func(t):hull.rotation.z=.06*sin(t))
	stick(Vector3(1.,7.,-7.),Vector3(1.4,3.4,-7.),.02,"cfe8e4",null,-1.,true)
	legend(5,Vector3(-9.5,4.4,-15),1.2,1.,0.,false)
	legend(6,Vector3(9.,1.6,-15),PI-.3,1.05,0.,false)
	legend(7,Vector3(0,-3.4,-19),PI,1.5,0.,false)
	# He rises out of the rocks at the bottom.
	for i in 15:kit.part(Vector3((i-7)*2.3,-6.9+.5*sin(i*2.2),-16.2+.8*cos(i*1.7)),Vector3(4.6,3.6+.9*sin(i*3.1),3.4),["12303c","0e2733","163844"][i%3],"rock",Vector3(.1,i*1.3,.1))
	for s in [-1,1]:halo(Vector3(s*1.05,4.15,-16.2),1.3,"f0e070",.75)
	for i in 5:
		var ray=spot(Vector3(-6+i*3.2,6.,-11),9.,"cff4ee",.07,true,Vector2(.16,1.))
		ray.material_override.billboard_mode=BaseMaterial3D.BILLBOARD_DISABLED
		ray.rotation.z=.18
		acts.append(func(t):ray.material_override.albedo_color.a=.06+.03*sin(t*.6+i*2.))
	for i in 14:
		var a=Vector3(dice.randf_range(-9,9),0,dice.randf_range(-14,-6))
		var o=spot(a,.1,"d9f6f2",.5)
		acts.append(func(t):o.position=Vector3(a.x+.2*sin(t+i),-2.+fposmod(t*.5+i*.9,9.),a.z))
	shots=[[Vector3(0,2.6,9.),Vector3(0,3.,-8.),42.]]

func deep():
	light("4a6a78",.42,"a8d8c0",.85,Vector3(-.55,.5,0))
	sky("060d1a","27474a",.55,{"stars":.9,"clouds":.5,"sun":Vector2(.5,.2),"sun_color":"e9f6d8","sun_size":.1,"glow":.55})
	water("0f2a38","2f5a5c",{"shine":"cfeecb","lamp":Vector2(0,-60),"lamp_wide":6.,"shine_amount":.6,"reach":50.})
	haze("1d3a42",16,80,.75)
	legend(7,Vector3(0,-.4,-7.5),PI,1.5)
	var ship=boat(Vector3(.3,0,2.2),PI-.2,3,.05)
	aboard(ship,man(Vector3(0,.82,.1),0.))
	lamp(Vector3(.3,2.2,2.8),"ffc46b",1.8,6.,.06)
	halo(Vector3(.75,1.6,2.6),1.6,"ffc46b",.5)
	lamp(Vector3(0,3.,-1.5),"8fd8b0",1.3,13.)
	mist([[-9,.5,-9,6.],[9,.6,-10,6.],[-5,.3,-2,4.],[6,.3,-3,4.]],"9fc4bc",.2)
	shots=[[Vector3(1.2,2.4,10.5),Vector3(0,4.2,-5.),42.],[Vector3(-1.6,3.8,5.5),Vector3(0,6.6,-7.5),38.],[Vector3(3.2,2.2,8.6),Vector3(.2,4.1,-3.),44.]]

func end():
	night_camp(true)
	# The third one sits in the water, as he has to. He has been given a mug.
	var guest=legend(7,Vector3(4.6,-.5,-9.2),PI-.3,.92,0.,true,true)
	smoke(guest.transform*(Boss.MUG+Vector3.UP*.7),"c9d4ea",.3,.22)
	lamp(Vector3(2.6,2.4,-4.6),"ff9a4a",1.5,8.,.15)
	shots=[[Vector3(-.3,2.9,9.4),Vector3(.9,1.9,-2.),37.],[Vector3(2.6,2.3,7.2),Vector3(2.1,2.1,-2.6),40.]]

# ---- The hut from the inside ----

const SKIES=[["5fa3c4","e6f1e4"],["8fbccb","ffe9ba"],["4f8fc4","e9f3f8"],["7c9486","dbe0bf"],["5f93b4","e4ecea"]]
const GROUND=[["3a7f8c","bfe0dc","7f9c62","86a98f"],["3f8d86","cfe6cf","c2a64c","b99f62"],["2f74a0","cfe3ee","dfe9ee","8fa1b1"],["46634f","c9d2b2","6d7f4b","8a9a72"],["2b5f7c","c3d9de","8ba06a","7c93a0"]]

# It grows with every upgrade, and shows the weather, the hour, the rods, the bag and the finest fish.
func room():
	var level=data.up.hut
	var area=data.area if data.away<=0 else data.away
	var part=preload("res://daytime.gd").part(data.hour)
	var dark=part==3
	var g=GROUND[area]
	var s=SKIES[area]
	match part:
		0:s=["8fa9c4","ffd3b0"]
		2:s=["5d6a98","ffb27c"]
		3:s=["0c1533","39497c"]
	light("e8dccb" if not dark else "7584b0",.62 if not dark else .5,["ffd2a4","fff0d2","ffb477","9db4ea"][part],[1.,1.15,1.,.45][part],Vector3(-.55,PI+.55,0))
	sky(s[0],s[1],.5,{"sun":Vector2(.43,.2),"sun_color":"fdf3d2" if dark else "fff3cf","sun_size":.016,"glow":.35,"clouds":.8,"stars":1. if dark else 0.,"crescent":1. if dark else 0.})
	var dim=func(c):return Color(c).lerp(Color("14233c"),.72) if dark else (Color(c).lerp(Color("e89a72"),.18) if part in [0,2] else Color(c))
	var lake=water(g[0],g[1],{"z":-70.,"reach":70.,"shine_amount":.35,"lamp":Vector2(0,-70),"lamp_wide":4.})
	lake.position.y=-1.
	lake.material_override.set_shader_parameter("near_color",dim.call(g[0]))
	lake.material_override.set_shader_parameter("far_color",dim.call(g[1]))
	hills(-46,9 if area!=2 else 16,dim.call(g[3]),120,.1,2.+area,-2.)
	hills(-60,14 if area!=2 else 26,dim.call(g[3]).lightened(.14),140,.07,5.+area,-2.)
	var trees=[]
	for i in 10:trees.append([-10.5+i*2.3,-1.,-15-3.*sin(i*2.3)])
	land(Rect2(-24,-23,48,11),1.2,func(x,z):return -1.+clampf((-z-13.5+sin(x*.5))*.4,-.8,.5),func(_x,_y,_z):return dim.call(g[2]))
	if not dark:wood([["pine","spruce","birch"],["alder","maple","oak"],["fir"],["willow"],["pine"]][area],trees,1.)
	# Walls, with a hole where the window is
	var wall=["8a7158","a07a52","b58d5b"][level]
	var deep=Color(wall).darkened(.16).to_html(false)
	var W=Rect2(-1.65,1.55,2.5,1.75)
	kit.part(Vector3(-4.3,2.5,-3.),Vector3(5.3,5.2,.2),wall)
	kit.part(Vector3(3.9,2.5,-3.),Vector3(6.1,5.2,.2),wall)
	kit.part(Vector3(-.4,.78,-3.),Vector3(2.5,1.56,.2),wall)
	kit.part(Vector3(-.4,4.25,-3.),Vector3(2.5,1.9,.2),wall)
	for i in 14:
		var y=.2+i*.36
		if y>W.position.y and y<W.end.y:
			kit.part(Vector3(-4.3,y,-2.89),Vector3(5.3,.03,.03),deep)
			kit.part(Vector3(3.9,y,-2.89),Vector3(6.1,.03,.03),deep)
		else:kit.part(Vector3(0,y,-2.89),Vector3(14,.03,.03),deep)
	for s_ in [-1,1]:kit.part(Vector3(s_*5.2,3.,0),Vector3(.2,6.4,8),wall)
	for i in 15:kit.part(Vector3(-5.25+i*.75,-.06,.6),Vector3(.73,.12,8),["7b5a3e","85634a","725239"][i%3] if level else ["6b5a49","75634f","64523f"][i%3])
	for x in [-3.4,0.1,3.6]:kit.part(Vector3(x,4.72,0),Vector3(.3,.34,8),"5f432d")
	kit.part(Vector3(0,.14,-2.84),Vector3(11,.28,.08),"5f432d")
	kit.part(Vector3(0,6.,-3.),Vector3(14,2.4,.2),deep)
	kit.part(Vector3(0,5.,-2.86),Vector3(14,.24,.14),"5f432d")
	kit.part(Vector3(0,5.6,.5),Vector3(14,.2,8),deep)
	kit.part(Vector3(0,-.2,.6),Vector3(14,.1,8),"33241a")
	# Window
	for s_ in [-1,1]:
		kit.part(Vector3(-.4+s_*1.28,2.42,-2.9),Vector3(.16,2.,.34),"f0e2c4" if level else "6d4b30")
		kit.part(Vector3(-.4,2.42+s_*.92,-2.9),Vector3(2.9,.16,.34),"f0e2c4" if level else "6d4b30")
	kit.part(Vector3(-.4,2.42,-2.95),Vector3(.09,1.8,.1),"f0e2c4" if level else "6d4b30")
	kit.part(Vector3(-.4,2.42,-2.95),Vector3(2.5,.09,.1),"f0e2c4" if level else "6d4b30")
	kit.part(Vector3(-.4,1.44,-2.7),Vector3(2.9,.09,.42),"c9a070" if level else "6d4b30")
	if level:
		kit.part(Vector3(-.4,3.56,-2.66),Vector3(3.7,.08,.08),"4a2f1e","post",Vector3.ZERO)
		for s_ in [-1,1]:
			var c=["","c9603f","3e7a72"][level]
			for i in 4:kit.part(Vector3(-.4+s_*(1.28+.14*i),2.5,-2.66+.05*(i%2)),Vector3(.17,2.1,.07),Color(c).darkened(.1*(i%2)).to_html(false),"box",Vector3(0,0,s_*.02))
			kit.part(Vector3(-.4+s_*1.49,2.05,-2.58),Vector3(.6,.1,.12),"f2c25a")
		for i in 3:pot(Vector3(-1.3+i*.34,1.49,-2.66),.6,["6f9a52","8db35f","5f8a50"][i],i)
	else:
		# Somebody has to do something about the draught.
		kit.part(Vector3(.45,2.9,-2.72),Vector3(1.5,.18,.05),"8a6a48","box",Vector3(0,0,.5))
		for i in 2:shine_box(Vector3(2.55+.3*i,3.6-.5*i,-2.88),Vector3(.03,.7,.02),s[1]).rotation.z=.25
		kit.part(Vector3(1.45,.24,.1),Vector3(.5,.48,.5),"8a9ba0","hull")
		kit.part(Vector3(1.45,.44,.1),Vector3(.52,.02,.52),"7fb0c0","post")
		for i in 2:
			var drop=spot(Vector3.ZERO,.1,"d6eef4",.9)
			acts.append(func(t):
				var k=fposmod(t*.55+i*.5,1.)
				drop.position=Vector3(1.45,4.5-k*k*4.,.1))
	stove(Vector3(-3.15,0,-2.05),level)
	workdesk(level)
	kept_rods()
	storage()
	trophies()
	thanks()
	if level>=1:
		rug(Vector3(-.2,.012,.3),level)
		# A string of small lamps along the beam
		for i in 11:
			var x=-3.9+i*.78
			var y=4.28-.22*sin(PI*fposmod(i/5.,1.))
			shine_box(Vector3(x,y,-2.5),Vector3(.1,.13,.1),["ffe39a","ffc98a","fff0c4"][i%3])
			halo(Vector3(x,y,-2.45),.62,"ffcf80",.42 if dark else .2)
			if i:stick(Vector3(x-.78,4.28-.22*sin(PI*fposmod((i-1)/5.,1.))+.07,-2.5),Vector3(x,y+.07,-2.5),.012,"3a2c20")
	if level>=2:bed()
	lamp(Vector3(1.2,3.4,1.2),"ffe2b6",1.15 if not dark else 1.9,8.5)
	# A little dust in the light from the window
	if not dark:
		for i in 12:
			var a=Vector3(dice.randf_range(-2,1.6),dice.randf_range(.6,2.8),dice.randf_range(-2.3,0))
			var o=spot(a,.035,"fff3cf",.5,true)
			acts.append(func(t):o.position=a+Vector3(.25*sin(t*.2+i),.2*sin(t*.17+i*2.),0))
	shots=[[Vector3(.1,2.75,6.9),Vector3(.05,2.,-1.6),40.]]

func pot(p,size,leaf,key=0):
	kit.part(p+Vector3(0,.13,0)*size,Vector3(.34,.28,.34)*size,"b8603f","hull")
	for i in 7:
		var a=i*TAU/7+key
		kit.part(p+Vector3(cos(a)*.12,.42+.06*(i%3),sin(a)*.12)*size,Vector3(.07,.46,.16)*size,leaf,"rock",Vector3(sin(a)*.5,a,-cos(a)*.5))

func stove(p,level):
	kit.part(p+Vector3(0,.04,0),Vector3(1.7,.08,1.4),"8c8479")
	for x in [-.42,.42]:
		for z in [-.3,.3]:kit.part(p+Vector3(x,.2,z),Vector3(.1,.3,.1),"262b2d","post")
	kit.part(p+Vector3(0,.85,0),Vector3(1.12,1.05,.86),"394145")
	kit.part(p+Vector3(0,1.41,0),Vector3(1.26,.09,1.),"4d575b")
	kit.part(p+Vector3(0,3.,-.15),Vector3(.3,3.2,.3),"2f3639","post")
	kit.part(p+Vector3(0,1.62,-.15),Vector3(.38,.12,.38),"4d575b","post")
	kit.part(p+Vector3(0,.9,.44),Vector3(.72,.6,.05),"23292b")
	if level==0:
		for x in [-.2,0,.2]:kit.part(p+Vector3(x,.9,.47),Vector3(.05,.5,.02),"4d575b")
		return
	shine_box(p+Vector3(0,.9,.455),Vector3(.6,.48,.02),"ef8a36")
	for i in 5:
		var f=shine_box(Vector3.ZERO,Vector3(.11,.3,.02),["ffd35c","ffb040"][i%2])
		acts.append(func(t):
			var h=.7+.4*sin(t*7.+i*2.1)+.2*sin(t*11.+i)
			f.scale.y=h
			f.position=p+Vector3(-.22+i*.11,.69+.15*h,.47))
	for x in [-.15,.15]:kit.part(p+Vector3(x,.9,.49),Vector3(.03,.5,.02),"23292b")
	lamp(p+Vector3(.3,.9,1.1),"ff9a45",2.,5.,.2)
	halo(p+Vector3(0,.9,.7),2.2,"ff9440",.4)
	# Coffee, as always
	kit.part(p+Vector3(.28,1.6,.12),Vector3(.38,.32,.38),"3e7a72","hull")
	kit.part(p+Vector3(.28,1.79,.12),Vector3(.3,.07,.3),"2c5a54","post")
	kit.part(p+Vector3(.5,1.66,.12),Vector3(.2,.07,.07),"3e7a72","box",Vector3(0,0,.5))
	smoke(p+Vector3(.56,1.74,.12),"ffffff",.2,.1)
	# Wood for the evening
	for i in 5:kit.part(p+Vector3(1.05+.24*(i%3)+.12*(i/3),.15+.22*(i/3),.1),Vector3(.24,.8,.24),"7a5334" if i%2 else "8a6240","post",Vector3(PI/2,0,0))
	for i in 5:kit.part(p+Vector3(1.05+.24*(i%3)+.12*(i/3),.15+.22*(i/3),.505),Vector3(.18,.02,.18),"dcbb86","post",Vector3(PI/2,0,0))

# The old laptop is still here. It holds the plant up to the light.
func workdesk(level):
	var p=Vector3(.35,0,-2.15)
	kit.part(p+Vector3(0,1.05,0),Vector3(2.5,.1,.95),"9a6d45" if level else "77573b")
	for x in [-1.12,1.12]:
		for z in [-.36,.36]:kit.part(p+Vector3(x,.52,z),Vector3(.11,1.04,.11),"6d4b30")
	kit.part(p+Vector3(.72,.87,.05),Vector3(.9,.26,.8),"865d3a")
	kit.part(p+Vector3(.72,.87,.47),Vector3(.12,.07,.05),"e0b04f")
	kit.part(p+Vector3(-.28,1.13,.08),Vector3(.92,.06,.62),"4b5565","box",Vector3(0,.15,0))
	kit.part(p+Vector3(-.33,1.43,-.2),Vector3(.92,.6,.05),"3c4554","box",Vector3(-.18,.15,0))
	kit.part(p+Vector3(-.325,1.43,-.165),Vector3(.8,.49,.02),"1d2430","box",Vector3(-.18,.15,0))
	pot(p+Vector3(.72,1.1,-.1),1.15,"6f9a52",2)
	kit.part(p+Vector3(.28,1.2,.28),Vector3(.17,.2,.17),"e6dfc8","post")
	kit.part(p+Vector3(.28,1.305,.28),Vector3(.13,.01,.13),"3b2618","post")
	kit.part(p+Vector3(-.98,1.13,.15),Vector3(.44,.07,.34),"b8452f","box",Vector3(0,-.25,0))
	kit.part(p+Vector3(-.98,1.2,.15),Vector3(.4,.07,.3),"3e7a72","box",Vector3(0,.1,0))
	# A stool, for visitors
	kit.part(Vector3(-.15,.62,-.95),Vector3(.62,.1,.62),"a87c50","post")
	for i in 3:kit.part(Vector3(-.15+.2*cos(i*2.1),.3,-.95+.2*sin(i*2.1)),Vector3(.08,.6,.08),"7a5636","post")

func kept_rods():
	kit.part(Vector3(2.02,1.1,-2.78),Vector3(1.2,.12,.16),"5f432d")
	kit.part(Vector3(2.02,3.1,-2.78),Vector3(1.2,.12,.16),"5f432d")
	var i=0
	for k in data.rods:
		var gear=preload("res://gear.gd").RODS[k]
		var x=1.55+i*.235
		kit.part(Vector3(x,2.25,-2.66),Vector3(.045,3.1,.045),Color(gear.wood).to_html(false),"post",Vector3(0,0,-.02))
		kit.part(Vector3(x+.02,1.05,-2.66),Vector3(.085,.8,.085),"4b372a","post",Vector3(0,0,-.02))
		kit.part(Vector3(x+.02,1.42,-2.56),Vector3(.15,.12,.15),Color(gear.ring).to_html(false),"post",Vector3(PI/2,0,0))
		i+=1

# The drawn fish on a small flat picture, for walls and baskets
func portrait(area,id,p,size,parent=null):
	var v=SubViewport.new()
	v.disable_3d=true
	v.transparent_bg=true
	v.size=Vector2i(256,144)
	v.render_target_update_mode=SubViewport.UPDATE_ONCE
	var c=Control.new()
	c.size=Vector2(256,144)
	c.draw.connect(func():preload("res://fish_art.gd").paint(c,area,id,Rect2(6,6,244,132)))
	v.add_child(c)
	add_child(v)
	var o=Sprite3D.new()
	o.texture=v.get_texture()
	o.pixel_size=size/256.
	o.shaded=true
	o.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	o.position=p
	(parent if parent else self).add_child(o)
	return o

func trophies():
	# One plaque for each finished water
	var n=0
	for a in 5:
		if Fish.known_in(a,data.journal)<8:continue
		var p=Vector3(3.35,3.95-n*.66,-2.84)
		kit.part(p,Vector3(1.3,.56,.1),"6d4a30")
		kit.part(p+Vector3(0,0,.03),Vector3(1.18,.44,.08),"8f6845")
		kit.part(p+Vector3(0,-.21,.09),Vector3(.4,.08,.02),"f2c25a")
		portrait(a,7,p+Vector3(0,.04,.12),1.05)
		n+=1

# The notes from the town hang by the window, with their spelling mistakes.
func thanks():
	for i in 3:
		if not data.seen.has("clean%d"%(i+1)):continue
		var p=Vector3(-2.52+.02*i,3.5-i*.56,-2.86)
		kit.part(p,Vector3(.36,.44,.02),["fffaf0","f6eed8","fff4d2"][i],"box",Vector3(0,0,[.08,-.06,.04][i]))
		for k in 4:kit.part(p+Vector3(-.01,.1-.065*k,.014),Vector3([.24,.2,.25,.12][k],.016,.01),"9a8c72","box",Vector3(0,0,[.08,-.06,.04][i]))
		kit.part(p+Vector3(0,.18,.03),Vector3(.06,.06,.06),["d3603f","3e7a72","f2b844"][i],"rock")

func rug(p,level):
	var c=["","b8553c","3e7a72"][level]
	kit.part(p,Vector3(3.3,.03,2.1),c)
	kit.part(p+Vector3(0,.008,0),Vector3(3.,.03,1.8),"f0deb4")
	kit.part(p+Vector3(0,.014,0),Vector3(2.75,.03,1.55),c)
	for i in 5:kit.part(p+Vector3(-1.1+i*.55,.022,0),Vector3(.3,.03,.3),"f2c25a","box",Vector3(0,PI/4,0))
	for s_ in [-1,1]:
		for i in 12:kit.part(p+Vector3(s_*1.7,0,-.97+i*.176),Vector3(.13,.02,.05),"f0deb4")

func bed():
	var p=Vector3(3.5,0,-1.35)
	kit.part(p+Vector3(0,.38,0),Vector3(1.55,.26,2.5),"865d3a")
	kit.part(p+Vector3(0,.95,-1.28),Vector3(1.6,1.2,.13),"9a6d45")
	kit.part(p+Vector3(0,.6,.02),Vector3(1.45,.28,2.4),"f4ead2")
	kit.part(p+Vector3(0,.68,.38),Vector3(1.53,.24,1.72),"3e7a72")
	for i in 3:
		for k in 3:kit.part(p+Vector3(-.48+i*.48,.805,-.1+k*.5),Vector3(.34,.02,.34),["f2c25a","f4ead2","d9765a"][(i+k)%3],"box",Vector3(0,PI/4*((i+k)%2),0))
	kit.part(p+Vector3(0,.84,-.82),Vector3(1.05,.22,.5),"fffaf0","box",Vector3(.2,0,0))
	kit.part(p+Vector3(-1.15,.4,-.85),Vector3(.5,.8,.5),"9a6d45")
	kit.part(p+Vector3(-1.15,.95,-.85),Vector3(.1,.32,.1),"e0b04f","post")
	kit.part(p+Vector3(-1.15,1.2,-.85),Vector3(.42,.3,.42),"fff0cc","cone")
	halo(p+Vector3(-1.15,1.15,-.7),1.5,"ffd890",.45)

# What he carries the fish in, and how full it is
func storage():
	var bag=data.up.bag
	var p=Vector3(-1.55,0,-.55)
	var top=.6
	match bag:
		0:
			kit.part(Vector3(-2.35,1.9,-2.84),Vector3(.05,.05,.2),"394145")
			top=.1
		1:
			kit.part(p+Vector3(0,.32,0),Vector3(.72,.62,.42),"f3efe2")
			kit.part(p+Vector3(0,.36,.215),Vector3(.3,.2,.01),"c9402a")
			for s_ in [-1,1]:
				kit.part(p+Vector3(s_*.2,.74,0),Vector3(.05,.3,.05),"f3efe2")
			top=.55
		2:
			kit.part(p+Vector3(0,.34,0),Vector3(1.05,.62,.66),"3f8ea2")
			kit.part(p+Vector3(0,.34,0),Vector3(1.07,.12,.68),"f4f1e6")
			kit.part(p+Vector3(-.0,.72,-.36),Vector3(1.1,.66,.12),"f4f1e6","box",Vector3(-.25,0,0))
			kit.part(p+Vector3(0,.66,.02),Vector3(.94,.04,.55),"dff0f4")
			top=.66
		3:
			kit.part(p+Vector3(0,.5,0),Vector3(.86,.95,.5),"a07c48","sand")
			kit.part(p+Vector3(0,.34,.26),Vector3(.54,.4,.16),"b98f57")
			kit.part(p+Vector3(0,.5,.33),Vector3(.56,.1,.06),"6d5230")
			for s_ in [-1,1]:kit.part(p+Vector3(s_*.26,.6,.24),Vector3(.08,.8,.06),"6d5230")
			top=.95
		4:
			kit.part(p+Vector3(0,.3,0),Vector3(1.2,.58,.78),"c0925a")
			for i in 6:kit.part(p+Vector3(-.5+i*.2,.3,.395),Vector3(.06,.56,.02),"94683a")
			for i in 3:kit.part(p+Vector3(0,.12+i*.19,.4),Vector3(1.2,.05,.02),"a87c48")
			kit.part(p+Vector3(0,.6,.1),Vector3(1.28,.06,.9),"d9603f")
			for i in 5:kit.part(p+Vector3(-.5+i*.25,.61,.32),Vector3(.12,.065,.12),"f6e6cc")
			for s_ in [-1,1]:kit.part(p+Vector3(s_*.42,.86,-.1),Vector3(.07,.56,.07),"94683a","post",Vector3(0,0,s_*.5))
			kit.part(p+Vector3(0,1.08,-.1),Vector3(.6,.07,.07),"94683a")
			top=.68
		5:
			kit.part(p+Vector3(0,.36,0),Vector3(.68,1.45,.68),"5b7d62","post",Vector3(0,0,PI/2))
			for s_ in [-1,1]:
				kit.part(p+Vector3(s_*.4,.36,0),Vector3(.71,.1,.71),"3a4d3e","post",Vector3(0,0,PI/2))
				kit.part(p+Vector3(s_*.74,.36,0),Vector3(.5,.04,.5),"3a4d3e","post",Vector3(0,0,PI/2))
			kit.part(p+Vector3(0,.78,0),Vector3(.5,.07,.09),"3a4d3e")
			top=.68
		_:
			kit.part(p+Vector3(0,.34,0),Vector3(1.45,.62,.82),"84593a")
			kit.part(p+Vector3(0,.76,0),Vector3(.82,1.45,.5),"97693f","post",Vector3(0,0,PI/2))
			for x in [-.5,.5]:kit.part(p+Vector3(x,.5,0),Vector3(.12,1.02,.86),"d9ab4c")
			kit.part(p+Vector3(0,.62,.42),Vector3(.24,.26,.06),"d9ab4c")
			top=1.
	var full=data.bag.size()/float(preload("res://progress.gd").room(data))
	if full>0:
		for i in mini(3,ceili(full*3)):
			var f=portrait(0,i,p+Vector3(-.3+i*.3,top+.1+.04*(i%2),.1+.1*i),.85)
			f.rotation.z=.9-.45*i

# ---- The country, small enough to stand on a table ----

const TOWNS=[Vector3(-8.1,.3,2.5),Vector3(-3.6,.3,-.5),Vector3(1.2,.3,-3.5),Vector3(4.,.3,.9),Vector3(9.3,.1,2.7)]

static func stream_at(t):
	return Vector2(-7.,1.9).lerp(Vector2(1.,-2.9),t)+Vector2(.5,.75)*sin(t*9.)*sin(PI*t)

static func shore_of(x,z):
	# How far a point is from water: below zero is wet.
	var p=Vector2(x,z)
	var d=(Vector2(x+8.1,(z-2.5)*1.45).length()-1.75)+.18*sin(x*3.+z*2.)
	d=minf(d,(Vector2(x-1.2,(z+3.5)*1.6).length()-1.45)+.15*sin(x*3.3-z*2.))
	for q in [[4.,.9,.95],[5.,1.5,.6],[3.1,1.4,.55],[4.8,.1,.5]]:d=minf(d,Vector2(x-q[0],(z-q[1])*1.3).length()-q[2])
	for i in 15:
		var a=stream_at(i/15.)
		var b=stream_at((i+1)/15.)
		d=minf(d,p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))-.24)
	d=minf(d,7.35+.45*sin(z*1.5)+.25*sin(z*3.1)-x+maxf(0,-z-1.5)*.55)
	return d

func realm():
	var open=func(i):return preload("res://progress.gd").is_open(data,i)
	light("e6ebe4",.74,"ffeccc",1.08,Vector3(-.85,-.7,0))
	env.background_color=Color("2a4a4c")
	sun.directional_shadow_max_distance=40.
	water("2f7f92","86c4c4",{"reach":34.,"shine":"fff6d8","lamp":Vector2(10,-30),"lamp_wide":9.,"shine_amount":.25})
	var high=func(x,z):
		var d=shore_of(x,z)
		var y=clampf(d*.7,-.5,.3)+.06*grain(x*2.,z*2.)*clampf(d*2,0,1)
		# The snow country at the back, and low hills in the west
		y+=maxf(0,1.-Vector2((x-1.2)*.3,(z+6.)*.55).length())*.9*smoothstep(.4,1.4,d)
		return y
	land(Rect2(-17,-10,30,19),.3,high,func(x,y,z):
		var d=shore_of(x,z)
		var green=Color("83a653").lerp(Color("648a45"),smoothstep(-.3,.8,grain(x*1.1,z*1.2)))
		green=green.lerp(Color("c29a45"),.85*(1.-smoothstep(1.,2.8,Vector2(x+3.4,(z+.3)*1.1).length())))
		green=green.lerp(Color("7c8a55"),.85*(1.-smoothstep(1.2,2.9,Vector2(x-4.,z-1.).length())))
		green=green.lerp(Color("c6d5de"),smoothstep(3.9,2.5,Vector2((x-1.2)*.72,z+4.5).length()+.3*grain(x*2.,z*2.)))
		return Color("dcc592").lerp(green,smoothstep(.12,.42,d)))
	for q in [[-1.9,-6.3,2.5,1.7],[.3,-7.2,3.5,2.2],[2.8,-6.7,3.1,2.],[5.,-6.5,2.2,1.6],[-3.9,-7.,1.9,1.6]]:
		var o=group(Vector3(q[0],.35,q[1]))
		o.position.y=high.call(q[0],q[1])-.1
		mount(o,q[2],q[3])
	var grow_=func(kinds,at,n,wide,size):
		var made=0
		for i in n*6:
			if made>=n:break
			var a=dice.randf()*TAU
			var r=sqrt(dice.randf())*wide
			var x=at.x+cos(a)*r
			var z=at.z+sin(a)*r*.8
			if shore_of(x,z)<.34 or z>4.1:continue
			plants.put(kinds[i%kinds.size()],Vector3(x,high.call(x,z)-.02,z),size*dice.randf_range(.8,1.2),dice.randf()*TAU)
			made+=1
	grow_.call(["pine","spruce","green_oak","birch"],Vector3(-8.6,0,.4),34,3.7,.25)
	grow_.call(["alder","maple","oak"],Vector3(-3.3,0,-.2),24,2.7,.25)
	grow_.call(["fir"],Vector3(1.,0,-4.),20,2.9,.25)
	grow_.call(["willow"],Vector3(4.1,0,1.1),13,2.2,.25)
	grow_.call(["pine","green_oak"],Vector3(-.2,0,3.),15,3.,.25)
	grow_.call(["pine","spruce","birch"],Vector3(-8.5,0,-4.6),30,3.6,.25)
	grow_.call(["pine","green_oak","birch"],Vector3(8.,0,-5.4),16,2.6,.25)
	# His hut, Freewater with its lighthouse, and a boat where he is now
	var home=group(Vector3(-7.5,high.call(-7.5,.75)-.02,.75),Vector3(0,.3,0),.3)
	inside(home,func():kit.cabin(Vector3.ZERO,data.up.hut))
	smoke(home.position+Vector3(.3,1.,-.15),"fbf6ea",.4,.12)
	for i in 5:
		var q=[[5.5,-1.9],[6.35,-1.25],[5.75,-.55],[6.6,-.2],[6.1,.55]][i]
		var h=group(Vector3(q[0],high.call(q[0],q[1])-.02,q[1]),Vector3(0,.25-.1*i,0),.27)
		gabled_in(h,["c9523a","f0e2c0","5f86a8","e0a84a","8aa56a"][i])
	var tower=group(Vector3(7.,high.call(6.9,-2.3)-.05,-2.3),Vector3.ZERO,.25)
	inside(tower,func():
		for k in 6:kit.part(Vector3.UP*(.45+k*.87),Vector3(2.1-k*.17,.89,2.1-k*.17),["f6ead2","c9523a"][k%2],"post")
		kit.part(Vector3.UP*5.7,Vector3(1.4,1.1,1.4),"ffe07a","post")
		kit.part(Vector3.UP*6.66,Vector3(2.2,1.09,2.2),"2c5a66","cone"))
	# The way from water to water
	for i in 4:
		var known=open.call(i+1)
		var a=TOWNS[i]
		var b=TOWNS[i+1]
		var n=int(a.distance_to(b)/.42)
		for k in range(1,n):
			var q=a.lerp(b,k/float(n))+Vector3(0,0,.5*sin(PI*k/n))
			var y=maxf(.0,high.call(q.x,q.z))
			kit.part(Vector3(q.x,y+.05,q.z),Vector3(.17,.05,.17),"f6e3b0" if known else "8c9a86","post")
	var ship=boat(TOWNS[data.area]+Vector3(.3,-TOWNS[data.area].y+.02,.15),2.2,data.up.boat,.02)
	ship.scale=Vector3.ONE*.3
	var flag=group(ship.position)
	inside(flag,func():
		kit.part(Vector3(0,.8,0),Vector3(.05,1.1,.05),"5a3c28","post")
		kit.part(Vector3(.22,1.2,0),Vector3(.44,.28,.04),"d9503a"))
	acts.append(func(t):flag.position.y=.05*sin(t*2.))
	if open.call(4):
		var w=legend(5,Vector3(11.2,-.02,.4),.5,.2)
		w.foam.hide()
	# What he has not seen yet lies under clouds.
	for i in range(1,5):
		if open.call(i):continue
		for k in 11:
			var a=k*2.4
			var q=TOWNS[i]+Vector3(cos(a)*.34*sqrt(k)*1.25,1.3+.12*(k%3),sin(a)*.28*sqrt(k))
			var c=spot(q,1.9,"f4f4ec",.8,false,Vector2(1.5,1.))
			acts.append(func(t):c.position.x=q.x+.14*sin(t*.3+k))
	for i in 3:
		var c=spot(Vector3.ZERO,1.5,"ffffff",.5,false,Vector2(1.9,.9))
		acts.append(func(t):c.position=Vector3(fposmod(t*.22+i*9.,30.)-15.,2.7,-5.4+i*1.5))
	flock(Vector3(-13,2.6,1.5),3,"ffffff")
	shots=[[Vector3(.5,13.4,13.2),Vector3(.5,0,-1.05),33.]]

func mount(o,high,wide):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var ring=func(t,k):
		var a=k*TAU/9.
		var r=wide*(1.-t)*(1.+.16*sin(k*2.3+high*3.+t*4.))
		return Vector3(cos(a)*r,high*t,sin(a)*r)
	for level in 4:
		for k in 9:
			var a=level/4.
			var b=(level+1)/4.
			for tri_ in [[ring.call(a,k),ring.call(b,k),ring.call(a,k+1)],[ring.call(a,k+1),ring.call(b,k),ring.call(b,k+1)]]:
				st.set_color(Color("f4f8fa") if a>.45+.12*sin(k*1.9) else Color("7f92a5").lightened(.1*(k%3)))
				for v in tri_:st.add_vertex(v)
	st.generate_normals()
	var m=MeshInstance3D.new()
	m.mesh=st.commit()
	m.material_override=Weld.skin(false)
	o.add_child(m)

func gabled_in(o,color):
	inside(o,func():
		kit.part(Vector3(0,1.1,0),Vector3(2.4,2.2,2.2),color)
		kit.part(Vector3(0,2.3,0),Vector3(1.5,.7,2.1),color)
		for s_ in [-1,1]:
			kit.part(Vector3(s_*.72,2.65,0),Vector3(1.9,.2,2.6),"7a4a3c","box",Vector3(0,0,-s_*.7))
			kit.part(Vector3(s_*.6,1.3,1.12),Vector3(.5,.6,.05),"ffe7a6"))

# ---- The title, and the icon ----

# Everybody at once: the fifteen people in their boats, Finn, the old man, and the three behind them.
func cover():
	light("e9d5cc",.66,"ffcf9a",1.3,Vector3(-.5,.55,0))
	sky("35658c","ffc78e",.45,{"sun":Vector2(.5,.3),"sun_color":"fff0c6","sun_size":.12,"glow":.45,"clouds":1.1})
	water("1f5f74","f3b58a",{"shine":"ffe2a6","lamp":Vector2(0,-70),"lamp_wide":9.,"shine_amount":.42,"reach":62.,"swell":.05})
	haze("f0b48c",26,120,.6)
	hills(-72,9,"6d7f95",230,.06,2.,-1.5)
	legend(7,Vector3(0,-1.5,-13.5),PI,1.5,.5)
	var whale=legend(5,Vector3(-13.3,1.9,-9.5),-2.3,1.35,.6,false)
	whale.rotation.x=.42
	for i in 9:halo(Vector3(-15.6+i*.62,.15+.2*sin(i*2.),-7.6+.3*cos(i*3.)),1.5,"fff4e2",.5)
	legend(6,Vector3(12.2,.9,-10.5),PI-.3,1.3,.8)
	var places=[[-11.8,1.2],[-8.1,-1.6],[-4.5,-3.4],[4.5,-3.4],[8.1,-1.6],[11.8,1.2],[-9.3,3.9],[-5.6,.6],[5.9,1.5],[9.3,3.9],[-7.3,5.6],[6.4,5.4],[-2.3,-6.],[2.3,-6.],[-3.8,7.7]]
	for i in 15:
		var p=places[i]
		neighbour(i/3,i%3,Vector3(p[0],0,p[1]),.55-p[0]*.05+.5*sin(i*2.3))
	var ship=boat(Vector3(0,0,5.2),PI*.5+.35,3,.05)
	ship.scale=Vector3.ONE*1.18
	var who=man(Vector3(.1,.82,.35),0.,{"rod":Vector3(.25,2.2,1.9)})
	aboard(ship,who)
	who.pose(Vector3(0,.82,.55),Vector3(-.85,0,.5),0.)
	var friend=finn(Vector3(0,.85,-.35),-1.35)
	aboard(ship,friend)
	flock(Vector3(-24,9.5,-24),7,"4a4453")
	shots=[[Vector3(0,6.4,24.6),Vector3(0,3.15,-3.),32.]]

# The front of the icon: the old man himself. The stage is see-through.
func badge():
	env.background_mode=Environment.BG_CLEAR_COLOR
	light("e6e2e0",.76,"fff0d2",1.25,Vector3(-.55,-.5,0))
	man(Vector3.ZERO,-.22,{"rod":Vector3(-.62,2.05,.5)})
	shots=[[Vector3(.0,1.75,7.),Vector3(-.03,1.78,0),15.]]

# What is behind him.
func badge_back():
	light("4f8a98",.5,"ffcf9a",.5,Vector3(-.5,2.6,0))
	sky("1c5a72","ffb877",.62,{"sun":Vector2(.5,.36),"sun_color":"ffe3a0","sun_size":.24,"glow":.55,"clouds":.3})
	water("1d5f70","f0a873",{"shine":"ffe2a6","lamp":Vector2(0,-50),"lamp_wide":9.,"shine_amount":.5,"reach":30.})
	haze("2a6a78",4,30,1.1)
	legend(7,Vector3(0,-1.1,-7.5),PI,1.12,.6,false)
	for s in [-1,1]:halo(Vector3(s*.79,4.5,-5.2),1.,"ffe870",.85)
	shots=[[Vector3(0,2.3,9.),Vector3(0,2.75,-3.),33.]]
