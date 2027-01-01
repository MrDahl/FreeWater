extends Node3D
const WaterState=preload("res://water_state.gd")
# Fishing: free aiming, a living line, nibbles, bites and the fight.
# One verb runs it all: hold to pull, let go to give line.
signal caught(id, weight)
signal message(text)
signal changed
signal bait_taken
signal bumped(weight)
signal snagged
signal heard(name)
signal slipped # A legend got away in the fight

const Fish = preload("res://fish.gd")
const Boss = preload("res://boss.gd")
const Gear = preload("res://gear.gd")
enum {IDLE, AIM, FLY, WAIT, NIBBLE, BITE, FIGHT, LAND}
const EXTRA_LINE = 5.0 # How far a fish can run beyond the longest cast
const SNAP_GRACE = .4
const SLACK_LIMIT = 3.2
const SEAT = Vector3(-3, 0, 7.42) # At the end of the pier in Forest Lake

var land
var cam: Camera3D
var boat: Node3D
var angler
var seated = false # On the pier instead of in the boat
var stand: Vector3: # Where the angler is, on the plane of the water
	get: return SEAT if seated else boat.position
var deck: float:
	get: return .92 if seated else .78
var facing: float:
	get: return PI if seated else boat.rotation.y
var state = IDLE
var held = false
var quick = 1.0 # Fishing hut multiplier
var reach = 10.0 # These four come from the rod and bait in use, see gear.gd
var strain = 1.0
var window = 1.0
var bait = 0
var kit = 0
var glow = 0.0 # Extra distance from the bottle lantern
var snag = 0.0 # Chance that the bottom rod finds something
var bottom = false # The other rod: it sinks, drags along the bottom, and no fish cares for it
var told = false # Whether he has been told to hold, this cast
var dragged = 0.0
var hauling = false
var odds = PackedFloat32Array(Fish.CHANCE) # Set from progress.gd
var aim = Vector3(0, 0, 6)
var aim_ok = true
var spot = Vector3.ZERO # Where the float or the hooked fish is
var from = Vector3.ZERO
var clock = 0.0
var wait = 0.0
var nibbles = 0
var nibble_pulse = 0.0
var quarry = null
var tension = 0.0
var stamina = 1.0
var running = false
var phase = 0.0
var over = 0.0
var slack = 0.0
var fray = 0.0 # A line that is too weak for the fish wears through
var drift = Vector3.ZERO
var lift = 1.1
var time = 0.0
var now=0.0
var water = 0 # Which of the places in fish.gd
var school = []
var boss = null # The one legend that is up, as a fish with a model
var diving = null # The model of one on its way down
var late = false # The story is over and he is after the big ones
var best = {} # His heaviest of every kind
var known = {} # Species he has caught before
var looks = preload("res://fish_look.gd").new()
var silhouettes = preload("res://legend_water.gd").new()
var rings = []
var drops = []
var dots = []
var float_node = Node3D.new()
var target_ring
var reach_ring
var alert = Label3D.new()
var strand = ImmediateMesh.new()
var rng = RandomNumberGenerator.new()

func setup(camera, vessel, scenery):
	cam = camera
	boat = vessel
	land = scenery
	rng.randomize()
	var painted = StandardMaterial3D.new()
	painted.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	painted.vertex_color_use_as_albedo = true
	painted.vertex_color_is_srgb = true
	painted.cull_mode = BaseMaterial3D.CULL_DISABLED
	var line = MeshInstance3D.new()
	line.mesh = strand
	line.material_override = painted
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	add_child(float_node)
	ball(float_node, Vector3(0, .12, 0), Vector3(.5, .34, .5), Color("fff6e4"))
	ball(float_node, Vector3(0, .32, 0), Vector3(.46, .42, .46), Color("d45339"))
	ball(float_node, Vector3(0, .62, 0), Vector3(.13, .42, .13), Color("e5b963"))
	target_ring = ring(.09)
	reach_ring = ring(.012)
	for i in 9: rings.append({"node": ring(.07), "age": 9.0, "size": 1.0})
	for i in 16: drops.append({"node": ball(self, Vector3.ZERO, Vector3.ONE * .17, Color("e9fffb")), "vel": Vector3.ZERO, "age": 9.0})
	for i in 11: dots.append(ball(self, Vector3.ZERO, Vector3.ONE * .19, Color("fffbe6")))
	alert.text = "!"
	alert.font_size = 190
	alert.outline_size = 46
	alert.pixel_size = .012
	alert.modulate = Color("ffd23f")
	alert.outline_modulate = Color("7a1c0c")
	alert.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	alert.no_depth_test = true
	add_child(alert)
	for i in 20: school.append(shadow())

func flat(color):
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if color.a < 1: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func ball(parent, pos, size, color):
	var o = MeshInstance3D.new()
	o.mesh = SphereMesh.new()
	o.mesh.radial_segments = 12
	o.mesh.rings = 6
	o.material_override = flat(color)
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(o)
	o.position = pos
	o.scale = size
	return o

func ring(thickness):
	var o = MeshInstance3D.new()
	o.mesh = TorusMesh.new()
	o.mesh.outer_radius = 1.0
	o.mesh.inner_radius = 1.0 - thickness
	o.mesh.rings = 40
	o.mesh.ring_segments = 4
	o.material_override = flat(Color(1, 1, 1, .9))
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.visible = false
	add_child(o)
	return o

# ---- Fish ----

func shadow():
	var n = Node3D.new()
	add_child(n)
	var tint = Color(.0, .13, .25, .55)
	var body = ball(n, Vector3.ZERO, Vector3(.34, .02, 1.0), tint)
	var tail = MeshInstance3D.new()
	tail.mesh = PrismMesh.new()
	tail.material_override = body.material_override
	tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tail.rotation = Vector3(-PI / 2, 0, 0)
	tail.scale = Vector3(.34, .3, .02)
	tail.position = Vector3(0, 0, .56)
	n.add_child(tail)
	return {"node": n, "body": body, "tail": tail, "id": 0, "kind": Fish.info(0, 0), "weight": 1.0, "anchor": Vector3.ZERO, "pos": Vector3.ZERO, "seed": rng.randf() * TAU, "angle": 0.0, "shy": 0.0}

func roll(f):
	f.id = rng.rand_weighted(odds)
	f.kind = Fish.info(water, f.id)
	f.weight = Fish.weigh(f.kind, rng.randf(), late)
	dress(f)

# One of the three rarest species here, for the feast.
func roll_rare(f):
	var few = PackedFloat32Array([odds[5], odds[6], odds[7]])
	# At sea the feast calls the next legend, or a tuna when there is none to call.
	f.id = 5 + rng.rand_weighted(few) if few[0] + few[1] + few[2] > 0 else 4
	f.kind = Fish.info(water, f.id)
	f.weight = Fish.weigh(f.kind, rng.randf(), late)
	dress(f)

func dress(f):
	looks.dress(f, known.has(f.kind.name) and not (water == 4 and f.id >= 5))
	silhouettes.dress(f, water == 4)
	var size = Fish.length(f.weight)
	f.node.scale = Vector3(size * f.kind.width, size, size)

# ---- The legends ----
# Never more than one. First a shadow, and when it bites the rest of it.

func call_boss(id):
	if boss != null: return
	boss = shadow()
	boss.boss = true
	boss.id = id
	boss.kind = Fish.info(4, id)
	boss.weight = boss.kind.min
	boss.model = Boss.new()
	add_child(boss.model)
	boss.model.become(id)
	dress(boss)
	place_boss()

func place_boss():
	if not place(boss, stand, 9.0, 12.0): place(boss, stand, 5.0, 20.0)
	ripple(boss.pos, 5.0)
	ripple(stand, 7.0)

func drop_boss():
	if boss == null: return
	if quarry == boss: quarry = null
	if diving != null: diving.queue_free()
	diving = boss.model
	diving.want = 0.0
	if diving.up > .3: heard.emit("plunge")
	boss.node.queue_free()
	boss = null

# Only the best is good enough.
func tempts():
	return bait == 3 and kit == Gear.RODS.size() - 1 and not bottom

func draw_boss(dt):
	if diving != null:
		diving.animate(dt)
		if diving.up <= .01:
			diving.queue_free()
			diving = null
	if boss == null: return
	var model = boss.model
	var fighting = boss == quarry and state in [FIGHT, LAND]
	if fighting and model.want == 0:
		splash(boss.pos, 16)
		heard.emit(["up_whale", "up_kraken", "up_sleeper"][boss.id - 5])
		buzz(260)
	model.want = 1.0 if fighting else 0.0
	model.fury = move_toward(model.fury, (1.0 if running else .35) if fighting and state == FIGHT else 0.0, dt * 2)
	model.animate(dt)
	model.position = boss.pos
	# They turn towards the boat, but never so far that he cannot see who it is.
	var c = cam.global_basis.z
	var front = atan2(-c.x, -c.z)
	var d = stand - boss.pos
	var turn = front + clampf(angle_difference(front, atan2(-d.x, -d.z)), -.6, .6)
	if boss.id == 5: turn = atan2(-d.x, -d.z) + 1.0 * signf(angle_difference(atan2(-d.x, -d.z), front) + .01) + .3 * sin(time * .8)
	model.rotation.y = lerp_angle(model.rotation.y, turn, minf(1, dt * (2.5 if model.up > .1 else 60.0)))
	boss.node.visible = model.up < .5
	if model.up > .1 and model.up < .95 and fmod(time, .2) < dt: ripple(boss.pos, 4.0)

func power(f):
	return Fish.strength(f.weight, f.kind.pull)

func place(f, centre, near, far):
	for i in 30:
		var a = rng.randf() * TAU
		var p = centre + Vector3(sin(a), 0, cos(a)) * rng.randf_range(near, far)
		if land.lake.roams(p) and not land.is_land(p, 1.4):
			f.anchor = p
			f.pos = p
			return true
	return false

func restock(home):
	reset()
	for i in school.size():
		roll(school[i])
		school[i].shy = 0.0
		if not place(school[i], home, 4.0, 11.0 if i < 8 else 34.0): place(school[i], home, 3.0, 40.0)

# ---- Input ----

func sit(value):
	reset()
	seated = value
	angler.set_seated(value)

func begin_aim():
	if state != IDLE: return
	state = AIM
	held = false
	aim = flat_dir(Vector3(0, 0, 1).rotated(Vector3.UP, facing + PI)) * 5.0
	check_aim()
	changed.emit()

func aim_at(world):
	var d = world - stand
	d.y = 0
	aim = flat_dir(d) * clampf(d.length(), 2.2, reach)
	check_aim()

func check_aim():
	aim_ok = land.open_water(stand, stand + aim)

func flat_dir(d):
	d.y = 0
	return d.normalized() if d.length() > .01 else Vector3(0, 0, 1)

func throw():
	if state != AIM: return
	check_aim()
	if not aim_ok:
		message.emit("That's land. Aim at open water.")
		return
	if bottom and aim.length() < SHORT:
		message.emit("Too close. The hook needs some way to drag.")
		return
	from = rod_tip()
	spot = stand + aim
	told = false
	state = FLY
	clock = 0.0
	held = false
	dragged = 0.0
	hauling = false
	changed.emit()

func press():
	held = true
	if state == NIBBLE:
		lose("Too soon! It was only nibbling.", false)
	elif state == BITE:
		hook()

func release():
	held = false

func reset():
	if quarry: quarry.anchor = quarry.pos
	quarry = null
	state = IDLE
	held = false
	hauling = false
	tension = 0.0
	alert.visible = false
	changed.emit()

func hook():
	state = FIGHT
	clock = 0.0
	tension = .25
	stamina = 1.0
	running = false
	phase = rng.randf_range(.7, 1.4)
	over = 0.0
	slack = 0.0
	fray = 0.0
	drift = Vector3.ZERO
	# A legend starts by taking line, so that the fight is never over at once.
	if quarry.has("boss") and spot.distance_to(stand) < 12: spot = stand + away() * 12
	splash(spot, 9)
	buzz(70)
	changed.emit()

func lose(text, line_in):
	message.emit(text)
	if state == FIGHT: heard.emit("snap" if text.begins_with("Snap") else "lost")
	var legend = quarry != null and quarry.has("boss") and state == FIGHT
	if quarry:
		quarry.shy = 6.0
		quarry.anchor = quarry.pos + flat_dir(quarry.pos - stand) * 4
		if land.is_land(quarry.anchor, 1.4): quarry.anchor = quarry.pos
	quarry = null
	if line_in:
		reset()
		if legend: slipped.emit()
	else:
		state = WAIT
		wait = rng.randf_range(1.2, 2.2)
		changed.emit()

func buzz(ms):
	if OS.has_feature("mobile"): Input.vibrate_handheld(ms)

# ---- Simulation ----

func tick(dt):
	now=Time.get_unix_time_from_system()
	time += dt
	clock += dt
	nibble_pulse = move_toward(nibble_pulse, 0, dt * 3.2)
	match state:
		FLY:
			if clock >= .62:
				state = WAIT
				wait = rng.randf_range(.5, 1.2) / quick * (.5 if bait == 1 else 1.0)
				clock = 0.0
				splash(spot, 6)
				for f in school:
					if f.pos.distance_to(spot) < 1.0: f.shy = 3.0
				changed.emit()
		WAIT: tick_wait(dt)
		NIBBLE: tick_nibble(dt)
		BITE:
			spot += drift * dt
			if fmod(time, .3) < dt: ripple(spot, 1.5)
			wait -= dt
			if wait <= 0: lose("It let go. Pull when the line starts to run!", false)
		FIGHT: tick_fight(dt)
		LAND:
			if clock > .75 and quarry.has("boss"):
				# Time to look at each other.
				if clock > 2.8:
					var met = [quarry.id, quarry.weight]
					drop_boss()
					reset()
					caught.emit(met[0], met[1])
			elif clock > .75:
				var f = quarry
				var id = f.id
				var weight = f.weight
				quarry = null
				f.returns=now+preload("res://water_state.gd").FISH_DELAY
				f.node.hide()
				reset()
				caught.emit(id, weight)
	tick_school(dt)

const SHORT = 4.4 # The shortest cast with the bottom rod
const SINK = .9 # Seconds until the hook is down

# The bottom rod: let it sink, hold to drag it home, and see what hangs on. One chance per cast.
func tick_bottom(dt):
	if clock < SINK:
		if fmod(time, .22) < dt: ripple(spot, .5)
		return
	if not held:
		if not told and clock > 3.0:
			told = true
			message.emit("Hold to drag the hook along the bottom.")
		return
	spot = spot.move_toward(stand, dt * (2.4 if hauling else 3.8))
	if fmod(time, .25) < dt: ripple(spot, 1.1 if hauling else .6)
	if spot.distance_to(stand) < 1.7:
		var found = hauling
		reset()
		if found: snagged.emit()
		else: message.emit(preload("res://scrap.gd").NOTHING.pick_random())
		return
	dragged += dt * 3.8
	if not hauling and dragged > 1.6 and dragged < 99:
		dragged = 99
		if rng.randf() < snag:
			hauling = true
			buzz(60)
			splash(spot, 4)
			message.emit("Something heavy. It is not swimming.")

func tick_wait(dt):
	if bottom:
		tick_bottom(dt)
		return
	if held:
		# Winding in an empty line also moves the float to a better place.
		spot = spot.move_toward(stand, dt * 4.5)
		if fmod(time, .25) < dt: ripple(spot, .6)
		if spot.distance_to(stand) < 1.7:
			reset()
			return
	if quarry:
		if quarry.pos.distance_to(spot) < .3 + quarry.node.scale.z * .55:
			state = NIBBLE
			nibbles = rng.randi_range(1, 3)
			wait = rng.randf_range(.3, .7)
			if held: lose("The moving float scared it.", false)
			else: changed.emit()
		return
	wait -= dt
	if wait > 0: return
	if boss != null and boss.pos.distance_to(spot) < 15:
		if tempts():
			quarry = boss
			return
		if not told:
			told = true
			message.emit("It looks at the " + ("bait" if bait < 3 else "rod") + ", and does not move." )
	elif bait == 3 and rise(2.0, true): return
	var best = INF
	var sense = (5.5 if bait == 0 else 8.5) + glow
	for f in school:
		if f.get("returns",0.)>0:continue
		var d = f.pos.distance_to(spot)
		if f.shy > 0 or d > sense or not land.open_water(f.pos, spot): continue
		# The minnow makes size count for more than distance.
		var score = d if bait != 2 else -f.weight
		if score < best:
			best = score
			quarry = f
	if quarry == null and clock > 5.5 / quick:
		# Nothing in sight: something rises from the deep.
		rise(12.0, false)

# The sonar calls one big fish up beside the boat. It picks the heaviest of several,
# or, once the story is over, the one that would do most for the fish book.
func call_up(tries):
	var far = null
	for f in school:
		if f.get("returns",0.)>0:continue
		if far == null or f.pos.distance_to(stand) > far.pos.distance_to(stand): far = f
	if far==null:return null
	var pick = null
	for i in tries:
		roll(far)
		var worth = gain(far) if late else far.weight
		if pick == null or worth > pick[3]: pick = [far.id, far.weight, far.kind, worth]
	far.id = pick[0]
	far.weight = pick[1]
	far.kind = pick[2]
	dress(far)
	far.returns = 0.0
	far.shy = 0.0
	if not place(far, stand, 4.0, minf(7.5, reach)): return null
	ripple(stand, 7.0)
	ripple(far.pos, 3.0)
	return far

# What a fish would add to the fish book. Up to the star counts far more than beyond it.
func gain(f):
	var had = Fish.share(f.kind, best)
	var now = f.weight / f.kind.max
	return minf(now, Fish.TROPHY) - minf(had, Fish.TROPHY) + .01 * (now - had)

# Brings the fish farthest away up near the float. Returns whether one came.
func rise(least, rare):
	var far = null
	for f in school:
		if f.get("returns",0.)==0 and (far==null or f.pos.distance_to(spot)>far.pos.distance_to(spot)):far=f
	if far==null or far.pos.distance_to(spot)<=least:return false
	if rare: roll_rare(far)
	else: roll(far)
	if not place(far, spot, 3.0, 4.5):return false
	far.shy = 0.0
	quarry = far
	return true

func tick_nibble(dt):
	wait -= dt
	if wait > 0: return
	if nibbles > 0:
		nibbles -= 1
		nibble_pulse = 1.0
		ripple(spot, .9)
		buzz(20)
		wait = rng.randf_range(.45, 1.05) / sqrt(quick)
	else:
		state = BITE
		clock = 0.0
		wait = lerpf(1.7, 1.15, power(quarry)) * window
		bait_taken.emit()
		drift = away().rotated(Vector3.UP, rng.randf_range(-.8, .8)) * 1.5
		splash(spot, 10)
		buzz(130)
		changed.emit()

func away():
	return flat_dir(spot - stand)

func tick_fight(dt):
	var p = power(quarry)
	var temper = quarry.kind.temper
	var burden = Gear.overload(kit, quarry.weight)
	var fresh = .3 + .7 * stamina
	phase -= dt
	if phase <= 0:
		running = not running
		if running:
			phase = lerpf(.35, 1.5, p) * fresh * rng.randf_range(.8, 1.2) / sqrt(temper)
			drift = away().rotated(Vector3.UP, rng.randf_range(-1.1, 1.1))
			splash(spot, 5 + int(7 * p))
			if p > .3: buzz(45)
			bumped.emit(quarry.weight)
			if state != FIGHT: return
		else:
			phase = rng.randf_range(.9, 1.9) / temper + (1 - stamina) * 1.3
	if held:
		tension += dt * (lerpf(.35, 2.05, p) * fresh if running else lerpf(.12, .5, p)) * strain * burden
	else:
		tension = move_toward(tension, .3 * p * fresh if running else 0.0, dt * 1.05)
	tension = clampf(tension, 0, 1.08)
	var move = Vector3.ZERO
	if running: move += drift * lerpf(.6, 3.9, p) * fresh * (.55 if held else 1.0)
	else: move += away().cross(Vector3.UP) * sin(time * 2.3) * .8
	if held: move -= away() * lerpf(4.4, 2.3, p) * lerpf(1, 1.15 - .85 * stamina, p) * (.35 if running else 1.0)
	var next = spot + move * dt
	if next.distance_to(stand) < reach + EXTRA_LINE and land.open_water(stand, next): spot = next
	elif held: spot -= away() * dt
	if tension > .12: stamina = maxf(0, stamina - dt * lerpf(.5, .07, p) / quarry.kind.grit)
	if fmod(time, .28 if running else .6) < dt: ripple(spot, 1.0 + p)
	over = over + dt if tension >= 1 else maxf(0, over - dt * 2)
	slack = slack + dt if tension <= .02 else 0.0
	fray += dt * (burden - 1.0) * .07
	if over > SNAP_GRACE or fray >= 1:
		buzz(200)
		splash(spot, 12)
		lose("Snap! Let go while the fish is running." if burden < 1.2 else "Snap! That one was too strong for your %s." % Gear.RODS[kit].name.to_lower(), true)
	elif slack > SLACK_LIMIT:
		lose("The line went slack and it slipped the hook.", true)
	elif spot.distance_to(stand) < (Boss.NEAR[quarry.id - 5] if quarry.has("boss") else 1.9):
		state = LAND
		clock = 0.0
		from = spot
		splash(spot, 14)
		buzz(90)
		changed.emit()

func tick_school(dt):
	for f in school + ([boss] if boss != null else []):
		if f.get("returns",0.)>0:
			if WaterState.waiting(f.returns,now,WaterState.FISH_DELAY) or not place(f,stand,6.,21.):
				f.node.hide()
				continue
			roll(f)
			f.returns=0.
		# Older saves may still have legends among the ordinary fish.
		if water==4 and f.id>=5 and not f.has("boss") and f!=quarry:roll(f)
		f.shy = maxf(0, f.shy - dt)
		# Out on the open sea he leaves them behind. They turn up again just out of sight, ahead or around him.
		if f.has("boss"):
			if f!=quarry and f.pos.distance_to(stand)>24.:place_boss()
		elif water==4 and f!=quarry and f.pos.distance_to(stand)>46.:place(f,stand,29.,42.)
		var goal = f.anchor + Vector3(cos(time * .33 + f.seed) * 2.2, 0, sin(time * .47 + f.seed) * 1.5)
		var speed = .9
		if f == quarry:
			if state == WAIT:
				goal = spot
				speed = 1.9 * quick
			elif state == NIBBLE:
				goal = spot + (f.pos - spot).normalized() * (.5 + .45 * (1 - nibble_pulse))
				speed = 2.2
			else:
				goal = spot
				speed = 9.0
		elif f.shy > 0: speed = 3.4
		var step = f.pos.move_toward(goal, dt * speed)
		if f != quarry and land.is_land(step, .9): f.anchor = f.pos.lerp(f.anchor, .5) if not land.is_land(f.pos, 1.2) else f.anchor
		else:
			var d = step - f.pos
			if d.length() > .002: f.angle = lerp_angle(f.angle, atan2(-d.x, -d.z), minf(1, dt * 6))
			f.pos = step
		f.node.position = f.pos + Vector3.UP * .035
		f.node.rotation.y = f.angle
		var busy = f == quarry and state >= BITE
		f.tail.rotation.y = sin(time * (17 if busy else 5) + f.seed) * .5
		f.node.visible = not (f == quarry and state == LAND)

# ---- Drawing ----

func ripple(pos, size):
	var oldest = rings[0]
	for r in rings:
		if r.age > oldest.age: oldest = r
	oldest.age = 0.0
	oldest.size = size
	oldest.node.position = Vector3(pos.x, .05, pos.z)

func splash(pos, count):
	ripple(pos, 1.8)
	for d in drops:
		if count <= 0: break
		if d.age < .7: continue
		count -= 1
		d.age = 0.0
		d.node.position = Vector3(pos.x, .1, pos.z)
		d.vel = Vector3(rng.randf_range(-1.7, 1.7), rng.randf_range(2.6, 5), rng.randf_range(-1.7, 1.7))

func rod_dir():
	if state == AIM: return flat_dir(aim)
	if state == IDLE: return flat_dir(Vector3(0, 0, -1).rotated(Vector3.UP, facing))
	return away()

func rod_point(t):
	var d = rod_dir()
	var bend = tension * .75 if state == FIGHT else (.35 if state == BITE else 0.0)
	var p = angler.handle(stand + Vector3.UP * deck, d) + (d * cos(lift) + Vector3.UP * sin(lift)) * 2.9 * t
	return p + (d * .9 - Vector3.UP * 1.3) * bend * t * t

func rod_tip():
	return rod_point(1.0)

func ribbon(a, b, w1, w2, color):
	var side = (b - a).cross(cam.global_basis.z).normalized()
	for v in [a - side * w1, a + side * w1, b + side * w2, a - side * w1, b + side * w2, b - side * w2]:
		strand.surface_set_color(color)
		strand.surface_add_vertex(v)

func draw(dt):
	draw_boss(dt)
	angler.pose(stand + Vector3.UP * deck, rod_dir(), tension if state == FIGHT else 0.)
	lift = lerpf(lift, {AIM: 2.2, FLY: .55, WAIT: .75, NIBBLE: .75, BITE: .7, FIGHT: 1.15, LAND: 1.5}.get(state, 1.1), minf(1, dt * 11))
	var active = state >= FLY
	var giant = quarry != null and quarry.has("boss") and state >= FIGHT
	float_node.visible = active and state != LAND and not bottom and not giant
	var end = spot
	if state == FLY:
		var t = clampf(clock / .62, 0, 1)
		end = from.lerp(spot, t) + Vector3.UP * sin(t * PI) * 3.0
		float_node.rotation.x = t * 9
	elif state == LAND:
		var t = clampf(clock / .75, 0, 1)
		end = from.lerp(stand + Vector3.UP * .8, t) + Vector3.UP * sin(t * PI) * 2.6
	else:
		var bob = .05 * sin(time * 2.6)
		if state == NIBBLE: bob -= nibble_pulse * .33
		if bottom: bob = -.55 # The line goes straight down into the water
		if state == BITE: bob = -.52 + .1 * sin(time * 25)
		if state == FIGHT: bob = -.4 + .1 * sin(time * 14)
		end += Vector3.UP * bob
		float_node.rotation = Vector3(sin(time * 2) * .12 + nibble_pulse * .5, 0, .5 if state >= BITE else 0.0)
	if giant:
		end = boss.pos - away() * 2.2 + Vector3.UP * (1.6 * boss.model.up - .4)
		if boss.id == 5: end = boss.model.to_global(Vector3(0, .1, -6.3))
	float_node.position = end
	alert.visible = state == BITE
	alert.position = spot + Vector3.UP * (2.0 + .25 * absf(sin(time * 9)))
	strand.clear_surfaces()
	strand.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6: ribbon(rod_point(i / 6.0), rod_point((i + 1) / 6.0), .085 - i * .01, .075 - i * .01, (Color("2f3b40") if i < 2 else Color("6f858c")) if bottom else (Color("5b3420") if i < 2 else Color("b9793d")))
	if active:
		var tip = rod_tip()
		var tight = 1.0 if state in [BITE, FIGHT, LAND] or (hauling and held) else 0.0
		var sag = lerpf(1.1, 0, tight) if state != FLY else .3
		var tone = Color("fffdf2").lerp(Color("ff3a20"), clampf((tension - .5) * 2, 0, 1) if state == FIGHT else 0.0)
		var hum = (.05 + tension * .07) if state in [BITE, FIGHT] else 0.0
		var side = away().cross(Vector3.UP)
		var last = tip
		var stop = end + Vector3.UP * (.5 if state != LAND else 0.0)
		for i in range(1, 15):
			var t = i / 14.0
			var p = tip.lerp(stop, t) - Vector3.UP * sag * sin(t * PI) + side * sin(t * PI * 5 + time * 46) * hum * sin(t * PI)
			ribbon(last, p, .035, .035, tone)
			last = p
		if state == LAND and not Fish.is_legend(quarry.weight):
			var big = quarry.node.scale.z
			var wide = .19 * quarry.node.scale.x
			var nose = Vector3(sin(clock * 11), .45, cos(clock * 11)).normalized() * .5 * big
			var back = quarry.kind.back
			var flank = quarry.kind.side
			ribbon(end - nose, end, .03, wide, back.lerp(flank, .5))
			ribbon(end, end + nose, wide, .02, flank)
			ribbon(end - nose * 1.45, end - nose * .9, wide, .03, back)
	strand.surface_end()
	draw_aim()
	for r in rings:
		r.age += dt
		r.node.visible = r.age < .9
		if r.node.visible:
			var k = .25 + r.age * r.size * 1.3
			r.node.scale = Vector3(k, .2, k)
			r.node.material_override.albedo_color.a = .8 * (1 - r.age / .9)
	for d in drops:
		d.age += dt
		d.node.visible = d.age < .7
		d.vel.y -= 12 * dt
		d.node.position += d.vel * dt

func draw_aim():
	var on = state == AIM
	target_ring.visible = on
	reach_ring.visible = on
	for d in dots: d.visible = on
	if not on: return
	var tone = Color("fff6b8") if aim_ok else Color("ff5236")
	var goal = stand + aim
	target_ring.position = goal + Vector3.UP * .07
	var k = .85 + .1 * sin(time * 6)
	target_ring.scale = Vector3(k, .3, k)
	target_ring.material_override.albedo_color = tone
	reach_ring.position = stand + Vector3.UP * .05
	reach_ring.scale = Vector3(reach, .3, reach)
	reach_ring.material_override.albedo_color.a = .45
	var tip = stand + Vector3.UP * 1.6
	for i in dots.size():
		var t = (i + 1.0) / (dots.size() + 1)
		dots[i].position = tip.lerp(goal, t) + Vector3.UP * sin(t * PI) * 2.2
		dots[i].material_override.albedo_color = tone
