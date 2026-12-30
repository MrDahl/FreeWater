extends RefCounted
# The torn map of the next water, drawn from its real shoreline. Number 5 is the old chart of the deep.
const Lake=preload("res://forest_lake.gd")
const Monster=preload("res://monster_art.gd")
const SIZE=Vector2(720,480)
const NAMES=["","ALDER BROOK","MOUNTAIN LAKE","MIST MARSH","THE OPEN SEA","THE DEEP"]
const INK=Color("7a5c34")

static func paint(c,which):
	var font=ThemeDB.fallback_font
	var dice=RandomNumberGenerator.new()
	dice.seed=which*77
	c.draw_rect(Rect2(Vector2.ZERO,SIZE),Color("ead9ae"))
	for i in 60:c.draw_circle(Vector2(dice.randf()*720,dice.randf()*480),dice.randf_range(6,40),Color(.72,.56,.3,.035))
	if which==5:deep(c,dice)
	else:water(c,which,dice)
	# Compass, title and frame.
	var o=Vector2(644,90)
	for i in 8:
		var a=i*TAU/8-PI/2
		var long=34. if i%2==0 else 17.
		c.draw_colored_polygon(PackedVector2Array([o+Vector2.from_angle(a)*long,o+Vector2.from_angle(a+.5)*8,o+Vector2.from_angle(a-.5)*8]),INK if i%2==0 else Color("b08a50"))
	c.draw_string(font,o+Vector2(-6,-40),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)
	c.draw_string(font,Vector2(40,446),NAMES[which],HORIZONTAL_ALIGNMENT_LEFT,-1,34,INK)
	c.draw_line(Vector2(40,456),Vector2(330,456),INK,2,true)
	c.draw_rect(Rect2(14,14,692,452),INK,false,3)
	c.draw_rect(Rect2(21,21,678,438),INK,false,1)

static func water(c,which,dice):
	var lake=Lake.new(which)
	var tint=[Color.WHITE,Color("a9cbb8"),Color("a5c4d6"),Color("b4c3a2"),Color("9dbccb")][which]
	# World metres to paper. The sea is cut off at the frame.
	var place=func(q):return Vector2(360+q.x*7.9,96+q.y*8.6)
	var frame=PackedVector2Array([Vector2(16,16),Vector2(704,16),Vector2(704,464),Vector2(16,464)])
	var shore=PackedVector2Array()
	for q in lake.bank:shore.append(place.call(q))
	for piece in Geometry2D.intersect_polygons(shore,frame):
		c.draw_colored_polygon(piece,tint)
		var edge=piece.duplicate()
		edge.append(piece[0])
		c.draw_polyline(edge,INK,3,true)
	var drawn=0
	for tries in 700:
		if drawn>54:break
		var q=Vector2(dice.randf_range(-41,41),dice.randf_range(-8,42))
		var p=place.call(q)
		if not Rect2(34,40,650,370).has_point(p) or p.distance_to(Vector2(644,90))<62:continue
		var land=lake.blocked(q,1.6)
		if land and Geometry2D.is_point_in_polygon(q,lake.outline):continue
		drawn+=1
		if land:
			match which:
				2:c.draw_polyline(PackedVector2Array([p+Vector2(-13,8),p+Vector2(0,-12),p+Vector2(13,8)]),INK,2,true)
				3:
					for k in 3:c.draw_line(p+Vector2(k*5-5,6),p+Vector2(k*6-6,-8),INK,1.6,true)
				_:
					c.draw_polyline(PackedVector2Array([p+Vector2(-7,6),p+Vector2(0,-11),p+Vector2(7,6),p+Vector2(-7,6)]),INK,1.7,true)
		elif drawn%3==0:c.draw_arc(p,8,PI,TAU,8,INK.lightened(.25),1.6,true)
	if which==4:Monster.paint(c,"whale",Rect2(440,270,220,140),Color("7d9fae"))
	# The way in, and a cross where he would start.
	var home=place.call(Vector2(1,6))
	for i in 9:
		if i%2==0:c.draw_line(Vector2(40,400).lerp(home,i/9.),Vector2(40,400).lerp(home,(i+1)/9.),Color("b4552e"),3.4,true)
	for s in [-1,1]:c.draw_line(home+Vector2(-9,-9*s),home+Vector2(9,9*s),Color("b4552e"),5,true)

static func deep(c,_dice):
	for i in 6:c.draw_rect(Rect2(16,150+i*53,688,54),Color("7f9ca0").darkened(i*.1))
	for i in 24:c.draw_arc(Vector2(40+i*29,150),14,PI,TAU,8,INK,2,true)
	var shade=Color("25363c")
	Monster.paint(c,"whale",Rect2(50,150,270,170),shade)
	Monster.paint(c,"kraken",Rect2(430,185,240,230),shade)
	Monster.paint(c,"cthulhu",Rect2(215,265,260,195),Color("18262b"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(330,132),Vector2(400,132),Vector2(388,152),Vector2(342,152)]),INK)
	c.draw_line(Vector2(364,132),Vector2(364,92),INK,3,true)
	c.draw_colored_polygon(PackedVector2Array([Vector2(367,94),Vector2(367,126),Vector2(392,126)]),Color("f3ecd8"))
	c.draw_string(ThemeDB.fallback_font,Vector2(44,66),"Here they sleep. Let them.",HORIZONTAL_ALIGNMENT_LEFT,-1,22,INK)
