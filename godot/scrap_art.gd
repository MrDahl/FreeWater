extends RefCounted
# The ten pieces of scrap, drawn in code. unit is the size of one side in pixels.
var c: CanvasItem
var o: Vector2
var u: float
var faint=false

static func paint(canvas,id,rect,unknown=false):
	var art=new()
	art.c=canvas
	art.u=minf(rect.size.x,rect.size.y)
	art.o=rect.get_center()
	art.faint=unknown
	art.call(["boot","can","bottle","net","tyre","wire","board","monitor","battery","speaker"][id])

func at(x,y):return o+Vector2(x,y)*u
func tone(color):return Color("b9ab86") if faint else Color(color)
func poly(points,color):
	var list=PackedVector2Array()
	for p in points:list.append(at(p[0],p[1]))
	c.draw_colored_polygon(list,tone(color))
func line(a,b,x,y,color,w=.03):
	if not faint:c.draw_line(at(a,b),at(x,y),Color(color),maxf(1,w*u),true)
func dot(x,y,r,color):c.draw_circle(at(x,y),r*u,tone(color),true,-1,true)
func box(x,y,w,h,color):c.draw_rect(Rect2(at(x,y),Vector2(w,h)*u),tone(color))

func boot():
	poly([[-.2,-.4],[.12,-.4],[.12,.08],[.36,.18],[.4,.34],[-.22,.34]],"7a5534")
	poly([[-.24,.32],[.42,.32],[.42,.41],[.1,.41],[.08,.37],[-.02,.37],[-.02,.42],[-.24,.42]],"3b2c20")
	poly([[-.22,-.42],[.14,-.42],[.14,-.3],[-.22,-.3]],"a07448")
	for i in 3:line(0,-.2+i*.11,.13,-.16+i*.11,"e6d7b0",.025)
	poly([[-.2,.1],[-.08,.14],[-.1,.3],[-.21,.28]],"66803f")

func can():
	poly([[-.24,-.28],[.24,-.28],[.22,.36],[-.22,.36]],"a9b0ae")
	poly([[-.235,-.12],[.235,-.12],[.225,.2],[-.225,.2]],"b8452f")
	c.draw_set_transform(at(0,-.28),0,Vector2(1,.32))
	c.draw_circle(Vector2.ZERO,.24*u,tone("c9cfcc"),true,-1,true)
	c.draw_circle(Vector2.ZERO,.18*u,tone("6f7674"),true,-1,true)
	c.draw_set_transform(Vector2.ZERO)
	poly([[.12,-.3],[.34,-.46],[.4,-.36],[.2,-.24]],"c9cfcc")
	line(-.12,.04,.12,.04,"f1e3c0",.07)

func bottle():
	poly([[-.07,-.42],[.07,-.42],[.07,-.2],[.18,-.06],[.18,.4],[-.18,.4],[-.18,-.06],[-.07,-.2]],"5d8f72")
	box(-.08,-.47,.16,.08,"a57c4f")
	poly([[-.1,.02],[.1,-.02],[.11,.26],[-.09,.3]],"f0e6cc")
	for i in 3:line(-.06,.08+i*.06,.07,.06+i*.06,"8d8468",.016)
	line(-.13,0,-.13,.32,"a5cdb0",.03)

func net():
	poly([[-.36,.28],[-.3,-.08],[-.1,-.26],[.16,-.24],[.36,-.02],[.38,.28],[.1,.36],[-.16,.36]],"6d7a5f")
	for i in 6:
		line(-.32+i*.12,.32,-.12+i*.09,-.24,"d2cba6",.018)
		line(-.34+i*.06,.26-i*.09,.36-i*.02,.3-i*.1,"d2cba6",.018)
	for q in [[-.26,-.1],[.06,-.27],[.32,-.02]]:dot(q[0],q[1],.06,"c9703a")

func tyre():
	dot(0,0,.42,"2b2e30")
	for i in 14:
		var a=i*TAU/14
		line(cos(a)*.36,sin(a)*.36,cos(a)*.42,sin(a)*.42,"4a4f52",.03)
	dot(0,0,.3,"3b4043")
	dot(0,0,.21,"e4d9ba" if not faint else "d9cda8")
	line(-.27,-.12,-.2,-.24,"8a9296",.02)

func wire():
	if faint:
		dot(0,0,.32,"b9ab86")
		return
	for i in 5:c.draw_arc(at((i-2)*.03,(i%2)*.03),(.2+i*.035)*u,i,i+5.4,26,Color("c4713a").lightened(.07*(i%3)),maxf(1,.045*u),true)
	line(.24,.2,.4,.36,"c4713a",.045)
	line(.4,.36,.44,.4,"e9b48a",.035)

func board():
	poly([[-.38,-.3],[.36,-.34],[.38,.28],[-.36,.32]],"2f7a56")
	box(-.12,-.12,.24,.2,"22282b")
	for i in 4:
		line(-.1+i*.065,-.12,-.1+i*.065,-.17,"d9c46a",.02)
		line(-.1+i*.065,.08,-.1+i*.065,.13,"d9c46a",.02)
	line(-.32,-.2,-.16,-.2,"79b48f",.02)
	line(-.32,.2,-.05,.2,"79b48f",.02)
	line(.18,-.22,.3,-.1,"79b48f",.02)
	for q in [[.24,.08],[.3,.16],[-.28,0]]:dot(q[0],q[1],.035,"c98a2e")
	# The snail.
	dot(.2,-.27,.075,"d9b27a")
	dot(.2,-.27,.035,"a5723f")
	line(.1,-.2,.27,-.2,"8a7a5a",.04)

func monitor():
	poly([[-.4,-.34],[.4,-.34],[.38,.2],[-.38,.2]],"d3cbb2")
	poly([[-.33,-.27],[.33,-.27],[.31,.12],[-.31,.12]],"27333b")
	for q in [[-.3,-.2],[.16,.1],[.24,-.18],[-.16,.1]]:line(-.02,-.08,q[0],q[1],"a9c3c9",.016)
	poly([[-.08,.2],[.08,.2],[.12,.34],[-.12,.34]],"a9a188")
	box(-.22,.33,.44,.06,"8d866f")
	poly([[.2,-.34],[.4,-.34],[.39,-.1]],"66803f")

func battery():
	box(-.36,-.16,.72,.5,"333c42")
	box(-.38,-.22,.76,.1,"4b575e")
	box(-.26,-.33,.12,.12,"b8452f")
	box(.14,-.33,.12,.12,"6d7a82")
	poly([[.03,-.06],[-.1,.12],[0,.12],[-.04,.28],[.11,.07],[.01,.07]],"ffd05a")

func speaker():
	poly([[-.28,-.4],[.28,-.4],[.28,.4],[-.28,.4]],"6b4a30")
	dot(0,.12,.21,"2b2e30")
	dot(0,.12,.13,"4a4f52")
	dot(0,.12,.055,"8a9296")
	dot(0,-.22,.1,"2b2e30")
	dot(0,-.22,.045,"8a9296")
	poly([[-.28,.4],[-.28,.24],[-.14,.34],[.02,.4]],"dcc794")
