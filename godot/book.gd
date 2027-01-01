extends Control
# The fish book: one spread for each water, and a page for each fish you have caught.
signal closed
signal turned(area,id)
const Fish=preload("res://fish.gd")
const Picture=preload("res://fish_picture.gd")
const Daytime=preload("res://daytime.gd")
const Style=preload("res://ui_style.gd")
const INK=Color("33402f")
const FAINT=Color("7b7357")
const RUST=Color("8a5a24")
const NOTES=[
	"Often the first fish of the morning. Travels in shoals close to the reeds.",
	"Striped like the shadows it hides in. Raises a spiny fin when it is annoyed.",
	"A golden cousin of the roach that prefers to feed near the surface.",
	"Broad as a dinner plate. Pulls slowly and leans its whole side against the line.",
	"Shy, slippery and fond of deep mud. Its small red eyes give it away.",
	"Hunts at dusk with eyes like glass. Bites carefully, then swims off without a sound.",
	"Waits among sunken logs and strikes like a spring. Expect sudden runs.",
	"The old giant of the lake. It rarely hurries, and it never gives in easily.",
	"A thumb of a fish that searches the gravel with its two whiskers.",
	"Quick, silver and always on the move in the fastest water.",
	"Red spots with pale rings, no two fish alike. Bolts at the first tug.",
	"Raises its tall fin like a sail. Some say it smells of wild thyme.",
	"Will taste almost anything that drifts by, from berries to beetles.",
	"Has crossed an ocean to get here. Wraps itself around everything it finds.",
	"Built for strong current. Holds the bottom and refuses to leave it.",
	"Home from the sea with one thing in mind: upstream. A fight to remember.",
	"Small, bright and cold as the lake itself. Rises when the light fades.",
	"Pale and gentle, with a small mouth. Many a line has gone slack too soon.",
	"Fins edged in white, as if dipped in paint. Loves the coldest inlets.",
	"A pink ribbon along each side, and more leaps than you have patience for.",
	"Most awake in the middle of winter, when everyone else sleeps.",
	"Dressed for a feast, with a belly like the evening sky.",
	"Lives far down where the light ends. Slow to grow and very old.",
	"A trout that decided to eat other fish and never stopped growing.",
	"Grows restless before thunder. Better than any weather report.",
	"Easily mistaken for a young bream. Look for the blush on its fins.",
	"Round, golden and hard to discourage. Can live where others cannot.",
	"A handsome fish with copper fins that likes warm evenings in the marsh.",
	"Chases small fish right up to the surface. You often hear it before you see it.",
	"Tests the bait again and again. Once hooked, it knows every root in the marsh.",
	"A living lawnmower. Looks calm right up to the edge of the boat.",
	"Older than the hills around it, in armour from another age.",
	"Never alone and never still. Striped like the waves above it.",
	"A knitting needle with opinions. Its bones are green, and nobody knows why.",
	"Eats everything, including the bait of the person next to you.",
	"Glides past without a sound, as if it had an appointment.",
	"Warm blood, cold eyes, and faster than any boat Finn has owned.",
	"Not a fish, and tired of explaining it. You kept his harpoons. He kept his peace.",
	"Eight arms, one hobby: hats. Very careful with things that belong to others.",
	"Woken for ten thousand years by people who wanted something. You did not.",
]
var data
var area=0
var id=-1

static func paper(parent,rect,radius=18,tint=Color("efe5cc")):
	var p=Panel.new()
	var look=StyleBoxFlat.new()
	look.bg_color=tint
	look.set_corner_radius_all(radius)
	look.border_color=Color("c9b68a")
	look.set_border_width_all(2)
	look.shadow_color=Color("10201833")
	look.shadow_size=6
	p.add_theme_stylebox_override("panel",look)
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	p.position=rect.position
	p.size=rect.size
	return p

static func text(parent,words,rect,font_size,color,align=HORIZONTAL_ALIGNMENT_CENTER):
	var l=Label.new()
	l.text=words
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	l.horizontal_alignment=align
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	l.position=rect.position
	l.size=rect.size
	return l

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var veil=ColorRect.new()
	veil.color=Color("1c2d25d8")
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page=Control.new()
	add_child(page)
	page.size=Vector2(1080,616)
	page.position=(size-page.size)/2
	paper(page,Rect2(Vector2.ZERO,page.size),26,Color("e4d6b4"))
	if id<0:spread(page)
	else:portrait(page)

func button(page,words,rect,action,gold=false):
	var b=Style.button(page,words,action,gold)
	b.position=rect.position
	b.size=rect.size
	return b

func spread(page):
	text(page,"Fish book",Rect2(30,14,200,58),30,INK,HORIZONTAL_ALIGNMENT_LEFT)
	# The sea stays a secret until the story reaches it.
	var tabs=5 if data.chapter>=5 or data.open or Fish.known_in(4,data.journal)>0 else 4
	var total="%d of %d species"%[Fish.known(data.journal),tabs*8]
	var older=Fish.older(data.journal)
	if older:total+="   •   %d from earlier waters"%older
	text(page,total,Rect2(240,14,650,58),20,FAINT)
	button(page,"Back",Rect2(946,14,112,58),func():closed.emit(),true)
	var wide=1040./tabs
	for i in tabs:
		var words="%s   %d/8"%[Fish.PLACES[i],Fish.known_in(i,data.journal)]
		button(page,words,Rect2(22+i*wide,80,wide-8,54),func():turned.emit(i,-1),i==area).add_theme_font_size_override("font_size",18 if tabs==5 else 21)
	for i in 8:
		slot(page,i,Rect2(22+(i%4)*260,146+(i/4)*230,252,220))

func slot(page,i,rect):
	var kind=Fish.info(area,i)
	var caught=data.journal.has(kind.name)
	var card=Button.new()
	card.name="Fish%d"%i
	for state in ["normal","hover","pressed","focus","disabled"]:
		var look=StyleBoxFlat.new()
		look.bg_color=Color("f6eedb") if caught else Color("d5c8a6")
		if state=="pressed":look.bg_color=Color("fffaf0")
		look.set_corner_radius_all(16)
		look.border_color=Color("c9b68a")
		look.set_border_width_all(2)
		card.add_theme_stylebox_override(state,look)
	page.add_child(card)
	card.position=rect.position
	card.size=rect.size
	card.disabled=not caught
	card.pressed.connect(func():turned.emit(area,i))
	var picture=Picture.new()
	picture.area=area
	picture.id=i
	picture.unknown=not caught
	card.add_child(picture)
	picture.position=Vector2(12,8)
	picture.size=Vector2(228,118)
	text(card,kind.name if caught else "Not caught yet",Rect2(4,126,244,32),21 if caught else 18,INK if caught else FAINT)
	if caught:
		text(card,record(kind),Rect2(4,156,244,30),20,RUST)
		text(card,"%d caught"%data.journal[kind.name],Rect2(4,184,244,26),16,FAINT)
	else:
		text(card,Fish.rarity(i,area),Rect2(4,156,244,28),16,FAINT)
		if Fish.when(area,i)>=0:text(card,"Bites best "+Daytime.PARTS[Fish.when(area,i)],Rect2(4,182,244,28),16,RUST)

func record(kind):
	return "Record "+Fish.grams(data.best[kind.name]) if data.best.has(kind.name) else "No record yet"

func portrait(page):
	var kind=Fish.info(area,id)
	text(page,Fish.PLACES[area],Rect2(30,14,500,58),24,FAINT,HORIZONTAL_ALIGNMENT_LEFT)
	button(page,"Back",Rect2(946,14,112,58),func():turned.emit(area,-1),true)
	paper(page,Rect2(30,84,620,502),20,Color("f6eedb"))
	var legend=area==4 and id>=5
	var picture=(preload("res://boss_view.gd") if legend else Picture).new()
	if not legend:picture.area=area
	picture.id=id
	picture.position=Vector2(50,110 if legend else 150)
	picture.size=Vector2(580,450 if legend else 350)
	page.add_child(picture)
	text(page,kind.name,Rect2(672,92,380,60),38,INK,HORIZONTAL_ALIGNMENT_LEFT)
	text(page,Fish.rarity(id,area),Rect2(672,148,380,30),20,FAINT,HORIZONTAL_ALIGNMENT_LEFT)
	text(page,record(kind),Rect2(672,204,380,44),30,RUST,HORIZONTAL_ALIGNMENT_LEFT)
	text(page,"%d caught"%data.journal.get(kind.name,0),Rect2(672,252,380,32),22,INK,HORIZONTAL_ALIGNMENT_LEFT)
	text(page,"Can reach "+Fish.grams(kind.max),Rect2(672,286,380,32),22,INK,HORIZONTAL_ALIGNMENT_LEFT)
	if Fish.when(area,id)>=0:text(page,"Bites best "+Daytime.PARTS[Fish.when(area,id)],Rect2(672,320,380,32),22,INK,HORIZONTAL_ALIGNMENT_LEFT)
	var note=text(page,NOTES[area*8+id],Rect2(672,370,378,150),22,Color("56543f"),HORIZONTAL_ALIGNMENT_LEFT)
	note.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	note.custom_minimum_size=Vector2(378,150)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.size=Vector2(378,150)
	var found=[]
	for i in 8:
		if data.journal.has(Fish.info(area,i).name):found.append(i)
	if found.size()>1:
		var here=found.find(id)
		button(page,"Previous",Rect2(672,528,184,58),func():turned.emit(area,found[here-1]))
		button(page,"Next",Rect2(866,528,184,58),func():turned.emit(area,found[(here+1)%found.size()]))
