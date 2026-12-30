extends RefCounted

static func run(land):
	var home=Vector3(1,0,6)
	assert(not land.is_land(home))
	assert(land.is_land(Vector3(-3,0,-5)))
	assert(land.is_land(Vector3(-3,0,5)))
	assert(land.is_land(Vector3(4,0,-3.3)))
	assert(not land.open_water(home,Vector3(-8,0,6)))
	assert(not land.open_water(Vector3(4,0,1),Vector3(4,0,-6)))
	assert(land.open_water(home,Vector3(8,0,7.5)))
	for p in land.lake.SUPPLIES:
		assert(not land.is_land(land.lake.xyz(p),.82))
	for p in land.lake.BANK:
		var target=land.sail_target(land.lake.xyz(p))
		assert(not land.is_land(target,.82))
		assert(land.steer(target).is_equal_approx(target))
	print("LAKE_TEST_OK")
