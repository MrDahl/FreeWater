extends Node
# Everything he can hear. The sounds themselves are made by tools/sound/build.py.
# The rest of the game says what happened: play("plop"). Music, water, weather and animals look after
# themselves: tick() looks at where he is and what he is doing, and slides over to what fits.
const FILE="user://sound.cfg"
const KINDS=["Music","Sounds","Nature"]
const ABOUT=["On the water, in the hut and in the fights","The rod, the fish and the buttons","Water, weather and animals"]
const Daytime=preload("res://daytime.gd")
const Weather=preload("res://weather.gd")
const Lakeside=preload("res://lakeside.gd")
const DUSK=2 # As in daytime.gd
const NIGHT=3
const WATERS=["forest","brook","mountain","marsh","sea"]
const LEGENDS=["whale","kraken","sleeper"]
const RISE=["up_whale","up_kraken","up_sleeper"]
# These are played once, and then the water has the word for a while.
const REST=[22.,48.]
# The music steps back while one of these has something to say. Seconds.
const FANFARES={"new":2.4,"star":2.8,"done":1.8,"chapter":5.,"legend":7.5,"answer":6.,"up_whale":2.,"up_kraken":2.,"up_sleeper":2.5}
# What can be heard in the pictures of the story.
const PICTURES={"city":{"rain":.8},"screen":{"rain":.4},"boxes":{"rain":.3},"road":{"wind":.8},"hut":{"lake":.5,"wind":.3},"pier":{"lake":1.},
	"visit":{"lake":.7},"first_boat":{"lake":1.},"rake":{"lake":.6},"letter":{"lake":.6},"bench":{"lake":.3},"brook":{"brook":1.},"girl":{"brook":.8},"quay":{"sea":.7},
	"seat":{"sea":.7},"harbour":{"sea":.8},"board":{"sea":.6},"fire":{"fire":1.,"crickets":.8},"end":{"fire":1.,"crickets":.6,"lake":.4},
	"mountain":{"wind":.9,"lake":.4},"marsh":{"marsh":1.,"lake":.4},"tales":{"sea":.4,"wind":.5},"sea":{"sea":1.},"whale":{"sea":1.},"kraken":{"sea":1.,"wind":.4},"deep":{"sea":.35}}

static var one # The only one of these, so that any button can find it
static var level={"Music":.7,"Sounds":.8,"Nature":.7}
static var on={"Music":true,"Sounds":true,"Nature":true}

var silent=false # In the checks nothing is played, only written down
var heard={}
var dice=RandomNumberGenerator.new()
var hands=[] # Players for things that happen
var turn=0
var places={} # Loops: name -> player
var works={} # The reel and the running line
var decks=[] # Two players for music, so one can fade out while the other fades in
var track="" # What is playing, or "" for nothing
var pause=0. # Seconds until the music may begin again
var marks={} # Where each piece was left, and when
var duck=0.
var hush=0.
var wild=0. # How much of the second layer in a fight
var next_animal=6.
var rumbles=[] # Thunder on its way
var was=0
var pulse=0.
var next_creak=0.
var page=null

static func load_choice():
	var f=ConfigFile.new()
	if f.load(FILE)!=OK:return
	for k in KINDS:
		level[k]=clampf(float(f.get_value("level",k,level[k])),0.,1.)
		on[k]=bool(f.get_value("on",k,true))

static func save_choice():
	var f=ConfigFile.new()
	for k in KINDS:
		f.set_value("level",k,level[k])
		f.set_value("on",k,on[k])
	f.save(FILE)

static func apply():
	# Nothing may crackle, however much happens at once.
	if AudioServer.get_bus_effect_count(0)==0:
		var lid=AudioEffectHardLimiter.new()
		lid.ceiling_db=-1.
		AudioServer.add_bus_effect(0,lid)
	for k in KINDS:
		var bus=AudioServer.get_bus_index(k)
		if bus<0:
			bus=AudioServer.bus_count
			AudioServer.add_bus(bus)
			AudioServer.set_bus_name(bus,k)
			AudioServer.set_bus_send(bus,"Master")
		AudioServer.set_bus_mute(bus,not on[k] or level[k]<=.01)
		# The ear hears halves, not steps: the middle of the slider should sound like the middle.
		AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(.0001,pow(level[k]/.7,1.7))))

static func tap():
	if is_instance_valid(one):one.play("tap")

static func stream(name):
	return load("res://sound/%s.ogg"%name)

func _ready():
	one=self
	process_mode=Node.PROCESS_MODE_ALWAYS
	dice.randomize()
	apply()
	for i in 10:hands.append(player("Sounds"))
	for i in 2:decks.append(player("Music"))
	if silent:return
	# Ready in the hand, so the first splash is not late.
	for name in ["tap","cast","plop","nibble","bite","splash","reel","run"]:kept[name]=stream(name)
var kept={}

func player(bus):
	var p=AudioStreamPlayer.new()
	p.bus=bus
	add_child(p)
	return p

# ---- Things that happen ----

# spread: how much the pitch may differ, so the same sound is never quite the same.
func play(name,gain=0.,spread=.05,bus="Sounds"):
	heard[name]=heard.get(name,0)+1
	if FANFARES.has(name):duck=maxf(duck,FANFARES[name])
	if name=="legend":hush=9.
	if silent:return
	if not kept.has(name):kept[name]=stream(name)
	turn=(turn+1)%hands.size()
	# Do not cut a fanfare short for a drop of water.
	for i in hands.size():
		if not hands[turn].playing:break
		turn=(turn+1)%hands.size()
	var p=hands[turn]
	p.stream=kept[name]
	p.bus=bus
	p.volume_db=gain
	p.pitch_scale=dice.randf_range(1-spread,1+spread)
	p.play()

# A flash, and a little later what belongs to it.
func thunder(strength):
	rumbles.append([dice.randf_range(.9,3.4),linear_to_db(clampf(strength*3.,.4,1.))])

# ---- All the time ----

func tick(game,dt):
	duck-=dt
	hush-=dt
	var fights=watch_rod(game.rod,game.menus.is_open(),dt)
	watch_pages(game.menus)
	wild=move_toward(wild,fights,dt*(1.6 if fights>wild else .45))
	music(wanted(game),dt)
	surround(nature(game),dt)
	animals(game,dt)
	for r in rumbles.duplicate():
		r[0]-=dt
		if r[0]<=0:
			rumbles.erase(r)
			play("thunder%d"%dice.randi_range(1,2),r[1],.12,"Nature")

# The rod: casting, biting, winding and holding on. Returns how wild a fight with a legend is, from 0 to 1.
func watch_rod(rod,busy,dt):
	var now=rod.state
	if now!=was:
		match now:
			rod.FLY:play("cast")
			rod.WAIT:
				if was==rod.FLY:play("plop",0.,.12)
			rod.BITE:play("bite",0.,.0)
			rod.FIGHT:play("splash")
			rod.LAND:play("plunge" if rod.quarry!=null and rod.quarry.weight>8 else "splash",0.,.1)
		was=now
	if rod.nibble_pulse>pulse+.3:play("nibble",0.,.12)
	pulse=rod.nibble_pulse
	var fight=now==rod.FIGHT and not busy
	var winding=rod.held and not busy and ((fight and not rod.running) or (now==rod.WAIT and rod.clock>.9))
	work("reel",1. if winding else 0.,.8+.45*rod.tension,dt)
	work("run",(.45 if rod.quarry==rod.boss else 1.)*(.5+.5*rod.power(rod.quarry)) if fight and rod.running and rod.quarry!=null else 0.,.85+.35*rod.tension,dt)
	next_creak-=dt
	if fight and rod.tension>.72 and next_creak<=0:
		next_creak=.62
		play("creak",lerpf(-9.,0.,smoothstep(.72,1.,rod.tension)),.1)
	if rod.boss==null or rod.quarry!=rod.boss or now<rod.FIGHT:return 0.
	return clampf((.55 if rod.running else .1)+smoothstep(.35,.95,rod.tension)*.7,0,1)

func watch_pages(menus):
	var key=null
	if menus.is_open() and menus.menu.get_script()==menus.StoryCard:key=[menus.menu.id,menus.menu.page]
	if key!=page and key!=null and page!=null:play("page")
	page=key

func work(name,goal,pitch,dt):
	if silent:return
	if not works.has(name):
		if goal<=0:return
		works[name]=loop(name,"Sounds")
	fade(works[name],goal,dt*9.)
	works[name].pitch_scale=lerpf(works[name].pitch_scale,pitch,minf(1,dt*8))

func loop(name,bus):
	var p=player(bus)
	p.stream=stream(name)
	p.stream.loop=true
	p.volume_db=-60
	return p

# Towards a loudness from 0 to 1, and stopped when it is not heard, so the phone has less to do.
func fade(p,goal,step):
	var now=move_toward(db_to_linear(p.volume_db),goal,step)
	p.volume_db=linear_to_db(maxf(.001,now))
	if now<=.002:
		if p.playing:p.stop()
	elif not p.playing:p.play(dice.randf()*p.stream.get_length()*.9)

# ---- Music ----

# The piece that belongs here, or "" for none.
func wanted(game):
	if hush>0:return ""
	var menus=game.menus
	var rod=game.rod
	if menus.is_open():
		var screen=menus.menu.get_script()
		if screen==menus.Title:return "title"
		if screen==menus.StoryCard:return of_story(menus.menu.id,picture(menus.menu))
		if menus.covers():return "hut"
	if rod.boss!=null:
		# Before it bites there is only the sea. That is worse.
		return LEGENDS[rod.boss.id-5] if rod.quarry==rod.boss and rod.state>=rod.FIGHT else ""
	return "night" if Daytime.part(game.data.hour)==NIGHT else WATERS[game.data.area]

func picture(card):
	var pages=card.Story.pages(card.id)
	return pages[clampi(card.page,0,pages.size()-1)][0]

func of_story(id,shows):
	match id:
		"prologue":return "prologue" if shows in ["city","screen","boxes","road"] else "hut"
		"ch2","ch3","ch4","ch5":return WATERS[int(id.right(1))-1]
		"ending","won":return "sea" if shows=="deep" else "title"
		"legends","whale","kraken":return "sea"
	return "hut"

func music(goal,dt):
	heard["music "+goal]=1
	if silent:
		track=goal
		return
	if goal!=track:
		var old=decks[0]
		if old.playing and track!="":marks[track]=[old.get_playback_position(),Time.get_ticks_msec()]
		decks.reverse()
		decks[0].stop()
		track=goal
		pause=0.
		if goal!="":begin(goal)
	elif goal!="" and not decks[0].playing:
		pause-=dt
		if pause<=0:begin(goal)
	# Out quickly, in slowly. A fight does not wait.
	var full=db_to_linear(-9.) if duck>0 else 1.
	var fight=goal in LEGENDS
	if decks[0].playing:lower(decks[0],full,dt*(2.5 if fight else .7))
	if decks[1].playing:
		lower(decks[1],0.,dt*(1.6 if fight or goal=="" else .8))
		if decks[1].volume_db<-52:decks[1].stop()
	if fight and decks[0].stream is AudioStreamSynchronized:decks[0].stream.set_sync_stream_volume(1,linear_to_db(maxf(.0005,wild)))

func lower(p,goal,step):
	p.volume_db=linear_to_db(maxf(.0005,move_toward(db_to_linear(p.volume_db),goal,step)))

func begin(name):
	var p=decks[0]
	pause=dice.randf_range(REST[0],REST[1]) if name in WATERS or name=="night" else 7.
	if name in LEGENDS:
		# Two loops side by side: the dance, and what comes in when the line runs.
		var both=AudioStreamSynchronized.new()
		both.stream_count=2
		for i in 2:
			var part=stream("music_"+name+("_wild" if i else ""))
			part.loop=true
			both.set_sync_stream(i,part)
			both.set_sync_stream_volume(i,-60. if i else 0.)
		p.stream=both
		p.volume_db=-6
		p.play()
		return
	p.stream=stream("music_"+name)
	# He was only in the hut for a moment: go on from where it was.
	var from=0.
	if marks.has(name) and Time.get_ticks_msec()-marks[name][1]<240000 and marks[name][0]<p.stream.get_length()-12:from=marks[name][0]
	p.volume_db=-50. if from>0 else -8.
	p.play(from)

# ---- Water, weather and animals ----

# How much of each loop belongs here now, from 0 to 1.
func nature(game):
	var menus=game.menus
	var data=game.data
	var open=menus.is_open()
	if open and menus.menu.get_script()==menus.StoryCard:return PICTURES.get(picture(menus.menu),{})
	if open and menus.menu.get_script()==menus.Title:return {"sea":.8}
	var air={}
	match data.area:
		0:air={"lake":1.}
		1:air={"brook":1.}
		2:air={"lake":.6,"wind":.55}
		3:air={"lake":.5,"marsh":1.}
		4:air={"sea":1.,"wind":.25}
	var night=Daytime.part(data.hour)==NIGHT
	var wet=game.showers.fall>.05 and data.area!=Weather.SNOW
	if data.area in [0,1,3] and night and not wet:air.crickets=1.
	if wet:
		air.rain=sqrt(game.showers.fall)
		if air.has("marsh"):air.marsh=.4
	if data.weather==Weather.STORM:air.wind=1.
	elif Weather.snowy(data.weather,data.area):air.wind=.8
	if data.weather==Weather.FOG:
		for k in air:air[k]*=.6
	if game.sailing and not open:air.wash=1.
	# The band is playing. The storm can keep it down a little.
	if track in LEGENDS:
		for k in air:air[k]*=.4
	var inside=open and menus.covers()
	if inside:
		for k in air:air[k]*=.3
		air.fire=1. if menus.menu.get_script()==menus.Campfire else .55
	elif data.area==0 and data.chapter>0:
		var near=Vector2(game.boat.position.x-Lakeside.FIRE.x,game.boat.position.z-Lakeside.FIRE.z).length()
		if near<15:air.fire=.8*(1-near/15)
	return air

func surround(air,dt):
	for k in air:heard["air_"+k]=1
	if silent:return
	for k in air:
		if not places.has(k):places[k]=loop("air_"+k,"Nature")
	for k in places:fade(places[k],air.get(k,0.),dt*(1.8 if k=="wash" else .5))

# Somebody far off says something, now and then.
func animals(game,dt):
	next_animal-=dt
	if next_animal>0:return
	next_animal=dice.randf_range(5.,15.)
	var menus=game.menus
	if menus.is_open() and menus.covers():return
	var who=callers(game.data)
	if who.is_empty():return
	play(who[dice.randi()%who.size()],dice.randf_range(-9.,0.),.08,"Nature")

func callers(data):
	if data.weather==Weather.STORM or Weather.snowy(data.weather,data.area):return []
	var part=Daytime.part(data.hour)
	if part==NIGHT:return [["owl","loon"],["owl"],["owl","loon"],["loon","owl"],[]][data.area]
	if data.area==4:return ["gull"]
	if data.weather==Weather.RAIN:return ["bird3"]
	if data.area==2:return ["bird3","loon"]
	if data.area==3:return ["bird1","bird3","loon"] if part==DUSK else ["bird1","bird3","bird4"]
	return ["bird1","bird2","bird3","bird4"]
