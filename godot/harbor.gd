extends Node3D
const Landscape=preload("res://scenery.gd")
const Fish=preload("res://fish.gd")
const Rod=preload("res://rod.gd")
const Gauge=preload("res://gauge.gd")
const HOME=Vector3(1,0,6)
const FILE="user://harbor.save"
const COST=[5,10,20]
const NAMES=["Fishing hut","Workshop","Lighthouse"]
const STEPS=["Tap a floating log to sail over and collect wood.","Open Build and repair your fishing hut.","Slide from Cast to the water and let go. Pull when the line runs!","Open Market and sell your catch.","Visit another coast via Travel."]
var data={"coins":10000,"wood":0,"xp":0,"stage":0,"area":0,"levels":[0,0,0],"bag":[],"journal":{},"rate":5,"boost":3,"yield":5,"orders":[0,0,0,0],"totals":[0,0,0,0]}
var cam=Camera3D.new()
var land=Landscape.new()
var boat=Node3D.new()
var ui=CanvasLayer.new()
var surface=ShaderMaterial.new()
var target=HOME
var logs=[]
var wake=[]
var elapsed=0.0
var rod=Rod.new()
var gauge=Gauge.new()
var bottom
var right
var dragging=false
var zoom=0.
var focus=Vector3.ZERO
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
	goal=land.part(Vector3.ZERO,Vector3(.83,.04,.83),"fff7a4","post")
	for i in 12:
		wake.append(land.part(Vector3.ZERO,Vector3.ONE,"b6c9bf","post"))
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
	add_child(rod)
	rod.setup(cam,boat,land)
	rod.caught.connect(landed)
	rod.message.connect(say)
	rod.changed.connect(refresh)
	add_child(ui)
	setup_ui()
	travel(data.area)
	follow()
	if args.has("test"): run_tests.call_deferred()
	if args.has("preview"): capture.call_deferred()

func follow(dt=1.):
	# Lean in on the float while the line is out, ease back when it is home.
	var close_up=0. if rod.state<Rod.WAIT else (.6 if rod.state==Rod.WAIT else 1.)
	zoom=lerpf(zoom,close_up,minf(1,dt*2.6))
	if close_up>0:focus=focus.lerp((rod.spot-boat.position)*.5,minf(1,dt*3))
	cam.size=lerpf(24.5,16.5,zoom)
	cam.position=boat.position+focus*zoom+Vector3(-.8,0,-5.7)*(1-zoom)+cam.basis.z*46.0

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
	for i in logs.size():
		var p=[Vector2(7,5),Vector2(-10,6),Vector2(4,12),Vector2(-6,13),Vector2(11,-4),Vector2(-17,-8),Vector2(18,9),Vector2(-15,19),Vector2(6,-18),Vector2(25,-3),Vector2(-23,-17),Vector2(29,15)][i]
		logs[i].position=Vector3(p.x,.29,p.y)
		logs[i].visible=true
	for w in wake:w.visible=false
	rebuild()
	rod.land=land
	rod.restock(boat.position)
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
	right=VBoxContainer.new()
	hud.add_child(right)
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.position=Vector2(hud.size.x-203,17)
	button(right,"Settings",settings)
	skip=button(right,"Skip guide",finish)
	bottom=HBoxContainer.new()
	hud.add_child(bottom)
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.position=Vector2(44,hud.size.y-82)
	bottom.add_theme_constant_override("separation",10)
	button(bottom,"Home",func(): travel(data.area))
	button(bottom,"Build",build_menu)
	button(bottom,"Market",market)
	button(bottom,"Journal",journal)
	button(bottom,"Travel",destinations)
	hud.add_child(gauge)
	gauge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gauge.size=Vector2(460,92)
	gauge.position=Vector2(hud.size.x-504,17)
	cast=button(hud,"Cast",cast_key,true)
	cast.custom_minimum_size=Vector2(168,76)
	cast.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cast.position=hud.size-Vector2(211,99)
	cast.add_theme_font_size_override("font_size",26)

func refresh():
	info.text="%s    •    %d coins     %d wood     %d XP     %d fish" % [Fish.PLACES[data.area],data.coins,data.wood,data.xp,data.bag.size()]
	skip.visible=data.stage<5
	hint.visible=skip.visible
	if skip.visible:hint.text="Finn   /   "+STEPS[data.stage]
	cast.text=["Cast","Cancel","","Wind in","Wait...","PULL!","Pull",""][rod.state]
	cast.visible=cast.text!=""
	var busy=rod.state!=Rod.IDLE
	bottom.visible=not busy
	right.visible=not busy
	gauge.visible=rod.state==Rod.FIGHT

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
	rod.reset()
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

func landed(id,weight):
	var species=Fish.STOCK[data.area*8+id]
	var fresh=not data.journal.has(species)
	data.bag.append({"name":species,"price":roundi(6+weight*4)})
	data.xp+=data.boost*(5+id)
	data.journal[species]=data.journal.get(species,0)+1
	data.totals[data.area]+=1
	if data.stage==2:data.stage=3
	say("%s%s   •   %.2f kg"%["New!   " if fresh else "",species,weight])
	save()

func start_aim():
	target=boat.position
	rod.quick=1.+data.levels[0]
	rod.begin_aim()

# Keyboard and controller: the button aims and throws straight ahead, then pulls.
func cast_key():
	if rod.state==Rod.IDLE:start_aim()
	elif rod.state==Rod.AIM:rod.throw()

func sea_point(screen):
	return Plane(Vector3.UP,0).intersects_ray(cam.project_ray_origin(screen),cam.project_ray_normal(screen))

# While fishing every touch belongs to the rod, so a thumb can never open a menu mid-fight.
func _input(event):
	if not menu and rod.state>Rod.AIM and event.is_action("ui_accept"):
		if event.is_pressed() and not event.is_echo():rod.press()
		elif not event.is_pressed():rod.release()
		get_viewport().set_input_as_handled()
		return
	if menu or not (event is InputEventMouseButton or event is InputEventMouseMotion):return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:return
	var on_button=cast.visible and cast.get_global_rect().has_point(event.position)
	var p=sea_point(event.position)
	if rod.state==Rod.IDLE:
		if not (event is InputEventMouseButton and event.pressed):return
		var over_hud=false
		for box in [bottom,right]:over_hud=over_hud or box.get_global_rect().has_point(event.position)
		if on_button or (not over_hud and p!=null and boat.position.distance_to(p)<1.9):
			start_aim()
			dragging=true
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if rod.state==Rod.AIM:
		var far=p!=null and not on_button and boat.position.distance_to(p)>1.9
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
	if menu:return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p=sea_point(event.position)
		if p==null:return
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
	follow(dt)
	if not menu:rod.tick(dt)
	rod.draw(dt)
	if gauge.visible:
		gauge.value=rod.tension
		gauge.running=rod.running
		gauge.metres=rod.spot.distance_to(boat.position)
		gauge.queue_redraw()

func capture():
	await get_tree().create_timer(.7).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/harbor.png")
	data.levels=[1,1,1]
	data.stage=5
	travel(0)
	await get_tree().create_timer(.6).timeout
	await shot("village")
	set_process(false)
	rod.rng.seed=7
	start_aim()
	rod.aim_at(boat.position+Vector3(7,0,1.5))
	run_for(.4)
	await shot("aim")
	rod.throw()
	run_for(.35)
	await shot("cast")
	while rod.state!=Rod.NIBBLE:run_for(.05)
	await shot("nibble")
	rod.quarry.weight=16.
	rod.quarry.id=6
	rod.quarry.node.scale=Vector3.ONE*2.4
	while rod.state!=Rod.BITE:run_for(.05)
	run_for(.3)
	await shot("bite")
	rod.press()
	while not (rod.running and rod.tension>.7):
		if rod.state!=Rod.FIGHT:break
		run_for(.05)
	await shot("fight")
	while rod.state==Rod.FIGHT:
		rod.held=not rod.running and rod.tension<.7
		run_for(.05)
	run_for(.35)
	await shot("landing")
	run_for(.6)
	await shot("caught")
	get_tree().quit()

func run_for(seconds):
	for i in roundi(seconds*60):_process(1/60.)

func shot(title):
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/%s.png"%title)

func touch(pos,down):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	e.position=pos
	get_viewport().push_input(e,true)

func slide(pos):
	var e=InputEventMouseMotion.new()
	e.position=pos
	get_viewport().push_input(e,true)

# Fights one fish. skill 0 only holds; 1 reacts late; 2 reads the fish well.
func duel(weight,skill):
	rod.reset()
	rod.quarry=rod.school[0]
	rod.quarry.weight=weight
	rod.spot=boat.position+Vector3(5,0,5)
	rod.quarry.pos=rod.spot
	rod.hook()
	var delay=.45 if skill==1 else .2
	var seen=0.
	var t=0.
	while rod.state==Rod.FIGHT and t<120:
		var relax=rod.running or rod.tension>(.88 if skill==1 else .75)
		seen=seen+1/60. if relax else 0.
		rod.held=skill==0 or seen<delay
		rod.time+=1/60.
		rod.tick_fight(1/60.)
		t+=1/60.
	var won=rod.state==Rod.LAND
	rod.reset()
	return [won,t]

func odds(weight,skill,n=40):
	var wins=0
	var total=0.
	for i in n:
		var r=duel(weight,skill)
		wins+=int(r[0])
		if r[0]:total+=r[1]
	return [wins/float(n),total/maxf(1,wins)]

func test_fishing():
	rod.rng.seed=42
	# Slide from the button to open water and let go: the float lands under the finger.
	var goal_pos=boat.position+Vector3(6,0,3)
	touch(cast.get_global_rect().get_center(),true)
	assert(rod.state==Rod.AIM)
	slide(cam.unproject_position(goal_pos))
	touch(cam.unproject_position(goal_pos),false)
	assert(rod.state==Rod.FLY and rod.spot.distance_to(goal_pos)<.05)
	run_for(.7)
	assert(rod.state==Rod.WAIT)
	# Winding in an empty line brings it home without a catch.
	rod.quarry=null
	rod.wait=99.
	touch(Vector2(500,300),true)
	run_for(3)
	touch(Vector2(500,300),false)
	assert(rod.state==Rod.IDLE and data.bag.is_empty())
	# Every direction works; land is refused.
	for i in 16:
		var a=i*TAU/16
		start_aim()
		rod.aim_at(boat.position+Vector3(sin(a),0,cos(a))*7)
		assert(absf(rod.aim.length()-7)<.01)
		assert(rod.aim_ok==rod.open_water(boat.position,boat.position+rod.aim))
		rod.reset()
	start_aim()
	rod.aim_at(Vector3(-3,0,-2))
	rod.throw()
	assert(rod.state==Rod.AIM)
	rod.reset()
	# A fish always comes, and pulling during a nibble scares it.
	for i in 12:
		start_aim()
		rod.aim_at(boat.position+Vector3(8,0,2).rotated(Vector3.UP,-i*.1))
		rod.throw()
		var t=0.
		while rod.state!=Rod.NIBBLE and t<30:
			run_for(.1)
			t+=.1
		assert(rod.state==Rod.NIBBLE)
		assert(cast.text=="Wait...")
		if i==0:
			rod.press()
			assert(rod.state==Rod.WAIT and rod.quarry==null)
			rod.release()
		else:
			while rod.state==Rod.NIBBLE:run_for(.05)
			assert(rod.state==Rod.BITE)
			if i==1:
				run_for(2.)
				assert(rod.state==Rod.WAIT)
			else:
				rod.press()
				assert(rod.state==Rod.FIGHT)
		rod.reset()
	print("weight   hold only      late player    good player  (win rate, seconds)")
	var table={}
	for w in [.5,2.,5.,10.,19.2]:
		table[w]=[odds(w,0),odds(w,1),odds(w,2)]
		print("%5.1f kg  "%w,"   ".join(table[w].map(func(o):return "%3d%% %5.1fs"%[o[0]*100,o[1]])))
	assert(table[.5][0][0]>.95)
	assert(table[19.2][0][0]<.05)
	assert(table[19.2][2][0]>.8)
	assert(table[19.2][1][0]<table[2.][1][0])
	assert(table[19.2][2][1]>table[.5][2][1]*3)

func run_tests():
	assert(hud.get_rect().encloses(cast.get_rect()))
	collect(logs[0])
	assert(data.stage==1 and data.wood==5)
	construct(0)
	assert(data.levels[0]==1 and data.wood==0)
	test_fishing()
	rod.quarry=rod.school[0]
	rod.state=Rod.LAND
	rod.clock=0.
	run_for(1.)
	assert(rod.state==Rod.IDLE)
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
	print("HARBOR_TEST_OK")
	get_tree().quit()
