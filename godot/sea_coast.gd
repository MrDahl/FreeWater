extends RefCounted
# A first, simple dress for the open sea: cliffs, a beacon, a stone quay and a few wind-bent pines.
# ChatGPT owns the look and is welcome to replace all of it.
func populate(scene):
	var lake=scene.lake
	var dice=RandomNumberGenerator.new()
	dice.seed=904
	for i in range(2,13):
		var a=lake.bank[i-1]
		var edge=lake.bank[i]-a
		var inland=edge.normalized().rotated(-PI*.5)
		for j in ceili(edge.length()/1.9):
			var foot=a+edge.normalized()*(j*1.9+.3)
			var k=dice.randf_range(.8,1.7)
			var p=lake.xyz(foot+inland*dice.randf_range(.9,1.5),.8)
			scene.part(p,Vector3(2.0,1.9,1.8)*k,["6f777a","838a89","5c6467"][j%3],"rock",Vector3(.1,dice.randf()*TAU,.12))
			if j%2==0:scene.part(p+Vector3.UP*.8*k,Vector3(1.4,.3,1.3)*k,"7d8d5c","rock",Vector3(0,j,0))
			if j%3==1:
				var q=lake.xyz(foot+inland*dice.randf_range(3.5,9),.82)
				var h=dice.randf_range(.7,1.1)
				scene.part(q+Vector3.UP*h,Vector3(.3,2.1,.3)*h,"5d4635","post",Vector3(0,0,-.25))
				for t in 3:scene.part(q+Vector3(.35+t*.22,1.9+t*.7,0)*h,Vector3(2.3-t*.55,1.5,2.0-t*.5)*h,["37503f","456049","566f4c"][t],"cone",Vector3(0,0,-.3))
	var beacon=Vector3(-15,.8,-6)
	for k in 5:scene.part(beacon+Vector3.UP*(.5+k*.95),Vector3(2.0-k*.16,.96,2.0-k*.16),["e8e2d2","44586a"][k%2],"post")
	scene.part(beacon+Vector3.UP*5.4,Vector3(1.4,.9,1.4),"ffe08a","post")
	scene.part(beacon+Vector3.UP*6.2,Vector3(2.0,.9,2.0),"33424c","cone")
	# The quay behind the landing.
	for i in 5:
		scene.part(Vector3(-1.4+i*1.25,.5,-1.6),Vector3(1.2,1.25,2.4),["8d9290","7d8382"][i%2])
	for i in 3:scene.part(Vector3(-1.2+i*2.4,1.35,-.7),Vector3(.3,.6,.3),"4a3a2c","post")
	# Mooring buoys and a bell buoy, small enough to sail past.
	for q in [Vector2(-7,5),Vector2(13,7),Vector2(-18,14)]:
		if lake.blocked(q,1):continue
		scene.part(Vector3(q.x,.12,q.y),Vector3(.7,.5,.7),"b8452f","post")
		scene.part(Vector3(q.x,.75,q.y),Vector3(.4,1.0,.4),"e9e3d0","cone")
