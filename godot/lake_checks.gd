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
	var step=Vector3(-8.11,0,3)
	assert(land.steer(step).distance_to(step)<.2)
	assert(land.sail_target(Vector3(4,0,-8)).z>-1.64)
	var depth=land.lake.depth_map()
	for p in land.lake.BANK:
		var texel=Vector2i((p-land.lake.DEPTH_RECT.position)*land.lake.TEXELS_PER_METRE)
		assert(depth.get_pixelv(texel).r<.04)
	var center=Vector2i((Vector2(0,16)-land.lake.DEPTH_RECT.position)*land.lake.TEXELS_PER_METRE)
	assert(depth.get_pixelv(center).r>.99)
	print("LAKE_TEST_OK")
