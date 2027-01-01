extends Node
# Automated play used by the build: "-- test" checks the rules, "-- preview" takes pictures.
const Rod=preload("res://rod.gd")
const Fish=preload("res://fish.gd")
const Save=preload("res://save.gd")
const Progress=preload("res://progress.gd")
const Scrap=preload("res://scrap.gd")
const Quests=preload("res://quests.gd")
const Daytime=preload("res://daytime.gd")
const Story=preload("res://story.gd")
var game
var duel_rod=4 # Tests of the fight itself use the rod without a limit
var data:
	get:return game.data
var rod:
	get:return game.rod
var menus:
	get:return game.menus
var cam:
	get:return game.world.cam
var boat:
	get:return game.world.boat
var logs:
	get:return game.world.logs
var hud:
	get:return menus.hud
var cast:
	get:return menus.cast
var menu:
	get:return menus.menu

# Makes the pictures for the icon and the splash screen from the models in the game:
# godot --resolution 1928x864 -- art    They land in /tmp, and brand/ holds the finished ones.
func make_art():
	RenderingServer.render_loop_enabled=false
	await get_tree().create_timer(.3).timeout
	menus.hide()
	game.process_mode=Node.PROCESS_MODE_DISABLED
	var layer=CanvasLayer.new()
	add_child(layer)
	for name in ["badge","badge_back"]:
		var s=load("res://stage.gd").new()
		s.rise=0.
		layer.add_child(s)
		s.size=Vector2(648,648)
		s.show_set(name)
		s.view.size=Vector2i(864,864)
		s.view.msaa_3d=Viewport.MSAA_8X
		s.view.transparent_bg=name=="badge"
		for k in 20:s._process(.05)
		for k in 3:
			RenderingServer.force_draw()
			await get_tree().process_frame
		s.view.get_texture().get_image().save_png("/tmp/%s.png"%name)
		s.queue_free()
	var title=load("res://title.gd").new()
	title.still=true
	layer.add_child(title)
	title.picture.view.msaa_3d=Viewport.MSAA_8X
	for k in 20:title.picture._process(.05)
	await shot("cover")
	print("ART_OK")
	get_tree().quit()

func capture():
	# Only draw the frames that are saved. The build machine has no graphics card.
	RenderingServer.render_loop_enabled=false
	await get_tree().create_timer(.7).timeout
	await shot("harbor")
	start_aim_from_pier()
	await shot("pier")
	rod.reset()
	data.boat=true
	rod.sit(false)
	data.levels=[1,1,1]
	data.chapter=4
	data.open=true
	game.world.rebuild(0,data.levels)
	rod.land=game.world.land
	menus.refresh()
	for area in [1,2,3,4,0]:
		game.travel(area)
		await get_tree().create_timer(.35).timeout
		await shot("water%d"%area)
		if area==4:
			game.set_process(false)
			game.world.surface.set_shader_parameter("sea_time",16.)
			await shot("shower")
			game.set_process(true)
	await get_tree().create_timer(.6).timeout
	await shot("village")
	game.set_process(false)
	var view = cam.transform
	var size = cam.size
	menus.hide()
	cam.size = 10.5
	cam.position = Vector3(-5.3,1.,.52)+cam.basis.z*46.
	await shot("camp")
	cam.size=6.9
	for level in 4:
		game.world.fit_boat(level)
		cam.position=boat.position+Vector3.UP*.86+cam.basis.z*46.
		await shot("boat%d"%level)
		if level<3:
			game.world.rebuild(0,data.levels,level)
			cam.position=Vector3(-3,2.,-4.4)+cam.basis.z*46.
			await shot("cabin%d"%level)
	game.world.rebuild(0,data.levels,data.up.hut)
	rod.land=game.world.land
	game.apply_gear()
	cam.transform = view
	cam.size = size
	menus.show()
	rod.rng.seed=7
	game.start_aim()
	rod.aim_at(boat.position+Vector3(7,0,1.5))
	run_for(.4)
	await shot("aim")
	rod.throw()
	run_for(.35)
	await shot("cast")
	while rod.state!=Rod.NIBBLE:run_for(.05)
	await shot("nibble")
	rod.quarry.id=6
	rod.quarry.kind=Fish.info(0,6)
	rod.quarry.weight=3.2
	rod.dress(rod.quarry)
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
	await get_tree().create_timer(.5).timeout
	await shot("caught")
	for entry in [[0,.42,3],[1,1.31,5],[3,3.2,1],[4,2.05,2]]:
		var title=Fish.info(0,entry[0]).name
		data.best[title]=entry[1]
		data.journal[title]=entry[2]
	menus.journal()
	await shot("journal")
	data.rods=[0,1]
	data.rod=1
	data.baits=[0,4,0,2]
	data.bait=1
	menus.shop()
	await shot("shop")
	data.rods=[0]
	data.coins=1240
	data.wood=9
	data.levels=[1,0,0]
	menus.hut()
	await shot("hut")
	menus.upgrades()
	await shot("upgrades")
	menus.map()
	await shot("map")
	data.scrap=[3,7,2,2,4,1,3,1,0,0]
	data.levels[1]=1
	data.up.fenders=1
	data.hull=.42
	menus.upgrades(true)
	await shot("scrap")
	menus.hut()
	await shot("hut_patch")
	data.quests[9]=[1,true,3]
	data.quests[10]=[1,true,0]
	data.quests[11]=[2,false,0]
	data.puzzle[3]=48
	game.travel(3)
	menus.talk(2)
	await shot("talk_done")
	data.quests[11]=[1,false,0]
	menus.talk(2)
	await shot("talk")
	data.quests[11]=[2,false,0]
	menus.quests()
	await get_tree().process_frame
	await shot("quests")
	menus.close()
	data.quests[7]=[1,true,1]
	data.up.sonar=1
	game.travel(2)
	menus.refresh()
	boat.position=game.people.marks[1]
	game.target=boat.position
	run_for(.1)
	await shot("marks")
	for area in 5:
		game.travel(area)
		data.quests[area*3]=[1,false,0]
		game.people.refresh(data)
		boat.position=game.people.spots[0]+Vector3(0,0,3)
		game.target=boat.position
		run_for(.1)
		await shot("people%d"%area)
		var overview=cam.transform
		menus.hide()
		cam.size=6.0
		for who in 3:
			cam.position=game.people.spots[who]+Vector3.UP*1.25+cam.basis.z*46.
			await shot("visitor%d%d"%[area,who])
		cam.transform=overview
		cam.size=size
		menus.show()
	await preload("res://legend_checks.gd").capture(self)
	for look in [[3,22.5,"night3"],[0,5.6,"dawn"],[0,18.8,"dusk"],[4,23.,"night4"],[0,23.,"night0"]]:
		game.travel(look[0])
		data.hour=look[1]
		game.daylight.shown=look[1]
		run_for(.1)
		menus.refresh()
		await shot(look[2])
	rod.rng.seed=7
	game.start_aim()
	rod.aim_at(rod.stand+Vector3(6,0,2))
	rod.throw()
	run_for(1.5)
	await shot("night_cast")
	rod.reset()
	game.campfire()
	await shot("campfire")
	menus.close()
	data.hour=12.
	game.daylight.shown=12.
	menus.show_story("legends")
	menu.page=1
	menu.show_page()
	await get_tree().create_timer(.6).timeout
	await shot("harbour")
	menus.show_story("sonar")
	await get_tree().create_timer(.7).timeout
	await shot("bench")
	menus.close()
	data.up.fenders=2
	data.up.sonar=1
	data.up.lamp=1
	data.ping=4
	game.apply_gear()
	game.travel(3)
	menus.refresh()
	menus.show_scrap(4,5)
	await shot("fitted")
	game.travel(0)
	data.hull=0.
	data.levels[1]=0
	var kept=data.up.duplicate()
	data.up={"bag":6,"boat":3,"hut":2}
	data.rods=[0,1,2,3]
	for area in 2:
		for id in 8:data.journal[Fish.info(area,id).name]=2
	menus.hut()
	await shot("hut_late")
	menus.settings()
	await shot("settings")
	menus.upgrades()
	await shot("bench")
	data.up=kept
	menus.show_story("finn")
	menu.page=1
	menu.show_page()
	await get_tree().create_timer(.7).timeout
	await shot("story")
	menus.show_catch(4,6,90000.,"A legend of the sea!",0)
	await get_tree().create_timer(.6).timeout
	await shot("legend")
	menus.open_book(0,6)
	await shot("portrait")
	menus.hide()
	# Portraits exercise both poses without changing the saved game or the playable mode.
	rod.reset()
	rod.begin_aim()
	rod.aim = Vector3(3,0,4)
	rod.lift = .58
	cam.size = 5.3
	cam.rotation_degrees = Vector3(-21,-29,0)
	for sitting in [false,true]:
		if sitting:boat.position = Vector3(-3,.14,7.23)
		boat.visible = not sitting
		game.world.angler.set_seated(sitting)
		rod.draw(0.)
		rod.target_ring.hide()
		rod.reach_ring.hide()
		for dot in rod.dots:dot.hide()
		cam.position = boat.position + Vector3(.35,1.9,.45) + cam.basis.z*46.
		await shot("seated" if sitting else "standing")
	# The fittings from close by, whole and hurt, and Finn by his fire.
	data.hour=12.
	game.daylight.sheet.hide()
	boat.visible=true
	game.world.angler.set_seated(false)
	cam.size=6.4
	cam.rotation_degrees=Vector3(-43,-19,0)
	boat.rotation.y=.9
	for look in [["fit_simple",0.,1,1],["fit_full",0.,2,3],["fit_hurt",.5,0,2],["fit_wreck",.95,2,3]]:
		data.up={"boat":look[3],"fenders":look[2],"sonar":mini(2,look[2]),"lamp":int(look[2]>0)}
		data.hull=look[1]
		game.apply_gear()
		cam.position=boat.position+Vector3.UP*.8+cam.basis.z*46.
		await shot(look[0])
	data.chapter=1
	game.finn.animate(.1,data,boat.position)
	cam.size=7.
	cam.position=game.finn.position+Vector3(.8,.5,0)+cam.basis.z*46.
	await shot("finn_fire")
	print("PREVIEW_OK")
	get_tree().quit()

func start_aim_from_pier():
	game.start_aim()
	rod.aim_at(rod.stand+Vector3(4,0,5))
	run_for(.4)

func run_for(seconds):
	for i in roundi(seconds*60):game._process(1/60.)

func shot(title):
	# Let the layout settle first, then draw exactly one frame.
	await get_tree().process_frame
	RenderingServer.render_loop_enabled=true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/%s.png"%title)
	RenderingServer.render_loop_enabled=false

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
func duel(weight,skill,kind=Fish.info(0,0).merged({"pull":1.,"temper":1.},true)):
	rod.reset()
	rod.quarry=rod.school[0]
	rod.quarry.kind=kind
	rod.quarry.weight=weight
	rod.spot=boat.position+Vector3(5,0,5)
	rod.quarry.pos=rod.spot
	rod.hook()
	rod.kit=duel_rod
	data.hull=-99. # These fights are about the line, not the boat
	var delay=.45 if skill==1 else .2
	var seen=0.
	var t=0.
	while rod.state==Rod.FIGHT and t<240:
		var relax=rod.running or rod.tension>(.88 if skill==1 else .75)
		seen=seen+1/60. if relax else 0.
		rod.held=skill==0 or seen<delay
		rod.time+=1/60.
		rod.tick_fight(1/60.)
		t+=1/60.
	var won=rod.state==Rod.LAND
	data.hull=0.
	rod.reset()
	return [won,t]

func odds(weight,skill,n=16,kind=Fish.info(0,0).merged({"pull":1.,"temper":1.},true)):
	var wins=0
	var total=0.
	for i in n:
		var r=duel(weight,skill,kind)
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
		game.start_aim()
		rod.aim_at(boat.position+Vector3(sin(a),0,cos(a))*7)
		assert(absf(rod.aim.length()-7)<.01)
		assert(rod.aim_ok==rod.land.open_water(boat.position,boat.position+rod.aim))
		rod.reset()
	game.start_aim()
	rod.aim_at(Vector3(-3,0,-2))
	rod.throw()
	assert(rod.state==Rod.AIM)
	rod.reset()
	# A fish always comes, and pulling during a nibble scares it.
	for i in 12:
		game.start_aim()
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
	for w in [.5,2.,5.,12.,30.]:
		table[w]=[odds(w,0),odds(w,1),odds(w,2)]
		print("%5.1f kg  "%w,"   ".join(table[w].map(func(o):return "%3d%% %5.1fs"%[o[0]*100,o[1]])))
	assert(table[.5][0][0]>.95)
	assert(table[30.][0][0]<.05)
	assert(table[30.][2][0]>.8)
	assert(table[30.][1][0]<table[2.][1][0])
	assert(table[30.][2][1]>table[.5][2][1]*3)

func test_species():
	assert(Fish.SPECIES.size()==40)
	var names={}
	for area in 5:
		# The sea is fished with the rod made for it.
		rod.strain=game.Gear.RODS[4].strain if area==4 else 1.
		for id in 8:
			var kind=Fish.info(area,id)
			names[kind.name]=true
			assert(kind.min>0 and kind.max>=kind.min)
			# Even the heaviest of each kind can be landed.
			var late=odds(kind.max,1,4,kind)
			var good=odds(kind.max,2,4,kind)
			print("%-16s %8.1f kg   late %3d%%   good %3d%% %5.1fs"%[kind.name,kind.max,late[0]*100,good[0]*100,good[1]])
			assert(good[0]>.8)
	assert(names.size()==40)
	# Favours and map pieces survive a trip to the disk.
	var kept=Save.DEFAULTS.duplicate(true)
	kept.quests[7]=[1,true,5]
	kept.puzzle[2]=9
	kept=bytes_to_var(var_to_bytes(kept))
	assert(Quests.have(kept,2,1)==2 and Quests.scanned(kept,2,0) and not Quests.scanned(kept,2,1))
	assert(Quests.owns(kept,2,2) and not Quests.owns(kept,2,3) and not Quests.complete(kept,2))
	# Old saves keep their catches, and new keys are filled in.
	var old=Save.DEFAULTS.duplicate(true)
	old.merge({"journal":{"Damselfish":3,"Pike":2}},true)
	assert(Fish.known(old.journal)==1 and Fish.older(old.journal)==3 and old.best=={})

# Sails between random places: no leaps, no land, and the boat always comes to rest.
func test_sailing(trips=12):
	var land=game.world.land
	var dice=RandomNumberGenerator.new()
	dice.seed=3
	var arrived=0
	for n in trips:
		boat.position=land.sail_target(Vector3(dice.randf_range(-30,30),0,dice.randf_range(0,33)))
		game.target=land.sail_target(Vector3(dice.randf_range(-40,40),0,dice.randf_range(-10,40)))
		var goal=game.target
		var ticks=0
		while boat.position.distance_to(game.target)>.12 and ticks<1200:
			var before=boat.position
			game._process(1/60.)
			ticks+=1
			assert(before.distance_to(boat.position)<.2)
			assert(not land.is_land(boat.position,.3))
		assert(ticks<1200)
		arrived+=int(boat.position.distance_to(goal)<.2)
	print("sailed %d trips, %d straight to the mark"%[trips,arrived])
	game.travel(0)

func test_waters():
	var layouts=[]
	for area in [1,2,3,4,0]:
		game.travel(area)
		var land=game.world.land
		assert(game.world.surface.get_shader_parameter("open_sea")== (area==4))
		assert(not land.is_land(boat.position,.83))
		assert(not layouts.has(land.lake.outline))
		layouts.append(land.lake.outline)
		assert(logs.size()==4)
		for bundle in logs:assert(not land.is_land(bundle.position,.83))
		var pos=rod.school[0].pos
		game.travel(area)
		assert(game.world.land==land and pos==rod.school[0].pos)
	var economy=preload("res://water_state.gd").new()
	var fixture=Save.DEFAULTS.duplicate(true)
	economy.enter(fixture,0)
	assert(economy.take(1,false,10)==1)
	assert(economy.take(1,false,909)==0)
	assert(economy.take(1,true,910)==2)
	assert(economy.take(1,false,1)==1)
	economy.next_check=86401.
	economy.wood[0]=86400.
	logs[0].hide()
	economy.refresh(logs,boat,1.)
	assert(logs[0].visible and not economy.wood.has(0))
	economy.wood[0]=86400.
	game.world.restore_supplies(economy.wood,1.)
	assert(logs[0].visible and not economy.wood.has(0))
	rod.school[0].returns=86400.
	economy.store_school(rod.school)
	economy.restore_school(rod,boat.position,1.)
	assert(rod.school[0].returns==0. and rod.school[0].node.visible)
	assert(economy.waiting(121.,1.,economy.FISH_DELAY))
	print("CLOCK_OK")
	print("WATERS_OK")

# A catch is shown large, a held finger cannot dismiss it, and the book remembers the best one.
func test_book():
	assert(menus.is_open() and menu.get_script()==menus.Catch)
	var title=Fish.info(menu.area,menu.id).name
	assert(data.best[title]==menu.weight and data.bag.size()==1)
	touch(Vector2(500,300),true)
	assert(menus.is_open())
	touch(Vector2(500,300),false)
	menu.age=1.
	touch(Vector2(500,300),true)
	touch(Vector2(500,300),false)
	assert(not menus.is_open() and rod.state==Rod.IDLE)
	var kept=[data.journal.duplicate(),data.best.duplicate(),data.bag.duplicate(),data.xp,data.totals.duplicate(),data.stage]
	data.journal={}
	data.best={}
	game.landed(1,.8)
	assert(menu.news=="New species!")
	game.landed(1,.5)
	assert(menu.news=="" and data.best["Perch"]==.8)
	game.landed(1,1.2)
	assert(menu.news.begins_with("New record!") and data.best["Perch"]==1.2 and data.journal["Perch"]==3)
	menus.journal()
	assert(menu.NOTES.size()==40 and menus.Book.Picture.Art.SHAPES.size()==40)
	assert(Fish.known_in(0,data.journal)==1 and Fish.known_in(1,data.journal)==0)
	menu.turned.emit(0,1)
	assert(menu.id==1)
	# The stars: only for the real giants, and never for a legend.
	assert(not Fish.is_trophy(Fish.info(0,1),data.best) and Fish.trophies(data.best)==0)
	menus.close()
	game.landed(1,1.7)
	assert(menu.news=="A star in the fish book!" and Fish.trophies(data.best)==1)
	game.landed(1,1.75)
	assert(menu.news.begins_with("New record!"))
	var full={}
	for area in 5:
		for id in 8:
			var kind=Fish.info(area,id)
			assert(Fish.weigh(kind,1.,true)<=kind.max and Fish.weigh(kind,.5,true)>=Fish.weigh(kind,.5))
			full[kind.name]=kind.max
	assert(Fish.trophies(full)==Fish.ALL_TROPHIES)
	# Late in the game the sonar looks for what the book is missing.
	rod.late=true
	full.erase("Roach")
	rod.best=full
	var roach={"kind":Fish.info(0,0),"weight":.5}
	var giant={"kind":Fish.info(0,7),"weight":39.}
	assert(rod.gain(roach)>rod.gain(giant))
	rod.late=false
	rod.best=data.best
	menus.open_book(0,1)
	menu.turned.emit(2,-1)
	assert(menu.area==2)
	menu.closed.emit()
	assert(not menus.is_open())
	data.journal=kept[0]
	data.best=kept[1]
	data.bag=kept[2]
	data.xp=kept[3]
	data.totals=kept[4]
	data.stage=kept[5]
	data.dry=[0,0,0,0,0]
func test_angler():
	var actor = game.world.angler
	rod.begin_aim()
	for sitting in [true,false]:
		actor.set_seated(sitting)
		for heading in 8:
			rod.aim = Vector3.BACK.rotated(Vector3.UP,heading*PI/4)*4
			rod.draw(0.)
			assert(actor.grip.global_position.is_equal_approx(rod.rod_point(0.)))
			assert(actor.basis.z.dot(rod.rod_dir()) > .999)
	rod.reset()
	print("ANGLER_OK")

# A new player starts on the pier and earns the boat there.
func test_pier():
	assert(not data.boat and rod.seated and game.world.angler.seated)
	assert(not seat_button().visible)
	game.travel(2)
	assert(data.area==0)
	# Tapping open water does not move a boat you do not have yet.
	var water=cam.unproject_position(Vector3(6,0,9))
	touch(water,true)
	touch(water,false)
	assert(rod.seated and game.target==boat.position)
	# Every way out over the water is open, back over the pier is not.
	var open=0
	for i in 24:
		var a=i*TAU/24
		rod.aim_at(rod.stand+Vector3(sin(a),0,cos(a))*6)
		open+=int(rod.aim_ok)
		if absf(sin(a))<.2:assert(rod.aim_ok==(cos(a)>0))
	assert(open>=11)
	# Cast by touch from the pier, wait for a bite, and land three fish.
	# The fish already in the lake were chosen before the seed, so choose them again.
	# Otherwise about one run in fifteen met a fish too strong for the first rod.
	rod.rng.seed=11
	rod.restock(rod.stand)
	for n in 3:
		assert(not data.boat)
		var mark=rod.stand+Vector3(3-n*3,0,6)
		touch(cast.get_global_rect().get_center(),true)
		slide(cam.unproject_position(mark))
		touch(cam.unproject_position(mark),false)
		assert(rod.state==Rod.FLY and rod.spot.distance_to(mark)<.05)
		var t=0.
		while rod.state!=Rod.BITE and t<40:
			run_for(.05)
			t+=.05
		assert(rod.state==Rod.BITE)
		rod.press()
		while rod.state==Rod.FIGHT:
			rod.held=not rod.running and rod.tension<.7
			run_for(1/60.)
		assert(rod.state==Rod.LAND)
		run_for(1.)
		menu.closed.emit()
	assert(data.boat and data.totals[0]==3 and rod.seated)
	# Finn turns up, and chapter 1 begins.
	assert(menu.get_script()==menus.StoryCard and menu.id=="finn" and data.chapter==1)
	for n in Story.pages("finn").size():
		menu.age=1.
		menu.turn()
	assert(not menus.is_open())
	assert(not Progress.is_open(data,1))
	game.travel(1)
	assert(data.area==0)
	data.open=true
	# Now the water takes you out in the boat, and the pier takes you back.
	run_for(1.5)
	touch(cam.unproject_position(Vector3(4,0,8)),true)
	touch(cam.unproject_position(Vector3(4,0,8)),false)
	assert(not rod.seated and game.target!=boat.position)
	game.home()
	game.sit_down()
	assert(rod.seated and not game.can_sit())
	assert(game.board() and not rod.seated)
	game.travel(1)
	assert(data.area==1 and not game.can_sit() and not rod.seated)
	game.travel(0)
	print("PIER_OK")
	test_gear()
	data.bag.clear()
	data.journal.clear()
	data.best.clear()
	data.totals=[0,0,0,0,0]
	data.xp=0
	data.dry=[0,0,0,0,0]

# Rods and bait: what they cost, what they do, and that nobody gets stuck without coins.
func test_gear():
	var Gear=game.Gear
	var coins=data.coins
	data.coins=100
	game.take_rod(1)
	game.buy_bait(1)
	assert(data.rod==0 and data.rods==[0] and data.coins==100 and data.baits==[0,0,0,0])
	# A beginner with bread and the first rod earns more on one fish than one worm costs.
	var worth=0.
	for i in 400:
		var kind=Fish.info(0,rod.rng.rand_weighted(Fish.CHANCE))
		worth+=roundi(6+Fish.weigh(kind,rod.rng.randf())*4)*data.rate/400.
	print("average fish %d coins, a worm %d"%[worth,Gear.BAITS[1].price/Gear.BAITS[1].pack])
	assert(worth>Gear.BAITS[1].price/Gear.BAITS[1].pack)
	data.coins=30000
	menus.shop()
	menu.find_child("Buy1",true,false).pressed.emit()
	assert(data.coins==29850 and data.baits[1]==5 and data.bait==1 and rod.bait==1)
	menu.find_child("Rod2",true,false).pressed.emit()
	assert(data.coins==24650 and data.rod==2 and data.rods==[0,2] and rod.reach==12.5)
	menu.closed.emit()
	# Casting and winding in costs nothing, a bite takes one. The last one leaves bread.
	data.baits[1]=1
	game.start_aim()
	rod.aim_at(rod.stand+Vector3(6,0,3))
	rod.throw()
	run_for(.7)
	assert(data.baits[1]==1)
	var t=0.
	while rod.state!=Rod.BITE and t<40:
		run_for(.05)
		t+=.05
	assert(rod.state==Rod.BITE and data.baits[1]==0 and data.bait==0)
	rod.reset()
	# Each bait does what its card says.
	for kind in [2,3]:
		for n in 15:
			game.world.boat.position=game.World.HOME
			rod.bait=kind
			rod.spot=rod.stand+Vector3(6,0,3)
			rod.state=Rod.WAIT
			rod.wait=0.
			rod.clock=0.
			for f in rod.school:
				f.shy=0.
				f.returns=0.
			rod.place(rod.school[0],rod.spot,2.,4.)
			rod.place(rod.school[1],rod.spot,5.,7.)
			rod.school[0].weight=.2
			rod.school[1].weight=50.
			rod.tick_wait(.01)
			assert(rod.quarry!=null)
			if kind==2:assert(rod.quarry==rod.school[1] or not rod.land.open_water(rod.school[1].pos,rod.spot))
			else:assert(rod.quarry.id>=5)
			rod.reset()
			for f in rod.school:rod.roll(f)
	# Every rod has a limit: hopeless far above it, fine below it.
	duel_rod=0
	rod.strain=1.
	var under=odds(5.,2)[0]
	var far_over=odds(18.,2)[0]
	print("hazel rod: 5 kg %d%%, 18 kg %d%%"%[under*100,far_over*100])
	assert(under>.95 and far_over<.2)
	duel_rod=4
	# A better rod helps, a worn one hurts, and neither replaces skill.
	var rate={}
	for setup in [[0,0.],[0,1.],[3,0.]]:
		rod.strain=Gear.strain(setup[0],setup[1])
		rate[setup]=[odds(30.,0),odds(30.,1),odds(30.,2)]
		print("%-14s wear %d   30 kg: hold %d%%  late %d%%  good %d%%"%[Gear.RODS[setup[0]].name,setup[1]*100,rate[setup][0][0]*100,rate[setup][1][0]*100,rate[setup][2][0]*100])
	assert(rate[[3,0.]][1][0]>rate[[0,0.]][1][0] and rate[[0,1.]][2][0]>.6 and rate[[3,0.]][0][0]<.2)
	# Wear builds up over many fish and Finn mends it at home.
	data.wear=.69
	game.landed(1,1.)
	assert(game.wearing and data.wear>.69)
	menu.closed.emit()
	assert(rod.strain<=Gear.strain(2,1.))
	game.home()
	assert(data.wear==0.)
	print("GEAR_OK")
	data.rod=0
	data.rods=[0]
	data.coins=coins
	data.baits=[0,0,0,0]
	data.bait=0
	game.apply_gear()

# Simulate losing the in-memory flags between landed() and closing the card.
func interrupt_card(expected):
	var snapshot=bytes_to_var(var_to_bytes(data))
	var xp=snapshot.xp
	# First finish normally, then replay the same save as a cold start.
	menu.closed.emit()
	assert(menu.id==expected)
	menu.closed.emit()
	if menus.is_open():
		assert(expected=="ending" and menu.id=="bet")
		menu.closed.emit()
	game.gift=false
	game.legend=""
	data.clear()
	data.merge(Save.upgrade(snapshot),true)
	game.resume_story()
	assert(menu.id==expected and data.xp==xp and data.seen.has(expected))
	menu.closed.emit()
	if expected=="ending":
		assert(menu.id=="bet" and data.seen.has("bet"))
		menu.closed.emit()
	game.resume_story()
	assert(not menus.is_open())

# The whole road, from the first line of the story to the last.
func test_story():
	var storage=Save.DEFAULTS.duplicate(true)
	storage.boat=true
	for bag in 7:
		storage.up.bag=bag
		for hull in 4:
			storage.up.boat=hull
			var capacity=[5,8,11,15,19,24,29][bag]+[2,4,6,8][hull]
			storage.bag.resize(capacity-1)
			assert(not Progress.is_full(storage))
			storage.bag.append({})
			assert(Progress.is_full(storage))
	# On the pier with nothing but his hands there is room for five.
	storage.boat=false
	storage.up.bag=0
	assert(Progress.room(storage)==5)
	for old in [[0,3],[1,5],[2,6]]:
		assert(Save.upgrade({"chapter":2,"up":{"bag":old[0]}}).up.bag==old[1])
	assert(Save.upgrade({"chapter":2,"packs":true,"up":{"bag":2}}).up.bag==2)
	print("CARGO_OK")
	game.new_story()
	assert(data.chapter==0 and data.coins==200 and not data.boat and menu.id=="prologue")
	menu.closed.emit()
	assert(rod.seated)
	for n in 3:
		game.landed(0,.3)
		if n<2:menu.closed.emit()
	assert(data.chapter==0 and data.boat)
	interrupt_card("finn")
	assert(data.chapter==1 and data.totals[0]==3)
	# A full backpack stops the next cast and points home.
	while data.bag.size()<7:
		game.landed(0,.3)
		menus.close()
	game.start_aim()
	assert(rod.state==Rod.IDLE and Progress.hint(data).contains("hut"))
	menus.hut()
	menu.find_child("Sell",true,false).pressed.emit()
	assert(data.bag.is_empty())
	menus.close()
	for area in 4:
		assert(data.chapter==area+1 and Progress.is_open(data,area) and not Progress.is_open(data,area+1))
		assert(data.area==area)
		for id in 8:
			assert(not Progress.ready(data))
			game.begin_chapter()
			assert(data.chapter==area+1)
			data.bag.clear()
			game.landed(id,Fish.info(area,id).min)
			menus.close()
		data.coins=99999
		data.wood=99
		data.scrap.fill(99)
		if area==2:
			game.upgrade("work")
			game.upgrade("sonar")
		help_everyone(area)
		if area==3:assert(data.seen.has("legends"))
		for key in Progress.NEEDS[area+1]:
			if Progress.level(data,key)>=Progress.NEEDS[area+1][key]:continue
			assert(not Progress.ready(data))
			# Nothing is built from scrap before the workshop stands.
			if key in Progress.SCRAP:assert(data.levels[1]==1)
			while Progress.level(data,key)<Progress.NEEDS[area+1][key]:
				if key=="rod":game.take_rod(data.rods.max()+1)
				else:game.upgrade(key)
		assert(Progress.ready(data))
		game.go_home()
		assert(data.area==0 and menu.get_script()==menus.Hut)
		game.begin_chapter()
		assert(menu.id=="ch%d"%(area+2))
		menu.closed.emit()
		assert(not menus.is_open() and data.area==area+1)
	# The sea needed everything on the workbench.
	for key in Progress.ORDER:assert(Progress.next(data,key)==null)
	# The legends come in order, never before the rest is known, and never in the backpack.
	game.take_rod(4)
	var odd=Progress.odds(data,4)
	assert(odd[5]==0 and odd[6]==0 and odd[7]==0)
	for id in 5:
		game.landed(id,Fish.info(4,id).min)
		menus.close()
	# Nothing stirs before the old chart is whole.
	assert(Progress.odds(data,4)[5]==0)
	data.wood=99
	data.scrap.fill(99)
	help_everyone(4)
	assert(Progress.odds(data,4)[5]==0 and Progress.missing_gear(data)!="")
	data.wood=99
	data.coins=99999
	data.scrap.fill(99)
	for key in Progress.SCRAP:
		while Progress.next(data,key)!=null:
			assert(Progress.can_buy(data,key))
			game.upgrade(key)
	assert(Progress.missing_gear(data)=="")
	for key in Progress.ORDER+Progress.SCRAP:
		var short_one=data.duplicate(true)
		if key=="work":short_one.levels[1]=0
		elif key=="light":short_one.levels[2]=0
		else:short_one.up[key]-=1
		assert(not Progress.may_meet(short_one,5))
	var old_rod=data.duplicate(true)
	old_rod.rods.erase(4)
	assert(not Progress.may_meet(old_rod,5))
	data.bag.clear()
	var held=data.bag.size()
	hunt()
	print("LEGENDS_OK")
	print("STORY_RESUME_OK")
	assert(data.bag.size()==held and data.chapter==Progress.DONE and Progress.hint(data).contains("stars"))
	# Every picture named in the story exists.
	var stage_hand=load("res://sets.gd").new()
	for id in Story.SCENES:
		for page in Story.pages(id):assert(stage_hand.has_method(page[0]))
	stage_hand.free()
	test_scenes()
	# Anyone who loses a save can start at a later chapter with what it takes to get there.
	for chapter in [1,2,3,4,5]:
		game.start_at(chapter)
		menus.close()
		assert(data.chapter==chapter and data.area==chapter-1 and data.boat and not Progress.ready(data))
		assert(Progress.is_open(data,chapter-1) and (chapter==5 or not Progress.is_open(data,chapter)))
		if chapter>1:
			data.chapter-=1
			assert(Progress.ready(data))
			data.chapter+=1
	print("STORY_OK")

# Every scene can be built and played, and every shot of it points somewhere.
func test_scenes():
	# Whoever sits has his heels on the ground and his body on top of the log, not inside it.
	var FinnModel=load("res://finn.gd")
	var sits=FinnModel.shape(true).get_aabb()
	assert(absf(sits.position.y)<.03 and sits.end.y>FinnModel.shape(false).get_aabb().end.y-.01)
	assert(is_equal_approx(absf(FinnModel.SEAT.x-FinnModel.Lakeside.FIRE.x),1.29))
	var names=["room","realm","cover"]
	for id in Story.SCENES:
		for page in Story.pages(id):
			if not page[0] in names:names.append(page[0])
	var stage=load("res://stage.gd").new()
	stage.data=data
	menus.add_child(stage)
	stage.size=Vector2(1152,648)
	for name in names:
		stage.show_set(name)
		for n in stage.set_.shots.size():
			stage.show_set(name,n)
			stage._process(.5)
			var shot=stage.set_.shot(n)
			assert(shot[0].distance_to(shot[1])>1. and shot[2]>15 and shot[2]<60)
		assert(stage.set_.get_child_count()>5)
	# The room has to cope with everything he can own, and the map with every place he can be.
	var was=data.duplicate(true)
	for bag in 7:
		for level in [bag%3]:
			data.up.hut=level
			data.up.bag=bag
			data.hour=[6.,12.,19.,23.][bag%4]
			data.area=bag%5
			stage.set_.data=data
			stage.which=""
			stage.show_set("room")
	for key in was:data[key]=was[key]
	stage.free()
	print("SCENES_OK")

# Far out, one at a time, with the sonar, the best rod and the best bait.
func hunt():
	game.travel(4)
	data.up.boat=3
	assert(data.area==4 and rod.boss==null and data.lost==0)
	var pull=func(win):
		# A fight that he wins, or one that he lets go of.
		assert(rod.state==Rod.IDLE and rod.boss!=null)
		for n in 40:
			game.start_aim()
			rod.aim_at(rod.boss.pos)
			rod.throw()
			for step in 1200:
				if rod.state in [Rod.BITE,Rod.IDLE]:break
				rod.tick(1/30.)
				rod.draw(1/30.)
			if rod.state==Rod.BITE:break
			rod.reset()
		assert(rod.state==Rod.BITE and rod.quarry==rod.boss)
		rod.press()
		assert(rod.state==Rod.FIGHT and rod.spot.distance_to(rod.stand)>11.9)
		for step in 30:rod.draw(1/30.)
		assert(rod.boss.model.up>.5 and not rod.boss.node.visible)
		if not win:
			rod.lose("Snap!",true)
			return
		rod.spot=rod.stand+Vector3(0,0,5)
		rod.tick_fight(.01)
		assert(rod.state==Rod.LAND)
		for step in 90:
			if rod.state==Rod.IDLE:break
			rod.tick(1/20.)
	for id in [5,6,7]:
		var odd=Progress.odds(data,4)
		for other in [5,6,7]:assert(odd[other]==0)
		assert(Progress.next_legend(data)==id)
		rod.roll_rare(rod.school[0])
		assert(rod.school[0].id==4)
		# Nothing answers near the harbour.
		boat.position=Vector3(0,0,60)
		game.target=boat.position
		assert(not game.deep_echo() and game.legend_hint().contains("farther"))
		boat.position=Vector3(0,0,140)
		game.target=boat.position
		assert(game.deep_echo() and game.can_ping())
		game.ping()
		assert(rod.boss.id==id and not game.deep_echo())
		rod.call_boss(5)
		assert(rod.boss.id==id)
		# It wants the best there is.
		data.baits[3]=9
		game.take_bait(0)
		assert(not rod.tempts() and game.legend_hint().contains("feast"))
		game.take_bait(3)
		game.take_rod(3)
		assert(not rod.tempts() and game.legend_hint().contains("Leviathan"))
		game.take_rod(4)
		assert(rod.tempts())
		if id==6:
			# Once away: look for it again. Twice away: it stays.
			pull.call(false)
			assert(data.lost==1 and rod.boss==null and game.deep_echo())
			game.watch_legend()
			assert(rod.boss==null)
			game.ping()
			pull.call(false)
			assert(data.lost==2 and rod.boss!=null and not game.deep_echo())
			boat.position=Vector3(0,0,70)
			game.watch_legend()
			assert(rod.boss==null)
			boat.position=Vector3(0,0,140)
			game.watch_legend()
			assert(rod.boss.id==6)
		pull.call(true)
		assert(menus.is_open() and rod.boss==null and data.lost==0 and data.journal.has(Fish.info(4,id).name))
		interrupt_card(["whale","kraken","ending"][id-5])
		for f in rod.school:assert(f.id<5 or f.get("returns",0.)>0)
	# After the ending they are left in peace, with the best gear and however far out.
	assert(Progress.missing_gear(data)=="" and Progress.next_legend(data)==-1)
	data.ping=4
	assert(not game.deep_echo() and game.legend_hint()=="" and game.can_ping())
	game.ping()
	assert(rod.boss==null)
	for n in 30:
		rod.roll_rare(rod.school[0])
		assert(rod.school[0].id<5)
	rod.reset()
	data.hull=0.
	game.travel(0)

# Does all six favours in a water through the real screens, then lays the map.
func help_everyone(area):
	game.travel(area)
	assert(data.area==area and not Quests.complete(data,area))
	for round in 2:
		for who in 3:
			var quest=Quests.current(data,area,who)
			boat.position=game.people.spots[who]+Vector3(2.8,0,0)
			game.target=boat.position
			game.visit(who)
			assert(menu.get_script()==menus.Talk)
			menu.find_child("Accept",true,false).pressed.emit()
			assert(Quests.active(data,area,who))
			menus.close()
			match quest.kind:
				"fish":
					assert(not Quests.done(data,area,who))
					# The wrong fish, or one too small, does not count.
					game.landed((quest.id+1)%8 if area<4 else (quest.id+1)%5,Fish.info(area,quest.id).min)
					if quest.has("kg"):game.landed(quest.id,quest.kg-.05)
					menus.close()
					game.legend=""
					assert(Quests.have(data,area,who)==0)
					for n in Quests.need(quest):
						data.bag.clear()
						game.landed(quest.id,quest.get("kg",Fish.info(area,quest.id).max))
						menus.close()
				"scan":
					assert(game.people.rings[0].visible)
					for mark in 3:
						boat.position=game.people.marks[mark]
						assert(game.can_ping())
						game.ping()
					assert(not game.people.rings[0].visible)
			assert(Quests.done(data,area,who))
			var coins=data.coins
			menus.talk(who)
			menu.find_child("Deliver",true,false).pressed.emit()
			assert(data.coins==coins+quest.coins and Quests.owns(data,area,who*2+round))
			menu.find_child("Map",true,false).pressed.emit()
			if menu.get_script()==menus.StoryCard:menu.closed.emit()
			assert(menu.get_script()==menus.QuestLog and menu.loose.has(who*2+round))
			# Drag the piece home. Dropped far away it stays loose.
			var log=menu
			var piece=who*2+round
			var hold=(log.cell(piece)+Vector2(.5,.5))*log.CELL+log.loose[piece]
			for goal_spot in [hold+Vector2(3,3),hold-log.loose[piece]+Vector2(20,-15)]:
				var from=(log.cell(piece)+Vector2(.5,.5))*log.CELL+log.loose[piece]
				var down=InputEventMouseButton.new()
				down.button_index=MOUSE_BUTTON_LEFT
				down.pressed=true
				down.position=from*log.SCALE
				log.drag(down)
				assert(log.dragging==piece)
				var move=InputEventMouseMotion.new()
				move.position=goal_spot*log.SCALE
				log.drag(move)
				var up=InputEventMouseButton.new()
				up.button_index=MOUSE_BUTTON_LEFT
				up.position=move.position
				log.drag(up)
			assert(Quests.placed(data,area,piece) and log.loose.is_empty())
			menus.close()
	assert(Quests.complete(data,area) and Quests.pieces(data,area)==6)

# Everybody can be reached, in every water, without crossing land or each other.
func test_people():
	data.boat=true
	data.open=true
	data.chapter=maxi(1,data.chapter)
	rod.sit(false)
	for area in 5:
		game.travel(area)
		var land=game.world.land
		var places=game.people.spots+game.people.marks
		assert(places.size()==6)
		var closest=INF
		for i in 6:
			assert(not land.is_land(places[i],2.))
			for j in i:closest=minf(closest,places[i].distance_to(places[j]))
		var reached=0
		for who in 3:
			boat.position=game.World.HOME
			# Sails like a person: toward the boat, and around the corner if the bank is in the way.
			for leg in 14:
				if menus.is_open():break
				game.visit(who)
				var t=0.
				while not menus.is_open() and boat.position.distance_to(game.target)>.12 and t<30:
					game._process(1/30.)
					t+=1/30.
				if menus.is_open():break
				var best=null
				for a in 24:
					var p=boat.position+Vector3(sin(a*TAU/24),0,cos(a*TAU/24))*(3.+leg%4*2)
					if land.open_water(boat.position,p) and not land.is_land(p,1.) and (best==null or (land.open_water(p,places[who]) and p.distance_to(places[who])<best.distance_to(places[who]))):best=p
				if best!=null:
					game.target=best
					game.visiting=-1
					for n in 120:game._process(1/30.)
			reached+=int(menus.is_open())
			if menus.is_open():assert(menu.who==who)
			menus.close()
		print("%s: reached %d of 3 people, nearest neighbours %.1f m"%[Fish.PLACES[area],reached,closest])
		assert(reached==3 and closest>4)
	for area in 5:
		for who in 3:
			var someone=Quests.PEOPLE[area][who]
			assert(game.people.has_method(someone.boat[2]) and someone.quests.size()==2)
			for quest in someone.quests:
				assert(quest.ask.length()<235 and quest.thanks.length()<235)
				if quest.has("kg"):assert(quest.kg>Fish.info(area,quest.id).min and quest.kg<Fish.info(area,quest.id).max*.75)
				if quest.kind=="scan":assert(area>=2)
				if quest.kind=="scrap":assert(area>=1 and Scrap.FINDS[area][quest.id]>0)
	game.travel(0)
	assert(game.people.models.size()==15)
	for model in game.people.models.values():assert(model.get_surface_count() in [1,2] and model.get_aabb().size.y>1.8)
	print("PEOPLE_OK")

# Plays the whole game on paper with the real prices and odds. Prints hours and catches.
func test_bumping():
	data.open=true
	data.coins=0
	var rammed=0
	for area in 5:
		game.travel(0 if area else 1)
		game.travel(area)
		for up in [0,3]:
			for who in 3:
				data.up.boat=up
				data.hull=0.
				game.apply_gear()
				var was=game.people.spots[who]
				# From a free side, straight at the middle of the boat and on.
				var from=null
				for a in 16:
					var way=Vector3(sin(a*TAU/16),0,cos(a*TAU/16))
					if game.world.land.open_water(was-way*6,was+way*4) and not game.world.land.is_land(was-way*6,1.) and not game.world.land.is_land(was+way*4,1.6):from=way
				if from==null:continue
				rammed+=1
				game.people.sore.fill(0.)
				boat.position=was-from*6
				game.careful=false
				game.target=was+from*2.5
				run_for(2.4)
				var now=game.people.spots[who]
				assert(now.distance_to(was)>1. and not game.world.land.is_land(now,1.2))
				# One run is one collision, whatever boat he has. Now and then a second boat is in the way.
				assert(data.hull>.019 and data.hull<.061)
				for i in 3:
					assert(boat.position.distance_to(game.people.spots[i])>1.5)
					for j in i:assert(game.people.spots[i].distance_to(game.people.spots[j])>3.2)
	# Someone he is on his way to is never hit.
	data.hull=0.
	game.travel(0)
	boat.position=game.World.HOME
	game.visit(0)
	run_for(8)
	assert(data.hull==0. and menus.is_open())
	menus.close()
	# From the hut he goes back to where he was.
	for area in [3,0,4]:
		game.travel(area)
		game.go_home()
		assert(data.area==0 and data.away==area)
		menus.map()
		menu.closed.emit()
		menu.closed.emit()
		assert(not menus.is_open() and data.area==area and data.away==0)
	game.go_home()
	game.travel(0)
	assert(data.area==0 and data.away==0)
	# Far out at sea there is nobody, and always a way back.
	game.travel(4)
	game.target=game.world.land.sail_target(Vector3(60,0,400))
	assert(game.target.z>150)
	run_for(18)
	assert(boat.position.z>150 and game.far_out() and seat_button().visible)
	for q in game.people.spots:assert(q.distance_to(boat.position)>90)
	var close=rod.school.filter(func(f):return f.pos.distance_to(boat.position)<47)
	assert(close.size()==20)
	seat_button().pressed.emit()
	run_for(18)
	assert(boat.position.distance_to(game.World.HOME)<1.5 and not game.far_out())
	data.hull=0.
	data.up.boat=0
	game.travel(0)
	assert(rammed>20)
	print("BUMPING_OK")

# A save is never lost, even if the phone dies in the middle of writing it.
func test_keeping():
	var file="user://check.save"
	for end in ["",".new",".old"]:
		if FileAccess.file_exists(file+end):DirAccess.remove_absolute(file+end)
	assert(Save.read(file).coins==Save.DEFAULTS.coins)
	var one=Save.DEFAULTS.duplicate(true)
	one.boat=true
	one.coins=111
	assert(Save.write(one,file) and Save.read(file).coins==111)
	one.coins=222
	assert(Save.write(one,file) and Save.read(file).coins==222 and Save.look(file+".old").coins==111)
	# Cut short, empty, or nonsense: the one before is used.
	var whole=FileAccess.get_file_as_bytes(file)
	for broken in [whole.slice(0,whole.size()/2),PackedByteArray(),PackedByteArray([1,2,3,4,5,6,7,8,9,10,11,12,13,14])]:
		var f=FileAccess.open(file,FileAccess.WRITE)
		f.store_buffer(broken)
		f.close()
		assert(Save.read(file).coins==111)
	# A broken one never pushes out the good copy.
	one.coins=333
	assert(Save.write(one,file) and Save.read(file).coins==333 and Save.look(file+".old").coins==111)
	# Died between the two renames.
	DirAccess.rename_absolute(file,file+".new")
	assert(Save.read(file).coins==333)
	for end in ["",".new",".old"]:
		if FileAccess.file_exists(file+end):DirAccess.remove_absolute(file+end)
	print("KEEPING_OK")

# One step back at a time, and two to leave.
func test_back():
	menus.close()
	for open in [menus.settings,menus.hut,menus.journal,menus.quests,menus.later]:
		menus.indoors=false
		open.call()
		game.go_back()
		assert(not menus.is_open())
	menus.hut()
	menus.shop()
	game.go_back()
	assert(menu.get_script()==menus.Hut)
	menus.close()
	menus.indoors=false
	menus.open_book(0,0)
	game.go_back()
	assert(menu.get_script()==menus.Book and menu.id==-1)
	menus.close()
	menus.show_story("prologue")
	menu.turn()
	game.go_back()
	game.go_back()
	assert(menu.page==0)
	menus.close()
	game.start_aim()
	assert(rod.state==Rod.AIM)
	game.go_back()
	assert(rod.state==Rod.IDLE and game.leaving<=0)
	game.go_back()
	assert(game.leaving>0 and menus.note.visible)
	game.leaving=0.
	print("BACK_OK")

# All five kinds come, never the same twice in a row, and each is good for something.
func test_weather():
	var Weather=game.Weather
	var was=data.duplicate(true)
	var dice=RandomNumberGenerator.new()
	dice.seed=3
	var met=[0,0,0,0,0]
	for n in 400:
		var before=data.weather
		Weather.roll(data,dice)
		met[data.weather]+=1
		assert(data.weather!=before and data.spell>=Weather.SPELL[0] and data.spell<=Weather.SPELL[1])
	assert(met.min()>25)
	data.sky=-1
	data.spell=1.
	assert(not Weather.pass_time(data,.5,dice) and Weather.pass_time(data,.6,dice))
	for kind in 5:
		game.set_sky(kind)
		assert(data.weather==kind and not Weather.pass_time(data,9999.,dice) and menus.air.visible==(kind>0))
		game.showers.tick(game,.1,true)
		assert(game.showers.drops.visible==(kind in [Weather.RAIN,Weather.STORM]))
		var keen=0
		for area in 5:
			for id in 8:
				if Fish.likes(area,id)!=kind:continue
				keen+=1
				var good=Progress.odds(data,area)[id]
				data.weather=(kind+1)%5
				assert(is_equal_approx(good,Progress.odds(data,area)[id]*Weather.KEEN))
				data.weather=kind
			for look in [Weather.title,Weather.comes,Weather.words]:assert(look.call(kind,area)!="")
			assert(ResourceLoader.exists("res://icons/%s.svg"%Weather.icon(kind,area)))
		assert(keen>=5)
	menus.tell_weather()
	data.clear()
	data.merge(was)
	game.showers.tick(game,.1,true)
	assert(game.showers.tint==Color.WHITE and not game.showers.fog.visible)
	menus.refresh()
	print("WEATHER_OK")

# Every place, screen and event has its sound, and the file is there.
func test_sound():
	var sound=game.sound
	var Sound=menus.Sound
	var was=data.duplicate(true)
	var there=func(name):return ResourceLoader.exists("res://sound/%s.ogg"%name)
	data.sky=0
	data.weather=0
	data.hour=12.
	for area in 5:
		data.area=area
		for hour in [12.,23.]:
			data.hour=hour
			for kind in 5:
				data.weather=kind
				assert(there.call("music_"+sound.wanted(game)))
				assert(not sound.nature(game).is_empty())
				for air in sound.nature(game):assert(there.call("air_"+air))
				for who in sound.callers(data):assert(there.call(who))
	data.area=was.area
	# Every page of the story
	for id in Story.SCENES:
		menus.show_story(id)
		for page in Story.pages(id).size():
			menu.page=page
			assert(there.call("music_"+sound.wanted(game)))
			assert(sound.PICTURES.has(sound.picture(menu)))
			for air in sound.nature(game):assert(there.call("air_"+air))
		menus.close()
	# The dance begins with the bite, and never before
	data.hour=12.
	for id in 3:
		rod.call_boss(5+id)
		assert(sound.wanted(game)=="")
		rod.quarry=rod.boss
		rod.state=Rod.FIGHT
		assert(sound.wanted(game)==sound.LEGENDS[id] and there.call("music_"+sound.LEGENDS[id]) and there.call("music_%s_wild"%sound.LEGENDS[id]) and there.call(sound.RISE[id]))
		rod.running=false
		rod.tension=.1
		var calm=sound.watch_rod(rod,false,.1)
		rod.running=true
		rod.tension=.95
		assert(sound.watch_rod(rod,false,.1)>.9 and calm<.2)
		rod.boss.model.queue_free()
		rod.boss.node.queue_free()
		rod.boss=null
		rod.reset()
	for name in sound.FANFARES.keys()+["got","lost","snap","bump","wood","clank","coins","hammer","ping","notch","latch","page","tap","cast","plop","nibble","bite","splash","plunge","reel","run","creak","thunder1","thunder2"]:assert(there.call(name))
	# Buttons are heard, and the switches do what they say
	var before=sound.heard.get("tap",0)
	menus.sounds()
	var kept=[Sound.level.duplicate(),Sound.on.duplicate()]
	for kind in Sound.KINDS:
		var row=menu.find_child(kind,true,false)
		var bus=AudioServer.get_bus_index(kind)
		assert(bus>0)
		row.get_node("Level").value=40
		assert(is_equal_approx(Sound.level[kind],.4) and not AudioServer.is_bus_mute(bus))
		var half=AudioServer.get_bus_volume_db(bus)
		row.get_node("Level").value=90
		assert(AudioServer.get_bus_volume_db(bus)>half)
		row.get_node("Switch").pressed.emit()
		assert(AudioServer.is_bus_mute(bus))
		row.get_node("Switch").pressed.emit()
		assert(not AudioServer.is_bus_mute(bus) and is_equal_approx(Sound.level[kind],.9))
		row.get_node("Level").value=0
		assert(AudioServer.is_bus_mute(bus))
	assert(sound.heard.tap==before+6)
	Sound.load_choice()
	assert(Sound.level.Music==0. and not Sound.on.Music)
	Sound.level=kept[0]
	Sound.on=kept[1]
	Sound.apply()
	Sound.save_choice()
	menus.close()
	data.clear()
	data.merge(was)
	game.apply_gear()
	menus.refresh()
	print("SOUND_OK")

# Every favour has a picture, a count and a line of help, and the slips lead to the right person.
func test_favours():
	var was=data.duplicate(true)
	data.boat=true
	data.chapter=5
	data.open=true
	game.travel(0)
	for area in 5:
		# The screens only ask which water it is, so there is no need to build each one.
		data.area=area
		data.quests=Quests.empty()
		menus.refresh()
		assert(menus.slips.get_child_count()==1)
		for step in 2:
			for who in 3:
				data.quests[area*3+who]=[step,false,0]
				menus.talk(who)
				assert(menu.has_node("Favour"))
				menu.find_child("Accept",true,false).pressed.emit()
				menus.close()
				var quest=Quests.current(data,area,who)
				assert(menus.Favour.how(quest,area,data)!="")
			menus.refresh()
			assert(menus.slips.get_child_count()==3)
			menus.quests()
			menus.close()
	data.area=0
	data.quests[0]=[0,true,3]
	menus.refresh()
	menus.slips.get_child(0).pressed.emit()
	assert(game.visiting==0 or (menus.is_open() and menu.who==0))
	menus.close()
	game.visiting=-1
	game.travel(0)
	data.clear()
	data.merge(was)
	game.loaded_area=-1
	game.travel(was.area)
	game.apply_gear()
	menus.refresh()
	print("FAVOURS_OK")

# The button in Settings: everything at its best, far out, and nothing lost.
func test_shortcut():
	var was=data.duplicate(true)
	menus.settings()
	menu.find_child("Bosses",true,false).pressed.emit()
	assert(data.chapter==was.chapter and data.coins==was.coins)
	menu.find_child("Bosses",true,false).pressed.emit()
	assert(not menus.is_open() and data.area==4 and Progress.missing_gear(data)=="")
	assert(data.coins==was.coins and data.wood==was.wood)
	for name in was.journal:assert(data.journal[name]>=was.journal[name])
	assert(Progress.next_legend(data)==5 and game.deep_echo() and game.can_ping())
	game.ping()
	assert(rod.boss.id==5 and rod.tempts())
	game.travel(0)
	data.clear()
	data.merge(was)
	game.loaded_area=-1
	game.travel(was.area)
	game.apply_gear()
	# The title picture, and what comes after it
	var after=[0]
	menus.title(func():after[0]+=1)
	assert(menus.is_open() and menus.covers())
	touch(Vector2(500,300),true)
	assert(menus.is_open()) # A tap while the game was still loading does nothing
	menu.age=1.
	touch(Vector2(500,300),true)
	touch(Vector2(500,300),false)
	assert(not menus.is_open() and after[0]==1)
	print("SHORTCUT_OK")

func test_pace(times=15):
	for skill in [.65,.9]:
		var hours=[]
		var patches=[]
		var each=[[],[],[],[],[]]
		for n in times:
			var dice=RandomNumberGenerator.new()
			dice.seed=n+1
			var d=Save.DEFAULTS.duplicate(true)
			d.boat=true
			d.chapter=1
			var clock=0.
			var spent=0
			for area in 5:
				var catches=0
				while not (Progress.ready(d) if area<4 else Fish.known_in(4,d.journal)==8):
					clock+=favours(d,area,dice)
					assert(catches<1500)
					if Progress.is_full(d):
						clock+=35
						for f in d.bag:d.coins+=int(f*d.rate*Progress.value(d,"light"))
						d.bag.clear()
						var mend=Progress.patch(d)
						d.coins-=mend[1]
						d.wood-=mend[2]
						d.hull=maxf(0,d.hull-mend[0]/100.)
						spent+=mend[1]
						# Some empty lines along the bottom while parts are missing.
						if area>0 and not Progress.wanted(d).is_empty():
							for q in 12:
								clock+=9
								if dice.randf()<Scrap.CHANCE:d.scrap[Scrap.find(d,area,dice,Progress.wanted(d))]+=1
						shop_like_a_person(d,area)
					d.hour=fmod(9+clock/Daytime.HOUR,24)
					var odd=Progress.odds(d,area)
					var id=dice.rand_weighted(odd)
					if area==4 and Progress.next_legend(d)>=0:
						# Far out with the sonar and the feast
						id=Progress.next_legend(d)
						clock+=60
					var kind=Fish.info(area,id)
					var kg=Fish.weigh(kind,dice.randf())
					clock+=18./Progress.value(d,"hut")+4+minf(25,1+pow(kg,.6))+(60 if Fish.is_legend(kg) else 0)
					var load=kg/game.Gear.RODS[d.rods.max()].limit
					if dice.randf()>skill*clampf(1-(load-1)*1.5,0,1):continue
					catches+=1
					d.dry[area]=d.dry[area]+1 if d.journal.has(kind.name) else 0
					d.journal[kind.name]=1
					Quests.caught(d,area,id,kg)
					d.hull=minf(1,d.hull+Progress.bump(d,kg)*1.6)
					if not Fish.is_legend(kg):d.bag.append(roundi(6+kg*4))
					if dice.randf()<game.DRIFTWOOD:d.wood+=1+d.levels[1]
				each[area].append(catches)
				d.chapter=area+2
			hours.append(clock/3600)
			patches.append(spent)
		hours.sort()
		patches.sort()
		print("patching costs %d coins in a whole game"%patches[times/2])
		print("pace, skill %d%%: %.1f hours (%.1f to %.1f), catches per chapter %s"%[skill*100,hours[times/2],hours[0],hours[-1],each.map(func(l):l.sort();return l[times/2])])
		assert(hours[times/2]>3 and hours[times/2]<12)

# Scrap from the bottom, what it becomes, and a boat that can be hurt.
func test_scrap():
	game.travel(0)
	data.chapter=1
	data.bag.clear()
	data.scrap=Scrap.empty()
	data.up={"bag":0,"boat":0,"hut":0}
	data.levels=[1,0,0]
	game.apply_gear()
	# The bottom rod comes in chapter 2.
	game.swap_rod()
	assert(not data.bottom and not rod.bottom)
	data.chapter=2
	menus.refresh()
	assert(menus.which.visible and menus.which.text=="Fishing rod")
	# The fishing rod never finds scrap, however often it is wound in.
	for n in 25:
		game.start_aim()
		rod.aim_at(rod.stand+Vector3(8,0,3))
		rod.throw()
		for step in 14:rod.tick(1/20.)
		rod.press()
		for step in 60:rod.tick(1/20.)
		if rod.state!=Rod.IDLE:rod.reset()
	assert(data.scrap.max()==0)
	menus.which.pressed.emit()
	assert(rod.bottom and menus.which.text=="Bottom rod" and menus.hint.text.contains("of 10 things"))
	# It needs some way to drag, works with a full bag, and leaves the fish alone.
	data.bag.resize(99)
	data.bag.fill({"price":1})
	game.start_aim()
	rod.aim_at(rod.stand+Vector3(3,0,1))
	rod.throw()
	assert(rod.state==Rod.AIM)
	rod.aim_at(rod.stand+Vector3(8,0,3))
	rod.throw()
	run_for(12)
	assert(rod.state==Rod.WAIT and rod.quarry==null and rod.told)
	rod.reset()
	data.bag.clear()
	data.cleaned=0
	var finds=RandomNumberGenerator.new()
	finds.seed=42
	var useful=0
	for i in 200:
		if Scrap.find(data,1,finds,[4])==4:useful+=1
		assert(Scrap.find(data,1,finds,[7])!=7)
	assert(useful>140)
	# Every part is on the bottom of a water you can reach before it is needed.
	for key in Progress.SCRAP:
		for step in Progress.TRACKS[key].steps:
			for i in step.get("parts",{}):
				var here=0
				for area in 4:here+=Scrap.FINDS[area][i]
				assert(here>0)
	# Winding in along the bottom finds things about as often as promised.
	var found=0
	for n in 150:
		game.start_aim()
		rod.aim_at(rod.stand+Vector3(8,0,3))
		rod.throw()
		rod.press()
		for step in 14:rod.tick(1/20.)
		rod.press()
		var t=0.
		while rod.state==Rod.WAIT and t<20:
			rod.tick(1/20.)
			t+=.05
		if rod.state!=Rod.IDLE:rod.reset()
	for n in data.scrap:found+=n
	print("150 drags found %d things"%found)
	assert(found>70 and found<110 and data.bag.is_empty() and data.cleaned==found)
	# The town says thanks three times, once each.
	data.coins=0
	data.cleaned=9
	game.be_thanked()
	assert(not menus.is_open())
	for i in 3:
		data.cleaned=Scrap.THANKS[i][0]
		for again in 2:
			game.be_thanked()
			assert(menus.is_open()==(again==0))
			menus.close()
	assert(data.coins==4600 and Scrap.cleaning(data).contains("60 things taken up"))
	data.seen.erase("rake")
	game.hand_over()
	assert(menu.id=="rake")
	menu.closed.emit()
	game.swap_rod()
	assert(not rod.bottom)
	# Parts are used up, and only once the workshop stands.
	data.scrap=Scrap.empty()
	data.coins=9999
	data.wood=20
	data.scrap[4]=3
	data.scrap[3]=1
	assert(not Progress.can_buy(data,"fenders") and Progress.wanted(data).has(3) and not Progress.wanted(data).has(4))
	data.scrap[3]=2
	assert(not Progress.can_buy(data,"fenders"))
	game.upgrade("work")
	var harm=Progress.bump(data,40.)
	menus.upgrades(true)
	menu.find_child("Up_fenders",true,false).pressed.emit()
	menus.close()
	assert(data.up.fenders==1 and data.scrap[4]==0 and data.scrap[3]==0)
	assert(Progress.bump(data,40.)<harm*.6 and Progress.bump(data,1.)==0)
	# A big fish can sink the boat, never from the pier, and a sunk boat still gets home.
	data.up.fenders=0
	rod.seated=true
	game.bump(40.)
	assert(data.hull==0)
	rod.seated=false
	rod.quarry=rod.school[0]
	rod.hook()
	for n in 9:game.bump(40.)
	assert(game.sinking() and rod.state==Rod.IDLE)
	game.start_aim()
	assert(rod.state==Rod.IDLE)
	data.wood=1
	data.coins=9000
	game.go_home()
	menu.find_child("Patch",true,false).pressed.emit()
	assert(data.hull==0 and data.wood==0 and data.coins==0)
	menus.close()
	# The sonar calls up something heavier than usual, and needs fish to charge.
	data.scrap.fill(99)
	data.wood=99
	data.coins=9000
	game.upgrade("sonar")
	assert(game.can_ping())
	var saved_returns=[]
	for f in rod.school:
		saved_returns.append(f.get("returns",0.))
		f.returns=rod.now+120
	assert(rod.call_up(4)==null)
	for i in rod.school.size():
		assert(rod.school[i].returns==rod.now+120)
		rod.school[i].returns=saved_returns[i]
	rod.rng.seed=8
	var usual=0.
	var called=0.
	for n in 60:
		rod.roll(rod.school[0])
		usual+=rod.school[0].weight/60
		data.ping=game.PING_FISH
		var f=rod.call_up(Progress.value(data,"sonar"))
		assert(f!=null and f.pos.distance_to(rod.stand)<=rod.reach)
		called+=f.weight/60
	print("usual fish %.1f kg, called by sonar %.1f kg"%[usual,called])
	assert(called>usual*2)
	game.ping()
	assert(data.ping==0 and not game.can_ping())
	game.ping()
	for n in 4:
		game.landed(0,.2)
		menus.close()
	assert(game.can_ping())
	# Lantern, tin lures and boot garden.
	for key in ["lamp","lures","worms"]:game.upgrade(key)
	assert(rod.glow==3)
	data.bait=1
	data.baits[1]=100
	for n in 100:game.use_bait()
	assert(data.baits[1]>25 and data.baits[1]<55)
	data.baits[1]=0
	data.garden=0
	for n in 10:
		data.bag.clear()
		game.landed(0,.2)
		menus.close()
	assert(data.baits[1]==3)
	for i in Scrap.ITEMS.size():
		menus.show_scrap(i,1)
	data.bait=0
	# Whole fights with damage: what the boat looks like afterwards.
	for setup in [["Wels catfish, first boat",0,7,16.,0,0,1],["Wels catfish, patched hull",0,7,16.,1,0,1],["Sturgeon, lake cruiser",3,7,30.,2,1,3],["Cthulhu, no tyres",4,7,999000.,3,0,4],["Cthulhu, two tyres",4,7,999000.,3,1,4],["Cthulhu, full ring",4,7,999000.,3,2,4]]:
		data.up.boat=setup[4]
		data.up.fenders=setup[5]
		var won=0
		var hurt=0.
		for n in 12:
			var r=real_fight(Fish.info(setup[1],setup[2]),setup[3],setup[6])
			won+=int(r[0])
			hurt+=r[1]/12
		print("%-28s landed %2d of 12, hull after %3d%%"%[setup[0],won,100-hurt*100])
		if setup[0]=="Cthulhu, full ring":assert(won>=10)
		if setup[0]=="Cthulhu, no tyres":assert(won<=2)
	print("SCRAP_OK")

func real_fight(kind,weight,with_rod):
	data.hull=0.
	rod.reset()
	rod.kit=with_rod
	rod.strain=game.Gear.RODS[with_rod].strain
	rod.quarry=rod.school[0]
	rod.quarry.kind=kind
	rod.quarry.weight=weight
	rod.spot=boat.position+Vector3(5,0,5)
	rod.quarry.pos=rod.spot
	rod.hook()
	while rod.state==Rod.FIGHT:
		rod.held=not rod.running and rod.tension<.75
		rod.tick_fight(1/60.)
	var won=rod.state==Rod.LAND
	rod.reset()
	var hurt=data.hull
	data.hull=0.
	return [won,hurt]

# Sailing between the boats, handing things over and laying the pieces.
func favours(d,area,dice):
	var time=0.
	for who in 3:
		if Quests.done(d,area,who):
			Quests.place(d,area,Quests.deliver(d,area,who))
			time+=45
		if Quests.current(d,area,who)!=null and not Quests.active(d,area,who):
			Quests.accept(d,area,who)
			time+=20
	if Quests.scanner(d,area)>=0 and d.up.get("sonar",0)>0:
		for i in 3:Quests.scan(d,area,i)
		time+=70
	return time

func shop_like_a_person(d,area):
	var rod_wanted=[1,1,2,3,4][area]
	while d.rods.max()<rod_wanted and d.coins>=game.Gear.RODS[d.rods.max()+1].price:
		d.coins-=game.Gear.RODS[d.rods.max()+1].price
		d.rods.append(d.rods.max()+1)
	for key in Progress.ORDER+Progress.SCRAP:
		var need=Progress.NEEDS.get(area+1,{}).get(key,0)
		while Progress.level(d,key)<maxi(need,area) and Progress.buy(d,key):pass

func seat_button():
	return menus.seat

func test_upgrades():
	var looks=[]
	for level in 4:
		game.world.fit_boat(level)
		var hull=game.world.hull
		assert(game.fittings.get_parent()==boat and hull.get_parent()==boat)
		# One mesh, and a different one for each hull.
		assert(hull.get_child_count()==1)
		var size=hull.get_child(0).mesh.surface_get_array_len(0)
		assert(not looks.has(size))
		looks.append(size)
		var first=hull.get_child(0)
		game.world.fit_boat(level)
		assert(first==hull.get_child(0))
	game.apply_gear()
	assert(game.world.boat_level==data.up.boat)
	var cabin=preload("res://scenery.gd").new()
	cabin.root=cabin
	var counts=[]
	for level in 3:
		cabin.cabin(Vector3.ZERO,level)
		assert(not counts.has(cabin.get_child_count()))
		counts.append(cabin.get_child_count())
		for child in cabin.get_children():child.free()
	cabin.free()
	# The boat shows how it is doing, and is whole again after a patch.
	var kept=[data.up.duplicate(),data.hull,data.wood,data.chapter]
	data.up={"boat":2}
	data.hull=0.
	game.fittings.fit(data)
	var fittings=game.fittings
	assert(fittings.model.mesh.get_surface_count()==0 and fittings.hull==game.world.hull)
	var sizes=[0]
	for add in [["fenders",1],["fenders",2],["sonar",1],["sonar",2],["lamp",1]]:
		data.up[add[0]]=add[1]
		fittings.fit(data)
		sizes.append(fittings.model.mesh.surface_get_array_len(0))
		assert(sizes[-1]>sizes[-2])
	for hurt in [.3,.6,.9]:
		data.hull=hurt
		fittings.fit(data)
		sizes.append(fittings.model.mesh.surface_get_array_len(0))
		assert(sizes[-1]>sizes[-2] and game.world.hull.position.y<0)
	# Ninety coins for each percent, and only as far as the money goes.
	data.wood=9
	data.coins=90*30+50
	game.patch()
	assert(is_equal_approx(data.hull,.6) and data.coins==50 and data.wood==7)
	game.patch()
	assert(is_equal_approx(data.hull,.6))
	data.coins=90*60
	game.patch()
	assert(data.coins==0 and data.wood==4)
	assert(data.hull==0 and game.world.hull.position.y==0 and fittings.model.mesh.surface_get_array_len(0)==sizes[5])
	# Finn sits on land by the fire, but only once they have met.
	game.travel(0)
	assert(game.world.land.is_land(game.finn.position,0.))
	for chapter in [0,1,6]:
		data.chapter=chapter
		game.finn.animate(.1,data,boat.position)
		assert(game.finn.visible==(chapter>0))
	data.up=kept[0]
	data.hull=kept[1]
	data.wood=kept[2]
	data.chapter=kept[3]
	game.apply_gear()
	# Trees stand on dry land, clear of the view, and there is enough of everything.
	var Flora=preload("res://flora.gd")
	for area in 5:
		game.world.rebuild(area,data.levels)
		var shore=preload("res://shore.gd").new(game.world.land.lake)
		var trees=0
		var plants=0
		for bed in Flora.planted[area]:
			for place in Flora.planted[area][bed]:
				plants+=1
				if not Flora.WOODS[area].has(bed[0]):continue
				trees+=1
				var q=Vector2(place.origin.x,place.origin.z)
				assert(shore.reach(q)>1. and place.origin.y>.5)
		print("%s: %d trees, %d plants"%[Fish.PLACES[area],trees,plants])
		assert(trees>40 and plants>300 and plants<4600)
		# What looks like land is land: the ground crosses the water level at the shore.
		for p in game.world.land.lake.bank:
			if absf(p.x)<60 and absf(p.y)<60:assert(absf(shore.height(p))<.06)
	# A fish he has caught shows its colours. The others are shadows.
	rod.known={"Perch":1}
	for id in 2:
		var f=rod.school[id]
		f.id=id
		f.kind=Fish.info(0,id)
		rod.dress(f)
		assert(f.body.visible==(id==0) and (id==0 or f.skin.visible))
	game.world.rebuild(0,data.levels)
	game.loaded_area=-1
	game.travel(0)
	print("LIVING_WORLD_OK")
	# Every quality keeps the trees, the outline and the game itself. Only the drawing changes.
	var Quality=preload("res://quality.gd")
	for level in [0,1,2]:
		game.set_quality(level)
		var trees=0
		for o in game.world.land.get_children():
			if o is MultiMeshInstance3D and o.multimesh.instance_count>0:trees+=1
		assert(trees>10 and is_equal_approx(get_viewport().scaling_3d_scale,Quality.LEVELS[level].scale))
		assert(rod.land==game.world.land and game.world.land.is_land(Vector3(-3,0,-5)) and not game.world.land.is_land(game.World.HOME))
	menus.settings()
	menu.find_child("Graphics",true,false).pressed.emit()
	assert(Quality.level==1)
	game.set_quality(2)
	# The lake is not drawn behind a screen that hides it.
	menus.hut()
	game._process(.02)
	assert(get_viewport().disable_3d and Engine.max_fps==30)
	menus.settings()
	game._process(.02)
	assert(not get_viewport().disable_3d and Engine.max_fps==60)
	menus.close()
	print("QUALITY_OK")
	# Gulls keep to their own places. They rest on the water, and leave when he comes near.
	var before=[data.boat,data.open,data.area]
	data.boat=true
	data.open=true
	game.travel(4)
	var gulls=game.life.gulls
	var sat=0
	for n in 60*90:
		# He sails back and forth. Nobody may follow him.
		var ship=Vector3(30*sin(n*.004),0,20)
		gulls.animate(1/60.,ship)
		if n%30:continue
		for b in gulls.birds:
			assert(Vector2(b.pos.x-b.home.x,b.pos.z-b.home.z).length()<16 and b.pos.y<11 and b.pos.y>-.1)
			if b.state==gulls.SIT:
				sat+=1
				assert(not game.world.land.is_land(b.pos,.8) and b.pos.distance_to(ship)>gulls.SCARED-1.)
	assert(sat>50)
	var calm=null
	for n in 60*60:
		gulls.animate(1/60.,Vector3(-60,0,60))
		for b in gulls.birds:
			if b.state==gulls.SIT:calm=b
		if calm!=null:break
	gulls.animate(1/60.,calm.pos+Vector3(4,0,0))
	assert(calm.state==gulls.FLY)
	for n in 60*3:gulls.animate(1/60.,calm.goal+Vector3(4,0,0))
	assert(calm.pos.y>2.)
	data.boat=before[0]
	data.open=before[1]
	game.travel(before[2])
	print("GULLS_OK")
	print("VISIBLE_UPGRADES_OK")

# The day goes round, every hour can be reached by the fire, and no fish is ever out of reach.
func test_daytime():
	var kept=[data.chapter,data.hour,data.boat,data.journal.duplicate()]
	data.chapter=1
	data.boat=true
	assert([4.9,5.,8.,18.,21.,23.9].map(Daytime.part)==[3,0,1,2,3,3])
	assert(Daytime.dark(12.)==0 and Daytime.dark(0.)==1 and Daytime.dark(23.9)==1)
	assert(Daytime.tint(12.)==Color.WHITE and Daytime.tint(0.).is_equal_approx(Daytime.tint(24.)))
	# Every water has something for every part of the day.
	for area in 5:
		var parts=[]
		for id in 8:
			if Fish.when(area,id)>=0 and not parts.has(Fish.when(area,id)):parts.append(Fish.when(area,id))
		assert(parts.size()==4)
	data.hour=12.
	var noon=Progress.odds(data,0)
	data.hour=23.
	var late=Progress.odds(data,0)
	for id in 8:
		assert(noon[id]>0 and late[id]>0)
	assert(late[7]>noon[7] and noon[1]>late[1])
	# A menu stops the clock, and so does the setting.
	game.travel(0)
	menus.close()
	data.hour=20.99
	menus.hut()
	run_for(1.)
	assert(data.hour==20.99)
	menus.close()
	data.passing=false
	run_for(1.)
	assert(data.hour==20.99)
	data.passing=true
	run_for(1.)
	assert(Daytime.part(data.hour)==3)
	data.hour=23.999
	run_for(1.)
	assert(data.hour<.1)
	# From another water, by the button in the hut.
	data.open=true
	game.travel(2)
	menus.hut()
	menu.find_child("Fire",true,false).pressed.emit()
	assert(data.area==0 and menu.get_script()==menus.Campfire)
	assert(menu.find_child("Night",true,false).disabled)
	for part in [0,1,2,3]:
		if not menus.is_open():game.campfire()
		assert(menus.Campfire.words(data).length()<190)
		menu.find_child(menus.Campfire.ORDER[part],true,false).pressed.emit()
		assert(Daytime.part(data.hour)==part and not menus.is_open())
	# By touching the fire itself.
	run_for(1.)
	var spot=cam.unproject_position(game.Lakeside.FIRE+Vector3.UP*.4)
	touch(spot,true)
	assert(menu.get_script()==menus.Campfire)
	touch(spot,false)
	menus.close()
	for area in 5:
		for fires in 8:
			data.fires=fires
			data.chapter=area+1
			assert(menus.Campfire.words(data).length()<190)
	game.daylight.shown=23.
	data.hour=5.6
	for i in 400:game.daylight.tick(game,1/60.)
	assert(game.daylight.shown==5.6)
	data.fires=0
	data.open=false
	data.chapter=kept[0]
	data.hour=kept[1]
	data.boat=kept[2]
	data.journal=kept[3]
	menus.close()
	game.travel(0)
	game.apply_gear()
	print("DAYTIME_OK")

func run_tests():
	test_upgrades()
	test_pier()
	test_angler()
	test_waters()
	for area in [0,1,2,3,4]:
		game.travel(area)
		test_sailing()
	# Reset only the synthetic pickups from random navigation before testing the tutorial.
	for region in data.waters.values():region.wood.clear()
	game.home()
	game.world.restore_supplies(game.local_water.wood,0)
	data.wood=0
	data.stage=0
	game.travel(0)
	preload("res://lake_checks.gd").run(game.world.land)
	assert(hud.get_rect().encloses(cast.get_rect()))
	game.collect(logs[0])
	game.collect(logs[0])
	assert(data.wood==2)
	game.home()
	game.travel(0)
	assert(not logs[0].visible)
	game.travel(1)
	assert(logs[0].visible)
	game.travel(0)
	assert(not logs[0].visible)
	game.collect(logs[1])
	game.collect(logs[2])
	assert(data.wood==5)
	# Upgrades cost what they say, and nothing happens without the wood.
	data.coins=1200
	game.upgrade("work")
	assert(data.levels[1]==0 and data.coins==1200)
	data.wood=10
	game.upgrade("work")
	assert(data.levels[1]==1 and data.wood==0 and data.coins==0 and not logs[0].visible)
	data.levels[1]=0
	test_fishing()
	test_species()
	rod.quarry=rod.school[0]
	rod.quarry.weight=.5
	rod.state=Rod.LAND
	rod.clock=0.
	run_for(1.)
	assert(rod.state==Rod.IDLE)
	assert(data.bag.size()==1)
	test_book()
	game.go_home()
	assert(menu.get_script()==menus.Hut)
	var worth=game.worth()
	menu.find_child("Sell",true,false).pressed.emit()
	assert(worth>0 and data.coins==worth and data.bag.is_empty() and menu.get_script()==menus.Hut)
	menus.close()
	game.travel(1)
	game.travel(0)
	assert(not rod.school[0].node.visible)
	assert(not logs[0].visible)
	game.travel(1)
	menus.journal()
	for screen in [menus.upgrades,menus.shop,menus.map,menus.quests,menus.settings]:
		screen.call()
		assert(menus.is_open())
	menus.close()
	test_people()
	test_bumping()
	test_shortcut()
	test_keeping()
	test_back()
	test_favours()
	test_weather()
	test_sound()
	test_daytime()
	test_story()
	test_scrap()
	test_pace()
	print("HARBOR_TEST_OK")
	get_tree().quit()
