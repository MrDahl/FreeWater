extends RefCounted
# Draws every species in 2D from a short description: one body shape per fish,
# faceted like the rest of the world. No image files, so it is sharp at any size.
# Fish face left. Measures are shares of the length of the fish.
#
# deep: half height at the thickest point, peak: where that point is (0 snout, 1 tail)
# neck: thickness at the tail, blunt: low is a round snout, high a pointed one
# top, low: how much of the depth goes above and below the middle
# tail: fork, deep, square, round, shark or none
# dorsal, anal: [from, to, height, soft|spiky|sail|low]
# skin: list of patterns, drawn in order
const SHAPES = [
	{"deep": .15, "peak": .42, "tail": "fork", "dorsal": [[.42, .58, .13, "soft"]], "anal": [.66, .8, .07, "soft"], "fins": "c5532f", "eye": "c9402a", "skin": [["scales", .13]]},
	{"deep": .155, "peak": .38, "top": 1.12, "low": .88, "tail": "fork", "dorsal": [[.32, .56, .15, "spiky"], [.6, .76, .09, "soft"]], "anal": [.68, .8, .08, "soft"], "fins": "cf4f28", "back_fins": "6d6f4a", "skin": [["bars", 6, .8, .5]]},
	{"deep": .175, "peak": .42, "tail": "fork", "dorsal": [[.5, .65, .13, "soft"]], "anal": [.68, .82, .08, "soft"], "fins": "c93a22", "eye": "e0a030", "skin": [["scales", .16]]},
	{"deep": .225, "peak": .38, "top": 1.1, "low": .9, "neck": .24, "tail": "deep", "dorsal": [[.44, .57, .16, "soft"]], "anal": [.6, .88, .09, "soft"], "fins": "54503f", "skin": [["scales", .13]]},
	{"deep": .165, "peak": .42, "neck": .55, "tail": "square", "dorsal": [[.42, .58, .12, "round"]], "anal": [.68, .8, .08, "round"], "fins": "3f452b", "eye": "d8452a", "barbels": 1, "skin": [["scales", .09]]},
	{"deep": .108, "peak": .36, "blunt": .85, "tail": "fork", "dorsal": [[.3, .52, .11, "spiky"], [.57, .78, .1, "soft"]], "anal": [.64, .76, .07, "soft"], "fins": "8d8a66", "eye": "e3e2c4", "skin": [["bars", 8, .55, .3]]},
	{"deep": .088, "peak": .5, "blunt": .75, "neck": .45, "bill": .13, "tail": "fork", "dorsal": [[.76, .9, .1, "soft"]], "anal": [.78, .9, .09, "soft"], "fins": "8f6234", "skin": [["dashes", 42]]},
	{"deep": .125, "peak": .16, "blunt": .42, "neck": .3, "top": .8, "low": 1.1, "tail": "round", "dorsal": [[.3, .35, .06, "soft"]], "anal": [.46, .97, .055, "low"], "fins": "47433c", "eye": "c9b36a", "barbels": 3, "whisker": .2, "skin": [["marble", 40]]},

	{"deep": .1, "peak": .32, "top": 1.1, "low": .8, "tail": "fork", "dorsal": [[.38, .5, .12, "soft"]], "anal": [.64, .73, .06, "soft"], "fins": "a89a70", "barbels": 1, "skin": [["blotches", 8]]},
	{"deep": .105, "peak": .42, "tail": "deep", "dorsal": [[.46, .58, .11, "soft"]], "anal": [.67, .79, .07, "soft"], "fins": "a9a588", "eye": "d9c667", "skin": [["scales", .09]]},
	{"deep": .125, "peak": .42, "neck": .5, "tail": "square", "dorsal": [[.42, .56, .11, "soft"]], "anal": [.7, .79, .08, "soft"], "adipose": "b8512c", "fins": "a8793a", "skin": [["spots", 26, "33281a", .013, -.9, .35], ["spots", 9, "b83c22", .012, -.3, .4]]},
	{"deep": .115, "peak": .4, "blunt": .8, "tail": "fork", "dorsal": [[.27, .55, .2, "sail"]], "anal": [.7, .79, .07, "soft"], "adipose": "6a7280", "fins": "85626f", "back_fins": "77526b", "skin": [["scales", .1], ["spots", 9, "33363c", .009, -.6, .3, .35]]},
	{"deep": .125, "peak": .38, "blunt": .5, "neck": .48, "tail": "fork", "dorsal": [[.46, .58, .11, "round"]], "anal": [.67, .78, .08, "round"], "fins": "a55c3a", "skin": [["scales", .2]]},
	{"deep": .045, "peak": .25, "neck": .1, "bend": .06, "tail": "none", "dorsal": [[.32, 1.0, .035, "low"]], "anal": [.45, 1.0, .03, "low"], "fins": "4a4633", "no_pelvic": true, "skin": []},
	{"deep": .108, "peak": .34, "top": 1.15, "low": .72, "tail": "fork", "dorsal": [[.4, .52, .14, "soft"]], "anal": [.7, .78, .09, "soft"], "fins": "a7683f", "barbels": 2, "skin": [["scales", .1]]},
	{"deep": .118, "peak": .42, "neck": .4, "tail": "fork", "dorsal": [[.43, .55, .11, "soft"]], "anal": [.7, .79, .07, "soft"], "adipose": "5c6b74", "fins": "6b7880", "skin": [["spots", 15, "2a3238", .011, -.95, -.2]]},

	{"deep": .088, "peak": .42, "blunt": .85, "tail": "deep", "dorsal": [[.43, .53, .1, "soft"]], "anal": [.7, .79, .06, "soft"], "adipose": "7d9099", "fins": "a7b3b0", "skin": [["sheen", "7fa0ae"]]},
	{"deep": .125, "peak": .4, "blunt": .72, "neck": .34, "tail": "deep", "dorsal": [[.43, .54, .12, "soft"]], "anal": [.7, .79, .07, "soft"], "adipose": "66716c", "fins": "717a75", "skin": [["scales", .1]]},
	{"deep": .13, "peak": .4, "neck": .5, "tail": "square", "dorsal": [[.42, .55, .11, "soft"]], "anal": [.69, .79, .08, "soft"], "adipose": "6a6b3d", "fins": "c65b2c", "back_fins": "6d6a3a", "edge": "f4ead2", "belly": "d8793f", "skin": [["worms", 26, "a9ad63"], ["spots", 12, "e8c75c", .011, -.2, .5], ["spots", 6, "b8322a", .008, -.1, .4]]},
	{"deep": .13, "peak": .42, "neck": .46, "tail": "fork", "dorsal": [[.42, .55, .12, "soft"]], "anal": [.69, .79, .08, "soft"], "adipose": "5c6b50", "fins": "9c7a68", "skin": [["sheen", "d9656b"], ["spots", 44, "2b332b", .008, -.95, .15]]},
	{"deep": .095, "peak": .22, "blunt": .5, "neck": .3, "tail": "round", "dorsal": [[.32, .4, .07, "round"], [.43, .97, .065, "low"]], "anal": [.5, .97, .055, "low"], "fins": "5c4f38", "barbels": 1, "skin": [["marble", 46]]},
	{"deep": .118, "peak": .4, "neck": .38, "tail": "fork", "dorsal": [[.43, .55, .1, "soft"]], "anal": [.69, .79, .08, "soft"], "adipose": "566a66", "fins": "cc4c26", "back_fins": "4c5d5b", "edge": "f6efdc", "belly": "e0662f", "skin": [["spots", 24, "f0c9a0", .009, -.6, .4]]},
	{"deep": .122, "peak": .4, "neck": .36, "tail": "deep", "dorsal": [[.43, .55, .1, "soft"]], "anal": [.69, .79, .08, "soft"], "adipose": "6a7267", "fins": "8b8262", "edge": "ede6cf", "skin": [["spots", 52, "d5d2b4", .009, -.95, .5]]},
	{"deep": .142, "peak": .38, "neck": .5, "blunt": .75, "hook": true, "tail": "square", "dorsal": [[.42, .55, .11, "soft"]], "anal": [.69, .79, .09, "soft"], "adipose": "7a5a34", "fins": "6e5030", "skin": [["spots", 40, "2c2116", .015, -.95, .35]]},

	{"deep": .055, "peak": .3, "neck": .5, "bend": .035, "tail": "round", "dorsal": [[.55, .66, .06, "round"]], "anal": [.7, .78, .05, "round"], "fins": "8a6a3a", "barbels": 4, "skin": [["bands", "4a3820"]]},
	{"deep": .2, "peak": .38, "top": 1.05, "neck": .26, "tail": "fork", "dorsal": [[.44, .58, .15, "soft"]], "anal": [.62, .85, .08, "soft"], "fins": "c07a5a", "back_fins": "8a8f8a", "eye": "e6e3cf", "skin": [["scales", .14]]},
	{"deep": .225, "peak": .4, "top": 1.12, "low": .88, "neck": .36, "tail": "square", "dorsal": [[.34, .72, .13, "round"]], "anal": [.7, .82, .08, "round"], "fins": "a8702f", "skin": [["scales", .2]]},
	{"deep": .138, "peak": .42, "tail": "fork", "dorsal": [[.46, .58, .12, "soft"]], "anal": [.67, .8, .08, "soft"], "fins": "bd4f30", "back_fins": "76705a", "eye": "e2b23a", "skin": [["scales", .11]]},
	{"deep": .112, "peak": .42, "blunt": .85, "hook": true, "tail": "deep", "dorsal": [[.5, .61, .13, "soft"]], "anal": [.68, .82, .09, "soft"], "fins": "9c6b52", "back_fins": "66757a", "skin": [["scales", .08], ["sheen", "9db4b8"]]},
	{"deep": .185, "peak": .38, "top": 1.15, "low": .85, "neck": .42, "tail": "fork", "dorsal": [[.36, .74, .13, "carp"]], "anal": [.7, .78, .09, "soft"], "fins": "8d5c2c", "barbels": 2, "skin": [["scales", .24]]},
	{"deep": .13, "peak": .38, "blunt": .5, "neck": .5, "tail": "fork", "dorsal": [[.42, .52, .13, "soft"]], "anal": [.74, .82, .08, "soft"], "fins": "6f6a4c", "skin": [["scales", .22]]},
	{"deep": .088, "peak": .32, "top": 1.15, "low": .7, "blunt": 1.15, "neck": .28, "bill": .05, "tail": "shark", "dorsal": [[.76, .86, .09, "soft"]], "anal": [.8, .87, .06, "soft"], "fins": "6b675d", "barbels": 4, "skin": [["scutes", "d8d2bd"]]},

	{"deep": .108, "peak": .4, "blunt": .8, "neck": .22, "tail": "deep", "dorsal": [[.34, .46, .1, "spiky"], [.6, .7, .06, "soft"]], "anal": [.62, .72, .06, "soft"], "fins": "5f7d78", "skin": [["bars", 13, -.15, .45]]},
	{"deep": .046, "peak": .5, "neck": .4, "blunt": .8, "bill": .34, "tail": "fork", "dorsal": [[.74, .9, .06, "soft"]], "anal": [.72, .9, .06, "soft"], "fins": "7f9c86", "skin": [["sheen", "a8c9bd"]]},
	{"deep": .135, "peak": .32, "blunt": .5, "neck": .26, "tail": "square", "dorsal": [[.29, .42, .12, "round"], [.46, .64, .1, "soft"], [.68, .84, .08, "soft"]], "anal": [.52, .68, .08, "soft"], "fins": "7b7448", "barbels": 1, "skin": [["spots", 46, "57522f", .009, -.9, .1]]},
	{"deep": .098, "peak": .36, "blunt": .95, "neck": .26, "bill": .04, "tail": "shark", "dorsal": [[.4, .54, .15, "soft"], [.8, .86, .04, "soft"]], "anal": [.8, .86, .04, "soft"], "fins": "3a5e85", "eye": "20262b", "belly": "e6e9e6", "skin": []},
	{"deep": .15, "peak": .4, "blunt": .8, "neck": .12, "tail": "moon", "dorsal": [[.34, .47, .09, "spiky"], [.52, .6, .15, "soft"]], "anal": [.6, .68, .14, "soft"], "fins": "c9a23f", "back_fins": "3a4a5c", "skin": [["sheen", "8fa3b3"], ["finlets", "e0b53c"]]},
	{"monster": "whale"}, {"monster": "kraken"}, {"monster": "cthulhu"},
]
const TAIL_AT = .82 # Where the body ends and the tail fin begins

var c: CanvasItem
var s: Dictionary
var middle: Vector2
var unit: float
var shade # A Color for the unknown silhouette, otherwise null
var dice = RandomNumberGenerator.new()

# Draws species id of a place inside rect. unknown shows only its outline.
static func paint(canvas, area, id, rect, unknown = null):
	var art = new()
	art.c = canvas
	art.s = SHAPES[area * 8 + id]
	art.shade = unknown
	if art.s.has("monster"):
		preload("res://monster_art.gd").paint(canvas, art.s.monster, rect, unknown)
		return
	art.unit = minf(rect.size.x / 1.04, rect.size.y / .72)
	art.middle = rect.get_center()
	art.dice.seed = area * 8 + id + 5
	art.draw(preload("res://fish.gd").info(area, id))

func half(t):
	var peak = s.peak
	if t < peak: return s.deep * pow(sin(PI / 2 * clampf(t / peak, 0, 1)), s.get("blunt", .62))
	return s.deep * lerpf(1, s.get("neck", .38), smoothstep(0, 1, (t - peak) / (1 - peak)))

func at(t, v):
	# t runs from snout to tail, v from -1 on the back to 1 on the belly
	var y = half(t) * v * (s.get("top", 1.0) if v < 0 else s.get("low", 1.0))
	y += s.get("bend", 0.0) * sin(t * TAU)
	return point(t * TAIL_AT, y)

func point(x, y):
	return middle + Vector2(x - .5, y) * unit

func tri(p, q, r, color):
	c.draw_primitive([p, q, r], [tone(color), tone(color), tone(color)], [])

func quad(p, q, r, v, color):
	tri(p, q, r, color)
	tri(p, r, v, color)

func tone(color):
	return shade if shade != null else color

func line(a, b, color, width):
	if shade == null: c.draw_line(a, b, color, maxf(1, width * unit), true)

func dot(p, r, color):
	c.draw_circle(p, r * unit, tone(color), true, -1, true)

func draw(kind):
	var back: Color = kind.back
	var side: Color = kind.side
	var belly = Color(s.belly) if s.has("belly") else side.lerp(Color("f7f0dc"), .55)
	var fins = Color(s.fins)
	var top_fins = Color(s.get("back_fins", s.fins))
	tail_fin(fins)
	for d in s.dorsal: fin(d, -1, top_fins)
	fin(s.anal, 1, fins)
	if s.has("adipose"): fin([.74, .79, .045, "soft"], -1, Color(s.adipose))
	if not s.has("no_pelvic"):
		var hip = .27 if s.peak < .25 else .5
		paddle(at(hip, .9), Vector2(.075, .07), fins)
	body(back, side, belly)
	if shade == null:
		for p in s.skin: call(p[0], p, back, side)
		face(back, side, belly)
	else: barbels(back)
	paddle(at(.27, .45), Vector2(.105, .045), fins.lerp(side, .25))

func body(back, side, belly):
	var n = 15
	var bands = [[-1.0, -.45, back], [-.45, .1, back.lerp(side, .62)], [.1, .6, side], [.6, 1.0, belly]]
	for i in n:
		var a = i / float(n)
		var b = (i + 1) / float(n)
		for band in bands:
			var p = at(a, band[0])
			var q = at(b, band[0])
			var r = at(b, band[1])
			var v = at(a, band[1])
			var k = dice.randf_range(-.045, .045)
			tri(p, q, r, band[2].lightened(k) if k > 0 else band[2].darkened(-k))
			k = dice.randf_range(-.045, .045)
			tri(p, r, v, band[2].lightened(k) if k > 0 else band[2].darkened(-k))
	# A thin soft contour also hides jagged edges on phones without smoothing.
	for way in [-1.0, 1.0]:
		var edge = PackedVector2Array()
		for i in 25: edge.append(at(i / 24.0, way))
		var ink = back.darkened(.3) if way < 0 else side.darkened(.3)
		c.draw_polyline(edge, tone(ink), maxf(1.5, .0055 * unit), true)
	if s.has("bill"):
		# A long flat snout, as on pike and sturgeon.
		var l = s.bill
		var up = at(.09, -1)
		var down = at(.09, 1)
		var y = .012 if l > .1 else .02
		quad(up, down, point(-l * .35, y + .012), point(-l * .35, y - .012), back.lerp(side, .45))

func fin(d, way, color):
	var n = 7
	var last
	var last_base
	for i in n + 1:
		var u = i / float(n)
		var t = lerpf(d[0], d[1], u)
		var base = at(minf(t, 1.0), way * .93)
		var h = 1.0
		match d[3]:
			"soft": h = lerpf(1.0, .35, u) * minf(1, u * 6 + .1)
			"round": h = pow(sin(PI * lerpf(.12, .9, u)), .6)
			"spiky": h = (1.0 if i % 2 else .74) * sin(PI * lerpf(.22, .95, u))
			"sail": h = lerpf(.62, 1.0, u) * minf(1, u * 8 + .1)
			"low": h = minf(1, u * 9) * minf(1, (1 - u) * 7 + .15)
			"carp": h = 1.0 if u < .2 else lerpf(.68, .5, u)
		if i == 0 and d[3] != "low": h *= .3
		var tip = base + Vector2(d[2] * h * (.32 if d[3] != "low" else .1), way * d[2] * h) * unit
		if i > 0:
			quad(last_base, last, tip, base, color.lightened(.07 * (i % 2)))
			if s.has("edge") and way > 0 and i < 3: line(last, tip, Color(s.edge), .009)
		if d[3] != "low": line(base, tip, color.darkened(.22), .004)
		last = tip
		last_base = base

func paddle(root, size, color):
	var a = root + Vector2(size.x * .95, size.y * 1.1) * unit
	var b = root + Vector2(size.x * .45, size.y * 1.5) * unit
	tri(root, a, b, color)
	tri(root, root + Vector2(size.x * .9, size.y * .35) * unit, a, color.lightened(.1))
	line(root, a, color.darkened(.2), .004)
	if s.has("edge"): line(root, b, Color(s.edge), .008)

func tail_fin(color):
	var up = at(.97, -1)
	var down = at(.97, 1)
	var mid = at(1, 0)
	var x = TAIL_AT
	var dark = color.darkened(.12)
	match s.tail:
		"none":
			tri(up, down, point(.99, s.get("bend", 0.0) * .2), color)
			return
		"moon":
			tri(mid, up, point(.96, -.2), color)
			tri(mid, down, point(.96, .2), dark)
			tri(mid, point(.96, -.2), point(.885, 0), color)
			tri(mid, point(.96, .2), point(.885, 0), dark)
			return
		"shark":
			quad(up, mid, point(.93, -.05), point(1.02, -.2), color)
			tri(mid, down, point(.93, .1), dark)
			return
		"round":
			var last = up
			for i in 7:
				var a = lerpf(-1.25, 1.25, i / 6.0)
				var p = point(x + .04 + cos(a) * .1, sin(a) * .085)
				tri(mid, last, p, color if i % 2 else dark)
				last = p
			tri(mid, last, down, dark)
			return
	var spread = {"fork": .15, "deep": .17, "square": .125}[s.tail] * clampf(s.deep / .13, .75, 1.2)
	var notch = {"fork": .92, "deep": .885, "square": .965}[s.tail]
	quad(mid, up, point(.985, -spread), point(notch, 0), color)
	quad(mid, down, point(.985, spread), point(notch, 0), dark)
	c.draw_polyline(PackedVector2Array([up, point(.985, -spread), point(notch, 0), point(.985, spread), down]), tone(color.darkened(.25)), maxf(1.5, .005 * unit), true)
	for i in 3:
		var u = (i + 1) / 4.0
		line(mid.lerp(up, u), point(notch, 0).lerp(point(.985, -spread), u), color.darkened(.2), .004)
		line(mid.lerp(down, u), point(notch, 0).lerp(point(.985, spread), u), color.darkened(.28), .004)

func face(back, side, _belly):
	var eye_t = .13 if s.deep > .07 else .09
	if s.has("bill") and s.bill > .1: eye_t = .15
	var gill = .25 if s.peak > .25 else .22
	for i in 6:
		var a = at(gill - .012 * pow(i - 2.5, 2) * .35, lerpf(-.6, .85, i / 6.0))
		var b = at(gill - .012 * pow(i - 1.5, 2) * .35, lerpf(-.6, .85, (i + 1) / 6.0))
		line(a, b, back.darkened(.2), .006)
	# Mouth
	var lip = point(-s.get("bill", 0.0) * .35, .012 if s.has("bill") else 0.0)
	var corner = at(.085 if not s.has("bill") else .12, .42)
	if s.has("hook"): line(at(.005, .2), at(.03, -.35), back.darkened(.15), .012)
	line(lip if s.has("bill") else at(.004, .3), corner, back.darkened(.45), .007)
	barbels(back)
	var e = at(eye_t, -.28)
	var r = clampf(s.deep * .155, .011, .021)
	dot(e, r * 1.25, back.darkened(.25))
	dot(e, r, Color(s.get("eye", "e2c25a")))
	dot(e, r * .58, Color("15130f"))
	dot(e + Vector2(-r, -r) * .3 * unit, r * .2, Color.WHITE)

func barbels(color):
	for i in s.get("barbels", 0):
		var root = at(.03 + .022 * i, .75 if i < 3 or s.has("bill") else .1)
		var reach = s.get("whisker", .055) if i == 0 else .05
		var bend = root + Vector2(reach * .45, .035 + reach * .12) * unit
		var ink = tone(color.darkened(.15))
		c.draw_line(root, bend, ink, maxf(1, .009 * unit), true)
		c.draw_line(bend, bend + Vector2(reach * .6, .014) * unit, ink, maxf(1, .006 * unit), true)

# ---- Skin ----

func scales(p, back, _side):
	# Net of small arcs. p[1] is how strongly it shows.
	var ink = Color(back.darkened(.25), p[1] * 1.9)
	for row in 7:
		var v = lerpf(-.78, .72, row / 6.0)
		for i in 16:
			var t = .29 + (i + .5 * (row % 2)) * .042
			if t > .95: continue
			var a = at(t, v - .1)
			var b = at(t + .015, v)
			line(a, b, ink, .005)
			line(b, at(t, v + .1), ink, .005)

func bars(p, back, _side):
	for i in p[1]:
		var t = lerpf(.28, .92, i / float(p[1] - 1))
		var w = .02 * (1 if i % 2 else .7)
		var color = Color(back.darkened(.35), p[3] + .25)
		quad(at(t - w, -1), at(t + w, -1), at(t + w * .8, -.1), at(t - w * .8, -.1), color)
		tri(at(t - w * .8, -.1), at(t + w * .8, -.1), at(t, p[2]), color)

func spots(p, _back, side):
	# count, colour, size, from v, to v, and last t if they sit only at the front
	var ink = Color(p[2])
	for i in p[1]:
		var t = lerpf(.2, p[6] + .15 if p.size() > 6 else .95, fmod(i * .618 + .1, 1.0))
		var v = dice.randf_range(p[4], p[5])
		if ink.r > .6 and ink.g < .35: dot(at(t, v), p[3] * 1.7, side.lightened(.35))
		dot(at(t, v), p[3] * dice.randf_range(.75, 1.2), ink)

func dashes(p, _back, side):
	var ink = side.lerp(Color("eeeab8"), .65)
	for i in p[1]:
		var t = lerpf(.22, .95, fmod(i * .618, 1.0))
		var v = dice.randf_range(-.7, .6)
		line(at(t, v), at(t + .022, v + .04), ink, .011)

func marble(p, back, side):
	for i in p[1]:
		var t = lerpf(.06, .95, fmod(i * .618, 1.0))
		var v = dice.randf_range(-.85, .45)
		var w = dice.randf_range(.014, .034)
		var color = Color(back.darkened(.3) if i % 3 else side.lightened(.12), .55)
		tri(at(t - w, v), at(t + w * .4, v - .24), at(t + w, v + .12), color)
		tri(at(t - w, v), at(t + w, v + .12), at(t, v + .24), color)

func blotches(p, back, _side):
	for i in p[1]: dot(at(lerpf(.22, .93, i / float(p[1] - 1)), -.08), .014, Color(back.darkened(.4), .75))

func worms(p, _back, _side):
	for i in p[1]:
		var t = lerpf(.2, .92, fmod(i * .618, 1.0))
		var v = dice.randf_range(-.9, -.3)
		line(at(t, v), at(t + .014, v + .12), Color(p[2]), .008)
		line(at(t + .014, v + .12), at(t + .034, v + .02), Color(p[2]), .008)

func sheen(p, _back, _side):
	for i in 14:
		var a = lerpf(.08, .98, i / 14.0)
		var b = lerpf(.08, .98, (i + 1) / 14.0)
		quad(at(a, -.2), at(b, -.2), at(b, .24), at(a, .24), Color(Color(p[1]), .5 + .08 * (i % 2)))

func finlets(p, _back, _side):
	for i in 6:
		var t = .7 + i * .045
		for way in [-1, 1]:
			var a = at(t, way)
			tri(a, at(t + .03, way), a + Vector2(.035, way * .026) * unit, Color(p[1]))

func bands(p, _back, _side):
	for i in 14:
		var a = lerpf(.14, .98, i / 14.0)
		var b = lerpf(.14, .98, (i + 1) / 14.0)
		quad(at(a, -.35), at(b, -.35), at(b, .1), at(a, .1), Color(p[1]))
		quad(at(a, .42), at(b, .42), at(b, .58), at(a, .58), Color(p[1]))

func scutes(p, back, _side):
	var ink = Color(p[1])
	for i in 11:
		var t = lerpf(.24, .92, i / 10.0)
		quad(at(t - .022, -.02), at(t, -.2), at(t + .022, -.02), at(t, .16), ink)
		if t < .74: tri(at(t - .024, -.95), at(t + .004, -1.35), at(t + .024, -.95), back.lightened(.25))
