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
const CHANCE=.45 # That a line wound in along the bottom finds something
const FROM_CHAPTER=2 # Before this there is enough to learn

static func empty():
	var list=[]
	list.resize(ITEMS.size())
	list.fill(0)
	return list

# Things you still need turn up twice as often.
static func find(data,area,dice,wanted):
	var odds=PackedFloat32Array()
	for i in ITEMS.size():odds.append(FINDS[area][i]*(2. if wanted.has(i) else 1.))
	return dice.rand_weighted(odds)
