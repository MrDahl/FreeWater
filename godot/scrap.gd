extends RefCounted
# Things people threw away. They come up when an empty line is wound in along the bottom.
# What they can become is listed under SCRAP in progress.gd.
const ITEMS=[
	{"name":"Old boot","note":"Left foot. It is always the left foot."},
	{"name":"Tin can","note":"Best before 1974."},
	{"name":"Glass bottle","note":"There was a message inside. It said: Buy milk."},
	{"name":"Tangled net","note":"Forty metres of net and one very long knot."},
	{"name":"Car tyre","note":"No sign of the car."},
	{"name":"Copper wire","note":"Somebody's telephone once ran through this."},
	{"name":"Circuit board","note":"He promised never to touch one again. This one has a snail in it."},
	{"name":"Cracked monitor","note":"It is following him."},
	{"name":"Car battery","note":"Still has a little temper left."},
	{"name":"Loudspeaker","note":"Full of sand and somebody's favourite song."},
]
# How common each thing is in each water, in the order above.
const FINDS=[
	[5,5,4,3,1,0,0,0,0,0],
	[4,5,4,2,2,4,2,0,1,1],
	[2,3,3,3,2,3,3,2,3,1],
	[3,2,2,3,5,3,4,3,3,3],
	[2,2,3,6,4,2,2,2,2,3],
]
const CHANCE=.52 # That a line wound in along the bottom finds something
const FROM_CHAPTER=2 # Before this there is enough to learn

static func empty():
	var list=[]
	list.resize(ITEMS.size())
	list.fill(0)
	return list

# Bias successful finds toward useful local parts without changing snag frequency.
static func find(data,area,dice,wanted):
	var odds=PackedFloat32Array()
	var useful=PackedFloat32Array()
	var available=false
	for i in ITEMS.size():
		var weight=FINDS[area][i]
		odds.append(weight)
		useful.append(weight if wanted.has(i) else 0)
		if weight>0 and wanted.has(i):available=true
	if available and dice.randf()<.82:return dice.rand_weighted(useful)
	return dice.rand_weighted(odds)
