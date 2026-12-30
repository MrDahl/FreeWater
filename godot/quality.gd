extends RefCounted
# How much work the phone does for each picture. Belongs to the phone, not to the story,
# so it lives in its own file and survives a new game.
const FILE="user://screen.cfg"
const NAMES=["Low","Medium","High"]
# scale: 3D is drawn smaller and enlarged. Text and buttons are always sharp.
const LEVELS=[
	{"scale":.7,"msaa":Viewport.MSAA_DISABLED,"plants":.45,"detail":false,"weather":.4},
	{"scale":.85,"msaa":Viewport.MSAA_2X,"plants":.85,"detail":true,"weather":.7},
	{"scale":1.,"msaa":Viewport.MSAA_2X,"plants":1.,"detail":true,"weather":1.}]
static var level=2
static var meter=false # Shows pictures per second

static func now():
	return LEVELS[level]

static func load_choice():
	var f=ConfigFile.new()
	if f.load(FILE)!=OK:return
	level=clampi(int(f.get_value("screen","quality",2)),0,2)
	meter=bool(f.get_value("screen","meter",false))

static func save_choice():
	var f=ConfigFile.new()
	f.set_value("screen","quality",level)
	f.set_value("screen","meter",meter)
	f.save(FILE)

static func apply(view):
	view.scaling_3d_scale=now().scale
	view.msaa_3d=now().msaa

# One small picture of random greys. Reading it is far cheaper for the phone than
# working out the same randomness again for every point of water in every picture.
static var speckle
static func grain():
	if speckle==null:
		var dice=RandomNumberGenerator.new()
		dice.seed=12
		var list=PackedInt32Array()
		list.resize(16384)
		for i in list.size():list[i]=dice.randi()
		speckle=ImageTexture.create_from_image(Image.create_from_data(256,256,false,Image.FORMAT_R8,list.to_byte_array()))
	return speckle
