extends Control
# The fish you just landed, shown large. A tap anywhere puts it in the hold.
signal closed
const Fish=preload("res://fish.gd")
const Picture=preload("res://fish_picture.gd")
const Style=preload("res://ui_style.gd")
const Book=preload("res://book.gd")
var area
var id
var weight
var news
var price
var wood=0
var favour="" # Who asked for it, and how far along that is
var age=0.
var card=Control.new()

func set_catch(where,which,kg,headline,coins):
	area=where
	id=which
	weight=kg
	news=headline
	price=coins

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var kind=Fish.info(area,id)
	var veil=ColorRect.new()
	veil.color=Color("16261fa8")
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(card)
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.size=Vector2(760,556)
	card.position=(size-card.size)/2
	card.pivot_offset=card.size/2
	Book.paper(card,Rect2(Vector2.ZERO,card.size),30,Color("fbf1d8"))
	var top="You caught a fish!" if news=="" else news
	Book.name_of(card,top,Rect2(0,22,760,38),25,Color("b4552e") if news!="" else Color("7b7357"))
	var share=clampf(weight/kind.max,0,1)
	var giant=Fish.is_legend(weight)
	var picture=(preload("res://boss_view.gd") if giant else Picture).new()
	picture.id=id
	picture.position=Vector2(70,62)
	picture.size=Vector2(620,320)
	if not giant:
		picture.area=area
		picture.stretch_to=lerpf(.74,1.,sqrt(share))
	card.add_child(picture)
	Book.name_of(card,kind.name,Rect2(0,376,760,54),44,Book.INK)
	Book.text(card,Fish.grams(weight) if giant else "%s   •   %d%% of the biggest there is"%[Fish.grams(weight),int(share*100+.01)],Rect2(0,434,760,42),32 if giant else 28,Color("8a5a24"))
	var facts="%s   •   %s"%[Fish.PLACES[area],Fish.rarity(id,area)]
	if not giant:facts+="   •   worth %d coins"%price
	if wood>0:facts+="   •   +%d driftwood"%wood
	Book.text(card,facts,Rect2(0,478,760,30),20,Color("6b6750"))
	Book.text(card,"Tap" if giant else "Tap to keep it",Rect2(0,512,760,28),17,Color("948d70"))
	if favour!="":
		var slip=Style.label(card,favour,21)
		slip.add_theme_stylebox_override("normal",Style.skin("4f7347",16))
		slip.size=slip.get_combined_minimum_size()
		slip.position=Vector2((760-slip.size.x)/2,541)
	card.scale=Vector2.ONE*.82
	card.modulate.a=0
	var tween=create_tween().set_parallel()
	tween.tween_property(card,"scale",Vector2.ONE,.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(card,"modulate:a",1.,.16)

func _process(dt):
	age+=dt

# The finger is often still pulling when the fish lands, so ignore early taps.
func _gui_input(event):
	if age>.55 and event is InputEventMouseButton and event.pressed:
		accept_event()
		closed.emit()

func _unhandled_key_input(event):
	if age>.55 and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		closed.emit()
