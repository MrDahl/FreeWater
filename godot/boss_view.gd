extends Control
# One of the legends in 3D on a card, turning a little from side to side.
const Boss=preload("res://boss.gd")
var id=5
var boss=Boss.new()
var time=0.
var view=SubViewport.new()

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	view.own_world_3d=true
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.msaa_3d=Viewport.MSAA_4X
	view.size=Vector2i(size*1.6)
	add_child(view)
	var picture=TextureRect.new()
	picture.texture=view.get_texture()
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	picture.size=size
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	# Height of the picture in metres, and where its middle is
	cam.size=[9.8,11.4,12.][id-5]
	view.add_child(cam)
	cam.current=true
	cam.look_at_from_position(Vector3(0,[7.5,8.,6.][id-5],20),Vector3(0,[.2,2.5,3.8][id-5],0))
	var world=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color(0,0,0,0)
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("dfe6e0")
	world.environment.ambient_light_energy=.75
	view.add_child(world)
	var sun=DirectionalLight3D.new()
	sun.rotation=Vector3(-.85,-.55,0)
	sun.light_energy=1.15
	sun.light_color=Color("fff3dc")
	view.add_child(sun)
	view.add_child(boss)
	boss.become(id)
	boss.scale=Vector3.ONE
	boss.foam.hide()
	boss.up=1.
	boss.want=1.
	_process(0.)

func _process(dt):
	time+=dt
	boss.animate(dt)
	for o in boss.spray:o.hide()
	boss.rotation.y=(PI*.5 if id==5 else PI)+.35*sin(time*.7)+(.45 if id==5 else 0.)
