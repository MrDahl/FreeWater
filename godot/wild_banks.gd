extends RefCounted

var scene
var lake
var dice=RandomNumberGenerator.new()

func populate(parent,area):
	scene=parent
	lake=scene.lake
	dice.seed=640+area
	# Walk each bank inland so trees and peaks follow the actual terrain.
	for i in lake.bank.size():
		var a=lake.bank[i-1]
		var edge=lake.bank[i]-a
		var inland=edge.normalized().rotated(-PI*.5)
		for j in ceili(edge.length()/2.5):
			var foot=a+edge.normalized()*(j*2.5+.25)
			var q=foot+inland*dice.randf_range(1.7,3.3)
			if not solid(q,1.3):continue
			var p=lake.xyz(q,.82)
			var size=dice.randf_range(.8,1.22)
			match area:
				1:
					if absf(q.x+4)>3 or absf(q.y+1)>3:alder(p,size)
					stone(lake.xyz(foot+inland*.65,.82),size*.55)
				2:
					stone(p,size)
					if j%2==0 and solid(foot+inland*6,3.5):
						peak(lake.xyz(foot+inland*6,.82),size)
					if j%3==1:fir(p,size)
				3:
					if j%3==0:willow(p,size)
					reeds(lake.xyz(foot-inland*.3))
					if j%2==1:pads(lake.xyz(foot-inland*1.35))
	if area==1:
		mill(Vector3(-4,.82,-1.7))
		alder(Vector3(-8,.82,-2),1.2)
	elif area==2:
		peak(Vector3(-2,.82,-9),1.45)
		peak(Vector3(6,.82,-10),1.15)
	elif area==3:
		willow(Vector3(5,.82,-.7),1.28)
		pads(Vector3(-3,0,3.9))
		pads(Vector3(7,0,4.7))

func solid(q,r):
	if Geometry2D.is_point_in_polygon(q,lake.outline):return false
	for i in lake.bank.size():
		if Geometry2D.get_closest_point_to_segment(q,lake.bank[i-1],lake.bank[i]).distance_to(q)<r:return false
	return true

func alder(p,h):
	scene.part(p+Vector3.UP*1.4*h,Vector3(.34,3.1,.37)*h,"63422d","post")
	for j in 4:
		var offset=Vector3(sin(j*2.1)*.86,2.7+.44*j,cos(j*2.1)*.81)
		scene.part(p+offset*h,Vector3(2.4,2.1,2.3)*h,["975136","cf7632","d59a3e","eab74d"][j],"rock",Vector3(.15,j,.05))

func stone(p,h):
	scene.part(p,Vector3(2.2,1.64,1.88)*h,"787b79","rock",Vector3(.22,p.x,.16))

func mill(p):
	scene.house(p,"843d2c","c18b51")
	# Oak waterwheel on the downstream face.
	var center=p+Vector3(1.9,.51,1.73)
	scene.part(center,Vector3(.38,1.16,.38),"4c352a","post",Vector3(PI/2,0,0))
	for j in 12:
		var a=TAU*j/12.
		var dir=Vector3(cos(a),sin(a),0)
		scene.part(center+dir*.72,Vector3(1.42,.105,.17),"694931","box",Vector3(0,0,a))
		scene.part(center+dir*1.32,Vector3(.19,.729,.77),"895535","box",Vector3(0,0,a))

func peak(p,h):
	scene.part(p+Vector3.UP*3.1*h,Vector3(8.7,6.9,8.7)*h,"687689","cone")
	scene.part(p+Vector3.UP*5.45*h,Vector3(3.35,2.59,3.35)*h,"edf4fa","cone")

func fir(p,h):
	scene.part(p+Vector3.UP*h,Vector3(.26,2,.26)*h,"52443d","post")
	for i in 3:
		var q=p+Vector3.UP*(1.46+i*.85)*h
		scene.part(q,Vector3(2.1-i*.4,2.4,2.1-i*.4)*h,"31585b","cone")
		scene.part(q+Vector3.UP*.36*h,Vector3(1.7-i*.3,1.89,1.7-i*.3)*h,"e3edf3","cone")

func willow(p,h):
	scene.part(p+Vector3.UP*1.52*h,Vector3(.54,3.25,.62)*h,"544531","rock",Vector3(0,0,-.17))
	for i in 6:
		var d=Vector3(sin(i*TAU/6),0,cos(i*TAU/6))
		var q=p+(d*.94+Vector3.UP*(3+.28*sin(i*7.)))*h
		scene.part(q,Vector3(2.18,1.8,2.1)*h,"7a8e52","rock",Vector3(.2,i,.31))
		for k in 3:
			var leaf=d.rotated(Vector3.UP,.37*(k-1))
			scene.part(q+(leaf*.73-Vector3.UP*.97)*h,Vector3(.48,2.21+.46*sin(k+i),.51)*h,"596e46","cone",Vector3(PI,i,0))

func reeds(p):
	for j in 6:
		var q=p+Vector3(sin(j)*.41,.4,cos(j)*.32)
		scene.part(q,Vector3(.14,1.16,.1),"7d863f","cone",Vector3(.14,0,.7-.25*j))
		if j%3==0:
			scene.part(q,Vector3(.04,1.23,.04),"71643c","post")
			scene.part(q+Vector3.UP*.7,Vector3(.14,.43,.14),"774d30","post")

func pads(p):
	if lake.is_land(p,.46):return
	for i in 4:
		var q=p+Vector3(sin(i*1.6)*.6,.034,cos(i*1.6)*.56)
		scene.part(q,Vector3(.78,.048,.67),"7c9949","post")
		if i==1:
			for j in 6:
				var a=j*TAU/6.
				scene.part(q+Vector3(.13*sin(a),.12,.13*cos(a)),Vector3(.16,.3,.2),"f2d3d0","rock",Vector3(.92,a,0))
