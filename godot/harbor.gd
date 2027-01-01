extends Node3D
# The game itself: sailing, input, progress and prices. It ties the other scripts together.
const Fish=preload("res://fish.gd")
const Weather=preload("res://weather.gd")
const Rod=preload("res://rod.gd")
const World=preload("res://world.gd")
const Menus=preload("res://menus.gd")
const Save=preload("res://save.gd")
const Gear=preload("res://gear.gd")
const Progress=preload("res://progress.gd")
const Scrap=preload("res://scrap.gd")
const PING_FISH=4 # Catches it takes to charge the sonar
const GARDEN_FISH=10
const Quests=preload("res://quests.gd")
const Quality=preload("res://quality.gd")
const Daytime=preload("res://daytime.gd")
const Lakeside=preload("res://lakeside.gd")
const Story=preload("res://story.gd")
const Checks=preload("res://checks.gd")
const DRIFTWOOD=.4 # Chance of wood with each catch
const PIER_FISH=3 # Catches from the pier before Finn lends you his boat
var data=Save.DEFAULTS.duplicate(true)
var world=World.new()
var people=preload("res://people_boats.gd").new()
var visiting=-1 # Whose boat he is sailing to
var careful=false # On an errand he keeps clear of the others. Otherwise he may run into them
var steering=-1. # Seconds the finger has been held on the water, or -1
var rod=Rod.new()
var daylight=preload("res://daylight.gd").new()
var life=preload("res://life.gd").new()
var sound=preload("res://sound.gd").new()
var sailing=false # The boat is on its way
var showers=preload("res://showers.gd").new()
var finn=preload("res://finn.gd").new()
var fittings=preload("res://boat_fittings.gd").new()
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
var legend=""
var jolt=0.
var mended=false
var wearing=false
var calm=false
var local_water=preload("res://water_state.gd").new()
var loaded_area=-1

func _ready():
	var args=OS.get_cmdline_user_args()
	test=args.has("test") or args.has("preview") or args.has("art")
	if not test:
		data=Save.read()
		Quality.load_choice()
	Engine.max_fps=60
	get_tree().quit_on_go_back=false
	add_child(world)
	add_child(people)
	world.setup()
	world.set_quality()
	boat=world.boat
	boat.add_child(fittings)
	fittings.hull=world.hull
	add_child(finn)
	add_child(life)
	life.splashed.connect(func(p):rod.ripple(p,1.3))
	add_child(rod)
	rod.setup(world.cam,boat,world.land)
	rod.angler=world.angler
	rod.caught.connect(landed)
	rod.message.connect(menus.say)
	rod.changed.connect(menus.refresh)
	rod.bait_taken.connect(use_bait)
	rod.bumped.connect(bump)
	rod.snagged.connect(haul)
	rod.slipped.connect(got_away)
	add_child(daylight)
	add_child(showers)
	sound.load_choice()
	sound.silent=test
	add_child(sound)
	rod.heard.connect(sound.play)
	showers.flashed.connect(sound.thunder)
	add_child(menus)
	menus.setup(self)
	travel(data.away if data.away>0 else data.area)
	world.follow(1.,0.,Vector3.ZERO,rod.stand)
	if not test:menus.title(func():
		resume_story()
		if not menus.is_open():hand_over())
	if test:
		var checks=Checks.new()
		checks.game=self
		add_child(checks)
		if args.has("test"):checks.run_tests.call_deferred()
		elif args.has("art"):checks.make_art.call_deferred()
		else:checks.capture.call_deferred()

# The back button, a swipe from the edge, and being put aside for a phone call.
var leaving=0.
func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:go_back()
	elif what==NOTIFICATION_APPLICATION_PAUSED and is_node_ready() and not test:save()

# One step back. Out on the water it takes two to leave, and a fish on the line is never lost by a slip of the thumb.
func go_back():
	if menus.is_open():
		leaving=0.
		if menus.menu.has_method("back"):menus.menu.back()
		elif menus.menu.has_signal("closed"):menus.menu.closed.emit()
		else:menus.leave()
	elif rod.state==Rod.AIM:
		rod.reset()
		menus.refresh()
	elif rod.state!=Rod.IDLE:return
	elif leaving>0:
		save()
		if not test:get_tree().quit()
	else:
		leaving=3.
		menus.say("Everything is saved. Go back once more to leave.")
		save()

# From Settings. Plants are made again, because there are fewer or simpler ones.
func set_quality(level):
	Quality.level=level
	if not test:Quality.save_choice()
	world.set_quality()
	preload("res://greenery.gd").meshes.clear()
	world.rebuild(data.area,data.levels,data.up.get("hut",0))
	life.arrive(data.area,world.land)
	rod.land=world.land
	local_water.refresh(world.logs,boat,Time.get_unix_time_from_system())

func travel(area):
	menus.close()
	data.away=0
	if area==loaded_area or (loaded_area>=0 and area!=0 and not (data.boat and Progress.is_open(data,area))):return
	if loaded_area>=0:local_water.store_school(rod.school)
	loaded_area=area
	data.area=area
	local_water.enter(data,area)
	boat.position=World.HOME
	target=World.HOME
	world.rebuild(area,data.levels,data.up.hut)
	rod.land=world.land
	rod.water=area
	people.arrive(area,world.land,data)
	life.arrive(area,world.land)
	visiting=-1
	rod.drop_boss()
	if area==0:mend()
	apply_gear()
	rod.sit(not data.boat)
	var now=Time.get_unix_time_from_system()
	world.restore_supplies(local_water.wood,now)
	local_water.restore_school(rod,boat.position,now)
	save()
	tell_mended()

# Finn mends your rod for free whenever you are back at Forest Lake.
func mend():
	if data.wear>=.25 and loaded_area==0 and is_inside_tree():mended=true
	data.wear=0.
	apply_gear()

func apply_gear():
	var kit=Gear.RODS[data.rod]
	rod.strain=Gear.strain(data.rod,data.wear)
	rod.reach=kit.reach
	rod.window=kit.window
	rod.bait=data.bait
	rod.kit=data.rod
	rod.quick=Progress.value(data,"hut")
	rod.odds=Progress.odds(data,data.area)
	rod.known=data.journal
	rod.late=data.chapter>=Progress.DONE
	rod.best=data.best
	rod.glow=Progress.value(data,"lamp")
	rod.bottom=data.bottom and Progress.finds_scrap(data)
	rod.snag=Scrap.CHANCE
	world.fit_boat(data.up.boat)
	fittings.fit(data)

func take_rod(i):
	if not data.rods.has(i):
		if data.coins<Gear.RODS[i].price:return
		data.coins-=Gear.RODS[i].price
		sound.play("coins")
		data.rods.append(i)
		data.wear=0.
	data.rod=i
	apply_gear()
	save()

# Finn's other rod drags along the bottom, for the things people threw away.
func swap_rod():
	if rod.state!=Rod.IDLE or not Progress.finds_scrap(data):return
	data.bottom=not data.bottom
	sound.play("latch")
	apply_gear()
	menus.say("The bottom rod. Cast, let it sink, and hold to drag." if data.bottom else "Back to the fishing rod.")
	save()

# The next kind of bait he has, from the button on the water.
func next_bait():
	if rod.state!=Rod.IDLE:return
	for step in range(1,5):
		var i=(data.bait+step)%4
		if i==0 or data.baits[i]>0:
			take_bait(i)
			menus.say("Bait:  %s.  %s"%[Gear.BAITS[i].name," ".join(Gear.BAITS[i].lines)])
			return

func take_bait(i):
	if i>0 and data.baits[i]<=0:return
	data.bait=i
	apply_gear()
	save()

func buy_bait(i):
	if i==0 or data.coins<Gear.BAITS[i].price:return
	data.coins-=Gear.BAITS[i].price
	sound.play("coins")
	data.baits[i]+=Gear.BAITS[i].pack
	data.bait=i
	apply_gear()
	save()

# A bite takes the bait, whether or not the fish is landed.
func use_bait():
	if data.bait==0 or rod.rng.randf()<Progress.value(data,"lures"):return
	data.baits[data.bait]-=1
	if data.baits[data.bait]<=0:data.bait=0
	# The fish on the line keeps the bait it took, so the rod is updated afterwards.
	save()

func home():
	menus.close()
	if data.area==0:mend()
	boat.position=World.HOME
	target=World.HOME
	tell_mended()
	save()

func tell_mended():
	if mended:sound.play("hammer",-6.)
	if mended:menus.say("Finn mended your rod. Good as new!")
	mended=false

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
	sound.play("latch")
	menus.refresh()

func board():
	if not rod.seated:return true
	if not data.boat:
		menus.say("Catch %d fish from the pier, and Finn lends you his boat."%PIER_FISH)
		return false
	rod.sit(false)
	sound.play("latch")
	menus.refresh()
	return true

# Catch records are saved before the player dismisses the card. Reconstruct the
# pending conversation from that record, including saves made by older builds.
func resume_story():
	if data.chapter==0:
		if data.boat and data.totals[0]>=PIER_FISH:
			gift=true
			put_away()
		elif not data.seen.has("prologue"):
			tell("prologue")
	elif data.chapter==Progress.SEA+1:
		for species in ["Cthulhu","Kraken","Moby Dick"]:
			if not data.journal.has(species):continue
			if not data.seen.has(SEA_SCENES[species]):
				legend=species
				put_away()
			break
	elif data.chapter>=Progress.DONE:the_bet()

# After the ending there is one thing left to do: a really big one of every kind.
func the_bet():
	if not data.seen.has("bet"):tell("bet")

const SEA_SCENES={"Moby Dick":"whale","Kraken":"kraken","Cthulhu":"ending"}

# Runs when a catch has been put away.
func put_away():
	if gift:
		gift=false
		data.chapter=1
		people.refresh(data)
		tell("finn")
	elif legend!="":
		var scene=SEA_SCENES[legend]
		legend=""
		if scene=="ending":
			data.chapter=Progress.DONE
			apply_gear()
			tell(scene,the_bet)
		else:tell(scene)
	elif data.chapter>=Progress.DONE and Fish.trophies(data.best)==Fish.ALL_TROPHIES and not data.seen.has("won"):tell("won")
	elif wearing:menus.say("Your rod is getting worn. Finn mends it for free at Forest Lake.")
	wearing=false

# Plays a scene from story.gd, then runs after.
func tell(id,after=Callable()):
	if not data.seen.has(id):data.seen.append(id)
	save()
	menus.show_story(id,after)

func sinking():
	return data.hull>=1

# A strong fish on the run pulls the boat about. From the pier there is nothing to break.
func bump(weight):
	if rod.seated:return
	var harm=Progress.bump(data,weight)
	if harm<=0:return
	jolt=clampf(harm*9,.25,1)
	sound.play("bump",-4.)
	data.hull=minf(1,data.hull+harm)
	fittings.fit(data)
	if sinking():
		rod.lose("The boat is taking on water! You cut the line.",true)
		save()

# He ran into somebody.
func knock(who):
	jolt=.7
	sound.play("bump")
	data.hull=minf(1,data.hull+Progress.KNOCK)
	fittings.fit(data)
	rod.ripple((boat.position+people.spots[who])*.5,2.2)
	menus.say("The boat is taking on water. Patch her at the hut." if sinking() else "%s: \"%s\""%[Quests.PEOPLE[data.area][who].name,people.WORDS.pick_random()])
	save()

# Costs money and a little wood. Without enough wood, Finn finds the rest and sighs.
func patch():
	var cost=Progress.patch(data)
	if cost[0]==0:return
	data.coins-=cost[1]
	data.wood-=cost[2]
	sound.play("hammer")
	data.hull=0. if cost[0]==cost[3] else data.hull-cost[0]/100.
	fittings.fit(data)
	save()

# Something that is not a fish.
func haul():
	var i=Scrap.find(data,data.area,rod.rng,Progress.wanted(data))
	data.scrap[i]+=1
	data.cleaned+=1
	sound.play("clank")
	save()
	people.refresh(data)
	menus.show_scrap(i,data.scrap[i])
	if test:return
	if not data.seen.has("scrap"):
		tell("scrap")
		return
	be_thanked()

# Freewater notices that somebody is cleaning the water.
func be_thanked():
	for step in Scrap.THANKS:
		if data.cleaned>=step[0] and not data.seen.has(step[1]):
			data.coins+=step[2]
			sound.play("done")
			tell(step[1])
			return

# ---- The legends ----
# Far from the harbour the sonar finds the next one, and only one at a time. If it gets away he has
# to find it again. The second time it has grown curious, and stays until he has met it.
const DEEP=110. # Metres from the harbour

func depth():
	return Vector2(boat.position.x-World.HOME.x,boat.position.z-World.HOME.z).length()

# Whether there is a legend to be found here and now with the sonar.
func deep_echo():
	return data.area==Progress.SEA and rod.boss==null and data.lost<2 and depth()>=DEEP and Progress.next_legend(data)>=0

func got_away():
	data.lost+=1
	if data.lost<2:rod.drop_boss()
	else:rod.place_boss()
	if not sinking():menus.say("It got away. Find it again with the sonar." if data.lost<2 else "It got away, but it is curious now. It stays. Cast again!")
	save()

func watch_legend():
	if data.area!=Progress.SEA or rod.state!=Rod.IDLE:return
	if rod.boss!=null and depth()<DEEP-20:
		rod.drop_boss()
		menus.say("It will not follow you towards land.")
	elif rod.boss==null and data.lost>=2 and depth()>=DEEP and Progress.next_legend(data)>=0:
		rod.call_boss(Progress.next_legend(data))
		menus.say("It is here again.")

# What to do next about the legends, or nothing.
func legend_hint():
	if data.area!=Progress.SEA or rod.bottom:return ""
	if rod.boss!=null:
		if rod.kit<Gear.RODS.size()-1:return "It will only bite on the Leviathan rod"
		if rod.bait!=3:return "It will only come for Giant's feast"
		return "Cast near the shadow"
	var id=Progress.next_legend(data)
	if id<0 or (data.chapter>=Progress.DONE and depth()<DEEP-50):return ""
	if depth()<DEEP:return "%s waits far out.   %d m farther from the harbour"%[Progress.WAITING[id-5],ceili(DEEP-depth())]
	return "Something is down there. Use the sonar"

func can_ping():
	if Progress.level(data,"sonar")>0 and not rod.seated and deep_echo():return true
	if Progress.level(data,"sonar")>0 and not rod.seated and people.mark_near(boat.position,data)>=0:return true
	return Progress.level(data,"sonar")>0 and not rod.seated and data.ping>=PING_FISH

func ping():
	if not can_ping() or rod.state!=Rod.IDLE:return
	if people.mark_near(boat.position,data)>=0:
		scan()
		return
	if deep_echo():
		data.bottom=false
		apply_gear()
		rod.call_boss(Progress.next_legend(data))
		save()
		sound.play("answer",0.,0.)
		rod.buzz(200)
		menus.say("Ping...   ...   something enormous answers.")
		return
	apply_gear()
	var up=rod.call_up(Progress.value(data,"sonar"))
	if up==null:
		menus.say("Only an echo. Try a little farther out.")
		return
	sound.play("ping",0.,0.)
	data.ping=0
	data.bottom=false # This is one for the other rod
	apply_gear()
	save()
	menus.say("A big %s is coming up. Cast at the shadow!"%up.kind.name.to_lower() if rod.late else "Something big is coming up. Cast at the shadow!")

# The way home from any water: straight into the hut.
func go_home():
	if rod.state!=Rod.IDLE:return
	var from=data.area
	if from!=0:travel(0)
	data.away=from
	home()
	menus.hut()

# Out of the hut again, to the water he came from.
func set_out():
	if data.away>0:travel(data.away)

# So far out that the harbour cannot be seen.
func far_out():
	return data.area==Progress.SEA and boat.position.distance_to(World.HOME)>45

func sail_home():
	visiting=-1
	careful=true
	target=world.land.sail_target(World.HOME)

# The hours only pass outside, with no screen open.
func pass_time(dt):
	if not data.passing:return
	var before=Daytime.part(data.hour)
	data.hour=fposmod(data.hour+dt/Daytime.HOUR,24.)
	var now=Daytime.part(data.hour)
	if now==before:return
	new_hours()
	if rod.state<=Rod.WAIT and menus.notice<=0:menus.say(Daytime.ARRIVE[now])
	menus.refresh()

# Other fish are about. Those in sight stay where they are.
func new_hours(everywhere=false):
	apply_gear()
	for area in data.waters:
		if int(area)!=data.area:data.waters[area].fish.clear()
	for f in rod.school:
		if everywhere or (f!=rod.quarry and f.pos.distance_to(rod.stand)>19):rod.roll(f)

# Other fish are keen now. Nothing in the water changes before his eyes.
func turn_weather():
	new_hours()
	if rod.state<=Rod.WAIT and menus.notice<=0 and not menus.is_open():menus.say(Weather.comes(data.weather,data.area))
	menus.refresh()

# From Settings: as it comes, or always the same.
func set_sky(kind):
	data.sky=kind
	if kind<0:data.spell=0.
	Weather.pass_time(data,0.,rod.rng)
	turn_weather()
	save()

func campfire():
	if data.chapter<1 or rod.state!=Rod.IDLE:return
	if data.area!=0:travel(0)
	menus.campfire()

func rest(part):
	data.hour=Daytime.WAKE[part]
	data.fires+=1
	if not test and data.sky<0:Weather.roll(data,rod.rng)
	new_hours(true)
	menus.indoors=false
	home()
	set_out()
	menus.say(Daytime.ARRIVE[part])

func begin_chapter():
	if not Progress.ready(data):return
	data.chapter+=1
	sound.play("chapter",0.,0.)
	save()
	tell("ch%d"%data.chapter,func():
		travel(data.chapter-1)
		if not test:hand_over())

# The bottom rod comes with its own small scene, also for those who were past chapter 2 already.
func hand_over():
	if Progress.finds_scrap(data) and not data.seen.has("rake"):
		tell("rake",func():menus.say("New: tap Fishing rod to change to the bottom rod."))

# Clears everything and starts the story again.
func new_story():
	data.clear()
	data.merge(Save.DEFAULTS.duplicate(true))
	loaded_area=-1
	gift=false
	legend=""
	travel(0)
	tell("prologue")

# For testing, and for anyone whose game was lost: a fresh start at a later chapter.
func start_at(chapter):
	data.clear()
	data.merge(Save.DEFAULTS.duplicate(true))
	data.chapter=chapter
	data.boat=true
	data.coins=600
	data.wood=6
	data.seen=["prologue","finn"]
	data.totals[0]=PIER_FISH
	for before in range(1,chapter):
		data.seen.append("ch%d"%(before+1))
		data.puzzle[before-1]=Quests.ALL
		data.totals[before-1]=8
		for who in 3:data.quests[(before-1)*3+who]=[2,false,0]
		for id in 8:
			var kind=Fish.info(before-1,id)
			data.journal[kind.name]=1
			data.best[kind.name]=kind.min
		for key in Progress.NEEDS[before]:
			var want=Progress.NEEDS[before][key]
			match key:
				"rod":data.rods=range(want+1)
				"work":data.levels[1]=1
				"light":data.levels[2]=1
				_:data.up[key]=maxi(want,data.up.get(key,0))
	data.rod=data.rods.max()
	if chapter>2:data.seen+=["rake","scrap"]
	if chapter>3:data.seen.append("sonar")
	if chapter>4:data.seen.append("legends")
	loaded_area=-1
	gift=false
	legend=""
	travel(chapter-1)
	save()
	menus.close()
	if not test:hand_over()

# For testing. Everything is bought and built, the five fish of the sea and the whole chart are in the book,
# and he lies far out with the sonar ready. Nothing he already has is taken away.
func ready_for_legends():
	data.boat=true
	data.chapter=maxi(data.chapter,Progress.SEA+1)
	for id in ["prologue","finn","rake","scrap","sonar","legends","ch2","ch3","ch4","ch5"]:
		if not data.seen.has(id):data.seen.append(id)
	data.rods=range(Gear.RODS.size())
	data.rod=Gear.RODS.size()-1
	data.baits[3]=maxi(data.baits[3],9)
	data.bait=3
	data.bottom=false
	data.hull=0.
	data.wear=0.
	for key in Progress.ORDER+Progress.SCRAP:
		var top=Progress.TRACKS[key].steps.size()-1
		match key:
			"work":data.levels[1]=top
			"light":data.levels[2]=top
			_:data.up[key]=top
	for id in 5:
		var kind=Fish.info(Progress.SEA,id)
		if data.journal.has(kind.name):continue
		data.journal[kind.name]=1
		data.best[kind.name]=kind.min
	data.totals[Progress.SEA]=maxi(data.totals[Progress.SEA],5)
	data.puzzle[Progress.SEA]=Quests.ALL
	for who in 3:data.quests[Progress.SEA*3+who]=[2,false,0]
	gift=false
	legend=""
	loaded_area=-1
	travel(Progress.SEA)
	boat.position=Vector3(0,0,DEEP+30)
	target=boat.position
	apply_gear()
	save()
	menus.refresh()
	menus.say("Everything is ready. Scan the deep!" if Progress.next_legend(data)>=0 else "Everything is ready.")

func worth():
	var total=0
	for f in data.bag:total+=f.price
	return int(total*data.rate*Progress.value(data,"light"))

func sell(total):
	if data.bag.is_empty():return
	data.bag.clear()
	data.coins+=total
	sound.play("coins")
	save()
	menus.hut("Sold for %s coins"%Gear.coins(total))

func upgrade(key):
	if not Progress.buy(data,key):return
	sound.play("hammer",0.,.02)
	apply_gear()
	if data.area==0 and key in ["work","light","hut"]:
		world.rebuild(0,data.levels,data.up.hut)
		rod.land=world.land
	if key=="sonar":data.ping=PING_FISH
	save()
	if key=="sonar" and not data.seen.has("sonar") and not test:tell("sonar")

func accept_quest(area,who):
	Quests.accept(data,area,who)
	sound.play("notch")
	apply_gear()
	save()
	people.refresh(data)

func deliver_quest(area,who):
	var piece=Quests.deliver(data,area,who)
	sound.play("done",0.,0.)
	apply_gear()
	save()
	people.refresh(data)
	return piece

# After the last favour, Captain Brandt tells what is out there.
func after_talk(area,who,look):
	var go_on=func():
		if look:menus.quests()
		else:menus.close()
	if area==3 and who==2 and Quests.state(data,3,2)[0]==2 and not data.seen.has("legends"):tell("legends",go_on)
	else:go_on.call()

func piece_placed(area):
	sound.play("star" if Quests.complete(data,area) else "notch",0.,0.)
	apply_gear()
	save()
	if area==Progress.SEA and Quests.complete(data,area) and data.chapter<Progress.DONE:
		var missing=Progress.missing_gear(data)
		menus.say("The chart is whole. Next: "+missing if missing!="" else "The chart is whole. Something moves in the deep.")

# Sails up beside someone, or talks at once when already there.
func visit(who):
	if not board():return
	if people.spots[who].distance_to(boat.position)<3.8:
		menus.talk(who)
		return
	visiting=who
	careful=true
	var side=people.spots[who]+(boat.position-people.spots[who]).normalized()*3.1
	target=world.land.sail_target(side)

# From the quest screen or the slips at the edge: sail there, or talk if he is there already.
func call_on(who):
	if menus.is_open():menus.close()
	if rod.state==Rod.IDLE and data.boat:visit(who)

# Half the length and half the width of his own boat.
func hull_size():
	return [1.35+.1*data.up.boat,.75+.05*data.up.boat]

func scan():
	var mark=people.mark_near(boat.position,data)
	if mark<0 or rod.seated or Progress.level(data,"sonar")==0:return
	Quests.scan(data,data.area,mark)
	sound.play("ping",0.,0.)
	rod.ripple(boat.position,7.)
	save()
	people.refresh(data)
	menus.say("Ping...   ...   ...   something answers." if Quests.scanner(data,data.area)>=0 else "All three marks scanned. Someone will want to hear about this.")

func change(key):
	var values=[1,2,3,5,10,25]
	data[key]=values[(values.find(data[key])+1)%values.size()]
	save()
	menus.settings()

func landed(id,weight):
	var asked=""
	var favour=""
	var area=data.area
	var kind=Fish.info(area,id)
	var species=kind.name
	var fresh=not data.journal.has(species)
	var giant=Fish.is_legend(weight)
	var price=0 if giant else roundi(6+weight*4)
	if giant:
		legend=species
		data.lost=0
	else:data.bag.append({"name":species,"price":price})
	data.xp+=data.boost*(5+id)
	data.journal[species]=data.journal.get(species,0)+1
	if fresh:
		# From now on he knows them by sight.
		for f in rod.school:
			if f!=rod.quarry:rod.dress(f)
	data.totals[area]+=1
	data.ping=mini(PING_FISH,data.ping+1)
	for who in Quests.caught(data,area,id,weight):
		asked=Quests.PEOPLE[area][who].name
		if Quests.done(data,area,who):asked+=" will be happy"
		favour="For %s   •   %d of %d"%[Quests.PEOPLE[area][who].name,Quests.have(data,area,who),Quests.need(Quests.current(data,area,who))]
	people.refresh(data)
	if Progress.level(data,"worms")>0:
		data.garden+=1
		if data.garden>=GARDEN_FISH:
			data.garden=0
			data.baits[1]+=Progress.value(data,"worms")
	data.dry[area]=0 if fresh else data.dry[area]+1
	var used=data.wear
	data.wear=minf(1.,used+Gear.WEAR*(1.+Fish.strength(weight,Fish.info(area,id).pull)))
	wearing=used<Gear.WORN and data.wear>=Gear.WORN
	var before=data.best.get(species,0.)
	data.best[species]=maxf(weight,before)
	# Now and then a piece of driftwood comes along, so wood never means waiting.
	var drift=0
	if rod.rng.randf()<DRIFTWOOD:drift=1+data.levels[1]
	data.wood+=drift
	if not data.boat and data.totals[0]>=PIER_FISH:
		data.boat=true
		gift=true
	apply_gear()
	save()
	var news="New species!" if fresh else ""
	if giant:news="A legend of the sea!"
	elif weight>=kind.max*Fish.TROPHY and before<kind.max*Fish.TROPHY:news="A star in the fish book!"
	elif not fresh and before>0 and weight>before:news="New record!   Before: "+Fish.grams(before)
	sound.play("legend" if giant else "star" if news.begins_with("A star") else "new" if fresh else "got",0.,0.)
	if asked!="" and news=="":news="For "+asked if not asked.ends_with("happy") else asked+"!"
	menus.show_catch(area,id,weight,news,int(price*data.rate*Progress.value(data,"light")),drift,favour)

func start_aim():
	if Progress.is_full(data) and not data.bottom:
		menus.say("No room for more fish. Sell your catch at the hut.")
		return
	if sinking() and not rod.seated:
		menus.say("The boat is taking on water. Patch her at the hut.")
		return
	target=boat.position
	apply_gear()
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
	sound.play("wood")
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
			dragging=rod.state==Rod.AIM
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
		visiting=-1
		var someone=people.near(p,2.4)
		if someone>=0 and data.chapter>0:
			visit(someone)
			return
		for obj in world.logs:
			if obj.visible and obj.position.distance_to(p)<2.3:
				if not board():return
				careful=true
				target=obj.position*Vector3(1,0,1)
				return
		# A generous circle, because fingers are wide.
		var fire=Lakeside.FIRE
		if data.area==0 and data.chapter>0 and p.distance_to(Vector3(fire.x,0,fire.z-.8))<1.9:
			campfire()
			return
		if world.is_home(p):
			go_home()
			return
		if board():
			careful=false
			steering=0.
			target=world.land.sail_target(p)

func _process(dt):
	elapsed+=dt
	leaving-=dt
	# Behind a screen that covers everything the world need not be drawn, and reading needs no hurry.
	var hidden=menus.covers()
	if get_viewport().disable_3d!=hidden:get_viewport().disable_3d=hidden
	Engine.max_fps=30 if hidden else 60
	# A finger held on the water keeps him going that way.
	if steering>=0:
		steering=steering+dt if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not menus.is_open() and rod.state==Rod.IDLE else -1.
		if steering>.3:
			var there=world.sea_point(get_viewport().get_mouse_position())
			if there!=null and there.distance_to(boat.position)>1.5:target=world.land.sail_target(there)
	if heading!=target:
		heading=target
		nearest=INF
		stalled=0.
	var delta_pos=target-boat.position
	var moving=delta_pos.length()>.12 and not menus.is_open()
	if moving:
		var speed=Progress.value(data,"boat")*(.5 if sinking() else 1.)*(.6 if not careful and people.sore.max()>1.1 else 1.) # Shoving is heavy
		var next=world.land.steer(boat.position.move_toward(target,dt*speed))
		# The nearest free spot can be across a cove. Never leap to it.
		if next.distance_to(boat.position)>dt*speed+.06:next=boat.position
		var kept=people.give_way(next) if careful else next
		if not careful:
			var met=people.meet(next,angle,hull_size(),speed,true)
			kept=met[0]
			if met[1]>=0:knock(met[1])
		if kept!=next:next=kept if not world.land.is_land(kept,.5) and kept.distance_to(boat.position)<dt*speed*2+.1 else boat.position
		# Held against the bank without getting closer: this is as near as it goes.
		var left=next.distance_to(target)
		if left<nearest-.04:
			nearest=left
			stalled=0.
		stalled+=dt
		if stalled>.6:target=next
		boat.position=next
		angle=lerp_angle(angle,atan2(-delta_pos.x,-delta_pos.z),minf(1,dt*7))
	else:people.meet(boat.position,angle,hull_size(),0.,false)
	jolt=move_toward(jolt,0,dt*1.6)
	boat.rotation=Vector3(0,angle,0 if calm else sin(elapsed*2.7)*.043*(1.+showers.rock)+sin(elapsed*21.)*.16*jolt)
	world.animate(elapsed,moving,target,angle)
	people.animate(dt)
	finn.animate(dt,data,boat.position)
	if DisplayServer.get_name()!="headless":life.animate(dt,rod.stand,rod.state!=Rod.IDLE)
	if visiting>=0 and not menus.is_open() and rod.state==Rod.IDLE:
		if people.spots[visiting].distance_to(boat.position)<3.8:
			var who=visiting
			visiting=-1
			target=boat.position
			menus.talk(who)
		elif not moving:visiting=-1
	local_water.refresh(world.logs,boat,Time.get_unix_time_from_system())
	for obj in world.logs:
		if obj.visible and boat.position.distance_to(obj.position)<1.9:collect(obj)
	var giant=rod.quarry!=null and rod.quarry.has("boss") and rod.state>=Rod.FIGHT
	var close_up=0. if giant or rod.state<Rod.WAIT else (.6 if rod.state==Rod.WAIT else 1.)
	world.follow(dt,close_up,(rod.spot-rod.stand)*(.62 if giant else .5),rod.stand,1. if giant else 0.)
	if not menus.is_open():
		rod.tick(dt)
		pass_time(dt)
		if not test and Weather.pass_time(data,dt,rod.rng):turn_weather()
	rod.draw(dt)
	watch_legend()
	if not hidden:showers.tick(self,dt)
	daylight.tick(self,dt)
	sailing=moving
	menus.tick(dt)
	sound.tick(self,dt)
