extends RefCounted
# Everything Finn sells. Change prices and strengths here.
# A rod is bought once and kept. It never breaks, but it wears, and Finn mends it for free.
const RODS = [
	{"name": "Hazel rod", "price": 0, "limit": 5.0, "strain": 1.0, "reach": 10.0, "window": 1.0, "lines": ["Found behind the door", "Fish up to 5 kg"], "wood": "a9713f", "ring": "7a4a26"},
	{"name": "Cedar rod", "price": 1550, "limit": 14.0, "strain": .86, "reach": 11.0, "window": 1.1, "lines": ["Fish up to 14 kg", "Casts 11 m"], "wood": "9d4f33", "ring": "e0b45c"},
	{"name": "Carbon rod", "price": 5200, "limit": 30.0, "strain": .74, "reach": 12.5, "window": 1.2, "lines": ["Fish up to 30 kg", "Casts 12.5 m"], "wood": "3f4a4d", "ring": "7fb2ad"},
	{"name": "Moonlight rod", "price": 11700, "limit": 60.0, "strain": .64, "reach": 14.0, "window": 1.35, "lines": ["Fish up to 60 kg", "Casts 14 m"], "wood": "6f83a3", "ring": "f3ecd0"},
	{"name": "Leviathan rod", "price": 26000, "limit": 1e12, "strain": .6, "reach": 15.0, "window": 1.5, "lines": ["For what lives below", "Casts 15 m"], "wood": "5b2f3f", "ring": "c9a45a"},
]
# Bait is used up when a fish bites, never by casting or winding in.
const BAITS = [
	{"name": "Bread", "price": 0, "pack": 0, "lines": ["Always in your pocket,", "always free."], "tint": "d9b27a"},
	{"name": "Worms", "price": 150, "pack": 5, "lines": ["Fish notice it sooner", "and from farther away."], "tint": "b8604f"},
	{"name": "Silver minnow", "price": 400, "pack": 5, "lines": ["The biggest fish", "nearby comes first."], "tint": "9fb6bd"},
	{"name": "Giant's feast", "price": 1200, "pack": 3, "lines": ["Calls a rare fish", "up from the deep."], "tint": "c98a2e"},
]
const WEAR = .025 # Per fish, a little more for strong ones
const WORN = .7 # When Finn suggests a visit

# A fully worn rod strains the line a fifth more.
static func strain(rod, wear):
	return RODS[rod].strain * (1.0 + .2 * clampf(wear, 0, 1))

# A fish too heavy for the rod strains the line much more. A little over can still be won.
static func overload(rod, weight):
	return clampf(pow(weight / RODS[rod].limit, 1.6), 1.0, 5.0)

static func coins(n):
	var t = str(int(n))
	var out = ""
	while t.length() > 3:
		out = "," + t.right(3) + out
		t = t.left(-3)
	return t + out
