extends RefCounted
# Freewater harbour. Static parts join the same batches as the other shores.
const ROCK=["505963","69737a","838c8b","949990"]
const TIMBER="70503b"
const CREAM="eee1be"
const RED="a94e37"
const SLATE="394e57"
const LIGHT="ffd27f"

func populate(scene):
	var lake=scene.lake
	var dice=RandomNumberGenerator.new()
	dice.seed=904
	for i in range(2,14):
		var a=lake.bank[i-1]
		var edge=lake.bank[i]-a
		var inland=edge.normalized().rotated(-PI*.5)
		var count=ceili(edge.length()/1.55)
		for j in count:
			var foot=a+edge*(j+.5)/count
			if foot.x> -6.7 and foot.x<5.8:continue
			var height=1.6+1.1*sin(foot.x*.42)+dice.randf_range(.6,1.9)
			# Leave the light station on its own low shelf.
			if abs(foot.x+10)<2.9:height*=.43
			var base=lake.xyz(foot+inland*1.82,0)
			base=on_bank(lake,base,1.49)
			var yaw=dice.randf_range(-.24,.24)
			var turn=Vector3(0,yaw,0)
			scene.part(base+Vector3.UP*(height*.46),Vector3(2.42,height,2.4),ROCK[j%3],"rock",turn)
			scene.part(base+Vector3.UP*(height*.96),Vector3(1.71,.23,1.64),"899657","rock",turn)
			var shelf=lake.xyz(foot+inland*4.08,.82)
			shelf=on_bank(lake,shelf,2.88)
			if abs(foot.x+10)>2.9:
				scene.part(shelf,Vector3(4.5,height*2.,4.7),ROCK[(j+1)%3],"rock",turn)
				scene.part(shelf+Vector3.UP*height,Vector3(3.14,.28,3.35),"6f824e","rock",turn)
				if j%3==0:pine(scene,shelf+Vector3.UP*height,dice.randf_range(.7,1.18))
			if j%2==0:
				scene.part(lake.xyz(foot+inland*.74,.28),Vector3(1.14,1.15,.96),ROCK[3],"rock",turn)
	light_station(scene,Vector3(-10,.82,-2.14))
	harbour(scene)
	for i in 12:
		pine(scene,Vector3(-12+i*1.94,.82,-10.-sin(i)*1.6),.8+.28*cos(i))

# At projecting points even a rock centred on land can overhang the channel.
func on_bank(lake,p,radius):
	for offset in [-radius,0.,radius]:
		while not lake.blocked(lake.xz(p)+Vector2(offset,radius),0):
			p.z-=.25
	return p

func pine(scene,p,k):
	scene.part(p+Vector3(.32,1.,0)*k,Vector3(.27,2.35,.27)*k,TIMBER,"post",Vector3(0,0,-.31))
	for j in 3:
		scene.part(p+Vector3(.58+j*.24,1.72+j*.62,0)*k,Vector3(2.16-j*.53,1.63,1.57-j*.33)*k,["344e48","436353","607958"][j],"cone",Vector3(0,0,-.38))

func light_station(scene,p):
	scene.part(p,Vector3(3.64,1.63,3.64),ROCK[1],"rock")
	for j in 5:
		var w=2.26-j*.196
		scene.part(p+Vector3.UP*(1.31+j*.94),Vector3(w,.96,w),[CREAM,RED][j%2],"sand")
		if j%2==0:scene.part(p+Vector3(0,1.35+j*.94,w*.47),Vector3(.3,.49,.11),SLATE)
	scene.part(p+Vector3.UP*5.61,Vector3(2.36,.21,2.36),SLATE,"post")
	scene.part(p+Vector3.UP*6.28,Vector3(1.39,1.22,1.39),LIGHT,"post")
	for i in 8:
		var d=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8.)
		scene.part(p+Vector3.UP*6.28+d*.68,Vector3(.088,1.21,.088),SLATE,"post")
		scene.part(p+Vector3.UP*5.99+d*1.05,Vector3(.067,.6,.067),SLATE,"post")
		scene.part(p+Vector3.UP*6.26+d*1.05,Vector3(.073,.073,.89),SLATE,"box",Vector3(0,i*TAU/8.,0))
	scene.part(p+Vector3.UP*7.23,Vector3(2.18,.86,2.18),RED,"cone")
	scene.part(p+Vector3.UP*7.7,Vector3(.17,.61,.17),SLATE,"post")

func harbour(scene):
	# The seawall follows the edge behind the launch. All bollards stay on land.
	for i in 8:
		var x=-5.15+i*1.33
		var z=-2.21-clampf((x+5.)/8.,0.,1.)*.5+maxf(0,x-3)*.52
		for j in 2:
			scene.part(Vector3(x,.26+j*.53,z-.34),Vector3(1.3,.52,1.21),ROCK[(i+j)%3],"box",Vector3(0,.06,0))
		scene.part(Vector3(x,1.09,z-.34),Vector3(1.33,.16,1.35),ROCK[3],"box",Vector3(0,.06,0))
		if i%2==0:
			scene.part(Vector3(x,1.39,z),Vector3(.34,.55,.34),TIMBER,"post")
			scene.part(Vector3(x,1.51,z),Vector3(.43,.13,.43),CREAM,"post")
			scene.part(Vector3(x,.53,z+.33),Vector3(.61,.12,.61),SLATE,"post",Vector3(PI/2,0,0))
	for i in 3:
		var p=Vector3(-4.37+3.36*i,.82,-5.49-.55*(i%2))
		var wall=[RED,"d09b4f","537d7c"][i]
		scene.part(p+Vector3.UP*1.13,Vector3(2.96,2.26,3.36),wall)
		for side in [-1,1]:
			scene.part(p+Vector3(side*.79,2.61,0),Vector3(1.98,.2,3.88),SLATE,"box",Vector3(0,0,-side*.54))
			scene.part(p+Vector3(side*.86,1.36,1.7),Vector3(.6,.64,.12),CREAM)
			scene.part(p+Vector3(side*.86,1.36,1.77),Vector3(.47,.51,.06),SLATE)
			scene.part(p+Vector3(side*1.44,1.18,1.69),Vector3(.12,2.36,.13),CREAM)
		scene.part(p+Vector3.UP*2.35,Vector3(1.68,.78,3.33),wall)
		scene.part(p+Vector3(0,.84,1.71),Vector3(.85,1.68,.11),TIMBER)
		scene.part(p+Vector3(.73,3.,-.9),Vector3(.41,1.31,.45),ROCK[1])
	# The board from Captain Brandt's story, between the warehouses and the quay.
	var board=Vector3(-1.05,.82,-2.82)
	for side in [-1,1]:
		scene.part(board+Vector3(side*1.06,1.,0),Vector3(.15,2.3,.16),TIMBER)
	scene.part(board+Vector3.UP*1.4,Vector3(2.17,1.27,.15),"956439")
	scene.part(board+Vector3.UP*2.1,Vector3(2.55,.14,.53),RED)
	for i in 4:
		scene.part(board+Vector3(-.12,1.81-i*.208,.09),Vector3(1.21+.28*sin(i),.085,.06),CREAM)
	for i in 3:
		var p=Vector3(2.44+i*.71,1.24,-2.86)
		scene.part(p,Vector3(.58,.8,.58),TIMBER,"post")
		for y in [-.24,.24]:scene.part(p+Vector3.UP*y,Vector3(.61,.095,.61),ROCK[2],"post")
