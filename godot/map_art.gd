extends RefCounted
# The torn map of the next water, drawn from its real shoreline. Number 5 is the old chart of the deep.
# Ink and a little watercolour on old paper.
const Lake=preload("res://forest_lake.gd")
const Monster=preload("res://monster_art.gd")
const Style=preload("res://ui_style.gd")
const SIZE=Vector2(720,480)
const NAMES=["","Alder Brook","Mountain Lake","Mist Marsh","The Open Sea","The Deep"]
const INK=Color("6b4c2a")
const WASH=[Color.WHITE,Color("7fb3a2"),Color("7fb0cc"),Color("93ab7c"),Color("6ea6bd"),Color("6ea6bd")]
const LAND=[Color.WHITE,Color("e3b866"),Color("dfe3df"),Color("bcc08a"),Color("d9c98e"),Color("d9c98e")]

static func paint(c,which):
	var dice=RandomNumberGenerator.new()
	dice.seed=which*77
	c.draw_rect(Rect2(Vector2.ZERO,SIZE),Color("f0dfb4"))
	if which==5:deep(c,dice)
	else:water(c,which,dice)
	# Stains, folds and worn edges lie over everything.
	for i in 46:
		var p=Vector2(dice.randf()*720,dice.randf()*480)
		c.draw_circle(p,dice.randf_range(8,46),Color(.62,.42,.18,.028),true,-1,true)
	c.draw_arc(Vector2(596,392),31,0,TAU*.86,40,Color(.5,.3,.12,.2),4,true)
	for x in [240,480]:
		c.draw_line(Vector2(x,0),Vector2(x,480),Color(.45,.3,.12,.16),2,true)
		c.draw_line(Vector2(x+2,0),Vector2(x+2,480),Color(1,.97,.86,.34),2,true)
	c.draw_line(Vector2(0,240),Vector2(720,240),Color(.45,.3,.12,.16),2,true)
	c.draw_line(Vector2(0,242),Vector2(720,242),Color(1,.97,.86,.34),2,true)
	for i in 14:
		var a=.055*(1.-i/14.)
		c.draw_rect(Rect2(i*3,i*3,720-i*6,480-i*6),Color(.42,.25,.08,a),false,3.4)
	compass(c,Vector2(640,92))
	title(c,NAMES[which])
	c.draw_rect(Rect2(14,14,692,452),INK,false,3)
	c.draw_rect(Rect2(21,21,678,438),INK,false,1)
	for q in [Vector2(14,14),Vector2(706,14),Vector2(14,466),Vector2(706,466)]:
		c.draw_circle(q,8,Color("f0dfb4"),true,-1,true)
		c.draw_arc(q,8,0,TAU,20,INK,2,true)
		c.draw_circle(q,3,Color("b4452e"),true,-1,true)

static func compass(c,o):
	c.draw_circle(o,38,Color("f6e8c4"),true,-1,true)
	c.draw_arc(o,38,0,TAU,48,INK,2,true)
	c.draw_arc(o,31,0,TAU,48,INK,1,true)
	for i in 8:
		var a=i*TAU/8-PI/2
		var long=35. if i%2==0 else 20.
		var way=Vector2.from_angle(a)
		for s in [-1,1]:
			c.draw_colored_polygon(PackedVector2Array([o,o+way*long,o+Vector2.from_angle(a+s*PI/8)*8.5]),(INK if s>0 else Color("e9cf96")) if i else (Color("b4452e") if s>0 else Color("df7a5a")))
	c.draw_circle(o,4,Color("f2c25a"),true,-1,true)
	c.draw_string(Style.HEAD,o+Vector2(-7,-43),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,20,INK)

# The name stands on a ribbon.
static func title(c,name):
	var wide=Style.HEAD.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,32).x+56
	for s in [0,1]:
		var x=34+s*wide
		var out=-16 if s==0 else 16
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-out,412),Vector2(x+out,412),Vector2(x+out*.3,433),Vector2(x+out,455),Vector2(x-out,455)]),Color("a33f2a"))
	c.draw_rect(Rect2(34,404,wide,44),Color("c9523a"))
	c.draw_rect(Rect2(34,408,wide,2),Color("e9a07a"))
	c.draw_rect(Rect2(34,442,wide,2),Color("93331f"))
	c.draw_string(Style.HEAD,Vector2(62,437),name,HORIZONTAL_ALIGNMENT_LEFT,-1,32,Color("fff3d6"))

static func tree(c,p,which):
	match which:
		1:
			for k in 2:c.draw_line(p+Vector2(k,0),p+Vector2(k,12),INK,2,true)
			c.draw_circle(p+Vector2(0,-5),11,INK,true,-1,true)
			c.draw_circle(p+Vector2(0,-5),9.4,Color("d98a3c") if int(p.x)%2 else Color("e0ae48"),true,-1,true)
			c.draw_circle(p+Vector2(-3,-8),4,Color(1,.94,.7,.45),true,-1,true)
		2:
			var list=PackedVector2Array([p+Vector2(-19,11),p+Vector2(-2,-19),p+Vector2(19,11)])
			c.draw_colored_polygon(list,Color("a9b7c2"))
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(-2,-19),p+Vector2(19,11),p+Vector2(3,11),p+Vector2(1,-4)]),Color("8496a6"))
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(-8,-8),p+Vector2(-2,-19),p+Vector2(6,-8),p+Vector2(1,-4),p+Vector2(-3,-9)]),Color("fbfbf4"))
			c.draw_polyline(list,INK,2,true)
		3:
			for k in 4:c.draw_line(p+Vector2(k*5-7,8),p+Vector2(k*6-9,-9-3*(k%2)),Color("667a40"),2.6,true)
			for k in [1,2]:c.draw_line(p+Vector2(k*6-9,-7-3*(k%2)),p+Vector2(k*6-9.5,-15-3*(k%2)),Color("7a4a2a"),4,true)
		_:
			for k in 2:
				var q=p+Vector2(0,-9*k)
				var list=PackedVector2Array([q+Vector2(-9+2*k,8),q+Vector2(0,-9),q+Vector2(9-2*k,8)])
				c.draw_colored_polygon(list,Color("6f9157").lightened(.1*k))
				list.append(list[0])
				c.draw_polyline(list,INK,1.7,true)

static func water(c,which,dice):
	var lake=Lake.new(which)
	# World metres to paper. The sea is cut off at the frame.
	var place=func(q):return Vector2(360+q.x*7.9,96+q.y*8.6)
	var frame=PackedVector2Array([Vector2(16,16),Vector2(704,16),Vector2(704,464),Vector2(16,464)])
	for i in 26:c.draw_circle(Vector2(dice.randf()*720,dice.randf()*480),dice.randf_range(40,120),Color(LAND[which],.1),true,-1,true)
	var shore=PackedVector2Array()
	for q in lake.bank:shore.append(place.call(q))
	for piece in Geometry2D.intersect_polygons(shore,frame):
		c.draw_colored_polygon(piece,WASH[which].lightened(.3))
		# Darker towards the middle, as when the colour has run
		for k in 3:
			for inner in Geometry2D.offset_polygon(piece,-9.-15.*k):
				if Geometry2D.triangulate_polygon(inner).is_empty():continue
				c.draw_colored_polygon(inner,Color(WASH[which],.3))
				inner.append(inner[0])
				if k<2:c.draw_polyline(inner,Color(INK,.3-.12*k),1.2,true)
		var edge=piece.duplicate()
		edge.append(piece[0])
		c.draw_polyline(edge,Color(.45,.28,.1,.22),9,true)
		c.draw_polyline(edge,INK,3,true)
	var spots=[]
	for tries in 1400:
		if spots.size()>62:break
		var q=Vector2(dice.randf_range(-42,42),dice.randf_range(-8,42))
		var p=place.call(q)
		if not Rect2(40,44,640,346).has_point(p) or p.distance_to(Vector2(640,92))<66:continue
		if spots.any(func(s):return s[0].distance_to(p)<27):continue
		var land=lake.blocked(q,1.9)
		if land and Geometry2D.is_point_in_polygon(q,lake.outline):continue
		spots.append([p,land])
	# What stands in front is drawn last.
	spots.sort_custom(func(a,b):return a[0].y<b[0].y)
	var n=0
	for s in spots:
		n+=1
		if s[1]:tree(c,s[0],which)
		elif n%2==0:
			for k in 2:c.draw_arc(s[0]+Vector2(13*k,0),6.5,PI,TAU,8,Color(INK,.5),1.7,true)
	if which==4:Monster.paint(c,"whale",Rect2(430,262,230,146),Color("f2ead2"))
	# The way in, and a cross where he would start
	var home=place.call(Vector2(1,6))
	for i in 11:
		if i%2==0:c.draw_line(Vector2(40,384).lerp(home,i/11.),Vector2(40,384).lerp(home,(i+1)/11.),Color("b4452e"),3.6,true)
	for s in [-1,1]:
		c.draw_line(home+Vector2(-11,-11*s),home+Vector2(11,11*s),Color("7e2a1a"),8,true)
		c.draw_line(home+Vector2(-11,-11*s),home+Vector2(11,11*s),Color("d9503a"),5,true)

static func deep(c,dice):
	for i in 9:c.draw_rect(Rect2(16,150+i*35.1,688,35.6),Color("6fa0a8").lerp(Color("16303c"),i/8.))
	for i in 26:c.draw_arc(Vector2(29+i*26.5,150),13,PI,TAU,10,INK,2.4,true)
	for i in 40:c.draw_circle(Vector2(dice.randf_range(24,696),dice.randf_range(180,455)),dice.randf_range(1,3.4),Color(.85,1,.95,.25),true,-1,true)
	Monster.paint(c,"whale",Rect2(40,160,280,176),Color("2c4f5c"))
	Monster.paint(c,"kraken",Rect2(440,190,236,226),Color("2a4653"))
	Monster.paint(c,"cthulhu",Rect2(215,262,270,200),Color("0f232c"))
	for x in [-1,1]:c.draw_circle(Vector2(350+x*14,338),4,Color("f0e070"),true,-1,true)
	c.draw_colored_polygon(PackedVector2Array([Vector2(326,128),Vector2(404,128),Vector2(390,152),Vector2(340,152)]),Color("a8552f"))
	c.draw_polyline(PackedVector2Array([Vector2(326,128),Vector2(404,128),Vector2(390,152),Vector2(340,152),Vector2(326,128)]),INK,2.4,true)
	c.draw_line(Vector2(364,128),Vector2(364,78),INK,3.4,true)
	c.draw_colored_polygon(PackedVector2Array([Vector2(368,80),Vector2(368,121),Vector2(402,121)]),Color("fbf1d8"))
	c.draw_polyline(PackedVector2Array([Vector2(368,80),Vector2(368,121),Vector2(402,121),Vector2(368,80)]),INK,2,true)
	c.draw_string(Style.HEAD,Vector2(44,72),"Here they sleep. Let them.",HORIZONTAL_ALIGNMENT_LEFT,-1,24,INK)
