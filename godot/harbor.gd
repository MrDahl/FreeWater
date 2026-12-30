extends Node3D
const Landscape=preload("res://scenery.gd")
const Fish=preload("res://fish.gd")
const HOME=Vector3(1,0,6)
const FILE="user://harbor.save"
const COST=[5,10,20]
const NAMES=["Fishing hut","Workshop","Lighthouse"]
const STEPS=["Tap a floating log to sail over and collect wood.","Open Build and repair your fishing hut.","Tap Cast, choose water, then tap Hook on a bite.","Open Market and sell your catch.","Visit another coast via Travel."]
var data={"coins":10000,"wood":0,"xp":0,"stage":0,"area":0,"levels":[0,0,0],"bag":[],"journal":{},"rate":5,"boost":3,"yield":5,"orders":[0,0,0,0],"totals":[0,0,0,0]}
var cam=Camera3D.new()
var land=Landscape.new()
var boat=Node3D.new()
var ui=CanvasLayer.new()
var surface=ShaderMaterial.new()
var target=HOME
var logs=[]
var fish=[]
var wake=[]
var elapsed=0.0
const Rod=preload("res://angling.gd")
var rig=Rod.new()
var tackle=preload("res://tackle.gd").new()
var meter
var hooked=-1
var menu
var info
var hint
var note
var skip
var cast
var hud
var goal
var notice=0.
var test=false
var angle=0.
var calm=false

func _ready():
	var args=OS.get_cmdline_user_args()
	test=args.has("test") or args.has("preview")
	if not test and FileAccess.file_exists(FILE):
		var f=FileAccess.open(FILE,FileAccess.READ)
		if f:
			var loaded=f.get_var()
			if loaded is Dictionary: data.merge(loaded,true)
	Engine.max_fps=60
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("f1faff")
	env.ambient_light_energy=.48
	cam.environment=env
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=24.5
	cam.rotation_degrees=Vector3(-43,-19,0)
	add_child(cam)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-49,-35,0)
	sun.light_energy=.46
	sun.light_color=Color("fff3db")
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=72
	sun.shadow_opacity=.47
	add_child(sun)
	var sea=MeshInstance3D.new()
	sea.mesh=PlaneMesh.new()
	sea.mesh.size=Vector2(210,210)
	surface.shader=preload("res://sea.gdshader")
	surface.set_shader_parameter("coast",land.coast)
	sea.material_override=surface
	add_child(sea)
	add_child(boat)
	land.boat(boat)
	land.root=self
	add_child(tackle)
	goal=land.part(Vector3.ZERO,Vector3(.83,.04,.83),"fff7a4","post")
	for i in 12:
		wake.append(land.part(Vector3.ZERO,Vector3.ONE,"b6c9bf","post"))
	for i in 15:
		fish.append(land.part(Vector3.ZERO,Vector3(.21,.02,.72),"405f65","rock"))
	for i in 12:
		var obj=Node3D.new()
		add_child(obj)
		land.root=obj
		for j in 3:
			land.part(Vector3(0,0,.33*(j-1)),Vector3(.37,1.98,.37),"946c49","post",Vector3(0,0,PI/2))
		for side in [-1,1]:
			land.part(Vector3(side*.53,0,0),Vector3(.15,.43,1.12),"ffe89a")
		land.part(Vector3(0,.98,0),Vector3(.44,.55,.44),"e8bb6b","cone",Vector3(PI,0,0))
		logs.append(obj)
	add_child(ui)
	setup_ui()
	travel(data.area)
	follow()
	if args.has("test"): run_tests.call_deferred()
	if args.has("preview"): capture.call_deferred()

func follow():
	cam.position=boat.position+Vector3(-.8,0,-5.7)+cam.basis.z*46.0

func rebuild():
	if land.get_parent():remove_child(land)
	land.queue_free()
	land=Landscape.new()
	add_child(land)
	land.populate(data.area,data.levels)
	surface.set_shader_parameter("deep_color",[Vector3(.28,.43,.50),Vector3(.24,.39,.39),Vector3(.32,.44,.55),Vector3(.37,.40,.48)][data.area])

func travel(area):
	close()
	data.area=area
	boat.position=HOME
	target=HOME
	rig.reset()
	for i in logs.size():
		var p=[Vector2(7,5),Vector2(-10,6),Vector2(4,12),Vector2(-6,13),Vector2(11,-4),Vector2(-17,-8),Vector2(18,9),Vector2(-15,19),Vector2(6,-18),Vector2(25,-3),Vector2(-23,-17),Vector2(29,15)][i]
		logs[i].position=Vector3(p.x,.29,p.y)
		logs[i].visible=true
	for w in wake:w.visible=false
	rebuild()
	if data.stage==4 and area!=0: data.stage=5
	save()

func save():
	if not test:
		var f=FileAccess.open(FILE,FileAccess.WRITE)
		if f: f.store_var(data)
		else: say("Storage unavailable")
	refresh()

func skin(color,r=19):
	var s=StyleBoxFlat.new()
	s.bg_color=Color(color)
	s.set_corner_radius_all(r)
	s.content_margin_left=18
	s.content_margin_right=18
	s.content_margin_top=8
	s.content_margin_bottom=8
	s.shadow_size=3
	s.shadow_color=Color("09283830")
	return s

func button(parent,title,action,gold=false):
	var b=Button.new()
	b.text=title
	b.custom_minimum_size=Vector2(0,58)
	b.add_theme_font_size_override("font_size",21)
	for k in ["normal","hover","pressed","focus"]:
		b.add_theme_stylebox_override(k,skin(("dfb875" if gold else "30473eee") if k!="pressed" else "637961"))
		b.add_theme_color_override("font_"+("color" if k=="normal" else k+"_color"),Color("343a30" if gold else "fff9ec"))
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func label(parent,title,size=20):
	var l=Label.new()
	l.text=title
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color("f6ecd6"))
	l.add_theme_stylebox_override("normal",skin("30473ee8"))
	parent.add_child(l)
	return l

func setup_ui():
	hud=Control.new()
	ui.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var top=VBoxContainer.new()
	hud.add_child(top)
	top.position=Vector2(44,17)
	info=label(top,"")
	hint=label(top,"",19)
	note=label(top,"",19)
	note.visible=false
	meter=ProgressBar.new()
	top.add_child(meter)
	meter.custom_minimum_size=Vector2(350,17)
	meter.show_percentage=false
	meter.add_theme_stylebox_override("background",skin("273d37",6))
	meter.hide()
	var right=VBoxContainer.new()
	hud.add_child(right)
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.position=Vector2(hud.size.x-203,17)
	button(right,"Settings",settings)
	skip=button(right,"Skip guide",finish)
	var bottom=HBoxContainer.new()
	hud.add_child(bottom)
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.position=Vector2(44,hud.size.y-82)
	bottom.add_theme_constant_override("separation",10)
	button(bottom,"Home",func(): travel(data.area))
	button(bottom,"Build",build_menu)
	button(bottom,"Market",market)
	button(bottom,"Journal",journal)
	button(bottom,"Travel",destinations)
	cast=button(hud,"Cast",fishing,true)
	cast.custom_minimum_size=Vector2(168,76)
	cast.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cast.position=hud.size-Vector2(211,99)
	cast.add_theme_font_size_override("font_size",26)

func refresh():
	info.text="%s    •    %d coins     %d wood     %d XP     %d fish" % [Fish.PLACES[data.area],data.coins,data.wood,data.xp,data.bag.size()]
	skip.visible=data.stage<5
	hint.visible=skip.visible
	if skip.visible:hint.text="Finn   /   "+STEPS[data.stage]
	cast.text=["Cast","Cancel","Cancel","Reel in","Hook!","Hold reel"][rig.phase]
	meter.visible=rig.phase==Rod.Phase.FIGHT

func say(msg):
	note.text=msg
	note.visible=true
	notice=4.

func finish():
	data.stage=5
	save()

func close():
	if is_instance_valid(menu):
		menu.queue_free()
		menu=null
	hud.show()

func panel(title):
	close()
	rig.reset()
	refresh()
	hud.hide()
	menu=ColorRect.new()
	menu.color=Color("23352eb0")
	ui.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box=VBoxContainer.new()
	menu.add_child(box)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.size=Vector2(680,574)
	box.position=(menu.size-box.size)/2
	box.add_theme_constant_override("separation",8)
	var bar=HBoxContainer.new()
	box.add_child(bar)
	var nameplate=label(bar,title,24)
	nameplate.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button(bar,"Back",close,true)
	return box

func build_menu():
	var b=panel("Home Island   •   %d wood"%data.wood)
	var effects=["Bites arrive twice as fast","Collect twice as much wood","Double your fish sales"]
	for i in 3:
		label(b,effects[i])
		var txt="Built" if data.levels[i] else "%d wood"%COST[i]
		var btn=button(b,NAMES[i]+"   /   "+txt,construct.bind(i),data.levels[i]==0 and data.wood>=COST[i])
		btn.disabled=data.levels[i]>0

func construct(i):
	if data.levels[i]:return
	if data.wood<COST[i]:
		close()
		say("Gather %d more wood."%(COST[i]-data.wood))
		return
	data.levels[i]=1
	data.wood-=COST[i]
	if data.stage==1 and i==0:data.stage=2
	travel(data.area)
	say(NAMES[i]+" complete!")

func market():
	var b=panel("Fish market   •   %d coins"%data.coins)
	var total=0
	for f in data.bag:total+=f.price
	total*=data.rate*(1+data.levels[2])
	label(b,"%d fish in your hold"%data.bag.size())
	button(b,"Sell all   /   %d coins"%total,func():
		if data.bag.is_empty():return
		data.bag.clear()
		data.coins+=total
		if data.stage==3:data.stage=4
		close()
		save()
		say("Sold for %d coins"%total),true)
	for i in 4:
		var n=data.orders[i]
		if n>=3:continue
		var goal_count=[2,5,10][n]
		var text="%s   •   %d/%d caught   /   Claim %d coins"%[Fish.PLACES[i],data.totals[i],goal_count,500*(n+1)]
		var btn=button(b,text,claim.bind(i))
		btn.disabled=data.totals[i]<goal_count

func claim(i):
	data.orders[i]+=1
	data.coins+=500*data.orders[i]
	save()
	market()

func destinations():
	var b=panel("Travel   /   Free passage")
	for i in 4:button(b,Fish.PLACES[i],travel.bind(i),data.area==i)

func journal():
	var b=panel("Journal   /   %s   •   %d of 32"%[Fish.PLACES[data.area],data.journal.size()])
	for i in 8:
		var species=Fish.STOCK[data.area*8+i]
		label(b,species+"     •     "+str(data.journal.get(species,0))+" caught")

func settings():
	var b=panel("Relax settings")
	for pair in [["rate","Sale multiplier"],["boost","XP multiplier"],["yield","Wood per bundle"]]:
		button(b,"%s    ×%d"%[pair[1],data[pair[0]]],change.bind(pair[0]))
	button(b,"Add 10,000 coins",func():data.coins+=10000;save();close())
	button(b,"Restart guide",func():data.stage=2 if data.levels[0] else 0; save();close())
	button(b,"Steady boat   /   "+("On" if calm else "Off"),func():calm=not calm;settings())

func change(key):
	var values=[1,2,3,5,10,25]
	data[key]=values[(values.find(data[key])+1)%values.size()]
	save()
	settings()

func fishing():
	match rig.phase:
		Rod.Phase.IDLE:
			target=boat.position
			rig.aim(boat.position)
			say("Tap open water to cast")
		Rod.Phase.BITE:
			hooked=randi_range(0,7)
			rig.hook(1.0+hooked*.044)
		Rod.Phase.FIGHT:
			return
		_:
			rig.reset()
			say("Line retrieved")
	refresh()

func launch_at(point):
	var offset=point-boat.position
	if offset.length()<2.8:
		say("Aim a little farther away")
		return
	var end=boat.position+offset.limit_length(10.)
	for i in range(1,21):
		var p=boat.position.lerp(end,i/20.)
		for v in land.coast:
			var d=Vector2(p.x-v.x,p.z-v.y)
			if v==land.coast[0]:d.x*=.8
			if d.length()<v.z+.1 or (abs(p.x+3)<1.25 and p.z>0 and p.z<7.5):
				say("Choose clear water away from the pier")
				return
	angle=atan2(-offset.x,-offset.z)
	rig.launch(end,randf_range(2.,4.)/(1+data.levels[0]))
	say("Watch the float…")
	refresh()

func tick_fishing(dt,held):
	var before=rig.phase
	var result=rig.tick(dt,held)
	if before!=rig.phase:refresh()
	if rig.phase==Rod.Phase.BITE and before!=rig.phase:say("A bite! Tap Hook!")
	if rig.phase==Rod.Phase.FIGHT:
		meter.value=rig.tension*100
		var danger=rig.tension>.68
		var tint="d5774c" if danger else "b9c982"
		if meter.get_meta("tone","")!=tint:
			meter.set_meta("tone",tint)
			meter.add_theme_stylebox_override("fill",skin(tint,6))
		var advice="Release to ease tension" if danger else ("Fish pulling!" if rig.surge() else "Hold reel to pull")
		say("%s   •   %.1f m   •   Tension %d%%"%[advice,rig.distance,meter.value])
	if result==Rod.Result.BROKEN:say("Line snapped. Cast again.")
	if result==Rod.Result.MISSED:say("It got away")
	if result==Rod.Result.LANDED:
		var id=hooked
		var species=Fish.STOCK[data.area*8+id]
		var weight=randf_range(.4,2.4)*(id+1)
		data.bag.append({"name":species,"price":roundi(6+weight*4)})
		data.xp+=data.boost*(5+id)
		data.journal[species]=data.journal.get(species,0)+1
		data.totals[data.area]+=1
		if data.stage==2:data.stage=3
		say("%s   •   %.2f kg"%[species,weight])
		save()
	tackle.display(rig,boat.position+Vector3.UP*1.41+rig.direction*.34)

func _unhandled_input(event):
	if menu:return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if rig.phase==Rod.Phase.BITE:
			fishing()
			return
		var ray=cam.project_ray_origin(event.position)
		var p=Plane(Vector3.UP,0).intersects_ray(ray,cam.project_ray_normal(event.position))
		if p==null:return
		if rig.phase==Rod.Phase.AIM:
			launch_at(p)
			return
		if rig.phase!=Rod.Phase.IDLE:return
		for obj in logs:
			if obj.visible and obj.position.distance_to(p)<2.3:
				target=obj.position*Vector3(1,0,1)
				return
		if Vector2(p.x+3,p.z+4).length()<7.:
			build_menu()
			return
		target=p.limit_length(42)
		for v in land.coast:
			var c=Vector3(v.x,0,v.y)
			if target.distance_to(c)<v.z+1:
				target=c+(target-c).normalized()*(v.z+1)

func collect(obj):
	obj.hide()
	var amount=data["yield"]*(1+data.levels[1])
	data.wood+=amount
	if data.stage==0 and data.wood>=5:data.stage=1
	say("+%d wood"%amount)
	save()

func _process(dt):
	elapsed+=dt
	notice-=dt
	if notice<0:note.visible=false
	if rig.phase==Rod.Phase.AIM:say("Tap open water to cast")
	tick_fishing(minf(dt,.1),cast.button_pressed)
	var delta_pos=target-boat.position
	var moving=delta_pos.length()>.12 and not menu
	if moving:
		var next=boat.position.move_toward(target,dt*7)
		for v in land.coast:
			var c=Vector3(v.x,0,v.y)
			var stretch=1.25 if v==land.coast[0] else 1.
			var d=(next-c)/Vector3(stretch,1,1)
			if d.length()<v.z+.62:
				next=c+d.normalized()*(v.z+.62)*Vector3(stretch,1,1)
				if next.distance_to(boat.position)<.01:target=next
		boat.position=next
		angle=lerp_angle(angle,atan2(-delta_pos.x,-delta_pos.z),minf(1,dt*7))
	boat.rotation=Vector3(0,angle,0 if calm else sin(elapsed*2.7)*.043)
	goal.visible=moving
	goal.position=target+Vector3.UP*.04
	for i in wake.size():
		var w=wake[i]
		w.visible=moving
		var t=fmod(elapsed*1.35+floor(i*.5)/6.,1.)
		w.position=boat.position+Vector3((.61+t*1.39)*(1 if i%2 else -1),.04,1.+t*3.1).rotated(Vector3.UP,angle)
		w.scale=Vector3(.45*(1-t),.03,.82*(1-t))
	for i in logs.size():
		var obj=logs[i]
		obj.position.y=.24+.055*sin(elapsed*2+i)
		obj.rotation.y=i*2.4+.12*sin(elapsed+i)
		if obj.visible and boat.position.distance_to(obj.position)<1.9:collect(obj)
	for i in fish.size():
		var a=elapsed*.49+i*.28
		var o=fish[i]
		o.position=Vector3(10-(i/5)*7+cos(a)*2.6,.027,9+(i/5)*3+sin(a)*1.6)
		o.rotation.y=-a
	follow()

func capture():
	await get_tree().create_timer(.7).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/harbor.png")
	data.levels=[1,1,1]
	data.stage=5
	travel(0)
	await get_tree().create_timer(.6).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/village.png")
	fishing()
	launch_at(Vector3(8,0,7))
	tick_fishing(.7,false)
	tick_fishing(3.,false)
	fishing()
	tick_fishing(.9,true)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/fight.png")
	get_tree().quit()

func run_tests():
	assert(hud.get_rect().encloses(cast.get_rect()))
	collect(logs[0])
	assert(data.stage==1 and data.wood==5)
	construct(0)
	assert(data.levels[0]==1 and data.wood==0)
	fishing()
	launch_at(Vector3(-3,0,5))
	assert(rig.phase==Rod.Phase.AIM)
	launch_at(Vector3(8,0,8))
	for i in 200:
		tick_fishing(.05,false)
		if rig.phase==Rod.Phase.BITE:break
	fishing()
	for i in 600:
		tick_fishing(.05,rig.tension<.65)
		if rig.phase==Rod.Phase.IDLE:break
	assert(data.bag.size()==1 and data.stage==3)
	market()
	menu.get_child(0).get_child(2).pressed.emit()
	assert(data.coins>10000 and data.stage==4)
	travel(1)
	assert(data.stage==5)
	journal()
	build_menu()
	settings()
	destinations()
	close()
	var sim=Rod.new()
	sim.aim(HOME)
	sim.launch(HOME+Vector3.RIGHT*10,1.)
	sim.tick(1.,false)
	sim.tick(1.,false)
	assert(sim.tick(5.,false)==Rod.Result.MISSED)
	sim.aim(HOME)
	sim.launch(HOME+Vector3.RIGHT*10,1.)
	sim.tick(1.,false)
	sim.tick(1.,false)
	sim.hook(1.25)
	for i in 100:
		if sim.tick(.05,true)==Rod.Result.BROKEN:break
	assert(sim.phase==Rod.Phase.IDLE and sim.distance>1.25)
	assert(data.bag.is_empty())
	print("HARBOR_TEST_OK")
	get_tree().quit()
