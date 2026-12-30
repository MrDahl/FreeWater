extends RefCounted
# Faces for the people on the water, made from a few words in quests.gd.
var c: CanvasItem
var o: Vector2
var u: float

static func paint(canvas,face,rect):
	var art=new()
	art.c=canvas
	art.u=minf(rect.size.x,rect.size.y)
	art.o=rect.position+Vector2(rect.size.x/2,rect.size.y-art.u*.5)
	art.person(face)

func at(x,y):return o+Vector2(x,y)*u
func poly(points,color):
	var list=PackedVector2Array()
	for p in points:list.append(at(p[0],p[1]))
	c.draw_colored_polygon(list,Color(color))
func dot(x,y,r,color):c.draw_circle(at(x,y),r*u,Color(color),true,-1,true)
func oval(x,y,rx,ry,color):
	c.draw_set_transform(at(x,y),0,Vector2(1,ry/rx))
	c.draw_circle(Vector2.ZERO,rx*u,Color(color),true,-1,true)
	c.draw_set_transform(Vector2.ZERO)
func line(points,color,w=.012):
	var list=PackedVector2Array()
	for p in points:list.append(at(p[0],p[1]))
	c.draw_polyline(list,Color(color),maxf(1,w*u),true)

func person(face):
	var skin=Color(face[0])
	var hair=Color(face[1])
	var coat=Color(face[2])
	var x=face[3].split(" ")
	if x.has("bun"):dot(0,-.4,.1,hair)
	if x.has("braids"):
		for s in [-1,1]:
			line([[s*.17,-.12],[s*.24,.08],[s*.21,.24]],hair,.07)
			dot(s*.21,.25,.035,"d9a34a")
	if x.has("curls"):
		for i in 9:dot(cos(PI+i*PI/8)*.2,-.18+sin(PI+i*PI/8)*.17,.085,hair.lightened(.06*(i%2)))
	if x.has("hood") or x.has("shawl"):oval(0,-.1,.27,.3,coat.darkened(.12))
	poly([[-.36,.5],[-.3,.2],[-.12,.1],[.12,.1],[.3,.2],[.36,.5]],coat)
	poly([[.03,.5],[.05,.13],[.12,.1],[.3,.2],[.36,.5]],coat.darkened(.12))
	poly([[-.075,.0],[.075,.0],[.08,.15],[0,.2],[-.08,.15]],skin.darkened(.13))
	oval(0,-.12,.18,.22,skin)
	for s in [-1,1]:dot(s*.175,-.11,.035,skin.darkened(.08))
	# Hair on top.
	if not (x.has("hat") or x.has("cap") or x.has("captain") or x.has("beret") or x.has("chef")):
		poly([[-.19,-.12],[-.185,-.26],[-.09,-.35],[.09,-.35],[.185,-.26],[.19,-.12],[.13,-.23],[-.02,-.25],[-.13,-.2]],hair)
	else:
		for s in [-1,1]:poly([[s*.185,-.06],[s*.19,-.24],[s*.12,-.24],[s*.145,-.08]],hair)
	if x.has("beard"):
		poly([[-.18,-.08],[-.12,-.03],[-.05,-.035],[.05,-.035],[.12,-.03],[.18,-.08],[.15,.08],[.07,.17],[-.07,.17],[-.15,.08]],hair)
		oval(0,.02,.045,.016,skin.darkened(.35))
	else:
		line([[-.055,.0],[0,.022],[.055,.0]],skin.darkened(.5),.014)
	if x.has("beard") or x.has("moustache"):poly([[0,-.055],[.07,-.05],[.12,-.005],[.04,-.005],[0,-.02],[-.04,-.005],[-.12,-.005],[-.07,-.05]],hair.darkened(.08))
	poly([[-.02,-.06],[0,-.14],[.028,-.06]],skin.darkened(.14))
	for s in [-1,1]:
		dot(s*.07,-.135,.018,"241d18")
		dot(s*.07-.006,-.141,.005,"ffffff")
		line([[s*.035,-.185],[s*.075,-.197],[s*.11,-.183]],hair.darkened(.2),.016)
		if not x.has("beard"):dot(s*.115,-.05,.028,Color(.9,.45,.35,.22))
		if x.has("glasses"):c.draw_arc(at(s*.07,-.132),.046*u,0,TAU,22,Color("3a342c"),maxf(1,.012*u),true)
	if x.has("glasses"):line([[-.025,-.135],[.025,-.135]],"3a342c")
	if x.has("hat"):
		poly([[-.16,-.24],[-.13,-.42],[.13,-.42],[.16,-.24]],"a58a4a")
		oval(0,-.235,.29,.045,"8b733b")
		poly([[-.155,-.26],[-.15,-.29],[.15,-.29],[.155,-.26]],"5a3c28")
	if x.has("cap"):
		poly([[-.19,-.22],[-.17,-.35],[.0,-.4],[.17,-.35],[.19,-.22]],coat.lightened(.1))
		poly([[-.24,-.2],[-.18,-.245],[.18,-.245],[.24,-.2]],coat.darkened(.25))
	if x.has("captain"):
		poly([[-.24,-.33],[-.17,-.42],[.17,-.42],[.24,-.33],[.18,-.27],[-.18,-.27]],"f3efe2")
		poly([[-.18,-.29],[.18,-.29],[.19,-.22],[-.19,-.22]],"233345")
		poly([[-.19,-.225],[.19,-.225],[.13,-.18],[-.13,-.18]],"15202b")
		dot(0,-.3,.03,"d9a34a")
	if x.has("beret"):
		oval(.03,-.31,.24,.09,"3a2f4a")
		dot(.05,-.4,.018,"3a2f4a")
	if x.has("chef"):
		for q in [[-.12,-.42],[0,-.46],[.12,-.42]]:dot(q[0],q[1],.105,"f7f3e8")
		poly([[-.16,-.4],[.16,-.4],[.17,-.23],[-.17,-.23]],"f7f3e8")
		line([[-.17,-.25],[.17,-.25]],"d8d2bd",.012)
	if x.has("shawl"):poly([[-.3,.2],[0,.12],[.3,.2],[.06,.36],[-.06,.36]],coat.lightened(.15))
