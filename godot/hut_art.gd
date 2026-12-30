extends "res://story_art.gd"
# The inside of the hut. It changes with every upgrade.
var data

static func paint(canvas,progress,rect):
	var art=new()
	art.c=canvas
	art.r=rect
	art.data=progress
	art.dice.seed=31
	art.room()

func room():
	var cosy=data.up.hut
	var wall=["80684f","94744f","a5814f"][cosy]
	box(0,0,1,.78,wall)
	for i in 15:line(0,i*.055,1,i*.055,Color(wall).darkened(.13),.004)
	for i in 9:line(i*.13+.03*(i%2),(i%5)*.055*3,i*.13+.03*(i%2),(i%5)*.055*3+.055,Color(wall).darkened(.16),.004)
	poly([[0,.78],[1,.78],[1,1.01],[0,1.01]],Color(wall).darkened(.32))
	for i in 9:line(.5+(i-4)*.115,.78,.5+(i-4)*.21,1.,Color(wall).darkened(.44),.005)
	if cosy==0:
		# Daylight comes in where it should not.
		line(.71,.12,.74,.3,"d8d3b0",.006)
		line(.06,.42,.05,.56,"d8d3b0",.005)
		box(.86,.9,.05,.05,"6d7f86")
		poly([[.86,.9],[.91,.9],[.905,.965],[.865,.965]],"8a9ba0")
	window(cosy)
	desk()
	stove(cosy)
	if cosy>=2:
		poly([[.3,.88],[.68,.88],[.76,.98],[.22,.98]],"9b4a35")
		poly([[.33,.895],[.65,.895],[.71,.965],[.27,.965]],"c98b52")
		bed()
	storage()
	rods()
	trophies()

func window(cosy):
	var area=data.area
	box(.3,.14,.32,.36,"5a3e2a")
	var pane=Rect2(p(.315,.165),Vector2(.29,.31)*r.size)
	c.draw_rect(pane,Color(["a9cfd3","ecd9a4","a8c9df","aab79a","9fb8c9"][area]))
	poly([[.315,.35],[.37,.29],[.44,.33],[.52,.27],[.605,.34],[.605,.475],[.315,.475]],["6b8a68","c98f45","8a99a8","76865c","5f7686"][area])
	poly([[.315,.4],[.605,.395],[.605,.475],[.315,.475]],["5f8f98","5f9a8d","4a80a4","5f7760","2f5a78"][area])
	line(.46,.165,.46,.475,"5a3e2a",.016)
	line(.315,.32,.605,.32,"5a3e2a",.016)
	if cosy>=1:
		for q in [[.275,1],[.645,-1]]:
			poly([[q[0],.12],[q[0]+.085*q[1],.12],[q[0]+.03*q[1],.52],[q[0]-.01*q[1],.52]],"b4552e" if cosy==1 else "3f6e72")
		line(.255,.118,.665,.118,"4a2f1e",.016)

func desk():
	# The old laptop is still here. It is a very good plant stand.
	box(.355,.62,.24,.028,"6b4a30")
	box(.37,.645,.018,.2,"543823")
	box(.562,.645,.018,.2,"543823")
	poly([[.41,.62],[.42,.53],[.51,.53],[.505,.62]],"39414f")
	poly([[.42,.612],[.428,.54],[.502,.54],[.498,.612]],"232936")
	box(.525,.575,.032,.046,"b4552e")
	for i in 5:line(.541,.578,.541+(i-2)*.016,.5-.012*(2-absi(i-2)),"6f9a52",.011)
	disc(.385,.607,.013,"f0e6cc")

func stove(cosy):
	box(.09,.0,.034,.45,"3a3f42")
	box(.045,.45,.125,.31,"2f3436")
	box(.035,.44,.145,.024,"444b4e")
	box(.055,.745,.018,.05,"2f3436")
	box(.142,.745,.018,.05,"2f3436")
	if cosy:
		disc(.107,.59,.19,Color(1,.7,.3,.1))
		box(.066,.54,.083,.11,"f09a3e")
		poly([[.075,.65],[.09,.57],[.104,.62],[.117,.56],[.138,.65]],"ffd369")
		box(.075,.39,.055,.05,"a8a38f")
		line(.13,.4,.147,.385,"a8a38f",.012)
	else:
		box(.066,.54,.083,.11,"1c2022")
		line(.066,.59,.149,.59,"3a4144",.004)

func bed():
	box(.74,.66,.25,.06,"6b4a30")
	box(.74,.6,.25,.07,"d9cfae")
	poly([[.74,.61],[.9,.6],[.9,.69],[.74,.69]],"3f6e72")
	for i in 4:line(.755+i*.038,.61,.755+i*.038,.69,"e6dfc8",.006)
	box(.915,.57,.07,.05,"f3ecd8")
	box(.745,.71,.02,.09,"543823")
	box(.965,.71,.02,.09,"543823")

func storage():
	var bag=data.up.bag
	var x=.2
	match bag:
		0:
			# A nail in the wall, waiting for something to hang on it.
			box(x+.03,.6,.008,.03,"3a3f42")
		1:
			poly([[x+.01,.88],[x,.76],[x+.015,.72],[x+.085,.72],[x+.1,.76],[x+.09,.88]],Color("f3efe2",.86))
			for s in [.025,.075]:line(x+s-.012,.725,x+s+.012,.725,"d8d2bd",.006)
			line(x+.022,.72,x+.034,.665,"f3efe2",.007)
			line(x+.078,.72,x+.066,.665,"f3efe2",.007)
			box(x+.025,.79,.05,.035,"b8452f")
		2:
			box(x-.02,.755,.135,.13,"3b7d8c")
			box(x-.027,.725,.149,.04,"f0eee4")
			box(x-.02,.81,.135,.016,"f0eee4")
			line(x+.01,.725,x+.03,.67,"2c5964",.01)
			line(x+.03,.67,x+.066,.67,"2c5964",.01)
			line(x+.066,.67,x+.086,.725,"2c5964",.01)
		3:
			poly([[x,.88],[x-.006,.72],[x+.02,.67],[x+.075,.67],[x+.1,.72],[x+.094,.88]],"8a6a3c")
			box(x+.012,.78,.07,.07,"a5814f")
			box(x+.002,.7,.092,.03,"6d5230")
		4:
			poly([[x-.035,.76],[x+.135,.76],[x+.12,.885],[x-.02,.885]],"b98a4d")
			for k in 6:line(x-.028+k*.03,.77,x-.02+k*.027,.88,"94683a",.004)
			for k in 3:line(x-.03,.79+k*.03,x+.13,.79+k*.03,"94683a",.004)
			poly([[x-.04,.745],[x+.14,.745],[x+.13,.785],[x+.1,.77],[x+.07,.79],[x+.04,.77],[x+.0,.79],[x-.03,.775]],"c7583a")
			line(x,.745,x+.02,.665,"94683a",.011)
			line(x+.02,.665,x+.08,.665,"94683a",.011)
			line(x+.08,.665,x+.1,.745,"94683a",.011)
		5:
			poly([[x-.03,.88],[x-.045,.79],[x-.02,.73],[x+.13,.73],[x+.155,.79],[x+.14,.88]],"4f6a54")
			line(x+.01,.735,x+.03,.68,"3a4d3e",.014)
			line(x+.03,.68,x+.08,.68,"3a4d3e",.014)
			line(x+.08,.68,x+.1,.735,"3a4d3e",.014)
			line(x-.03,.785,x+.14,.785,"3a4d3e",.007)
		_:
			box(x-.05,.76,.21,.13,"7a5230")
			poly([[x-.05,.76],[x-.04,.68],[x+.15,.68],[x+.16,.76]],"94683f")
			for k in [.0,.09]:box(x+k,.68,.016,.21,"c9a45a")
			box(x+.043,.755,.025,.035,"c9a45a")
	var full=data.bag.size()/float(preload("res://progress.gd").room(data))
	if full>0:
		for i in mini(3,ceili(full*3)):
			FishArt.paint(c,0,i,Rect2(p(x-.02+i*.035,.625-.015*(i%2)),Vector2(.12,.1)*r.size))

func rods():
	line(.68,.2,.68,.58,"5a3e2a",.012)
	var i=0
	for k in data.rods:
		var kit=preload("res://gear.gd").RODS[k]
		var x=.695+i*.028
		line(x,.6,x+.012,.13,kit.wood,.011)
		line(x,.6,x+.003,.5,"4b372a",.02)
		disc(x+.004,.49,.013,kit.ring)
		i+=1

func trophies():
	# One plaque for each finished water.
	for a in 4:
		if preload("res://fish.gd").known_in(a,data.journal)<8:continue
		var x=.845+.0*(a%2)
		var y=.1+a*.105
		poly([[x-.01,y],[x+.125,y],[x+.135,y+.045],[x+.125,y+.09],[x-.01,y+.09],[x-.02,y+.045]],"5a3e2a")
		FishArt.paint(c,a,7,Rect2(p(x-.005,y),Vector2(.125,.09)*r.size))
