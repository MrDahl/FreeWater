extends RefCounted
# The three legends of the sea, drawn in code like the fish. All face left.
var c: CanvasItem
var box: Rect2
var shade
var u: float
var o: Vector2
var dice=RandomNumberGenerator.new()

static func paint(canvas,which,rect,unknown=null):
	var art=new()
	art.c=canvas
	art.box=rect
	art.shade=unknown
	art.u=minf(rect.size.x/1.04,rect.size.y/.74)
	art.o=rect.get_center()-Vector2(0,.02*art.u)
	art.dice.seed=77
	art.call(which)

func at(x,y):
	return o+Vector2(x,y)*u

func ink(color):
	return shade if shade!=null else color

func shape(points,color):
	var list=PackedVector2Array()
	for p in points:list.append(at(p[0],p[1]))
	c.draw_colored_polygon(list,ink(color))
	list.append(list[0])
	c.draw_polyline(list,ink(color.darkened(.18)),maxf(1.2,.004*u),true)

func stroke(points,color,width):
	if shade!=null:return
	var list=PackedVector2Array()
	for p in points:list.append(at(p[0],p[1]))
	c.draw_polyline(list,color,maxf(1,width*u),true)

func dot(x,y,r,color):
	c.draw_circle(at(x,y),r*u,ink(color),true,-1,true)

# A tapering arm along a curve, with suckers on the inside.
func arm(root,heading,curl,length,width,color,suckers=true):
	var p=Vector2(root[0],root[1])
	var a=heading
	var n=18
	var last=p
	var spots=[]
	for i in n:
		var t=i/float(n)
		a+=curl*(.35+t)/n
		last=p
		p+=Vector2(cos(a),sin(a))*length/n
		var w=width*(1-t*.93)
		c.draw_line(at(last.x,last.y),at(p.x,p.y),ink(color.lightened(.05*(i%2))),maxf(1,w*u),true)
		c.draw_circle(at(p.x,p.y),w*.5*u,ink(color.lightened(.05*(i%2))),true,-1,true)
		if suckers and i%2==1 and i<n-3:spots.append([p+Vector2(-sin(a),cos(a))*w*.24*signf(curl),w*.17])
	if shade==null:
		for s in spots:dot(s[0].x,s[0].y,s[1],color.lightened(.42))

func whale():
	var skin=Color("e6e6dc")
	var low=Color("c3c9c4")
	shape([[.31,-.02],[.5,-.17],[.44,-.02],[.51,.1],[.32,.06]],Color("cdd2cc"))
	shape([[-.49,-.1],[-.44,-.17],[-.2,-.185],[.02,-.16],[.1,-.175],[.15,-.13],[.34,-.04],[.35,.05],[.12,.12],[-.14,.155],[-.36,.13],[-.46,.06]],skin)
	shape([[-.44,.075],[-.3,.095],[-.12,.1],[.12,.075],[.34,.035],[.12,.12],[-.14,.155],[-.36,.13]],low)
	shape([[-.41,.1],[-.14,.115],[-.11,.145],[-.36,.15]],Color("a9b2ad"))
	shape([[-.1,.1],[.02,.1],[.05,.23],[-.03,.2]],low.darkened(.06))
	for i in 9:stroke([[-.36+i*.025,.112],[-.357+i*.025,.128]],Color("f8f6ea"),.007)
	# Old scars and broken harpoons tell the rest of the story.
	for s in [[-.38,-.12,.09,.05],[-.3,-.02,.07,-.05],[-.12,-.1,.1,.03],[.02,-.03,.08,.05],[-.22,.05,.06,.02],[.14,-.06,.07,.03]]:
		stroke([[s[0],s[1]],[s[0]+s[2],s[1]+s[3]]],Color("b1b7b1"),.006)
	for h in [[-.05,-.16,-.02,-.27],[.06,-.15,.12,-.25]]:
		stroke([[h[0],h[1]],[h[2],h[3]]],Color("7b5a3c"),.011)
	stroke([[-.02,-.27],[.04,-.29],[.08,-.27]],Color("c6b288"),.005)
	dot(-.2,.045,.017,Color("8e9994"))
	dot(-.2,.045,.01,Color("262b2a"))
	dot(-.203,.042,.003,Color.WHITE)
	stroke([[-.225,.026],[-.2,.02],[-.175,.028]],Color("9aa39d"),.006)

func kraken():
	var skin=Color("9c3f38")
	for a in [[.0,.02,.5,2.6,.5],[.02,.05,1.0,-2.4,.42],[-.04,.05,1.9,2.3,.46],[-.08,.03,2.5,-2.7,.5],[.05,.0,.1,-2.9,.46]]:
		arm([a[0],a[1]],a[2],a[3],a[4],.07,skin.darkened(.22))
	shape([[-.13,.05],[-.17,-.06],[-.12,-.19],[-.02,-.29],[.05,-.3],[.12,-.2],[.15,-.06],[.11,.06],[0,.09]],skin)
	shape([[-.02,-.29],[.05,-.3],[.12,-.2],[.15,-.06],[.11,.06],[.04,.0],[.05,-.16]],skin.darkened(.13))
	shape([[-.05,-.27],[-.17,-.24],[-.12,-.17]],skin.darkened(.08))
	shape([[.08,-.26],[.21,-.21],[.13,-.15]],skin.darkened(.18))
	for a in [[-.1,.04,2.9,2.2,.44],[-.03,.07,2.0,-2.5,.36],[.05,.07,1.1,2.4,.36],[.1,.04,.3,2.0,.42]]:
		arm([a[0],a[1]],a[2],a[3],a[4],.075,skin.lightened(.04))
	if shade==null:
		for s in 13:dot(dice.randf_range(-.1,.1),dice.randf_range(-.24,-.1),dice.randf_range(.005,.013),skin.darkened(.28))
	for side in [-1,1]:
		dot(side*.068-.012,-.035,.034,skin.darkened(.35))
		dot(side*.068-.012,-.035,.026,Color("f0c95a"))
		if shade==null:c.draw_rect(Rect2(at(side*.068-.03,-.04),Vector2(.036,.011)*u),Color("1d1412"))
		stroke([[side*.068-.05,-.062-side*.006],[side*.068+.024,-.066+side*.006]],skin.darkened(.45),.011)

func cthulhu():
	# Our own version: enormous, mossy, and mostly very tired.
	var skin=Color("577a5f")
	var dark=Color("3d5a4a")
	for side in [-1,1]:
		shape([[side*.1,-.06],[side*.2,-.24],[side*.43,-.3],[side*.37,-.18],[side*.45,-.1],[side*.33,-.05],[side*.34,.05],[side*.16,.05]],dark.darkened(.12))
		stroke([[side*.12,-.05],[side*.43,-.3]],dark.darkened(.35),.009)
		stroke([[side*.13,-.03],[side*.45,-.1]],dark.darkened(.35),.007)
	shape([[-.27,.31],[-.24,.1],[-.13,.0],[.13,.0],[.24,.1],[.27,.31]],dark)
	shape([[-.15,.02],[-.17,-.1],[-.12,-.22],[-.04,-.28],[.05,-.28],[.13,-.21],[.17,-.1],[.15,.02],[.07,.08],[-.07,.08]],skin)
	shape([[.05,-.28],[.13,-.21],[.17,-.1],[.15,.02],[.07,.08],[.05,-.08]],skin.darkened(.12))
	for i in 7:
		var x=-.1+i*.033
		arm([x,.015],1.57+(i-3)*-.09,(i-3)*.75+(.5 if i==3 else 0.),.21+.03*(i%3),.042,skin.lightened(.03+.03*(i%2)),false)
	if shade==null:
		for i in 9:shape([[-.13+i*.032,-.22-.05*sin(i*PI/8)],[-.115+i*.032,-.262-.05*sin(i*PI/8)],[-.1+i*.032,-.22-.05*sin(i*PI/8)]],Color("86a35e").darkened(.1*(i%2)))
	for side in [-1,1]:
		dot(side*.07,-.07,.037,dark.darkened(.25))
		dot(side*.07,-.066,.028,Color("d9d27a"))
		dot(side*.07-.004,-.058,.011,Color("20261c"))
		# Heavy eyelids and bags under the eyes.
		shape([[side*.07-.036,-.075],[side*.07-.02,-.108],[side*.07+.02,-.108],[side*.07+.036,-.075]],skin.darkened(.18))
		stroke([[side*.07-.028,-.026],[side*.07,-.019],[side*.07+.028,-.026]],dark.darkened(.3),.006)
	for side in [-1,1]:
		arm([side*.23,.16],PI/2+side*-.3,side*.9,.2,.075,skin.darkened(.08),false)
