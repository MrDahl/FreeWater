extends Control
# A small theatre: one scene in 3D behind the words. sets.gd builds what stands on it.
# The camera is never quite still, and it moves on by itself when the next page shows the same place.
const Sets=preload("res://sets.gd")
const Quality=preload("res://quality.gd")
var which=""
var page=0
var data
var rise=.12 # How much of the picture the words cover. The scene is lifted that much
var view=SubViewport.new()
var picture=TextureRect.new()
var veil=ColorRect.new()
var cam=Camera3D.new()
var set_
var time=0.
var eye=Vector3.ZERO
var look=Vector3.ZERO
var fov=35.

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.msaa_3d=Viewport.MSAA_2X if Quality.level else Viewport.MSAA_DISABLED
	view.positional_shadow_atlas_size=0
	add_child(view)
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	picture.texture=view.get_texture()
	add_child(picture)
	veil.color=Color("10191c")
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	view.add_child(cam)
	cam.current=true
	resized.connect(fit)
	fit()
	if which!="":show_set(which,page)

func fit():
	picture.size=size
	veil.size=size
	# As sharp as the screen, but never more work than the lake itself.
	var sharp=get_viewport_transform().get_scale().x*[.6,.8,1.][Quality.level]
	view.size=Vector2i((size*sharp).max(Vector2(64,64)))

func show_set(name,n=0):
	if set_!=null and which==name:
		page=n
		return
	which=name
	page=n
	if set_!=null:
		view.remove_child(set_)
		set_.queue_free()
	set_=Sets.new()
	set_.stage=self
	set_.data=data
	view.add_child(set_)
	set_.build(name)
	var shot=set_.shot(n)
	eye=shot[0]
	look=shot[1]
	fov=shot[2]
	time=0.
	aim()
	set_.play(0.,0.)
	veil.color.a=1.
	create_tween().tween_property(veil,"color:a",0.,.6)

func _process(dt):
	if set_==null:return
	time+=dt
	var shot=set_.shot(page)
	var k=1.-exp(-dt*1.5)
	eye=eye.lerp(shot[0],k)
	look=look.lerp(shot[1],k)
	fov=lerpf(fov,shot[2],k)
	aim()
	set_.play(time,dt)

func aim():
	var far=eye.distance_to(look)
	var sway=Vector3(sin(time*.23)*.03,sin(time*.31)*.012,0)*far
	cam.look_at_from_position(eye+sway,look)
	# The lens is shifted, so what matters stands above the words and houses stay upright.
	var near=.15
	var high=2.*near*tan(deg_to_rad(fov)/2)
	cam.set_frustum(high,Vector2(0,-high*rise),near,260.)
