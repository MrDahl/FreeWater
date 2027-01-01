extends RefCounted
# Every water and the fish that live in it, from common to rare.
const PLACES = ["Forest Lake", "Alder Brook", "Mountain Lake", "Mist Marsh", "Open Sea"]
# Relative odds for the eight species in each place.
const CHANCE = [24.0, 20.0, 16.0, 13.0, 10.0, 8.0, 6.0, 3.0]
# name, lightest and heaviest in kg, pull (strength for its weight),
# temper (how often it bolts), body width, back colour, side colour
const SPECIES = [
	["Roach", .1, .9, .9, 1.0, 1.0, "5d6f6a", "c9cdbb"],
	["Perch", .15, 1.8, 1.05, 1.1, 1.1, "56683b", "c9b45f"],
	["Rudd", .1, 1.2, .9, 1.0, 1.15, "7a6a35", "d9a441"],
	["Bream", .5, 4.0, .8, .7, 1.45, "6a5a3c", "b5975c"],
	["Tench", .6, 4.0, 1.0, .75, 1.25, "3f4a2c", "85823f"],
	["Zander", .8, 8.0, .95, .9, .85, "566151", "b9b88f"],
	["Pike", 1.5, 12.0, 1.1, 1.25, .75, "4b5c33", "a3a865"],
	["Wels catfish", 6.0, 40.0, 1.0, .6, .95, "38393a", "77705f"],

	["Gudgeon", .03, .15, .9, 1.0, .85, "6d6247", "b7a57b"],
	["Dace", .08, .5, 1.0, 1.2, .85, "66756f", "ccd2c4"],
	["Brown trout", .2, 3.5, 1.15, 1.4, 1.0, "6b5530", "c39a4c"],
	["Grayling", .2, 1.6, 1.1, 1.2, 1.0, "5b6675", "a9a7b5"],
	["Chub", .4, 3.5, 1.0, .9, 1.05, "5e6048", "b9ad79"],
	["Eel", .3, 3.0, 1.2, .8, .45, "3b3a2c", "8b8453"],
	["Barbel", .8, 6.0, 1.2, .9, .9, "6b5c39", "b99a59"],
	["Atlantic salmon", 2.5, 18.0, 1.15, 1.4, .95, "4d5d6b", "b9c0c4"],

	["Vendace", .04, .3, .9, 1.1, .85, "57707c", "cfd8d6"],
	["Whitefish", .3, 3.0, .95, 1.0, .95, "5f6f70", "c5cbc0"],
	["Brook trout", .2, 2.5, 1.1, 1.3, 1.0, "4c5a3a", "c57a4a"],
	["Rainbow trout", .4, 6.0, 1.15, 1.5, 1.0, "5b6b55", "c98a86"],
	["Burbot", .4, 5.0, .85, .6, .8, "544a35", "9a855a"],
	["Arctic char", .4, 5.0, 1.15, 1.3, .95, "4a5b5c", "cf6f45"],
	["Lake trout", 1.5, 14.0, 1.05, 1.0, .95, "56605a", "a7a88f"],
	["Ferox trout", 4.0, 20.0, 1.2, 1.2, 1.05, "57452c", "a67d42"],

	["Weatherfish", .03, .15, .8, 1.1, .45, "5d4c2f", "b8924f"],
	["White bream", .1, .8, .85, .8, 1.4, "6a7470", "c9ccbd"],
	["Crucian carp", .2, 2.0, .95, .8, 1.5, "6f5a2b", "c79c43"],
	["Ide", .4, 3.5, 1.0, 1.0, 1.1, "5c6054", "c4a767"],
	["Asp", .8, 7.0, 1.15, 1.5, .85, "56686b", "c2cbc4"],
	["Common carp", 1.5, 18.0, 1.1, .8, 1.35, "67522c", "b58a42"],
	["Grass carp", 2.0, 22.0, 1.1, 1.1, 1.0, "5a5f3e", "a9a56f"],
	["Sturgeon", 8.0, 45.0, 1.05, .7, .8, "4b4a45", "9b9483"],

	["Mackerel", .2, 2.0, 1.2, 1.6, .85, "2f5a5c", "b9ccc6"],
	["Garfish", .2, 1.4, 1.0, 1.5, .45, "3f6f62", "c3d3c4"],
	["Cod", 1.0, 25.0, .95, .7, 1.15, "6b6a45", "b7ab7c"],
	["Blue shark", 20.0, 180.0, 1.0, 1.1, .85, "2f4f73", "9fb4c4"],
	["Bluefin tuna", 40.0, 300.0, 1.2, 1.4, 1.1, "26364f", "aab6bd"],
	["Moby Dick", 41000.0, 41000.0, 1.0, .6, 1.25, "cfd3cf", "f0efe6"],
	["Kraken", 90000.0, 90000.0, 1.0, 1.0, 1.6, "6d2f33", "b5584a"],
	["Cthulhu", 999000.0, 999000.0, 1.0, .8, 1.7, "2f4a3f", "6f9a78"],
]
# When each fish bites best: 0 dawn, 1 day, 2 dusk, 3 night. The legends keep no hours.
const WHEN = [
	0, 1, 1, 3, 2, 2, 0, 3,
	1, 1, 2, 1, 0, 3, 2, 0,
	2, 3, 0, 1, 3, 1, 0, 2,
	3, 1, 1, 2, 0, 2, 1, 3,
	0, 1, 2, 3, 0, -1, -1, -1,
]
# The weather each likes best, as in weather.gd: 0 clear, 1 clouds, 2 rain, 3 storm, 4 fog.
const LIKES = [
	1, 0, 0, 2, 4, 1, 3, 3,
	0, 0, 2, 1, 1, 3, 4, 2,
	4, 1, 2, 0, 3, 0, 4, 3,
	3, 0, 0, 2, 1, 2, 1, 4,
	0, 1, 4, 3, 2, -1, -1, -1,
]
# The legends of the sea tire far more slowly than any fish.
const GRIT = {"Moby Dick": 3.0, "Kraken": 4.0, "Cthulhu": 5.0}

static func when(area, id):
	return WHEN[area * 8 + id]

static func likes(area, id):
	return LIKES[area * 8 + id]

static func info(area, id):
	var s = SPECIES[area * 8 + id]
	return {"name": s[0], "min": s[1], "max": s[2], "pull": s[3], "temper": s[4], "width": s[5], "back": Color(s[6]), "side": Color(s[7]), "grit": GRIT.get(s[0], 1.0)}

# A catch this close to the heaviest there is earns a star in the fish book.
const TROPHY = .9

# Most fish are on the small side. A real giant is rare.
# When the story is over the big ones come out, and every size is as likely.
static func weigh(kind, luck, late = false):
	return lerpf(kind.min, kind.max, luck if late else pow(luck, 1.8))

# How close the best catch of a kind is to the heaviest there is, from 0 to 1.
static func share(kind, best):
	return clampf(best.get(kind.name, 0.0) / kind.max, 0, 1)

static func is_trophy(kind, best):
	return share(kind, best) >= TROPHY

# The legends are met once and never weighed again, so they do not count.
static func trophies_in(area, best):
	var n = 0
	for id in heavy(area): n += int(is_trophy(info(area, id), best))
	return n

static func trophies(best):
	var n = 0
	for area in 5: n += trophies_in(area, best)
	return n

# How many kinds in a water can earn a star.
static func heavy(area):
	return 5 if area == 4 else 8

const ALL_TROPHIES = 37

# From .05 for a minnow to 1 for a giant.
static func strength(weight, pull = 1.0):
	return clampf(sqrt(weight / 30.0) * pull, .05, 1.0)

# Length of the shadow, so size can be judged before casting.
static func length(weight):
	if weight > 45: return lerpf(2.9, 8.5, clampf(log(weight / 45.0) / 8.0, 0, 1))
	return lerpf(.55, 2.9, clampf(pow(weight / 30.0, .42), 0, 1))

static func grams(weight):
	if weight >= 1000: return "%d tonnes" % roundi(weight / 1000)
	return "%d g" % roundi(weight * 1000) if weight < 1 else "%.2f kg" % weight

static func is_legend(weight):
	return weight >= 1000

static func rarity(id, area = 0):
	if area == 4 and id >= 5: return "Legend of the sea"
	return ["Common", "Common", "Common", "Uncommon", "Uncommon", "Rare", "Rare", "Giant of the water"][id]

static func known_in(area, journal):
	var n = 0
	for id in 8: n += int(journal.has(info(area, id).name))
	return n

static func known(journal):
	var n = 0
	for s in SPECIES: n += int(journal.has(s[0]))
	return n

# Catches from before the lake had freshwater fish are kept in the journal.
static func older(journal):
	var names = SPECIES.map(func(s): return s[0])
	var n = 0
	for title in journal:
		if not names.has(title): n += journal[title]
	return n
