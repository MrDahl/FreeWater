extends Control
# One row for each upgrade in progress.gd. New rows appear by themselves when a track is added.
signal closed
const Progress=preload("res://progress.gd")
const Gear=preload("res://gear.gd")
const Style=preload("res://ui_style.gd")
const Book=preload("res://book.gd")
var game
var data
var scrap=false # Second page: things built from scrap
const Scrap=preload("res://scrap.gd")
const ScrapArt=preload("res://scrap_art.gd")

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	fill()

func fill():
	for old in get_children():
		old.hide()
		old.queue_free()
	var veil=ColorRect.new()
	veil.color=Color("1c2d25")
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page=Control.new()
	add_child(page)
	page.size=Vector2(1080,616)
	page.position=(size-page.size)/2
	Book.sheet(page,"")
	button(page,"Workbench",Rect2(22,9,168,54),func():scrap=false;fill(),not scrap).name="Bench"
	button(page,"Scrap",Rect2(198,9,130,54),func():scrap=true;fill(),scrap,not Progress.finds_scrap(data)).name="Scrap"
	Style.purse(page,Gear.coins(data.coins),str(data.wood),Vector2(560,20))
	button(page,"Back",Rect2(946,9,112,54),func():closed.emit(),true)
	var list=Progress.SCRAP if scrap else Progress.ORDER
	var top=88
	if scrap:
		shelf(page,Rect2(22,86,1036,94))
		top=186
	var high=(600.-top)/list.size()
	for i in list.size():row(page,list[i],Rect2(22,top+i*high,1036,high-7))

# Everything found so far.
func shelf(page,rect):
	var p=Book.paper(page,rect,16,Color("d9c99f"))
	for i in Scrap.ITEMS.size():
		var n=data.scrap[i]
		piece(p,i,Rect2(14+i*102,6,92,58),n==0)
		Book.text(p,"×%d"%n,Rect2(14+i*102,64,92,26),17,Book.INK if n else Color("a3946a"))

func piece(parent,id,rect,unknown):
	var picture=Control.new()
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	picture.position=rect.position
	picture.size=rect.size
	picture.draw.connect(func():ScrapArt.paint(picture,id,Rect2(Vector2.ZERO,picture.size),unknown))

func row(page,key,rect):
	var track=Progress.TRACKS[key]
	var now=Progress.step(data,key)
	var next=Progress.next(data,key)
	var level=Progress.level(data,key)
	var p=Book.paper(page,rect,16,Color("fcf5e3"))
	var lift=0 if rect.size.y>90 else 6
	Book.text(p,track.title,Rect2(20,6-lift,260,30),18,Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
	Book.name_of(p,now.name,Rect2(20,32-lift*1.6,270,34),24,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	var pips=Control.new()
	pips.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_child(pips)
	pips.position=Vector2(22,rect.size.y-16)
	pips.draw.connect(func():
		for i in range(1,track.steps.size()):
			pips.draw_style_box(pip(i<=level),Rect2((i-1)*46,-2,40,9)))
	if next==null:
		Book.text(p,now.text,Rect2(300,0,480,rect.size.y),20,Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
		Book.text(p,"Finished",Rect2(810,0,210,rect.size.y),21,Color("5f7f55"))
		return
	Book.text(p,"Next: "+next.name,Rect2(300 if not scrap else 236,16-lift*1.6,480,34),22,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	Book.text(p,next.text,Rect2(300 if not scrap else 236,48-lift*2,480,28),18,Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
	var ok=Progress.can_buy(data,key)
	var parts=next.get("parts",{})
	var x=0
	for id in parts:
		piece(p,id,Rect2(600+x*56,4,48,rect.size.y-36),false)
		Book.text(p,"%d/%d"%[mini(data.scrap[id],parts[id]),parts[id]],Rect2(596+x*56,rect.size.y-31,56,24),15,Color("4f7347") if data.scrap[id]>=parts[id] else Book.RUST)
		x+=1
	var locked=scrap and data.levels[1]==0
	var buy=button(p,"Needs the\nworkshop" if locked else "",Rect2(832,(rect.size.y-64)/2,190,64),func():
		game.upgrade(key)
		if game.menus.menu==self:fill(),ok,not ok)
	buy.name="Up_"+key
	if locked:return
	# The price, with a picture of what it is paid in
	var tone=Color("3d2a10") if ok else Color("8a8165")
	var price=Style.purse(buy,Gear.coins(next.coins),str(next.wood) if next.wood else "",Vector2.ZERO,18,tone)
	price.alignment=BoxContainer.ALIGNMENT_CENTER
	price.add_theme_constant_override("separation",10)
	price.size=Vector2(190,54)
	price.modulate.a=1. if ok else .75

func pip(done):
	var s=StyleBoxFlat.new()
	s.bg_color=Color("3e7a72") if done else Color("dccfa9")
	s.set_corner_radius_all(4)
	return s

func button(page,words,rect,action,gold=false,off=false):
	var b=Style.button(page,words,action,gold)
	b.custom_minimum_size=Vector2.ZERO
	b.add_theme_font_size_override("font_size",19)
	b.position=rect.position
	b.size=rect.size
	b.disabled=off
	return b
