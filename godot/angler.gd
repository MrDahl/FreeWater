extends Node3D
# Local +Z faces the cast. The origin is at deck height, or at the seat.
const COAT = "e9ad37"
const SHADE = "b97928"
const BOOT = "384735"
const SKIN = "e7aa78"
var seated := false
var bare := false # Without his hat, which only happens in the story
var legs := []
var shins := []
var arms := []
var grip := Node3D.new()
var torso := Node3D.new()

func setup(parts):
	var previous = parts.root
	add_child(torso)
	add_child(grip)
	for side in [-1, 1]:
		var leg = Node3D.new()
		add_child(leg)
		legs.append(leg)
		parts.root = leg
		parts.part(Vector3(0,-.17,0),Vector3(.23,.39,.24),"565838","post")
		var shin = Node3D.new()
		leg.add_child(shin)
		shins.append(shin)
		shin.position.y = -.32
		parts.root = shin
		parts.part(Vector3(0,-.14,0),Vector3(.23,.32,.24),BOOT,"post")
		parts.part(Vector3(0,-.04,0),Vector3(.24,.06,.25),"94a061","post")
		parts.part(Vector3(0,-.29,.061),Vector3(.24,.16,.37),BOOT,"post")
		parts.root = self
		arms.append(parts.part(Vector3.ZERO,Vector3.ONE,COAT,"post"))
		parts.root = grip
		parts.part(Vector3(side*.081,side*.075,0),Vector3(.17,.18,.19),SKIN,"post")
	parts.part(Vector3(0,-.09,.09),Vector3(.19,.095,.19),"3b4943","post",Vector3(0,0,PI/2))
	parts.root = torso
	parts.part(Vector3(0,.23,0),Vector3(.66,.65,.49),COAT,"sand")
	parts.part(Vector3(0,-.075,0),Vector3(.66,.064,.49),SHADE,"post")
	parts.part(Vector3(0,.25,.238),Vector3(.036,.58,.035),"855526")
	parts.part(Vector3(0,.53,-.075),Vector3(.69,.22,.59),SHADE,"post")
	parts.part(Vector3(0,.60,0),Vector3(.57,.14,.5),"68734a","post")
	parts.part(Vector3(0,.84,0),Vector3(.53,.46,.49),SKIN,"post")
	parts.part(Vector3(0,.73,-.03),Vector3(.55,.28,.51),"a9aaa4","post")
	parts.part(Vector3(0,.715,.19),Vector3(.38,.21,.23),"c9cac4","hull")
	parts.part(Vector3(0,.824,.248),Vector3(.115,.118,.10),SKIN,"rock")
	for side in [-1,1]:
		parts.part(Vector3(.105*side,.902,.223),Vector3(.041,.062,.032),"382923","post")
		parts.part(Vector3(.18*side,.14,.193),Vector3(.163,.14,.047),SHADE)
	if bare:
		parts.part(Vector3(0,1.08,-.02),Vector3(.5,.12,.47),"c9cac4","sand")
		parts.part(Vector3(0,.95,-.1),Vector3(.57,.3,.42),"c9cac4","post")
	else:
		parts.part(Vector3(0,1.065,0),Vector3(.96,.105,.92),"c79844","rock")
		parts.part(Vector3(0,1.178,0),Vector3(.626,.222,.59),"dcb15d","sand")
		parts.part(Vector3(0,1.114,0),Vector3(.635,.076,.61),"64603b","post")
	parts.root = previous
	# One mesh for each limb that moves on its own.
	for limb in [torso,grip]+legs+shins:preload("res://weld.gd").join(limb)
	set_seated(false)

func set_seated(value):
	seated = value
	torso.position.y = .14 if seated else .69
	for i in 2:
		var leg = legs[i]
		leg.position = Vector3((i*2-1)*.142,torso.position.y,0)
		leg.rotation.x = -PI/2 if seated else 0.
		shins[i].rotation.x = -leg.rotation.x

# On something lower than a pier, the knees come down until the boots reach the ground.
func sit_low():
	for i in 2:
		legs[i].rotation.x=-PI/3
		shins[i].rotation.x=PI/3

func handle(origin, direction):
	return origin + Vector3.UP * (torso.position.y + .32) + direction * .48

func pose(origin, direction, pull):
	position = origin
	rotation.y = atan2(direction.x,direction.z)
	torso.rotation.x = .055 - .23 * pull
	grip.position = Vector3(0,torso.position.y+.32,.48)
	for i in 2:
		var side = i*2-1
		var shoulder = torso.transform * Vector3(.255*side,.442,0)
		var hand = grip.position + Vector3(.081*side,.075*side,0)
		var span = hand - shoulder
		arms[i].transform = Transform3D(Basis(Quaternion(Vector3.UP,span.normalized())).scaled_local(Vector3(.208,span.length(),.208)),(hand+shoulder)*.5)
