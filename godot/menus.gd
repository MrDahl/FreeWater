extends CanvasLayer
# HUD and menu panels. Rules and prices live in harbor.gd, the look in ui_style.gd.
const Fish=preload("res://fish.gd")
const Rod=preload("res://rod.gd")
const Gauge=preload("res://gauge.gd")
const Style=preload("res://ui_style.gd")
const Book=preload("res://book.gd")
const Shop=preload("res://shop.gd")
const Gear=preload("res://gear.gd")
const Catch=preload("res://catch_card.gd")
const Progress=preload("res://progress.gd")
const Hut=preload("res://hut.gd")
const Upgrades=preload("res://upgrades.gd")
const Map=preload("res://map.gd")
const Scrap=preload("res://scrap.gd")
const ScrapArt=preload("res://scrap_art.gd")
const QuestLog=preload("res://quest_log.gd")
const Talk=preload("res://talk.gd")
const Campfire=preload("res://campfire.gd")
const Daytime=preload("res://daytime.gd")
const Quality=preload("res://quality.gd")
const StoryCard=preload("res://story_card.gd")
var game
var data
var rod
var gauge=Gauge.new()
var hud
var info
var hint
var speed
var count=0
var since=0.
var worst=0.
var hours
var note
var cast
var seat
var sonar
var log_button
var find
var find_time=0.
var bottom
var which # The rod in his hand. Tap to change
var right
var menu
var notice=0.
var indoors=false # Screens opened from the hut lead back to it

func setup(harbor):
	game=harbor
	data=game.data
	rod=game.rod
	hud=Control.new()
	add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var top=VBoxContainer.new()
	hud.add_child(top)
	top.position=Vector2(44,17)
	info=Style.label(top,"")
	hint=Style.label(top,"",19)
	note=Style.label(top,"",19)
	note.visible=false
	right=VBoxContainer.new()
	hud.add_child(right)
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.position=Vector2(hud.size.x-203,17)
	Style.button(right,"Settings",settings)
	speed=Style.label(self,"",17)
	speed.position=Vector2(hud.size.x/2-90,hud.size.y-40)
	hours=Style.label(right,"",19)
	hours.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	bottom=HBoxContainer.new()
	hud.add_child(bottom)
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.position=Vector2(44,hud.size.y-82)
	bottom.add_theme_constant_override("separation",10)
	Style.button(bottom,"Hut",game.go_home)
	Style.button(bottom,"Fish book",journal)
	log_button=Style.button(bottom,"Quests",quests)
	which=Style.button(bottom,"",game.swap_rod)
	sonar=Style.button(bottom,"Sonar",game.ping,true)
	hud.add_child(gauge)
	gauge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gauge.size=Vector2(460,92)
	gauge.position=Vector2(hud.size.x-504,17)
	cast=Style.button(hud,"Cast",game.cast_key,true)
	cast.custom_minimum_size=Vector2(168,76)
	cast.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cast.position=hud.size-Vector2(211,99)
	cast.add_theme_font_size_override("font_size",26)

	seat=Style.button(hud,"Sit on pier",swap_seat)
	seat.custom_minimum_size=Vector2(168,52)
	seat.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	seat.position=hud.size-Vector2(211,163)

func swap_seat():
	if game.far_out():game.sail_home()
	elif rod.seated:game.board()
	else:game.sit_down()

func refresh():
	info.text="%s    •    %s coins     %d wood     %d/%d fish"%[Fish.PLACES[data.area],Gear.coins(data.coins),data.wood,data.bag.size(),Progress.room(data)]
	if data.bait>0:info.text+="     %s ×%d"%[Gear.BAITS[data.bait].name,data.baits[data.bait]]
	if data.hull>=.01 and not rod.seated:info.text+="     Hull %d%%"%floori(100-data.hull*100+.01)
	guide()
	which.visible=Progress.finds_scrap(data)
	which.text="Bottom rod" if rod.bottom else "Fishing rod"
	for k in ["normal","hover","focus"]:
		which.add_theme_stylebox_override(k,Style.skin("dfb875" if rod.bottom else "30473eee"))
		which.add_theme_color_override("font_"+("color" if k=="normal" else k+"_color"),Color("343a30" if rod.bottom else "fff9ec"))
	hours.text=["Dawn","Day","Dusk","Night"][Daytime.part(data.hour)]
	hint.visible=hint.text!="" and rod.state==Rod.IDLE
	cast.text=["Cast","Cancel","","Wind in","Wait...","PULL!","Pull",""][rod.state]
	if rod.bottom and rod.state==Rod.WAIT:cast.text="Drag"
	cast.visible=cast.text!=""
	var busy=rod.state!=Rod.IDLE
	bottom.visible=not busy
	right.visible=not busy
	sonar.visible=Progress.level(data,"sonar")>0 and not rod.seated
	log_button.visible=data.chapter>0
	show_sonar()
	show_seat()
	gauge.visible=rod.state==Rod.FIGHT

# The line that says what to do next. Far out at sea it changes as he sails.
func guide():
	var legend=game.legend_hint()
	hint.text=Scrap.cleaning(data) if rod.bottom else (legend if legend!="" and not Progress.is_full(data) else Progress.hint(data))
	hint.visible=hint.text!="" and rod.state==Rod.IDLE

func show_sonar():
	if not sonar.visible:return
	guide()
	sonar.disabled=not game.can_ping()
	sonar.text="Scan the deep" if game.deep_echo() else "Scan here" if game.people.mark_near(game.boat.position,data)>=0 else ("Sonar" if game.can_ping() else "Sonar  %d/%d"%[data.ping,game.PING_FISH])

func show_seat():
	seat.visible=rod.state==Rod.IDLE and data.boat and (rod.seated or game.can_sit() or game.far_out())
	seat.text="To harbour" if game.far_out() else ("Take the boat" if rod.seated else "Sit on pier")

# A small slip of paper for scrap, so it never stops the fishing.
func show_scrap(id,count):
	if is_instance_valid(find):find.queue_free()
	find=Book.paper(hud,Rect2(hud.size.x-464,100,420,104),18)
	var picture=Control.new()
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	find.add_child(picture)
	picture.position=Vector2(14,8)
	picture.size=Vector2(88,88)
	picture.draw.connect(func():ScrapArt.paint(picture,id,Rect2(Vector2.ZERO,picture.size)))
	Book.text(find,"%s   ×%d"%[Scrap.ITEMS[id].name,count],Rect2(116,12,290,34),23,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	var words=Book.text(find,"",Rect2(116,46,290,50),16,Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
	words.custom_minimum_size=Vector2(290,50)
	words.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	words.text=Scrap.ITEMS[id].note
	words.size=Vector2(290,50)
	find_time=3.6

func say(msg):
	note.text=msg
	note.visible=true
	notice=4.

func close():
	if is_instance_valid(menu):
		menu.hide() # So it takes no more touches this frame
		menu.queue_free()
		menu=null
	hud.show()

# Leaves a screen: back into the hut if it was opened there.
func leave():
	if indoors:hut()
	else:close()

func fresh(screen):
	close()
	rod.reset()
	hud.hide()
	menu=screen
	return menu

func hut(message=""):
	indoors=true
	fresh(Hut.new())
	menu.game=game
	menu.data=data
	menu.message=message
	menu.closed.connect(func():indoors=false;close();game.set_out())
	add_child(menu)

func upgrades(scrap=false):
	var screen=Upgrades.new()
	screen.scrap=scrap
	open_screen(screen)

func campfire():open_screen(Campfire.new())

func map():open_screen(Map.new())

func shop():open_screen(Shop.new())

func open_screen(screen):
	fresh(screen)
	menu.game=game
	menu.data=data
	menu.closed.connect(leave)
	add_child(menu)

func show_story(id,after=Callable()):
	indoors=false
	fresh(StoryCard.new())
	menu.id=id
	menu.closed.connect(func():
		close()
		if after.is_valid():after.call())
	add_child(menu)

func panel(title):
	close()
	rod.reset()
	hud.hide()
	menu=ColorRect.new()
	menu.color=Color("23352eb0")
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box=VBoxContainer.new()
	menu.add_child(box)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.size=Vector2(680,574)
	box.position=(menu.size-box.size)/2
	box.add_theme_constant_override("separation",8)
	var bar=HBoxContainer.new()
	box.add_child(bar)
	var nameplate=Style.label(bar,title,24)
	nameplate.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	Style.button(bar,"Back",leave,true)
	return box

# The people on the water, and the map they are giving him piece by piece.
func quests(from_hut=false):
	indoors=from_hut
	var screen=QuestLog.new()
	screen.area=data.area if not from_hut else clampi(data.chapter-1,0,4)
	open_screen(screen)

func talk(who):
	indoors=false
	var screen=Talk.new()
	screen.area=data.area
	screen.who=who
	open_screen(screen)

func journal(from_hut=false):
	indoors=from_hut
	open_book(data.area)

func open_book(area,id=-1):
	fresh(Book.new())
	menu.data=data
	menu.area=area
	menu.id=id
	menu.closed.connect(leave)
	menu.turned.connect(open_book)
	add_child(menu)

# Shows the fish that was just landed. The game waits until it is put away.
func show_catch(area,id,weight,news,price,wood=0):
	close()
	hud.hide()
	menu=Catch.new()
	menu.wood=wood
	menu.set_catch(area,id,weight,news,price)
	menu.closed.connect(func():close();game.put_away())
	add_child(menu)

func settings(sure=false):
	indoors=false
	var b=panel("Relax settings")
	var pair=HBoxContainer.new()
	pair.add_theme_constant_override("separation",8)
	b.add_child(pair)
	Style.button(pair,"Graphics   /   "+Quality.NAMES[Quality.level],func():game.set_quality((Quality.level+2)%3);settings(),true).name="Graphics"
	Style.button(pair,"Show speed   /   "+("On" if Quality.meter else "Off"),func():Quality.meter=not Quality.meter;Quality.save_choice();settings())
	for half in pair.get_children():half.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	Style.button(b,"Sale multiplier    ×%d"%data.rate,game.change.bind("rate"))
	Style.button(b,"Add 10,000 coins",func():data.coins+=10000;game.save();close())
	Style.button(b,"All waters open   /   "+("On" if data.open else "Off"),func():data.open=not data.open;game.save();settings())
	Style.button(b,"Steady boat   /   "+("On" if game.calm else "Off"),func():game.calm=not game.calm;settings())
	Style.button(b,"Time of day   /   "+("Passes" if data.passing else "Stands still"),func():data.passing=not data.passing;game.save();settings())
	Style.button(b,"Start at a later chapter",later)
	if sure:Style.button(b,"Tap again to erase everything and start over",game.new_story,true)
	else:Style.button(b,"Start a new story",settings.bind(true))

func later():
	var b=panel("Start at a later chapter")
	Style.label(b,"This replaces the game you are playing now.",19)
	for chapter in range(1,6):Style.button(b,"Chapter %d   •   %s"%[chapter,preload("res://progress.gd").CHAPTERS[chapter]],game.start_at.bind(chapter))
	Style.button(b,"Back",settings,true)

# Screens that hide the whole lake.
func covers():
	return is_open() and not menu.is_queued_for_deletion() and menu.get_script() in [Hut,Upgrades,Map,StoryCard,Campfire]

func is_open():
	return is_instance_valid(menu)

func on_cast(pos):
	return cast.visible and cast.get_global_rect().has_point(pos)

func on_hud(pos):
	return bottom.get_global_rect().has_point(pos) or right.get_global_rect().has_point(pos) or (seat.visible and seat.get_global_rect().has_point(pos))

func tick(dt):
	speed.visible=Quality.meter
	if Quality.meter:
		count+=1
		since+=dt
		worst=maxf(worst,dt)
		if since>=.5:
			speed.text="%d fps    slowest %d ms"%[roundi(count/since),roundi(worst*1000)]
			count=0
			since=0.
			worst=0.
	notice-=dt
	if notice<0:note.visible=false
	find_time-=dt
	if find_time<0 and is_instance_valid(find):find.queue_free()
	show_seat()
	show_sonar()
	if gauge.visible:
		gauge.value=rod.tension
		gauge.running=rod.running
		gauge.metres=rod.spot.distance_to(rod.stand)
		gauge.queue_redraw()
