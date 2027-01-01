extends Node3D
# Finn by the fire at Forest Lake, from chapter 1. He keeps an eye on the boat.
const Builder=preload("res://people_boats.gd")
const Lakeside=preload("res://lakeside.gd")
# On the log to the left of the fire, close enough to warm his knees.
const SEAT=Lakeside.FIRE+Vector3(-1.29,0,.06)
const FACE=["dc9a6c","f1ece0","3f6e72","moustache"]
var body=MeshInstance3D.new()
var clock=0.

func _init():
	position=SEAT
	rotation.y=1.3
	body.mesh=shape(true)
	add_child(body)

# Sitting on a log, or standing as he does when he comes to visit.
static func shape(seated,reach={}):
	var b=Builder.new()
	b.batches=[[[],[],[],[]],[[],[],[],[]]]
	b.figure(null,FACE,0.,seated,reach)
	var up=Builder.SEAT_HIGH-.255 if seated else 0.
	# His knitted jumper and the red cap that he only takes off for large fish.
	for i in 3:b.part(null,"post",Vector3(0,up+.42+i*.17,0),Vector3(.75-i*.09,.055,.63-i*.075),"e6dfc8")
	b.part(null,"coat",Vector3(0,up+1.6,-.02),Vector3(.74,.4,.7),"b8452f")
	b.part(null,"post",Vector3(0,up+1.44,-.01),Vector3(.72,.12,.69),"953524")
	b.part(null,"ball",Vector3(0,up+1.83,-.03),Vector3.ONE*.17,"e6dfc8")
	# Coffee, in his hand.
	var mug=Vector3(.25,.82,.53) if seated else Vector3(.38,.52,.27)
	b.part(null,"post",mug,Vector3(.2,.24,.2),"e6dfc8")
	b.part(null,"post",mug+Vector3.UP*.125,Vector3(.16,.02,.16),"3b2618")
	var mesh=b.bake()
	b.free()
	return mesh

func animate(dt,data,boat):
	visible=data.chapter>0 and data.area==0
	if not visible:return
	clock+=dt
	# He looks at the fire, or at the boat when it is near.
	var way=boat-position
	var turn=clampf(atan2(way.x,way.z),1.,2.1) if way.length()<17 else 1.5
	rotation.y=lerp_angle(rotation.y,turn,minf(1,dt*1.6))
	body.scale.y=1.+.012*sin(clock*1.7)
	body.rotation.x=.03*sin(clock*.6)
