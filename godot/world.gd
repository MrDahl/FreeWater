extends Node3D
# Everything you see: light, camera, water, land, boat and floating supplies.
# Game rules live in harbor.gd. Keep the functions below when the scenery changes.
const Landscape=preload("res://scenery.gd")
const Quality=preload("res://quality.gd")
const Weld=preload("res://weld.gd")
const HOME=Vector3(1,0,6)
var cam=Camera3D.new()
var land=Landscape.new()
var boat=Node3D.new()
var hull=Node3D.new()
var boat_level=-1
var angler=preload("res://angler.gd").new()
var surface=ShaderMaterial.new()
var logs=[]
var wake=[]
var churned=0. # How much foam there is behind the boat, 0 to 1
var last=0.
var goal
var sea=MeshInstance3D.new()
var zoom=0.
var focus=Vector3.ZERO

func setup():
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("f1faff")
	env.ambient_light_energy=.86
	cam.environment=env
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=24.5
	cam.rotation_degrees=Vector3(-43,-19,0)
	add_child(cam)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-49,-35,0)
	sun.light_energy=1.35
	sun.light_color=Color("fff3db")
	# No shadow map. With one, the phone draws the whole world twice. Soft shadows are painted
	# on the ground by shore.gd instead, and on the water by float_shadow.
	add_child(sun)
	sea.mesh=PlaneMesh.new()
	sea.mesh.size=Vector2(210,210)
	sea.mesh.subdivide_width=69
	sea.mesh.subdivide_depth=69
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.shader=preload("res://sea.gdshader")
	surface.set_shader_parameter("grain",Quality.grain())
	# Draw the tinted surface before the transparent fish shadows and ripples.
	surface.render_priority=-10
	sea.material_override=surface
	add_child(sea)
	add_child(boat)
	boat.add_child(hull)
	fit_boat(0)
	float_shadow(boat,Vector2(3.,5.2)).position=Vector3(0,.03,0)
	add_child(angler)
	angler.setup(land)
	land.root=self
	goal=land.part(Vector3.ZERO,Vector3(.83,.04,.83),"fff7a4","post")
	var foam=MeshInstance3D.new()
	foam.mesh=PlaneMesh.new()
	foam.mesh.size=Vector2(6,6.4)
	foam.material_override=ShaderMaterial.new()
	foam.material_override.shader=preload("res://wake.gdshader")
	add_child(foam)
	wake.append(foam)
	for i in 4:
		var obj=Node3D.new()
		add_child(obj)
		land.root=obj
		for j in 3:
			land.part(Vector3(0,0,.33*(j-1)),Vector3(.37,1.98,.37),"946c49","post",Vector3(0,0,PI/2))
		for side in [-1,1]:
			land.part(Vector3(side*.53,0,0),Vector3(.15,.43,1.12),"ffe89a")
		land.part(Vector3(0,.98,0),Vector3(.44,.55,.44),"e8bb6b","cone",Vector3(PI,0,0))
		Weld.join(obj)
		float_shadow(obj,Vector2(3.,2.2)).position=Vector3(.25,-.2,-.35)
		logs.append(obj)

# Lean in on the float while the line is out, ease back when it is home.
# close_up runs from 0 to 1 and middle is halfway from the boat to the float.
var wide=0. # Steps back for the very large ones
func follow(dt=1.,close_up=0.,middle=Vector3.ZERO,about=boat.position,giant=0.):
	zoom=lerpf(zoom,close_up,minf(1,dt*2.6))
	wide=lerpf(wide,giant,minf(1,dt*1.8))
	if close_up>0 or giant>0:focus=focus.lerp(middle,minf(1,dt*3))
	cam.size=lerpf(24.5,16.5,zoom)+2.5*wide
	sea.position=Vector3(snappedf(about.x,3.),0,snappedf(about.z,3.)) # One square of the sheet at a time
	cam.position=about+focus*maxf(zoom,wide)+Vector3(-.8,0,-5.7)*(1-maxf(zoom,wide))+cam.basis.z*36.0

# A soft dark patch on the water under a boat or a log.
static var smudge
func float_shadow(node,size):
	if smudge==null:
		smudge=ShaderMaterial.new()
		smudge.shader=Shader.new()
		smudge.shader.code="shader_type spatial;render_mode unshaded,depth_draw_never;void fragment(){float d=length(UV-.5)*2.;ALBEDO=vec3(.03,.1,.13);ALPHA=.34*(1.-smoothstep(.45,1.,d));}"
	var o=MeshInstance3D.new()
	o.mesh=PlaneMesh.new()
	o.mesh.size=size
	o.material_override=smudge
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(o)
	return o

# Called at the start, and whenever the choice in Settings changes.
func set_quality():
	Quality.apply(get_viewport())
	surface.set_shader_parameter("sparkle",Quality.now().detail)

var depth_maps={}

# Keep the boat transform and Claude's fittings intact when changing hulls.
func fit_boat(level):
	if level==boat_level:return
	boat_level=level
	for piece in hull.get_children():piece.free()
	var previous=land.root
	land.boat(hull,level)
	Weld.join(hull)
	land.root=previous

func rebuild(area,levels,hut_level=0):
	if land.get_parent():remove_child(land)
	land.queue_free()
	land=Landscape.new()
	add_child(land)
	land.populate(area,levels,hut_level)
	var rect=land.lake.DEPTH_RECT
	if not depth_maps.has(area):
		depth_maps[area]=ImageTexture.create_from_image(land.lake.depth_map())
	surface.set_shader_parameter("bank_depth",depth_maps[area])
	surface.set_shader_parameter("open_sea",area==4)
	surface.set_shader_parameter("depth_rect",Vector4(rect.position.x,rect.position.y,rect.size.x,rect.size.y))
	surface.set_shader_parameter("deep_color",[Vector3(.34,.49,.56),Vector3(.29,.48,.47),Vector3(.25,.44,.57),Vector3(.31,.41,.37),Vector3(.13,.28,.40)][area])

func restore_supplies(wood,now):
	for i in logs.size():
		var p=land.lake.supplies[i]
		logs[i].position=Vector3(p.x,.29,p.y)
		logs[i].visible=preload("res://water_state.gd").wood_ready(wood,i,now)
	for w in wake:w.visible=false

func sea_point(screen):
	return Plane(Vector3.UP,0).intersects_ray(cam.project_ray_origin(screen),cam.project_ray_normal(screen))

# Tapping the home shore opens Build.
func is_home(p):
	return land.lake.area==0 and Rect2(-14,-8,16,10).has_point(Vector2(p.x,p.z)) and land.is_land(p,0)

func animate(elapsed,moving,target,angle):
	if land.lake.area==4:surface.set_shader_parameter("sea_time",elapsed)
	if land.camp:land.camp.animate(elapsed)
	goal.visible=moving
	goal.position=target+Vector3.UP*.04
	# The foam comes as he sets off and fades when he stops.
	churned=move_toward(churned,1. if moving else 0.,clampf(elapsed-last,0,.1)*1.8)
	last=elapsed
	for w in wake:
		w.visible=churned>0.
		w.position=boat.position+Vector3(0,.045,3.9).rotated(Vector3.UP,angle)
		w.rotation.y=angle
		w.material_override.set_shader_parameter("strength",churned)
		w.material_override.set_shader_parameter("run",fmod(elapsed,900.))
	for i in logs.size():
		var obj=logs[i]
		obj.position.y=.24+.055*sin(elapsed*2+i)
		obj.rotation.y=i*2.4+.12*sin(elapsed+i)
