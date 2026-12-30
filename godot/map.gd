extends Control
# The map on the wall of the hut. Pick a water to fish in.
signal closed
const Progress=preload("res://progress.gd")
const Fish=preload("res://fish.gd")
const Style=preload("res://ui_style.gd")
const Book=preload("res://book.gd")
const SPOTS=[Vector2(200,420),Vector2(400,270),Vector2(610,170),Vector2(740,360),Vector2(930,470)]
var game
var data
var page=Control.new()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var veil=ColorRect.new()
	veil.color=Color("1c2d25")
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	page.size=Vector2(1080,616)
	page.position=(size-page.size)/2
	Book.paper(page,Rect2(Vector2.ZERO,page.size),26,Color("e4d6b4"))
	var chart=Control.new()
	chart.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.add_child(chart)
	chart.draw.connect(draw_map.bind(chart))
	Book.text(page,"Where to today?",Rect2(30,12,500,58),30,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	var back=Style.button(page,"Back",func():closed.emit(),true)
	back.position=Vector2(946,12)
	back.size=Vector2(112,58)
	for i in 5:
		var open=Progress.is_open(data,i)
		var words="Chapter %d"%(i+1)
		if open:words=Fish.PLACES[i]+"\n%d of 8 species"%Fish.known_in(i,data.journal)
		var b=Style.button(page,words,func():game.travel(i),i==data.area and open)
		b.name="Go%d"%i
		b.add_theme_font_size_override("font_size",18)
		b.position=SPOTS[i]+Vector2(-86,26)
		b.size=Vector2(172,64)
		b.disabled=not open
		b.add_theme_stylebox_override("disabled",Style.skin("cbbd97"))
		b.add_theme_color_override("font_disabled_color",Color("857b5c"))

func draw_map(c):
	var ink=Color("8a7448")
	# Coast and sea in the corner.
	c.draw_colored_polygon(PackedVector2Array([Vector2(1066,330),Vector2(960,350),Vector2(880,410),Vector2(840,500),Vector2(790,602),Vector2(1056,602),Vector2(1066,592)]),Color("a9bfb8"))
	for i in 5:c.draw_arc(Vector2(905+i*32,560-(i%2)*24),9,PI,TAU,8,Color("7f9c98"),2,true)
	for i in 6:
		var m=Vector2(500+i*44,130-18*(i%3))
		c.draw_polyline(PackedVector2Array([m,m+Vector2(24,-34),m+Vector2(48,0)]),ink,2.4,true)
	for i in 9:
		var t=Vector2(70+(i%5)*38,300+(i/5)*34)
		c.draw_polyline(PackedVector2Array([t,t+Vector2(9,-24),t+Vector2(18,0),t]),ink,2,true)
	for i in 6:c.draw_line(Vector2(640+i*30,440+10*(i%2)),Vector2(654+i*30,440+10*(i%2)),ink,2,true)
	var brook=PackedVector2Array()
	for i in 24:brook.append(Vector2(200,420).lerp(Vector2(610,170),i/23.)+Vector2(10,12)*sin(i*.8))
	c.draw_polyline(brook,Color("8fb0ab"),5,true)
	for i in 4:
		var a=SPOTS[i]
		var b=SPOTS[i+1]
		var known=Progress.is_open(data,i+1)
		for k in range(1,14):
			if k%2:c.draw_line(a.lerp(b,k/14.),a.lerp(b,(k+.8)/14.),Color("b4552e") if known else Color("bba97c"),3.4,true)
	for i in 5:
		var open=Progress.is_open(data,i)
		c.draw_circle(SPOTS[i],17,Color("5a3e2a"),true,-1,true)
		c.draw_circle(SPOTS[i],13,Color("d9a34a") if open else Color("cbbd97"),true,-1,true)
		if Fish.known_in(i,data.journal)==8:c.draw_circle(SPOTS[i],6,Color("5f7f55"),true,-1,true)
	# The hut.
	var h=Vector2(120,470)
	c.draw_rect(Rect2(h,Vector2(30,20)),Color("9b7148"))
	c.draw_colored_polygon(PackedVector2Array([h+Vector2(-6,1),h+Vector2(15,-17),h+Vector2(36,1)]),Color("6b5647"))
