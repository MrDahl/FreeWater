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
const Quests=preload("res://quests.gd")
const Favour=preload("res://favour.gd")
const Face=preload("res://people_art.gd")
const Sound=preload("res://sound.gd")
const Weather=preload("res://weather.gd")
const Talk=preload("res://talk.gd")
const Campfire=preload("res://campfire.gd")
const Daytime=preload("res://daytime.gd")
const Quality=preload("res://quality.gd")
const StoryCard=preload("res://story_card.gd")
const Title=preload("res://title.gd")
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
var air # The weather, when there is any
var note
var cast
var seat
var sonar
var log_button
var find
var find_time=0.
var slips # What people are waiting for, in pictures
var shown=[]
var bottom
var lure # His bait. Tap for the next kind he has
var home
var place
var chips={}
var which # The rod in his hand. Tap to change
var right
var menu
var notice=0.
var calling=false # The sonar button is gold when something waits in the deep
var indoors=false # Screens opened from the hut lead back to it

func setup(harbor):
	# Everything that is not a title is set in Nunito.
	ThemeDB.get_default_theme().default_font=preload("res://fonts/nunito-bold.woff2")
	ThemeDB.fallback_font=preload("res://fonts/nunito-bold.woff2")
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
	top.add_theme_constant_override("separation",7)
	# One strip of paper with the place and everything he carries
	var strip=PanelContainer.new()
	strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	strip.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	strip.add_theme_stylebox_override("panel",Style.face("cream",18))
	top.add_child(strip)
	info=HBoxContainer.new()
	info.add_theme_constant_override("separation",17)
	strip.add_child(info)
	place=Label.new()
	place.add_theme_font_override("font",Style.HEAD)
	place.add_theme_font_size_override("font_size",23)
	place.add_theme_color_override("font_color",Style.INK)
	info.add_child(place)
	for key in ["coin","wood","fish","hull"]:chips[key]=Style.chip(info,key)
	hint=Style.label(top,"",19)
	note=Style.label(top,"",19)
	note.visible=false
	for l in [hint,note]:l.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	note.add_theme_stylebox_override("normal",Style.skin("f4bd50",14))
	note.add_theme_color_override("font_color",Color("3d2a10"))
	right=HBoxContainer.new()
	hud.add_child(right)
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.add_theme_constant_override("separation",10)
	hours=Style.tool(right,"Day","day",func():say(Daytime.ARRIVE[Daytime.part(data.hour)]),76)
	air=Style.tool(right,"Rain","rain",tell_weather,86)
	Style.tool(right,"Settings","gear",settings,84)
	right.alignment=BoxContainer.ALIGNMENT_END
	right.position=Vector2(hud.size.x-44-276,17)
	right.size.x=276
	right.mouse_filter=Control.MOUSE_FILTER_IGNORE
	slips=VBoxContainer.new()
	slips.add_theme_constant_override("separation",8)
	slips.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(slips)
	slips.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	slips.position=Vector2(hud.size.x-44-172,112)
	speed=Style.label(self,"",17)
	speed.position=Vector2(hud.size.x/2-90,hud.size.y-40)
	bottom=HBoxContainer.new()
	hud.add_child(bottom)
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.position=Vector2(44,hud.size.y-99)
	bottom.add_theme_constant_override("separation",10)
	home=Style.tool(bottom,"Hut","hut",game.go_home,76)
	Style.tool(bottom,"Fish book","book",journal)
	log_button=Style.tool(bottom,"Quests","quests",quests,80)
	lure=Style.tool(bottom,"Bread","bread",game.next_bait)
	which=Style.tool(bottom,"","rod",game.swap_rod,98)
	sonar=Style.tool(bottom,"Sonar","sonar",game.ping,92)
	hud.add_child(gauge)
	gauge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gauge.size=Vector2(460,100)
	gauge.position=Vector2(hud.size.x-504,17)
	cast=Style.button(hud,"Cast",game.cast_key,true)
	Style.dress(cast,"gold",60)
	cast.icon=Style.icon("hook")
	cast.expand_icon=true
	cast.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	cast.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
	cast.add_theme_constant_override("icon_max_width",52)
	cast.add_theme_constant_override("h_separation",0)
	cast.custom_minimum_size=Vector2(132,126)
	cast.size=cast.custom_minimum_size
	cast.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cast.position=hud.size-Vector2(178,146)
	cast.add_theme_font_override("font",Style.HEAD)
	cast.add_theme_font_size_override("font_size",25)

	seat=Style.button(hud,"Sit on pier",swap_seat)
	Style.dress(seat,"cream",18)
	Style.with_icon(seat,"anchor",26)
	seat.add_theme_font_size_override("font_size",17)
	seat.custom_minimum_size=Vector2(176,54)
	seat.size=seat.custom_minimum_size
	seat.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	seat.position=hud.size-Vector2(200,210)

func swap_seat():
	if game.far_out():game.sail_home()
	elif rod.seated:game.board()
	else:game.sit_down()

func refresh():
	place.text=Fish.PLACES[data.area]
	chips.coin.text=Gear.coins(data.coins)
	chips.wood.text=str(data.wood)
	chips.fish.text="%d/%d"%[data.bag.size(),Progress.room(data)]
	chips.fish.add_theme_color_override("font_color",Color("c9402a") if Progress.is_full(data) else Style.INK)
	chips.hull.text="%d%%"%floori(100-data.hull*100+.01)
	chips.hull.add_theme_color_override("font_color",Color("c9402a") if data.hull>=.6 else Style.INK)
	chips.hull.get_parent().visible=data.hull>=.01 and not rod.seated
	lure.text=["Bread","Worms  %d","Minnow  %d","Feast  %d"][data.bait]%([] if data.bait==0 else [data.baits[data.bait]])
	lure.icon=Style.icon(["bread","worms","minnow","feast"][data.bait])
	lure.visible=data.bait>0 or data.baits.max()>0
	mark(home,Progress.is_full(data) or game.sinking())
	mark(log_button,range(3).any(func(who):return Quests.done(data,data.area,who)))
	guide()
	which.visible=Progress.finds_scrap(data)
	which.text="Bottom rod" if rod.bottom else "Fishing rod"
	which.icon=Style.icon("bottom" if rod.bottom else "rod")
	var part=Daytime.part(data.hour)
	hours.text=["Dawn","Day","Dusk","Night"][part]
	hours.icon=Style.icon(["dawn","day","dusk","night"][part])
	air.visible=data.weather!=Weather.CLEAR
	air.text=Weather.title(data.weather,data.area)
	air.icon=Style.icon(Weather.icon(data.weather,data.area))
	hint.visible=hint.text!="" and rod.state==Rod.IDLE
	cast.text=["Cast","Cancel","","Wind in","Wait...","PULL!","Pull",""][rod.state]
	if rod.bottom and rod.state==Rod.WAIT:cast.text="Drag"
	cast.visible=cast.text!=""
	cast.icon=Style.icon("cross" if rod.state==Rod.AIM else ("clock" if rod.state==Rod.NIBBLE else ("hook" if rod.state==Rod.IDLE else "reel")))
	var busy=rod.state!=Rod.IDLE
	bottom.visible=not busy
	right.visible=not busy
	show_slips()
	sonar.visible=Progress.level(data,"sonar")>0 and not rod.seated
	log_button.visible=data.chapter>0
	show_sonar()
	show_seat()
	gauge.visible=rod.state==Rod.FIGHT

# Who likes this weather, of the fish he knows.
func tell_weather():
	var keen=[]
	for id in 8:
		var fish=Fish.info(data.area,id).name
		if Fish.likes(data.area,id)==data.weather and data.journal.has(fish):keen.append(fish)
	say("%s.   %s"%[Weather.title(data.weather,data.area),"Keen now: "+", ".join(keen) if not keen.is_empty() else "Somebody down there likes it"])

# The line that says what to do next. Far out at sea it changes as he sails.
func guide():
	var legend=game.legend_hint()
	hint.text=Scrap.cleaning(data) if rod.bottom else (legend if legend!="" and not Progress.is_full(data) else Progress.hint(data))
	hint.visible=hint.text!="" and rod.state==Rod.IDLE

# At the edge of the water: each thing he has promised, with a picture and a count.
# A tap shows more. When it is done, a tap sails him over with it.
func show_slips():
	slips.visible=rod.state==Rod.IDLE and not is_instance_valid(find)
	var area=data.area
	var now=[area]
	var idle=-1
	for who in 3:
		if Quests.active(data,area,who):now.append([who,mini(Quests.have(data,area,who),Quests.need(Quests.current(data,area,who)))])
		elif idle<0 and Quests.current(data,area,who)!=null:idle=who
	# Nobody is waiting: show who has something to ask.
	if now.size()==1 and idle>=0 and data.boat and data.chapter>0:now.append([idle,-1])
	if now==shown:return
	shown=now
	for old in slips.get_children():
		slips.remove_child(old)
		old.queue_free()
	for q in now.slice(1):
		var who=q[0]
		var someone=Quests.PEOPLE[area][who]
		var quest=Quests.current(data,area,who)
		var done=q[1]>=Quests.need(quest)
		var b=Style.button(slips,"",game.call_on.bind(who) if done or q[1]<0 else quests)
		b.name="Slip%d"%who
		b.custom_minimum_size=Vector2(172,68)
		Style.dress(b,"gold" if done else "cream",18)
		if q[1]<0:
			var face=Control.new()
			face.mouse_filter=Control.MOUSE_FILTER_IGNORE
			face.clip_contents=true
			b.add_child(face)
			face.position=Vector2(8,4)
			face.size=Vector2(58,58)
			face.draw.connect(func():Face.paint(face,someone.face,Rect2(Vector2.ZERO,face.size)))
			Book.name_of(b,someone.name.split(" ")[-1],Rect2(72,6,96,28),18,Style.INK,HORIZONTAL_ALIGNMENT_LEFT)
			Book.text(b,"needs help",Rect2(72,32,96,24),15,Book.RUST,HORIZONTAL_ALIGNMENT_LEFT)
			continue
		Favour.picture(b,quest,area,Rect2(10,6,74,50))
		if done:Book.text(b,"Tell\n"+someone.name.split(" ")[-1],Rect2(90,4,78,54),16,Color("3d2a10"),HORIZONTAL_ALIGNMENT_LEFT)
		else:
			Book.name_of(b,"%d/%d"%[q[1],Quests.need(quest)],Rect2(90,4,78,32 if quest.has("kg") else 54),22,Style.INK,HORIZONTAL_ALIGNMENT_LEFT)
			if quest.has("kg"):Book.text(b,"over %s kg"%String.num(quest.kg,1).trim_suffix(".0"),Rect2(90,32,80,24),14,Book.RUST,HORIZONTAL_ALIGNMENT_LEFT)

# A red dot: there is something to do here.
func mark(b,on):
	if not b.has_node("Dot"):
		var dot=Control.new()
		dot.name="Dot"
		dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_child(dot)
		dot.draw.connect(func():
			dot.draw_circle(Vector2(b.size.x-10,10),11,Color("fff6e0"),true,-1,true)
			dot.draw_circle(Vector2(b.size.x-10,10),8,Color("dd5b3c"),true,-1,true))
	b.get_node("Dot").visible=on

func show_sonar():
	if not sonar.visible:return
	guide()
	sonar.disabled=not game.can_ping()
	if game.deep_echo()!=calling:
		calling=not calling
		Style.dress(sonar,"gold" if calling else "cream",20)
	sonar.text="Scan deep" if game.deep_echo() else "Scan here" if game.people.mark_near(game.boat.position,data)>=0 else ("Sonar" if game.can_ping() else "Sonar  %d/%d"%[data.ping,game.PING_FISH])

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
	for who in 3:
		if not Quests.active(data,data.area,who):continue
		var quest=Quests.current(data,data.area,who)
		if quest.kind=="scrap" and quest.id==id:words.text="For %s   •   %d of %d"%[Quests.PEOPLE[data.area][who].name,mini(count,quest.n),quest.n]
	words.size=Vector2(290,50)
	find_time=3.6
	show_slips()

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

func title(after):
	indoors=false
	fresh(Title.new())
	menu.closed.connect(func():
		close()
		after.call())
	add_child(menu)

func show_story(id,after=Callable()):
	indoors=false
	fresh(StoryCard.new())
	menu.id=id
	menu.closed.connect(func():
		close()
		if after.is_valid():after.call())
	add_child(menu)

func panel(title,tall=520):
	close()
	rod.reset()
	hud.hide()
	menu=ColorRect.new()
	menu.color=Color("14292bb8")
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page=Control.new()
	menu.add_child(page)
	page.size=Vector2(820,tall)
	page.position=(menu.size-page.size)/2
	Book.sheet(page,title)
	var back=Style.button(page,"Back",leave,true)
	back.custom_minimum_size=Vector2.ZERO
	back.position=Vector2(686,9)
	back.size=Vector2(112,54)
	var box=GridContainer.new()
	page.add_child(box)
	box.columns=2
	box.position=Vector2(26,100)
	box.size=Vector2(768,0)
	box.add_theme_constant_override("h_separation",12)
	box.add_theme_constant_override("v_separation",12)
	return box

# One setting: what it is, and what it is now.
func setting(box,title,value,action,gold=false):
	var b=Style.button(box,title,action,gold)
	b.custom_minimum_size=Vector2(378,70)
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	if value!="":
		var l=Book.text(b,value,Rect2(190,0,170,64),19,Color("3d2a10") if gold else Color("ffd98a"),HORIZONTAL_ALIGNMENT_RIGHT)
		l.add_theme_font_override("font",Style.HEAVY)
	return b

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
func show_catch(area,id,weight,news,price,wood=0,favour=""):
	close()
	hud.hide()
	menu=Catch.new()
	menu.wood=wood
	menu.favour=favour
	menu.set_catch(area,id,weight,news,price)
	menu.closed.connect(func():close();game.put_away())
	add_child(menu)

func settings(sure=false,bosses=false):
	indoors=false
	var b=panel("Settings",600)
	setting(b,"Sound and music","",sounds,true).name="Sound"
	setting(b,"Graphics",Quality.NAMES[Quality.level],func():game.set_quality((Quality.level+2)%3);settings()).name="Graphics"
	setting(b,"Show speed","On" if Quality.meter else "Off",func():Quality.meter=not Quality.meter;Quality.save_choice();settings())
	setting(b,"Time of day","Passes" if data.passing else "Stands still",func():data.passing=not data.passing;game.save();settings())
	setting(b,"Weather","Changes" if data.sky<0 else Weather.NAMES[data.sky],func():game.set_sky(data.sky+1 if data.sky<4 else -1);settings()).name="Weather"
	setting(b,"Steady boat","On" if game.calm else "Off",func():game.calm=not game.calm;settings())
	setting(b,"Sale multiplier","×%d"%data.rate,game.change.bind("rate"))
	setting(b,"All waters open","On" if data.open else "Off",func():data.open=not data.open;game.save();settings())
	setting(b,"Add 10,000 coins","",func():data.coins+=10000;game.save();close())
	setting(b,"Start at a later chapter","",later)
	if bosses:setting(b,"Tap again to get everything","",game.ready_for_legends,true).name="Bosses"
	else:setting(b,"Upgrade everything" if data.journal.has("Cthulhu") else "Upgrade all, meet bosses","",settings.bind(false,true)).name="Bosses"
	if sure:setting(b,"Tap again to erase it all","",game.new_story,true)
	else:setting(b,"Start a new story","",settings.bind(true))

# Three sliders, each with its own switch. What he hears while he moves one is what he gets.
func sounds():
	indoors=false
	var b=panel("Sound and music",440)
	b.columns=1
	for k in Sound.KINDS:sound_row(b,k)

func sound_row(box,kind):
	var row=Control.new()
	row.name=kind
	row.custom_minimum_size=Vector2(768,92)
	box.add_child(row)
	Book.paper(row,Rect2(0,0,768,92),16,Color("fffaf0"))
	Book.name_of(row,kind,Rect2(20,10,190,36),24,Style.INK,HORIZONTAL_ALIGNMENT_LEFT)
	var about=Book.text(row,"",Rect2(20,44,210,40),14,Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
	about.custom_minimum_size=Vector2(210,40)
	about.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	about.text=Sound.ABOUT[Sound.KINDS.find(kind)]
	about.size=Vector2(210,40)
	var bar=HSlider.new()
	bar.name="Level"
	bar.min_value=0
	bar.max_value=100
	bar.step=1
	bar.value=Sound.level[kind]*100
	row.add_child(bar)
	bar.position=Vector2(246,16)
	bar.size=Vector2(300,60)
	for part in [["slider","d9c89a"],["grabber_area","3e7a72"],["grabber_area_highlight","3e7a72"]]:
		var s=Style.flat(part[1],9)
		s.content_margin_top=9
		s.content_margin_bottom=9
		bar.add_theme_stylebox_override(part[0],s)
	for part in ["grabber","grabber_highlight","grabber_disabled"]:bar.add_theme_icon_override(part,Style.icon("knob"))
	var number=Book.text(row,"",Rect2(560,28,66,36),20,Style.INK)
	var switch=Style.button(row,"",func():
		Sound.on[kind]=not Sound.on[kind]
		if Sound.on[kind] and Sound.level[kind]<.05:bar.value=50)
	switch.name="Switch"
	switch.custom_minimum_size=Vector2.ZERO
	switch.position=Vector2(638,18)
	switch.size=Vector2(112,56)
	var show=func():
		Sound.apply()
		Sound.save_choice()
		number.text="%d%%"%roundi(Sound.level[kind]*100)
		switch.text="On" if Sound.on[kind] else "Off"
		Style.dress(switch,"gold" if Sound.on[kind] else "off")
		bar.modulate.a=1. if Sound.on[kind] else .45
	switch.pressed.connect(show)
	bar.value_changed.connect(func(v):
		Sound.level[kind]=v/100.
		Sound.on[kind]=v>0
		show.call())
	if kind=="Sounds":bar.drag_ended.connect(func(_moved):game.sound.play("got",0.,0.))
	show.call()

func later():
	var b=panel("Start at a later chapter",430)
	for chapter in range(1,6):setting(b,"%d   •   %s"%[chapter,Progress.CHAPTERS[chapter]],"",game.start_at.bind(chapter))
	var note=Book.text(b,"",Rect2(),18,Book.RUST)
	note.custom_minimum_size=Vector2(378,70)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.text="This replaces the game you are playing now."

# Screens that hide the whole lake.
func covers():
	return is_open() and not menu.is_queued_for_deletion() and menu.get_script() in [Hut,Upgrades,Map,StoryCard,Campfire,Title]

func is_open():
	return is_instance_valid(menu)

func on_cast(pos):
	return cast.visible and cast.get_global_rect().has_point(pos)

func on_hud(pos):
	return (slips.visible and slips.get_global_rect().has_point(pos)) or bottom.get_global_rect().has_point(pos) or right.get_global_rect().has_point(pos) or (seat.visible and seat.get_global_rect().has_point(pos))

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
	if find_time<0 and is_instance_valid(find):
		find.free()
		show_slips()
	show_seat()
	show_sonar()
	if gauge.visible:
		gauge.value=rod.tension
		gauge.running=rod.running
		gauge.metres=rod.spot.distance_to(rod.stand)
		gauge.queue_redraw()
