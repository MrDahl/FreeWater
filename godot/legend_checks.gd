extends RefCounted

# One comparison frame only. Gameplay unlocks these one at a time.
static func capture(checks):
	var cam=checks.cam
	var rod=checks.rod
	var rng_state=rod.rng.state
	var view=cam.transform
	var size=cam.size
	var centre=Vector3(1,0,23)
	var group=Node3D.new()
	checks.game.add_child(group)
	for i in 3:
		var f=rod.shadow()
		f.node.reparent(group)
		f.id=5+i
		f.kind=rod.Fish.info(4,f.id)
		f.weight=f.kind.min
		rod.dress(f)
		f.node.position=centre+cam.basis.x*(i-1)*10.+Vector3.UP*.035
		f.node.rotation.y=.72
	var world=checks.game.world
	var hidden=[]
	for item in [checks.menus,rod,checks.game.people,world.boat,world.angler]+world.logs+world.wake:
		if item.visible:
			item.hide()
			hidden.append(item)
	cam.size=17.
	cam.position=centre+cam.basis.z*46.
	await checks.shot("sea_legends")
	cam.transform=view
	cam.size=size
	for item in hidden:item.show()
	group.free()
	rod.rng.state=rng_state
