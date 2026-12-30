extends Control
# One row for each upgrade in progress.gd. New rows appear by themselves when a track is added.
signal closed
const Progress=preload("res://progress.gd")
const Gear=preload("res://gear.gd")
const Style=preload("res://ui_style.gd")
const Book=preload("res://book.gd")
var game
var data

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
	Book.paper(page,Rect2(Vector2.ZERO,page.size),26,Color("e4d6b4"))
	Book.text(page,"Workbench",Rect2(30,12,300,58),30,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	Book.text(page,"%s coins   •   %d wood"%[Gear.coins(data.coins),data.wood],Rect2(330,12,420,58),23,Book.RUST)
	button(page,"Back",Rect2(946,12,112,58),func():closed.emit(),true)
	var high=500./Progress.ORDER.size()
	for i in Progress.ORDER.size():row(page,Progress.ORDER[i],Rect2(22,84+i*(high+4),1036,high-4))

func row(page,key,rect):
	var track=Progress.TRACKS[key]
	var now=Progress.step(data,key)
	var next=Progress.next(data,key)
	var level=Progress.level(data,key)
	var p=Book.paper(page,rect,16,Color("f6eedb"))
	Book.text(p,track.title,Rect2(20,6,260,30),18,Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
	Book.text(p,now.name,Rect2(20,32,270,34),24,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	var pips=Control.new()
	pips.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_child(pips)
	pips.position=Vector2(22,76)
	pips.draw.connect(func():
		for i in range(1,track.steps.size()):
			pips.draw_rect(Rect2((i-1)*46,0,40,8),Color("5f7f55") if i<=level else Color("d5c8a6")))
	if next==null:
		Book.text(p,now.text,Rect2(300,6,480,84),20,Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
		Book.text(p,"Finished",Rect2(810,6,210,84),21,Color("5f7f55"))
		return
	Book.text(p,"Next: "+next.name,Rect2(300,16,480,34),22,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	Book.text(p,next.text,Rect2(300,48,480,28),18,Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
	var ok=Progress.can_buy(data,key)
	button(p,"%s coins\n%d wood"%[Gear.coins(next.coins),next.wood],Rect2(810,14,210,68),func():game.upgrade(key);fill(),ok,not ok).name="Up_"+key

func button(page,words,rect,action,gold=false,off=false):
	var b=Style.button(page,words,action,gold)
	b.custom_minimum_size=Vector2.ZERO
	b.add_theme_font_size_override("font_size",19)
	b.position=rect.position
	b.size=rect.size
	b.disabled=off
	b.add_theme_stylebox_override("disabled",Style.skin("d3c6a3"))
	b.add_theme_color_override("font_disabled_color",Color("6b6750"))
	return b
