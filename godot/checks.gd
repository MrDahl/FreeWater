extends Node
# Automated play used by the build: "-- test" checks the rules, "-- preview" takes pictures.
const Rod=preload("res://rod.gd")
const Fish=preload("res://fish.gd")
const Save=preload("res://save.gd")
var game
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

func capture():
	await get_tree().create_timer(.7).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/harbor.png")
	start_aim_from_pier()
	await shot("pier")
	rod.reset()
	data.boat=true
	rod.sit(false)
	data.levels=[1,1,1]
	data.stage=5
	game.world.rebuild(0,data.levels)
	rod.land=game.world.land
	menus.refresh()
	for area in [1,2,3,0]:
		game.travel(area)
		await get_tree().create_timer(.35).timeout
		await shot("water%d"%area)
	await get_tree().create_timer(.6).timeout
	await shot("village")
	game.set_process(false)
	var view = cam.transform
	var size = cam.size
	menus.hide()
	cam.size = 10.5
	cam.position = Vector3(-5.3,1.,.52)+cam.basis.z*46.
	await shot("camp")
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
	rod.quarry.weight=11.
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
	get_tree().quit()

func start_aim_from_pier():
	game.start_aim()
	rod.aim_at(rod.stand+Vector3(4,0,5))
	run_for(.4)

func run_for(seconds):
	for i in roundi(seconds*60):game._process(1/60.)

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
func duel(weight,skill,kind=Fish.info(0,0).merged({"pull":1.,"temper":1.},true)):
	rod.reset()
	rod.quarry=rod.school[0]
	rod.quarry.kind=kind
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

func odds(weight,skill,n=40,kind=Fish.info(0,0).merged({"pull":1.,"temper":1.},true)):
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
	assert(Fish.SPECIES.size()==32)
	var names={}
	for area in 4:
		for id in 8:
			var kind=Fish.info(area,id)
			names[kind.name]=true
			assert(kind.min>0 and kind.max>kind.min)
			# Even the heaviest of each kind can be landed.
			var late=odds(kind.max,1,12,kind)
			var good=odds(kind.max,2,12,kind)
			print("%-16s %5.1f kg   late %3d%%   good %3d%% %5.1fs"%[kind.name,kind.max,late[0]*100,good[0]*100,good[1]])
			assert(good[0]>.8)
	assert(names.size()==32)
	# Old saves keep their catches, and new keys are filled in.
	var old=Save.DEFAULTS.duplicate(true)
	old.merge({"journal":{"Damselfish":3,"Pike":2}},true)
	assert(Fish.known(old.journal)==1 and Fish.older(old.journal)==3 and old.best=={})

# Sails between random places: no leaps, no land, and the boat always comes to rest.
func test_sailing(trips=25):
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
	for area in [1,2,3,0]:
		game.travel(area)
		var land=game.world.land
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
	assert(menu.NOTES.size()==32 and menus.Book.Picture.Art.SHAPES.size()==32)
	assert(Fish.known_in(0,data.journal)==1 and Fish.known_in(1,data.journal)==0)
	menu.turned.emit(0,1)
	assert(menu.id==1)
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
	data.totals=[0,0,0,0]
	data.xp=0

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
	assert(data.coins==21850 and data.rod==2 and data.rods==[0,2] and rod.reach==12.5)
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

func seat_button():
	return menus.seat

func run_tests():
	test_pier()
	test_angler()
	test_waters()
	for area in [0,1,2,3]:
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
	assert(data.stage==1 and data.wood==5)
	game.construct(0)
	assert(data.levels[0]==1 and data.wood==0 and not logs[0].visible)
	test_fishing()
	test_species()
	rod.quarry=rod.school[0]
	rod.state=Rod.LAND
	rod.clock=0.
	run_for(1.)
	assert(rod.state==Rod.IDLE)
	assert(data.bag.size()==1 and data.stage==3)
	test_book()
	menus.market()
	menu.get_child(0).get_child(2).pressed.emit()
	assert(data.coins>10000 and data.stage==4)
	game.travel(1)
	assert(data.stage==5)
	game.travel(0)
	assert(not rod.school[0].node.visible)
	assert(not logs[0].visible)
	game.travel(1)
	menus.journal()
	menus.build_menu()
	menus.settings()
	menus.destinations()
	menus.close()
	print("HARBOR_TEST_OK")
	get_tree().quit()
