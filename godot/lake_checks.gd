extends RefCounted

static func run(land):
	test_camp()
	test_coast()
	var home=Vector3(1,0,6)
	assert(not land.is_land(home))
	assert(land.is_land(Vector3(-3,0,-5)))
	assert(land.is_land(Vector3(-3,0,5)))
	assert(land.is_land(Vector3(4,0,-3.3)))
	assert(not land.open_water(home,Vector3(-8,0,6)))
	assert(not land.open_water(Vector3(4,0,1),Vector3(4,0,-6)))
	assert(land.open_water(home,Vector3(8,0,7.5)))
	for p in land.lake.supplies:
		assert(not land.is_land(land.lake.xyz(p),.82))
	for p in land.lake.bank:
		var target=land.sail_target(land.lake.xyz(p))
		assert(not land.is_land(target,.82))
		assert(land.steer(target).is_equal_approx(target))
	var step=Vector3(-8.11,0,3)
	assert(land.steer(step).distance_to(step)<.2)
	assert(land.sail_target(Vector3(4,0,-8)).z>-1.64)
	var depth=land.lake.depth_map()
	for p in land.lake.bank:
		var texel=Vector2i((p-land.lake.DEPTH_RECT.position)*land.lake.TEXELS_PER_METRE)
		assert(depth.get_pixelv(texel).r<.04)
	var center=Vector2i((Vector2(0,16)-land.lake.DEPTH_RECT.position)*land.lake.TEXELS_PER_METRE)
	assert(depth.get_pixelv(center).r>.99)
	print("LAKE_TEST_OK")

static func test_camp():
	var shore = preload("res://scenery.gd").new()
	shore.root = shore
	var camp = preload("res://lakeside.gd").new()
	camp.build(shore)
	camp.light(shore)
	for item in shore.get_children():
		for corner in 8:
			var p = item.transform * item.get_aabb().get_endpoint(corner)
			assert(shore.is_land(p,0.),"Camp extends into playable water at %s"%p)
	shore.free()
	print("CAMP_OK")

# No visually solid part may cover a navigable centre point at the harbour.
static func test_coast():
	var scene=preload("res://scenery.gd").new()
	scene.root=scene
	scene.lake=preload("res://forest_lake.gd").new(4)
	preload("res://sea_coast.gd").new().populate(scene)
	var overlaps=0
	for part in scene.get_children():
		for corner in 8:
			var p=part.transform*part.get_aabb().get_endpoint(corner)
			if not scene.is_land(p,.05):
				overlaps+=1
				if overlaps<=5:print("Coast overlap ",p," centre ",part.position)
	var home=Vector3(1,0,6)
	assert(scene.open_water(home,Vector3(1,0,16)))
	for supply in scene.lake.supplies:
		assert(not scene.is_land(scene.lake.xyz(supply),.83))
	scene.free()
	assert(overlaps==0)
	print("SEA_OK")
