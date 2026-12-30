extends Node3D
# The game itself: sailing, input, progress and prices. It ties the other scripts together.
const Fish=preload("res://fish.gd")
const Rod=preload("res://rod.gd")
const World=preload("res://world.gd")
const Menus=preload("res://menus.gd")
const Save=preload("res://save.gd")
const Checks=preload("res://checks.gd")
const COST=[5,10,20]
const PIER_FISH=3 # Catches from the pier before Finn lends you his boat
const NAMES=["Fishing hut","Workshop","Lighthouse"]
var data=Save.DEFAULTS.duplicate(true)
var world=World.new()
var rod=Rod.new()
var menus=Menus.new()
var boat
var target=World.HOME
var elapsed=0.
var angle=0.
var dragging=false
var heading=World.HOME
var nearest=INF
var stalled=0.
var test=false
var gift=false
var calm=false
var local_water=preload("res://water_state.gd").new()
var loaded_area=-1

func _ready():
	var args=OS.get_cmdline_user_args()
	test=args.has("test") or args.has("preview")
	if not test:data=Save.read()
	Engine.max_fps=60
	add_child(world)
	world.setup()
	boat=world.boat
	add_child(rod)
	rod.setup(world.cam,boat,world.land)
	rod.angler=world.angler
	rod.caught.connect(landed)
	rod.message.connect(menus.say)
	rod.changed.connect(menus.refresh)
	add_child(menus)
	menus.setup(self)
	travel(data.area)
	world.follow(1.,0.,Vector3.ZERO,rod.stand)
	if test:
		var checks=Checks.new()
		checks.game=self
		add_child(checks)
		if args.has("test"):checks.run_tests.call_deferred()
		else:checks.capture.call_deferred()

func travel(area):
	menus.close()
	if area==loaded_area or (area!=0 and not data.boat):return
	if loaded_area>=0:local_water.store_school(rod.school)
	loaded_area=area
	data.area=area
	local_water.enter(data,area)
	boat.position=World.HOME
	target=World.HOME
	world.rebuild(area,data.levels)
	rod.land=world.land
	rod.water=area
	rod.sit(not data.boat)
	var now=Time.get_unix_time_from_system()
	world.restore_supplies(local_water.wood,now)
	local_water.restore_school(rod,boat.position,now)
	if data.stage==4 and area!=0: data.stage=5
	save()

func home():
	menus.close()
	boat.position=World.HOME
	target=World.HOME

func save():
	local_water.store_school(rod.school)
	if not test and not Save.write(data):menus.say("Storage unavailable")
	menus.refresh()

# The pier is only at Forest Lake, and the boat has to be close to it.
func can_sit():
	return data.area==0 and data.boat and not rod.seated and boat.position.distance_to(World.HOME)<6

func sit_down():
	if not can_sit():return
	target=boat.position
	rod.sit(true)
	menus.refresh()

func board():
	if not rod.seated:return true
	if not data.boat:
		menus.say("Catch %d fish from the pier, and Finn lends you his boat."%PIER_FISH)
		return false
	rod.sit(false)
	menus.refresh()
	return true

# Runs when a catch has been put away.
func put_away():
	if gift:menus.say("Finn: You have the touch! Take my boat. Tap the water to sail.")
	gift=false

func finish():
	data.stage=5
	data.boat=true
	save()

func sell(total):
	if data.bag.is_empty():return
	data.bag.clear()
	data.coins+=total
	if data.stage==3:data.stage=4
	menus.close()
	save()
	menus.say("Sold for %d coins"%total)

func construct(i):
	if data.levels[i]:return
	if data.wood<COST[i]:
		menus.close()
		menus.say("Gather %d more wood."%(COST[i]-data.wood))
		return
	data.levels[i]=1
	data.wood-=COST[i]
	if data.stage==1 and i==0:data.stage=2
	menus.close()
	if data.area==0:
		world.rebuild(data.area,data.levels)
		rod.land=world.land
	save()
	menus.say(NAMES[i]+" complete!")

func claim(i):
	data.orders[i]+=1
	data.coins+=500*data.orders[i]
	save()
	menus.market()

func change(key):
	var values=[1,2,3,5,10,25]
	data[key]=values[(values.find(data[key])+1)%values.size()]
	save()
	menus.settings()

func landed(id,weight):
	var species=Fish.info(data.area,id).name
	var fresh=not data.journal.has(species)
	data.bag.append({"name":species,"price":roundi(6+weight*4)})
	data.xp+=data.boost*(5+id)
	data.journal[species]=data.journal.get(species,0)+1
	data.totals[data.area]+=1
	var before=data.best.get(species,0.)
	data.best[species]=maxf(weight,before)
	if data.stage==2:data.stage=3
	if not data.boat and data.totals[0]>=PIER_FISH:
		data.boat=true
		gift=true
	save()
	var news="New species!" if fresh else ""
	if not fresh and before>0 and weight>before:news="New record!   Before: "+Fish.grams(before)
	menus.show_catch(data.area,id,weight,news,data.bag[-1].price*data.rate*(1+data.levels[2]))

func start_aim():
	target=boat.position
	rod.quick=1.+data.levels[0]
	rod.begin_aim()

# Keyboard and controller: the button aims and throws straight ahead, then pulls.
func cast_key():
	if rod.state==Rod.IDLE:start_aim()
	elif rod.state==Rod.AIM:rod.throw()

func collect(obj):
	if not obj.visible:return
	var amount=local_water.take(world.logs.find(obj),data.levels[1]>0,Time.get_unix_time_from_system())
	if amount==0:return
	obj.hide()
	data.wood+=amount
	if data.stage==0 and data.wood>=5:data.stage=1
	menus.say("+%d wood"%amount)
	save()

# While fishing every touch belongs to the rod, so a thumb can never open a menu mid-fight.
func _input(event):
	if not menus.is_open() and rod.state>Rod.AIM and event.is_action("ui_accept"):
		if event.is_pressed() and not event.is_echo():rod.press()
		elif not event.is_pressed():rod.release()
		get_viewport().set_input_as_handled()
		return
	if menus.is_open() or not (event is InputEventMouseButton or event is InputEventMouseMotion):return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:return
	var on_button=menus.on_cast(event.position)
	var p=world.sea_point(event.position)
	if rod.state==Rod.IDLE:
		if not (event is InputEventMouseButton and event.pressed):return
		if on_button or (not menus.on_hud(event.position) and p!=null and rod.stand.distance_to(p)<1.9):
			start_aim()
			dragging=true
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if rod.state==Rod.AIM:
		var far=p!=null and not on_button and rod.stand.distance_to(p)>1.9
		if event is InputEventMouseMotion:
			if dragging and far:rod.aim_at(p)
		elif event.pressed:
			if on_button:rod.reset()
			else:
				dragging=true
				if far:rod.aim_at(p)
		else:
			if dragging and far:
				rod.aim_at(p)
				rod.throw()
			dragging=false
	elif event is InputEventMouseButton:
		if event.pressed:rod.press()
		else:rod.release()

func _unhandled_input(event):
	if menus.is_open():return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p=world.sea_point(event.position)
		if p==null:return
		if can_sit() and absf(p.x+3)<1.5 and p.z>2 and p.z<8:
			sit_down()
			return
		for obj in world.logs:
			if obj.visible and obj.position.distance_to(p)<2.3:
				if not board():return
				target=obj.position*Vector3(1,0,1)
				return
		if world.is_home(p):
			menus.build_menu()
			return
		if board():target=world.land.sail_target(p)

func _process(dt):
	elapsed+=dt
	if heading!=target:
		heading=target
		nearest=INF
		stalled=0.
	var delta_pos=target-boat.position
	var moving=delta_pos.length()>.12 and not menus.is_open()
	if moving:
		var next=world.land.steer(boat.position.move_toward(target,dt*7))
		# The nearest free spot can be across a cove. Never leap to it.
		if next.distance_to(boat.position)>dt*7+.06:next=boat.position
		# Held against the bank without getting closer: this is as near as it goes.
		var left=next.distance_to(target)
		if left<nearest-.04:
			nearest=left
			stalled=0.
		stalled+=dt
		if stalled>.6:target=next
		boat.position=next
		angle=lerp_angle(angle,atan2(-delta_pos.x,-delta_pos.z),minf(1,dt*7))
	boat.rotation=Vector3(0,angle,0 if calm else sin(elapsed*2.7)*.043)
	world.animate(elapsed,moving,target,angle)
	local_water.refresh(world.logs,boat,Time.get_unix_time_from_system())
	for obj in world.logs:
		if obj.visible and boat.position.distance_to(obj.position)<1.9:collect(obj)
	var close_up=0. if rod.state<Rod.WAIT else (.6 if rod.state==Rod.WAIT else 1.)
	world.follow(dt,close_up,(rod.spot-rod.stand)*.5,rod.stand)
	if not menus.is_open():rod.tick(dt)
	rod.draw(dt)
	menus.tick(dt)
