extends Control
# The base. Sell, upgrade, choose where to go, and see what the story asks for next.
signal closed
const Progress=preload("res://progress.gd")
const Fish=preload("res://fish.gd")
const Gear=preload("res://gear.gd")
const Style=preload("res://ui_style.gd")
const Book=preload("res://book.gd")
const Stage=preload("res://stage.gd")
var game
var data
var message=""
var room # Built once. Rebuilt only when something in it has changed
var shown=[]

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	fill()

func fill():
	for old in get_children():
		if old==room:continue
		old.hide()
		old.queue_free()
	var look=[data.up.hut,data.up.bag,data.rods.duplicate(),mini(3,ceili(3.*data.bag.size()/Progress.room(data)))]
	if room!=null and look!=shown:
		room.hide()
		room.queue_free()
		room=null
	if room==null:
		shown=look
		room=Stage.new()
		room.which="room"
		room.rise=0.
		room.data=data
		room.size=Vector2(size.x-400,size.y)
		add_child(room)
		move_child(room,0)
	var page=Control.new()
	add_child(page)
	page.size=Vector2(400,size.y)
	page.position=Vector2(size.x-400,0)
	Book.paper(page,Rect2(0,-10,430,size.y+20),0,Color("efe2c0"))
	var band=ColorRect.new()
	band.color=Color("2f625c")
	band.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.add_child(band)
	band.size=Vector2(430,82)
	var edge=ColorRect.new()
	edge.color=Color("f4bd50")
	edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.add_child(edge)
	edge.position.y=82
	edge.size=Vector2(430,4)
	Book.name_of(page,Progress.step(data,"hut").name,Rect2(24,6,352,40),28,Style.CREAM,HORIZONTAL_ALIGNMENT_LEFT)
	Style.purse(page,Gear.coins(data.coins),str(data.wood),Vector2(22,45),19)
	var c=clampi(data.chapter,0,6)
	Book.text(page,("Chapter %d   •   "%c if c in range(1,6) else "")+Progress.CHAPTERS[c],Rect2(24,92,352,28),18,Book.RUST,HORIZONTAL_ALIGNMENT_LEFT)
	var goals=Progress.goals(data) if not Progress.ready(data) else [["Everything is ready",true]]
	for i in goals.size():
		var y=122+i*(28 if goals.size()<9 else 19)
		var done=goals[i][1]
		var tick=Control.new()
		tick.mouse_filter=Control.MOUSE_FILTER_IGNORE
		page.add_child(tick)
		tick.position=Vector2(26,y+4)
		tick.draw.connect(func():
			tick.draw_circle(Vector2(9,10),9,Color("3e7a72") if done else Color("d6c79d"),true,-1,true)
			if done:tick.draw_polyline(PackedVector2Array([Vector2(4.5,10),Vector2(8,14),Vector2(14,6)]),Color("f6eedb"),2.4,true))
		Book.text(page,goals[i][0],Rect2(54,y,322,28),17,Book.INK if not done else Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
	var y=size.y-278
	if data.hull>=.01 and goals.size()<10:
		var cost=Progress.patch(data)
		var off=cost[0]==0
		if off:cost=[cost[3],cost[3]*Progress.PATCH_COINS,0]
		var mend=button(page,"Patch %d%%  •  %s coins%s"%[cost[0],Gear.coins(cost[1]),"  •  %d wood"%cost[2] if cost[2] else ""],Rect2(24,y-(124 if Progress.ready(data) else 62),352,54),func():game.patch();fill(),data.hull>=1 and not off,off,"patch")
		mend.name="Patch"
		mend.add_theme_font_size_override("font_size",18)
		mend.size=Vector2(352,54)
	if Progress.ready(data):
		button(page,"Begin chapter %d"%(data.chapter+1),Rect2(24,y-64,352,58),game.begin_chapter,true,false,"pin")
	var total=game.worth()
	button(page,"Sell %d fish  •  %s"%[data.bag.size(),Gear.coins(total)] if total else "Nothing to sell",Rect2(24,y,352,58),func():game.sell(total),total>0,total==0,"coin").name="Sell"
	button(page,"Upgrades",Rect2(24,y+66,172,58),func():game.menus.upgrades(),can_upgrade(),false,"hammer").name="Upgrades"
	button(page,"Tackle",Rect2(204,y+66,172,58),func():game.menus.shop(),false,false,"tackle").name="Tackle"
	button(page,"Map",Rect2(24,y+132,172,58),func():game.menus.map(),false,not data.boat,"map").name="Map"
	button(page,"Quests",Rect2(204,y+132,172,58),func():game.menus.quests(true),false,data.chapter<1,"quests").name="Quests"
	button(page,"Fish book",Rect2(24,y+198,172,58),func():game.menus.journal(true),false,false,"book").name="Book"
	button(page,"Go fishing",Rect2(204,y+198,172,58),func():closed.emit(),total==0,false,"out").name="Out"
	var fire=button(self,"Sit by the fire",Rect2(size.x-400-226,size.y-86,198,58),game.campfire,false,data.chapter<1,"fire")
	fire.name="Fire"
	var rank=Style.label(self,"In Freewater they call you:   "+preload("res://quests.gd").RANKS[c],17)
	rank.position=Vector2(28,22)
	if message!="":
		var note=Style.label(self,message,20)
		note.position=Vector2(28,size.y-76)
		message=""

func can_upgrade():
	for key in Progress.ORDER+Progress.SCRAP:
		if Progress.can_buy(data,key):return true
	return false

func button(page,words,rect,action,gold=false,off=false,picture=""):
	var b=Style.button(page,words,action,gold,picture)
	b.add_theme_font_size_override("font_size",18)
	b.custom_minimum_size=Vector2.ZERO
	b.position=rect.position
	b.size=rect.size
	b.disabled=off
	return b
