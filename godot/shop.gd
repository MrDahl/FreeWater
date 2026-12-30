extends Control
# Finn's tackle shop: four rods to keep and four kinds of bait.
signal closed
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
	veil.color=Color("1c2d25d8")
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page=Control.new()
	add_child(page)
	page.size=Vector2(1080,616)
	page.position=(size-page.size)/2
	Book.paper(page,Rect2(Vector2.ZERO,page.size),26,Color("e4d6b4"))
	Book.text(page,"Finn's tackle",Rect2(30,12,240,58),30,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	Book.text(page,Gear.coins(data.coins)+" coins",Rect2(290,12,300,58),24,Book.RUST)
	var state="Your rod is in fine shape" if data.wear<.25 else ("Your rod is a little worn" if data.wear<Gear.WORN else "Worn. Mended free at Forest Lake")
	Book.text(page,state,Rect2(590,12,340,58),18,Book.FAINT)
	button(page,"Back",Rect2(946,12,112,58),func():closed.emit(),true)
	# The last rod is only for those who have heard of the sea.
	var many=5 if data.chapter>=4 or data.rods.has(4) else 4
	var wide=1044./many
	for i in many:rod_card(page,i,Rect2(22+i*wide,80,wide-8,262))
	for i in 4:bait_card(page,i,Rect2(22+i*261,350,253,250))

func button(page,words,rect,action,gold=false,off=false):
	var b=Style.button(page,words,action,gold)
	b.add_theme_font_size_override("font_size",19)
	b.custom_minimum_size=Vector2.ZERO
	b.position=rect.position
	b.size=rect.size
	b.disabled=off
	b.add_theme_stylebox_override("disabled",Style.skin("d3c6a3"))
	b.add_theme_color_override("font_disabled_color",Color("6b6750"))
	return b

func card(page,rect,chosen,title,lines,drawing):
	var p=Book.paper(page,rect,18,Color("fbf4e2") if chosen else Color("f1e7cd"))
	if chosen:
		p.get_theme_stylebox("panel").border_color=Color("5f7f55")
		p.get_theme_stylebox("panel").set_border_width_all(4)
	var art=Control.new()
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_child(art)
	art.position=Vector2(14,8)
	art.size=Vector2(rect.size.x-28,84)
	art.draw.connect(drawing.bind(art))
	Book.text(p,title,Rect2(2,92,rect.size.x-4,32),21,Book.INK)
	for i in lines.size():Book.text(p,lines[i],Rect2(2,122+i*22,rect.size.x-4,24),16,Book.FAINT)
	return p

func rod_card(page,i,rect):
	var rod=Gear.RODS[i]
	var owned=data.rods.has(float(i)) or data.rods.has(i)
	var chosen=data.rod==i
	var p=card(page,rect,chosen,rod.name,rod.lines,draw_rod.bind(i))
	var words="In use" if chosen else ("Use" if owned else Gear.coins(rod.price)+" coins")
	var b=button(p,words,Rect2(14,194,rect.size.x-28,52),func():game.take_rod(i);fill(),not chosen and (owned or data.coins>=rod.price),chosen or (not owned and data.coins<rod.price))
	b.name="Rod%d"%i

func bait_card(page,i,rect):
	var bait=Gear.BAITS[i]
	var left=data.baits[i]
	var chosen=data.bait==i
	var title=bait.name if i==0 or left==0 else "%s   ×%d"%[bait.name,left]
	var p=card(page,rect,chosen,title,bait.lines,draw_bait.bind(i))
	if i==0:
		button(p,"In use" if chosen else "Use",Rect2(16,184,220,50),func():game.take_bait(0);fill(),not chosen,chosen).name="Use0"
		return
	button(p,"In use" if chosen else "Use",Rect2(12,184,86,50),func():game.take_bait(i);fill(),not chosen and left>0,chosen or left==0).name="Use%d"%i
	button(p,"%d for %s"%[bait.pack,Gear.coins(bait.price)],Rect2(104,184,136,50),func():game.buy_bait(i);fill(),false,data.coins<bait.price).name="Buy%d"%i

# ---- Small drawings ----

func draw_rod(c,i):
	var rod=Gear.RODS[i]
	var wood=Color(rod.wood)
	var ring=Color(rod.ring)
	c.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*minf(1.,c.size.x/218.))
	var last=Vector2(14,70)
	for k in 14:
		var t=(k+1)/14.
		var p=Vector2(14+t*190,70-t*48-14*sin(t*PI))
		c.draw_line(last,p,wood.lightened(.12*(k%2)),lerpf(7,1.6,t),true)
		if k in [4,7,10,12]:c.draw_circle(p+Vector2(1,3),3.2,ring,false,1.6,true)
		last=p
	c.draw_line(Vector2(4,73),Vector2(44,57),Color("4b372a"),10,true)
	c.draw_line(Vector2(10,71),Vector2(18,67.5),ring,10,true)
	c.draw_circle(Vector2(50,67),9,Color("2f3a3a"),true,-1,true)
	c.draw_circle(Vector2(50,67),5.4,ring,true,-1,true)
	c.draw_line(last,last+Vector2(4,38),Color("7d7a68"),1.4,true)
	c.draw_circle(last+Vector2(4,44),6,Color("fbf4e2"),true,-1,true)
	c.draw_circle(last+Vector2(4,41.5),5,Color("d45339"),true,-1,true)

func draw_bait(c,i):
	var tint=Color(Gear.BAITS[i].tint)
	var m=Vector2(112,46)
	match i:
		0:
			c.draw_colored_polygon(PackedVector2Array([m+Vector2(-42,16),m+Vector2(-46,-6),m+Vector2(-22,-25),m+Vector2(20,-24),m+Vector2(45,-4),m+Vector2(40,18)]),tint.darkened(.22))
			c.draw_colored_polygon(PackedVector2Array([m+Vector2(-36,12),m+Vector2(-39,-4),m+Vector2(-19,-19),m+Vector2(18,-18),m+Vector2(38,-3),m+Vector2(34,14)]),tint.lightened(.35))
			for p in [Vector2(-18,-4),Vector2(2,4),Vector2(18,-7),Vector2(-6,-12)]:c.draw_circle(m+p,2.6,tint,true,-1,true)
		1:
			for w in 3:
				var line=PackedVector2Array()
				for k in 22:line.append(m+Vector2(-44+k*4.1,(w-1)*17+8*sin(k*.55+w*2.1)))
				c.draw_polyline(line,tint.lightened(.1*w),8,true)
				c.draw_polyline(line.slice(8,11),tint.lightened(.35),8,true)
		2:
			var body=PackedVector2Array([m+Vector2(-46,0),m+Vector2(-24,-14),m+Vector2(8,-13),m+Vector2(30,-3),m+Vector2(30,3),m+Vector2(8,13),m+Vector2(-24,14)])
			c.draw_colored_polygon(body,tint)
			c.draw_colored_polygon(PackedVector2Array([m+Vector2(-46,0),m+Vector2(-24,-14),m+Vector2(8,-13),m+Vector2(30,-3),m+Vector2(-20,-2)]),tint.darkened(.28))
			c.draw_colored_polygon(PackedVector2Array([m+Vector2(28,0),m+Vector2(48,-15),m+Vector2(42,0),m+Vector2(48,15)]),tint.darkened(.15))
			c.draw_circle(m+Vector2(-30,-3),3.6,Color("1d2422"),true,-1,true)
			c.draw_arc(m+Vector2(6,20),8,.2,PI+.4,12,Color("59605c"),2.4,true)
		3:
			c.draw_colored_polygon(PackedVector2Array([m+Vector2(-40,4),m+Vector2(40,4),m+Vector2(28,30),m+Vector2(-28,30)]),Color("6d4a30"))
			c.draw_line(m+Vector2(-38,13),m+Vector2(38,13),Color("c6a063"),3,true)
			for k in 7:c.draw_circle(m+Vector2(-30+k*10,-2-7*sin(k*PI/6)),10,[tint,Color("a04a34"),Color("7d8a4c")][k%3],true,-1,true)
			for k in 3:c.draw_arc(m+Vector2(-18+k*18,-22),5,-.4,PI-.4,10,Color("fbf4e2"),2,true)
