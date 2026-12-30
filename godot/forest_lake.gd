extends RefCounted
# Ordered clockwise on the XZ map. The narrow northern inlet is the brook.
# The same vertices drive the bank mesh, casting tests and the boat boundary.
const FOREST = [
	Vector2(-32,8),Vector2(-24,4),Vector2(-18,6),Vector2(-14,4),
	Vector2(-11,5),Vector2(-9,3),Vector2(-8,1),Vector2(-6,1.3),
	Vector2(-4,2.1),Vector2(-2,1.8),Vector2(0,1.4),Vector2(1.7,.3),
	Vector2(2.7,-2),Vector2(2.3,-4.5),Vector2(3.2,-7),Vector2(2,-10),
	Vector2(2.7,-13),Vector2(4.6,-14),Vector2(5,-11),Vector2(6,-8),
	Vector2(5.1,-5),Vector2(5.7,-2.5),Vector2(5.4,-.3),Vector2(7.5,1.8),
	Vector2(10,2.1),Vector2(13,.3),Vector2(17,1),Vector2(21,-2),
	Vector2(27,0),Vector2(31,6),Vector2(29,12),Vector2(34,17),
	Vector2(32,22),Vector2(25,24),Vector2(20,30),Vector2(13,31),
	Vector2(9,27),Vector2(5,29),Vector2(1,35),Vector2(-5,36),
	Vector2(-11,31),Vector2(-18,32),Vector2(-22,27),Vector2(-21,22),
	Vector2(-28,21),Vector2(-34,17),Vector2(-33,12)]
# Each lake starts at the western seam and proceeds clockwise to the east.
# Alder Brook bends around a gravel spit, Mountain Lake opens into a basin,
# and the marsh splits into sheltered fingers.
const BROOK = [
	Vector2(-32,14),Vector2(-28,8),Vector2(-20,6),Vector2(-16,1),
	Vector2(-9,-1),Vector2(-4,2),Vector2(1,1),Vector2(6,-3),
	Vector2(9,-9),Vector2(15,-13),Vector2(22,-12),Vector2(27,-7),
	Vector2(33,-5),Vector2(32,1),Vector2(25,2),Vector2(20,-3),
	Vector2(15,-2),Vector2(12,5),Vector2(6,10),Vector2(-1,12),
	Vector2(-11,9),Vector2(-15,12),Vector2(-19,18),Vector2(-26,20)]
const ALPINE = [
	Vector2(-34,9),Vector2(-28,0),Vector2(-20,-6),Vector2(-13,-5),
	Vector2(-6,2),Vector2(-1,-1),Vector2(5,-3),Vector2(11,2),
	Vector2(18,-1),Vector2(27,1),Vector2(34,12),Vector2(31,18),
	Vector2(19,22),Vector2(12,30),Vector2(-1,33),Vector2(-10,30),
	Vector2(-15,21),Vector2(-25,24),Vector2(-31,18)]
const MARSH = [
	Vector2(-29,13),Vector2(-26,7),Vector2(-16,8),Vector2(-20,0),
	Vector2(-16,-5),Vector2(-12,0),Vector2(-8,5),Vector2(-5,3),
	Vector2(-4,-6),Vector2(0,-9),Vector2(3,-4),Vector2(3,1),
	Vector2(6,3),Vector2(12,-5),Vector2(18,-3),Vector2(16,6),
	Vector2(22,9),Vector2(27,6),Vector2(31,11),Vector2(28,16),
	Vector2(19,17),Vector2(14,12),Vector2(12,20),Vector2(19,26),
	Vector2(14,31),Vector2(5,25),Vector2(3,17),Vector2(-2,16),
	Vector2(-7,28),Vector2(-15,30),Vector2(-18,24),Vector2(-12,18),
	Vector2(-15,14),Vector2(-23,19)]
# The sea has one ragged coast in the north and no other side.
const SEA = [
	Vector2(-90,10),Vector2(-60,2),Vector2(-40,-3),Vector2(-30,1),
	Vector2(-23,-4),Vector2(-15,-2),Vector2(-10,1),Vector2(-5,-1.5),
	Vector2(3,-2),Vector2(8,.6),Vector2(14,-4),Vector2(24,-2),
	Vector2(34,-7),Vector2(60,-2),Vector2(90,8),Vector2(230,230),Vector2(-230,230)]
const SUPPLIES = [
	[Vector2(7,5),Vector2(-9,9),Vector2(2,15),Vector2(16,11)],
	[Vector2(-6,6),Vector2(9,4),Vector2(18,-8),Vector2(-23,13)],
	[Vector2(11,8),Vector2(-14,6),Vector2(4,26),Vector2(21,15)],
	[Vector2(-1,-3),Vector2(13,5),Vector2(-19,11),Vector2(-9,23)],
	[Vector2(9,6),Vector2(-11,9),Vector2(2,21),Vector2(21,14)]]
const PIER = Rect2(-4.18,1.4,2.36,5.9)
const BRIDGE = Rect2(1.6,-4.15,5,1.7)
var decks: Array
var bank: Array
var area: int
var supplies: Array
var min_z: float
const CLEARANCE = .83
var outline: PackedVector2Array
var normals := PackedVector2Array()

func _init(index=0):
	area=index
	bank=soften([FOREST,BROOK,ALPINE,MARSH,SEA][area]) if area!=4 else SEA
	supplies=SUPPLIES[area]
	decks=[PIER,BRIDGE] if area==0 else []
	min_z=BRIDGE.end.y+CLEARANCE if area==0 else -INF
	outline=PackedVector2Array(bank)
	for i in bank.size():
		var a: Vector2 = bank[i]
		var incoming = (a-bank[i-1]).normalized()
		var outgoing = (bank[(i+1)%bank.size()]-a).normalized()
		normals.append((incoming+outgoing).normalized().rotated(PI*.5))

# Round the corners a little, so a shore looks washed by water. The coast stays ragged.
static func soften(points):
	for round in 2:
		var smooth=[]
		for i in points.size():
			var a: Vector2=points[i-1]
			var b: Vector2=points[i]
			var cut=minf(.25,1.1/a.distance_to(b)) if round==0 else .25
			smooth.append(a.lerp(b,cut))
			smooth.append(b.lerp(a,cut))
		points=smooth
	return points

static func xz(p):
	return Vector2(p.x,p.z)

static func xyz(p,y=0.):
	return Vector3(p.x,y,p.y)

# The ground in shore.gd is measured once, and then answers most questions here at once.
const CELL=.85
const FIELD=Rect2(-80,-40,160,102) # Wide phones see far to the sides
static var gaps={}

# Metres to the shore, give or take one. Positive on land. 0 when nobody has measured.
func rough(q):
	if not gaps.has(area):return 0.
	var x=roundi((q.x-FIELD.position.x)/CELL)
	var y=roundi((q.y-FIELD.position.y)/CELL)
	var wide=int(FIELD.size.x/CELL)+1
	if x<0 or y<0 or x>=wide or y*wide+x>=gaps[area].size():return 0.
	return gaps[area][y*wide+x]

func blocked(q,margin):
	for deck in decks:
		if deck.grow(margin).has_point(q):return true
	var gap=rough(q)
	if gap>1.2:return true
	if gap<-1.2-margin:return false
	if not Geometry2D.is_point_in_polygon(q,outline):return true
	for i in bank.size():
		var foot=Geometry2D.get_closest_point_to_segment(q,bank[i-1],bank[i])
		if q.distance_squared_to(foot)<=margin*margin:return true
	return false

func is_land(p,margin=.5):
	return blocked(xz(p),margin)

func open_water(a,b):
	var start=xz(a)
	var end=xz(b)
	if blocked(start,.05) or blocked(end,.5):return false
	# Nothing can be in the way when the shore is farther off than the end of the line.
	if decks.is_empty() and -rough(start)-1.2>start.distance_to(end):return true
	for i in bank.size():
		if Geometry2D.segment_intersects_segment(start,end,bank[i-1],bank[i])!=null:return false
	for deck in decks:
		var corners=[deck.position,Vector2(deck.end.x,deck.position.y),deck.end,Vector2(deck.position.x,deck.end.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(start,end,corners[i-1],corners[i])!=null:return false
	return true

# Project inland taps and glancing steps onto the nearest clear bank.
# The bridge closes the brook for boats, even where it widens upstream.
func project(q):
	if area==0 and q.x>1 and q.x<7 and q.y<BRIDGE.end.y+CLEARANCE:
		q.y=BRIDGE.end.y+CLEARANCE+.02
	if not blocked(q,CLEARANCE):return xyz(q)
	var closest=Vector2(1,6)
	var best=INF
	for i in bank.size():
		var a: Vector2=bank[i-1]
		var b: Vector2=bank[i]
		var foot=Geometry2D.get_closest_point_to_segment(q,a,b)
		if foot.distance_squared_to(q)>best:continue
		var normal=(b-a).normalized().rotated(PI*.5)
		# A projecting headland needs a rounded offset, an inlet a mitred one.
		var gap=CLEARANCE+.01
		var candidates=[foot+normal*gap]
		if foot==a or foot==b:
			candidates.append(foot+foot.direction_to(q)*gap)
		if b.distance_squared_to(q)<best:
			candidates.append(b+normals[i]*gap/maxf(.1,normal.dot(normals[i])))
		for candidate in candidates:
			if candidate.y<min_z:continue
			if candidate.distance_squared_to(q)<best and not blocked(candidate,CLEARANCE):
				best=candidate.distance_squared_to(q)
				closest=candidate
	for deck in decks:
		var bounds=deck.grow(CLEARANCE+.02)
		var clamp_point=q.clamp(bounds.position,bounds.end)
		for edge in [Vector2(bounds.position.x,clamp_point.y),Vector2(bounds.end.x,clamp_point.y),Vector2(clamp_point.x,bounds.end.y)]:
			if edge.distance_squared_to(q)<best and not blocked(edge,CLEARANCE) and edge.y>=BRIDGE.end.y+CLEARANCE:
				best=edge.distance_squared_to(q)
				closest=edge
	return xyz(closest)

# How far the sea goes on. Near the coast he stays by the harbour. Farther out it opens to all sides,
# where neither land nor boats can be seen.
const FAR_OUT=160.
static func half_width(z):
	return lerpf(41.,110.,clampf((z-45.)/30.,0.,1.))

# Where fish and boats may be.
func roams(p):
	if area!=4:return p.length()<42
	return p.z<FAR_OUT+15. and absf(p.x)<half_width(p.z)+(15. if p.z>45. else 1.)

func sail_target(p):
	if area==4:
		p.z=minf(p.z,FAR_OUT)
		p.x=clampf(p.x,-half_width(p.z),half_width(p.z))
	return project(xz(p))

func steer(step):
	var q=xz(step)
	var safe=project(q)
	if safe.distance_to(step)<=.2:return safe
	# At the junction of two banks the closest face can be across the cove.
	# Prefer a local slide when a normal sailing step still has room.
	for i in 16:
		var local=q+Vector2.RIGHT.rotated(i*TAU/16)*.14
		if local.y>=min_z and not blocked(local,CLEARANCE):
			return xyz(local)
	return safe

# One metre spans four texels. Bake the distance to the nearest bank once,
# independently of the camera and of the current building level.
const DEPTH_RECT = Rect2(-40, -20, 80, 60)
const DEPTH_RANGE = 8.0
const TEXELS_PER_METRE = 4

func depth_map() -> Image:
	var size := Vector2i(DEPTH_RECT.size * TEXELS_PER_METRE)
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_R8)
	image.fill(Color.WHITE)
	for i in bank.size():
		var a: Vector2 = bank[i-1]
		var b: Vector2 = bank[i]
		var bounds := Rect2(a, Vector2.ZERO).expand(b).grow(DEPTH_RANGE).intersection(DEPTH_RECT)
		var lo := Vector2i((bounds.position-DEPTH_RECT.position)*TEXELS_PER_METRE)
		var hi := Vector2i(((bounds.end-DEPTH_RECT.position)*TEXELS_PER_METRE).ceil())
		for y in range(lo.y,hi.y):
			for x in range(lo.x,hi.x):
				var point := DEPTH_RECT.position + (Vector2(x,y)+Vector2(.5,.5))/TEXELS_PER_METRE
				var foot := Geometry2D.get_closest_point_to_segment(point,a,b)
				var depth := point.distance_to(foot)/DEPTH_RANGE
				if depth < image.get_pixel(x,y).r:
					image.set_pixel(x,y,Color(depth,0,0))
	return image
