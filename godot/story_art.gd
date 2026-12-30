extends RefCounted
# Pictures for the story and the hut, drawn as flat shapes. All positions are shares of the picture.
const Monster=preload("res://monster_art.gd")
const FishArt=preload("res://fish_art.gd")
var c: CanvasItem
var r: Rect2
var dice=RandomNumberGenerator.new()

static func paint(canvas,which,rect):
	var art=new()
	art.c=canvas
	art.r=rect
	art.dice.seed=which.hash()
	art.call(which)

func p(x,y):
	return r.position+Vector2(x,y)*r.size

func poly(points,color):
	var list=PackedVector2Array()
	for q in points:list.append(p(q[0],q[1]))
	c.draw_colored_polygon(list,Color(color))

func box(x,y,w,h,color):
	c.draw_rect(Rect2(p(x,y),Vector2(w,h)*r.size),Color(color))

func disc(x,y,radius,color):
	c.draw_circle(p(x,y),radius*r.size.y,Color(color),true,-1,true)

func line(x,y,x2,y2,color,width=.006):
	c.draw_line(p(x,y),p(x2,y2),Color(color),maxf(1,width*r.size.y),true)

func sky(top,low,down_to=1.):
	for i in 16:box(0,down_to*i/16.,1,down_to/16.+.004,Color(top).lerp(Color(low),i/15.))

func ridge(y,rise,step,color,seed_=1):
	dice.seed=seed_
	var pts=[[0,1.02],[0,y]]
	var x=0.
	while x<1:
		x=minf(1,x+step*dice.randf_range(.6,1.3))
		pts.append([x,y-rise*dice.randf()])
	pts.append([1,1.02])
	poly(pts,color)

func water(y,color):
	box(0,y,1,1.01-y,color)
	for i in 26:
		var yy=y+.02+(1-y)*pow(dice.randf(),1.3)
		var x=dice.randf()
		line(x,yy,x+dice.randf_range(.02,.08),yy,Color(color).lightened(.13),.005)

func pine(x,y,h,color="3f5a45"):
	box(x-.008*h,y-.03,.016*h,.04,"5d4330")
	for i in 3:
		var w=(.085-.02*i)*h
		var foot=y-.02-i*.12*h
		poly([[x-w,foot],[x+w,foot],[x,foot-.24*h]],Color(color).lightened(.05*i))

func hut_at(x,y,s,lit=true):
	poly([[x-.1*s,y],[x-.085*s,y-.17*s],[x+.105*s,y-.17*s],[x+.1*s,y]],"9b7148")
	for i in 7:line(x-.09*s+i*.029*s,y-.165*s,x-.095*s+i*.03*s,y,"805a38",.004*s)
	poly([[x-.135*s,y-.15*s],[x-.01*s,y-.33*s],[x+.135*s,y-.155*s]],"6b5647")
	poly([[x-.01*s,y-.33*s],[x+.135*s,y-.155*s],[x+.105*s,y-.155*s],[x-.015*s,y-.3*s]],"84695a")
	box(x-.06*s,y-.125*s,.045*s,.125*s,"5a3c28")
	box(x+.02*s,y-.12*s,.05*s,.06*s,"ffd98a" if lit else "3a4a50")
	line(x+.045*s,y-.12*s,x+.045*s,y-.06*s,"5a3c28",.007*s)
	box(x+.05*s,y-.34*s,.022*s,.09*s,"7c5548")

func smoke(x,y):
	for i in 5:disc(x+.012*i+.006*sin(i*2.),y-.045*i,.012+.007*i,Color(.95,.94,.9,.34-.05*i))

# The old programmer: yellow coat, grey beard, bent hat.
func old_man(x,y,s,sitting=false,face=1,hat=true):
	var f=face*.6
	var legs="565838"
	if sitting:
		poly([[x-.02*s*f,y-.05*s],[x+.075*s*f,y-.05*s],[x+.075*s*f,y-.015*s],[x-.02*s*f,y-.01*s]],legs)
		poly([[x+.05*s*f,y-.04*s],[x+.08*s*f,y-.04*s],[x+.08*s*f,y+.075*s],[x+.05*s*f,y+.075*s]],legs)
		poly([[x+.045*s*f,y+.06*s],[x+.105*s*f,y+.06*s],[x+.105*s*f,y+.09*s],[x+.045*s*f,y+.09*s]],"384735")
	else:
		box(x-.03*s*.6,y-.09*s,.026*s*.6,.1*s,legs)
		box(x+.006*s*.6,y-.09*s,.026*s*.6,.1*s,legs)
		box(x-.034*s*.6,y-.012*s,.034*s*.6,.024*s,"384735")
		box(x+.004*s*.6,y-.012*s,.034*s*.6,.024*s,"384735")
	var b=y-(.03*s if sitting else .08*s)
	poly([[x-.052*s*.6,b],[x-.042*s*.6,b-.15*s],[x+.042*s*.6,b-.15*s],[x+.052*s*.6,b]],"e0a636")
	poly([[x+.01*s*.6,b],[x+.012*s*.6,b-.15*s],[x+.042*s*.6,b-.15*s],[x+.052*s*.6,b]],"c78d2c")
	disc(x+.004*s*f,b-.185*s,.036*s,"e7aa78")
	poly([[x-.034*s*.6,b-.185*s],[x+.036*s*.6,b-.185*s],[x+.022*s*.6+.008*s*f,b-.13*s],[x-.018*s*.6+.008*s*f,b-.125*s]],"c9cac4")
	disc(x+.018*s*f,b-.192*s,.004*s,"2c2620")
	if hat:
		poly([[x-.06*s*.6,b-.2*s],[x+.062*s*.6,b-.205*s],[x+.036*s*.6,b-.245*s],[x-.034*s*.6,b-.245*s]],"a58a4a")
		line(x-.065*s*.6,b-.2*s,x+.068*s*.6,b-.203*s,"8b733b",.011*s)
	else:poly([[x-.036*s*.6,b-.19*s],[x-.03*s*.6,b-.225*s],[x+.02*s*.6,b-.226*s],[x-.02*s*.6,b-.205*s]],"c9cac4")
	return b

func finn_at(x,y,s,face=-1):
	box(x-.03*s*.6,y-.09*s,.028*s*.6,.1*s,"4c5966")
	box(x+.006*s*.6,y-.09*s,.028*s*.6,.1*s,"4c5966")
	poly([[x-.06*s*.6,y-.08*s],[x-.05*s*.6,y-.235*s],[x+.05*s*.6,y-.235*s],[x+.06*s*.6,y-.08*s]],"3f6e72")
	for i in 3:line(x-.055*s*.6,y-(.11+.04*i)*s,x+.055*s*.6,y-(.11+.04*i)*s,"e6dfc8",.008*s)
	disc(x,y-.27*s,.038*s,"dc9a6c")
	poly([[x-.036*s*.6,y-.266*s],[x+.036*s*.6,y-.266*s],[x+.05*s*.6,y-.238*s],[x,y-.25*s],[x-.05*s*.6,y-.238*s]],"f1ece0")
	disc(x+.012*s*.6*face,y-.278*s,.004*s,"2c2620")
	poly([[x-.042*s*.6,y-.285*s],[x+.042*s*.6,y-.285*s],[x+.03*s*.6,y-.335*s],[x-.03*s*.6,y-.335*s]],"b8452f")
	box(x-.044*s*.6,y-.295*s,.088*s*.6,.016*s,"953524")

func rod_line(x,y,x2,y2,dx):
	line(x,y,x2,y2,"6b4327",.008)
	line(x2,y2,x2+dx,y2+.34,"f3efe0",.003)
	disc(x2+dx,y2+.345,.011,"d45339")

func rowboat(x,y,s,color="8a5a3a"):
	poly([[x-.17*s,y-.05*s],[x+.18*s,y-.06*s],[x+.13*s,y+.035*s],[x-.13*s,y+.035*s]],color)
	poly([[x-.17*s,y-.05*s],[x+.18*s,y-.06*s],[x+.175*s,y-.04*s],[x-.165*s,y-.03*s]],"d4b68a")

func flames(x,y,s):
	disc(x,y-.04*s,.13*s,Color(1,.75,.35,.13))
	disc(x,y-.03*s,.08*s,Color(1,.75,.35,.18))
	line(x-.03*s,y,x+.03*s,y-.02*s,"5a3c28",.014*s)
	line(x-.03*s,y-.02*s,x+.03*s,y,"70492e",.014*s)
	poly([[x-.024*s,y-.012*s],[x-.012*s,y-.075*s],[x,y-.04*s],[x+.008*s,y-.1*s],[x+.026*s,y-.012*s]],"ef893b")
	poly([[x-.012*s,y-.012*s],[x-.002*s,y-.055*s],[x+.013*s,y-.012*s]],"ffd369")

func stars(n,down_to):
	for i in n:disc(dice.randf(),dice.randf()*down_to,dice.randf_range(.0015,.004),Color(1,.98,.9,dice.randf_range(.4,.95)))

# ---- Scenes ----

func city():
	sky("1b2438","4a4a63")
	stars(12,.3)
	for i in 15:
		var w=dice.randf_range(.06,.1)
		var h=dice.randf_range(.35,.75)
		var x=i*.07-.02
		box(x,1-h,w,h,Color("232c42").lightened(dice.randf()*.08))
		for a in 4:
			for b in int(h*16):
				if dice.randf()<.3:box(x+.008+a*w*.22,1-h+.03+b*.055,w*.13,.024,Color("e9c46f") if dice.randf()<.7 else Color("9fc3d1"))
	# One window is still working.
	box(.3,.28,.4,.5,"151b2a")
	box(.315,.305,.37,.45,"33415a")
	box(.4,.45,.13,.15,"8fd0c4")
	for i in 5:line(.412,.475+i*.024,.412+dice.randf_range(.04,.1),.475+i*.024,"2d5a56",.006)
	poly([[.55,.755],[.555,.6],[.625,.6],[.635,.755]],"1c2435")
	disc(.588,.55,.043,"1c2435")
	box(.34,.655,.2,.02,"1c2435")

func screen():
	sky("10141d","1d2532")
	box(.2,.12,.6,.6,"2a3140")
	box(.215,.145,.57,.55,"0c1118")
	box(.46,.72,.08,.09,"2a3140")
	box(.36,.8,.28,.03,"333c4d")
	disc(.5,.42,.13,Color("9fb0bb",.2))
	poly([[.36,.695],[.4,.56],[.6,.56],[.64,.695]],Color("9fb0bb",.16))
	poly([[.435,.43],[.565,.43],[.54,.555],[.5,.58],[.46,.555]],Color("dfe6e8",.2))
	for x in [.465,.535]:
		disc(x,.4,.022,Color("dfe6e8",.16))
		disc(x,.4,.007,Color("dfe6e8",.6))
	line(.44,.375,.488,.355,Color("dfe6e8",.35),.006)
	line(.512,.355,.56,.375,Color("dfe6e8",.35),.006)
	line(.24,.19,.24,.215,"8fd0c4",.006)

func boxes():
	sky("b9a88c","d8c7a6")
	box(0,.72,1,.28,"8d7355")
	box(.12,.1,.24,.36,"a9c3c9")
	line(.24,.1,.24,.46,"f1ead8",.012)
	line(.12,.28,.36,.28,"f1ead8",.012)
	for b in [[.5,.55,.17,.24],[.68,.6,.14,.2],[.55,.38,.13,.17],[.83,.52,.13,.28]]:
		box(b[0],b[1],b[2],b[3],"c49a63")
		box(b[0]+b[2]*.42,b[1],b[2]*.16,b[3],"dcbb86")
		box(b[0],b[1],b[2],.012,"a67d4b")
	box(.565,.29,.1,.09,"2c3442")
	# The chair nobody wanted.
	line(.2,.86,.2,.74,"2c3442",.02)
	line(.15,.88,.25,.88,"2c3442",.02)
	box(.15,.7,.1,.04,"4a5568")
	poly([[.145,.7],[.155,.5],[.185,.5],[.175,.7]],"4a5568")
	poly([[.3,.55],[.4,.53],[.41,.59],[.31,.61]],"f6eedb")
	line(.318,.572,.39,.558,"b4552e",.01)
	line(.32,.592,.38,.58,"b4552e",.007)

func road():
	sky("8fb7c4","f0dcae",.62)
	disc(.74,.36,.07,"ffe9a8")
	ridge(.5,.16,.16,"8fa79b",3)
	ridge(.58,.1,.12,"6f8f72",7)
	ridge(.66,.05,.1,"8aa35f",9)
	poly([[.43,1.01],[.62,1.01],[.56,.78],[.61,.7],[.575,.645],[.56,.645],[.585,.7],[.51,.78]],"d9c08f")
	for i in 7:pine([.06,.14,.23,.33,.78,.87,.95][i],[.86,.79,.83,.74,.78,.84,.76][i],.62+.07*(i%3))
	# A very small bus leaves him there.
	box(.63,.66,.1,.055,"c7583a")
	for i in 4:box(.638+i*.023,.668,.017,.02,"dbe8e4")
	disc(.65,.717,.014,"2b2b2b")
	disc(.712,.717,.014,"2b2b2b")
	old_man(.48,.93,.95)
	box(.5,.865,.05,.07,"7a4a2e")
	line(.512,.865,.538,.865,"4a2d1c",.012)

func hut():
	sky("9cc0bf","f3e2b8",.6)
	ridge(.5,.2,.2,"8ba692",5)
	for i in 9:pine(.04+i*.115,.66+.02*(i%2),.62+.09*(i%3),"466a50")
	ridge(.68,.03,.2,"94a85f",2)
	water(.82,"5b8a92")
	hut_at(.5,.76,1.25)
	smoke(.578,.33)
	old_man(.33,.8,.72)

func pier():
	sky("f0c98e","f6e6c2",.5)
	disc(.24,.36,.06,"fff0bd")
	ridge(.46,.14,.17,"8fa58c",11)
	for i in 8:pine(.03+i*.13,.51,.4+.06*(i%3),"587a5c")
	water(.5,"6b9aa0")
	for i in 4:line(.5+i*.15,.7,.5+i*.15,.88,"5a3c28",.022)
	poly([[.44,.69],[1.01,.64],[1.01,.72],[.45,.745]],"a87f54")
	for i in 9:line(.48+i*.06,.69-i*.004,.485+i*.06,.742-i*.003,"80603e",.005)
	old_man(.49,.69,1.05,true,-1)
	rod_line(.46,.6,.3,.4,-.05)
	for q in [[.18,.82],[.3,.9],[.66,.92]]:FishArt.paint(c,0,1,Rect2(p(q[0]-.05,q[1]-.04),Vector2(.1,.08)*r.size),Color(.12,.27,.31,.5))

func harbour():
	sky("e9b98a","f6e3bd",.55)
	ridge(.5,.12,.18,"9fae93",6)
	for i in 6:
		var x=.03+i*.105
		var h=[.2,.26,.18,.24,.2,.28][i]
		box(x,.62-h,.095,h,["b8452f","e6dfc8","6f83a3","d9a34a","7d8d5c","c7583a"][i])
		poly([[x-.008,.62-h],[x+.0475,.62-h-.1],[x+.103,.62-h]],"5a4636")
		for k in 2:box(x+.018+k*.04,.62-h+.05,.02,.045,"ffe2a0")
	water(.62,"5b8a92")
	box(0,.6,.7,.045,"8a6a4a")
	for i in 7:box(.02+i*.105,.64,.014,.1,"5a3c28")
	rowboat(.2,.8,.7,"3f6e72")
	rowboat(.44,.88,.8,"c7583a")
	# The board with the names. The last line waits.
	poly([[.66,1.01],[.67,.9],[1.01,.86],[1.01,1.01]],"94a85f")
	box(.7,.2,.018,.75,"4a2f1e")
	box(.93,.2,.018,.75,"4a2f1e")
	box(.68,.2,.29,.44,"6b4a30")
	box(.695,.225,.26,.39,"3f2d20")
	poly([[.66,.2],[.825,.1],[.99,.2]],"5a3c28")
	for i in 5:line(.72,.275+i*.055,.72+[.17,.12,.19,.14,.16][i],.275+i*.055,"d9c48f",.014)
	line(.72,.565,.93,.565,Color("d9c48f",.35),.004)
	old_man(.63,.7,.75)

func tales():
	sky("2b3a4a","8a6f6a",.35)
	water(.35,"24485a")
	for i in 6:box(0,.42+i*.1,1,.1,Color(.03,.08,.11,.13+.09*i))
	Monster.paint(c,"whale",Rect2(p(.02,.42),Vector2(.4,.34)*r.size),Color("16303c"))
	Monster.paint(c,"kraken",Rect2(p(.6,.4),Vector2(.38,.44)*r.size),Color("142a35"))
	Monster.paint(c,"cthulhu",Rect2(p(.27,.52),Vector2(.46,.5)*r.size),Color("0d1d26"))
	for x in [.473,.527]:disc(x,.71,.008,Color("d9d27a",.7))
	rowboat(.5,.39,.7,"e6dfc8")
	line(.5,.36,.5,.12,"5a3c28",.012)
	poly([[.505,.13],[.505,.33],[.57,.33]],"f3ecd8")

func bench():
	sky("5f4b38","7d6349")
	for i in 8:line(0,i*.1,1,i*.1,"513f2f",.006)
	box(0,.68,1,.05,"a87f54")
	box(0,.73,1,.28,"5a3e2a")
	line(.5,0,.5,.12,"2c241c",.008)
	poly([[.44,.2],[.56,.2],[.53,.12],[.47,.12]],"3f6e72")
	poly([[.44,.2],[.56,.2],[.8,.68],[.2,.68]],Color(1,.88,.55,.16))
	disc(.5,.205,.022,"ffe9a8")
	var S=preload("res://scrap_art.gd")
	for q in [[7,.42,.4,.26],[6,.27,.55,.13],[8,.62,.52,.17],[5,.75,.55,.13],[4,.08,.42,.27],[9,.86,.42,.26],[1,.2,.57,.1]]:
		S.paint(c,q[0],Rect2(p(q[1],q[2]),Vector2(q[3]*.6,q[3])*r.size))
	# A green ring on a cracked screen.
	for i in 3:c.draw_arc(p(.498,.505),(.018+.018*i)*r.size.y,0,TAU,24,Color(.55,.95,.7,.9-.25*i),maxf(1,.005*r.size.y),true)

func finn():
	hut()
	finn_at(.66,.82,1.25)
	line(.71,.6,.75,.36,"6b4327",.01)

func boat():
	sky("9cc0bf","f3e2b8",.45)
	ridge(.4,.12,.17,"7f9c86",4)
	for i in 9:pine(.05+i*.11,.46,.42+.05*(i%3),"4f7257")
	water(.45,"5b8a92")
	rowboat(.48,.72,1.6,"c9643c")
	poly([[.36,.655],[.44,.65],[.44,.6],[.375,.6]],"e9f0ea")
	box(.655,.57,.03,.09,"233345")
	line(.3,.64,.12,.6,"c6b288",.006)
	line(.12,.52,.12,.75,"5a3c28",.024)
	finn_at(.88,.93,1.15)
	poly([[.76,.93],[1.01,.9],[1.01,1.01],[.76,1.01]],"94a85f")

func brook():
	sky("f1d9a0","f7e9c6",.5)
	ridge(.46,.12,.15,"c9a55c",6)
	for i in 10:
		var x=.03+i*.105
		var y=.6 if i<4 or i>6 else .52
		box(x-.006,y-.12,.012,.14,"7a4e33")
		for k in 4:disc(x+[-.03,.03,0,.01][k],y-.16-[0,.02,.07,.03][k],.06,["c9682f","d9943a","e6b04a","b9552c"][(k+i)%4])
	ridge(.6,.02,.12,"b99c4f",8)
	poly([[0,.78],[.22,.7],[.42,.72],[.55,.64],[.6,.56],[.68,.56],[.72,.66],[.66,.8],[.85,.9],[1,.92],[1,1.01],[0,1.01]],"5f9a8d")
	for i in 14:
		var x=dice.randf_range(.1,.7)
		var y=.8+dice.randf()*.18
		line(x,y,x+.05,y-.012,"8cc0b0",.005)
	for q in [[.2,.86,.04],[.52,.9,.05],[.6,.74,.025]]:disc(q[0],q[1],q[2],"8a8f88")
	old_man(.8,.86,1.05,false,-1)
	rod_line(.775,.68,.6,.46,-.04)

func mountain():
	sky("7fa9c9","e6eef0",.6)
	for m in [[.18,.2,.3],[.52,.08,.36],[.85,.18,.3]]:
		poly([[m[0]-m[2],.64],[m[0],m[1]],[m[0]+m[2],.64]],"77889b")
		poly([[m[0],m[1]],[m[0]+m[2],.64],[m[0]+.04,.64]],"62748a")
		poly([[m[0]-m[2]*.3,m[1]+(.64-m[1])*.3],[m[0],m[1]],[m[0]+m[2]*.3,m[1]+(.64-m[1])*.3],[m[0]+.03,m[1]+.1],[m[0]-.03,m[1]+.16]],"f4f7f5")
	for i in 12:pine(.02+i*.09,.65,.32+.05*(i%3),"3f6058")
	water(.64,"3f789e")
	FishArt.paint(c,2,7,Rect2(p(.2,.8),Vector2(.5,.2)*r.size),Color(.1,.25,.38,.55))
	rowboat(.55,.74,.9,"9b6a45")
	old_man(.55,.72,.8,true,1)
	rod_line(.58,.65,.7,.5,.03)

func marsh():
	sky("8fa08b","c8cdb0",.6)
	for i in 6:
		var x=.06+i*.18
		box(x-.008,.36,.016,.26,"5c4a38")
		for k in 5:
			var xx=x+(k-2)*.032
			disc(xx,.34-.03*(k%2),.055,Color("768a5a").darkened(.06*(k%2)))
			line(xx,.36,xx+.004,.5+.03*(k%3),"6b7d52",.012)
	water(.6,"5f7760")
	for i in 5:box(0,.38+i*.075,1,.045,Color(.93,.94,.87,.16))
	for q in [[.12,.76],[.2,.88],[.74,.92],[.88,.78]]:
		disc(q[0],q[1],.022,"82a05b")
		disc(q[0]+.028,q[1]+.012,.018,"94b069")
		disc(q[0]+.006,q[1]-.012,.01,"f4e3e6")
	rowboat(.48,.76,1.1,"9b6a45")
	old_man(.46,.74,.95)
	line(.55,.735,.55,.55,"5a3c28",.01)
	disc(.55,.55,.09,Color(1,.86,.5,.2))
	disc(.55,.55,.045,Color(1,.86,.5,.4))
	box(.54,.53,.02,.045,"ffdb86")

func fire():
	sky("141c2e","33405a",.7)
	stars(60,.5)
	disc(.83,.16,.045,"f4efd6")
	disc(.845,.15,.04,"1b2438")
	for i in 11:pine(.02+i*.1,.68,.58+.08*(i%3),"1e2f33")
	ridge(.7,.02,.2,"2f3d35",4)
	hut_at(.14,.74,.8)
	flames(.52,.84,1.9)
	box(.3,.86,.1,.035,"70492e")
	box(.64,.86,.1,.035,"70492e")
	old_man(.36,.87,1.15,true,1)
	finn_at(.7,.92,1.15)

func sea():
	sky("6f8ea6","e9cf9f",.5)
	disc(.5,.46,.075,"ffe3a0")
	for i in 6:box(.0,.1+i*.05,1,.012,Color(1,1,1,.07))
	water(.5,"2f5a78")
	for i in 6:line(.44+.01*i,.54+i*.06,.56-.01*i,.54+i*.06,Color(1,.9,.65,.4),.01)
	poly([[.27,.72],[.7,.7],[.64,.81],[.33,.81]],"f3efe2")
	poly([[.27,.72],[.7,.7],[.69,.735],[.285,.75]],"b8452f")
	box(.38,.6,.13,.115,"e9f0ea")
	box(.395,.62,.1,.045,"2a889f")
	line(.56,.7,.56,.32,"5a3c28",.014)
	poly([[.565,.34],[.565,.66],[.68,.66]],"f3ecd8")
	old_man(.33,.71,.72)

func whale():
	sky("8aa7b4","dfe4da",.45)
	water(.45,"3a6a86")
	Monster.paint(c,"whale",Rect2(p(.2,.2),Vector2(.8,.72)*r.size))
	water_front(.7,"3a6a86")
	rowboat(.13,.74,.72,"f3efe2")
	old_man(.14,.72,.66)

func water_front(y,color):
	for i in 12:
		var a=i/12.
		poly([[a,1.01],[a,y+.012*sin(i*1.9)],[a+1/12.,y+.012*sin((i+1)*1.9)],[a+1/12.,1.01]],Color(color,.72))
	for i in 12:
		var x=dice.randf()
		var yy=dice.randf_range(y+.04,.98)
		line(x,yy,x+.06,yy,Color(color).lightened(.2),.005)

func kraken():
	sky("4b3f55","c98a6a",.45)
	water(.45,"2c4a63")
	Monster.paint(c,"kraken",Rect2(p(.25,.02),Vector2(.75,.95)*r.size))
	water_front(.76,"2c4a63")
	rowboat(.18,.79,.8,"f3efe2")
	old_man(.18,.77,.75,false,1,false)
	poly([[.415,.3],[.475,.29],[.462,.255],[.43,.258]],"a58a4a")
	line(.405,.303,.485,.29,"8b733b",.01)

func deep():
	sky("0e1a22","2f4a4a",.6)
	stars(30,.3)
	disc(.5,.36,.4,Color(.65,.8,.6,.07))
	disc(.5,.36,.28,Color(.65,.8,.6,.07))
	water(.62,"18323c")
	Monster.paint(c,"cthulhu",Rect2(p(.1,.02),Vector2(.8,.95)*r.size))
	water_front(.74,"18323c")
	rowboat(.5,.88,.62,"f3efe2")
	old_man(.5,.865,.58)
	disc(.53,.8,.03,Color(1,.86,.5,.35))

func end():
	sky("141c2e","4a4d63",.62)
	stars(70,.5)
	water(.6,"22404d")
	Monster.paint(c,"cthulhu",Rect2(p(.5,.1),Vector2(.55,.62)*r.size))
	poly([[0,.7],[.3,.66],[.62,.7],[.74,.82],[.7,1.01],[0,1.01]],"36463a")
	for i in 5:pine(.03+i*.07,.7,.6+.08*(i%2),"1e2f33")
	hut_at(.16,.8,.95)
	smoke(.22,.47)
	flames(.5,.86,1.7)
	old_man(.36,.9,1.1,true,1)
	finn_at(.62,.94,1.1)
