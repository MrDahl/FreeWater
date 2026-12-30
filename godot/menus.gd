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
const STEPS=["Gather 5 wood. Each bundle gives 1–2.","Open Build and repair your fishing hut.","Slide from Cast to the water and let go. Pull when the line runs!","Open Market and sell your catch.","Visit another water via Travel."]
var game
var data
var rod
var gauge=Gauge.new()
var hud
var info
var hint
var note
var skip
var cast
var seat
var bottom
var right
var menu
var notice=0.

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
	skip=Style.button(right,"Skip guide",game.finish)
	bottom=HBoxContainer.new()
	hud.add_child(bottom)
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.position=Vector2(44,hud.size.y-82)
	bottom.add_theme_constant_override("separation",10)
	Style.button(bottom,"Home",game.home)
	Style.button(bottom,"Build",build_menu)
	Style.button(bottom,"Market",market)
	Style.button(bottom,"Tackle",shop)
	Style.button(bottom,"Fish book",journal)
	Style.button(bottom,"Travel",destinations)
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
	if rod.seated:game.board()
	else:game.sit_down()

func refresh():
	info.text="%s    •    %d coins     %d wood     %d XP     %d fish" % [Fish.PLACES[data.area],data.coins,data.wood,data.xp,data.bag.size()]
	if data.bait>0:info.text+="     %s ×%d"%[Gear.BAITS[data.bait].name,data.baits[data.bait]]
	skip.visible=data.stage<5
	hint.visible=skip.visible
	if not data.boat:hint.text="Finn   /   Slide from Cast to the water and let go.   %d of %d fish"%[mini(data.totals[0],game.PIER_FISH),game.PIER_FISH]
	elif skip.visible:hint.text="Finn   /   "+STEPS[data.stage]
	cast.text=["Cast","Cancel","","Wind in","Wait...","PULL!","Pull",""][rod.state]
	cast.visible=cast.text!=""
	var busy=rod.state!=Rod.IDLE
	bottom.visible=not busy
	right.visible=not busy
	show_seat()
	gauge.visible=rod.state==Rod.FIGHT

func show_seat():
	seat.visible=rod.state==Rod.IDLE and data.boat and (rod.seated or game.can_sit())
	seat.text="Take the boat" if rod.seated else "Sit on pier"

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
	Style.button(bar,"Back",close,true)
	return box

func build_menu():
	var b=panel("Home Island   •   %d wood"%data.wood)
	var effects=["Bites arrive twice as fast","Every bundle gives 2 wood","Double your fish sales"]
	for i in 3:
		Style.label(b,effects[i])
		var txt="Built" if data.levels[i] else "%d wood"%game.COST[i]
		var btn=Style.button(b,game.NAMES[i]+"   /   "+txt,game.construct.bind(i),data.levels[i]==0 and data.wood>=game.COST[i])
		btn.disabled=data.levels[i]>0

func market():
	var b=panel("Fish market   •   %d coins"%data.coins)
	var total=0
	for f in data.bag:total+=f.price
	total*=data.rate*(1+data.levels[2])
	Style.label(b,"%d fish in your hold"%data.bag.size())
	Style.button(b,"Sell all   /   %d coins"%total,game.sell.bind(total),true)
	for i in 4:
		var n=data.orders[i]
		if n>=3:continue
		var goal_count=[2,5,10][n]
		var text="%s   •   %d/%d caught   /   Claim %d coins"%[Fish.PLACES[i],data.totals[i],goal_count,500*(n+1)]
		var btn=Style.button(b,text,game.claim.bind(i))
		btn.disabled=data.totals[i]<goal_count

func destinations():
	var b=panel("Travel   /   Free passage")
	for i in 4:
		var here=data.area==i
		var title=Fish.PLACES[i]+("    •    Here" if here else "")
		Style.button(b,title,game.travel.bind(i),here).disabled=here or not data.boat
	Style.label(b,"Wood returns 15 minutes after collection." if data.boat else "You need a boat to travel. Catch %d fish from the pier first."%game.PIER_FISH,18)

func journal():
	open_book(data.area)

func open_book(area,id=-1):
	close()
	rod.reset()
	hud.hide()
	menu=Book.new()
	menu.data=data
	menu.area=area
	menu.id=id
	menu.closed.connect(close)
	menu.turned.connect(open_book)
	add_child(menu)

func shop():
	close()
	rod.reset()
	hud.hide()
	menu=Shop.new()
	menu.game=game
	menu.data=data
	menu.closed.connect(close)
	add_child(menu)

# Shows the fish that was just landed. The game waits until it is put away.
func show_catch(area,id,weight,news,price):
	close()
	hud.hide()
	menu=Catch.new()
	menu.set_catch(area,id,weight,news,price)
	menu.closed.connect(func():close();game.put_away())
	add_child(menu)

func settings():
	var b=panel("Relax settings")
	for pair in [["rate","Sale multiplier"],["boost","XP multiplier"]]:
		Style.button(b,"%s    ×%d"%[pair[1],data[pair[0]]],game.change.bind(pair[0]))
	Style.button(b,"Add 10,000 coins",func():data.coins+=10000;game.save();close())
	Style.button(b,"Restart guide",func():data.stage=2 if data.levels[0] else 0; game.save();close())
	Style.button(b,"Steady boat   /   "+("On" if game.calm else "Off"),func():game.calm=not game.calm;settings())

func is_open():
	return is_instance_valid(menu)

func on_cast(pos):
	return cast.visible and cast.get_global_rect().has_point(pos)

func on_hud(pos):
	return bottom.get_global_rect().has_point(pos) or right.get_global_rect().has_point(pos) or (seat.visible and seat.get_global_rect().has_point(pos))

func tick(dt):
	notice-=dt
	if notice<0:note.visible=false
	show_seat()
	if gauge.visible:
		gauge.value=rod.tension
		gauge.running=rod.running
		gauge.metres=rod.spot.distance_to(rod.stand)
		gauge.queue_redraw()
