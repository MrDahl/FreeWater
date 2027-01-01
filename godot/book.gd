extends Control
# The fish book: one spread for each water, and a page for each fish you have caught.
signal closed
signal turned(area,id)
const Fish=preload("res://fish.gd")
const Picture=preload("res://fish_picture.gd")
const Weather=preload("res://weather.gd")
const Daytime=preload("res://daytime.gd")
const Style=preload("res://ui_style.gd")
const INK=Color("2c3a35")
const FAINT=Color("7d7252")
const RUST=Color("a5552a")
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
	look.corner_detail=10
	look.border_color=tint.darkened(.16)
	look.set_border_width_all(1)
	look.border_width_bottom=4
	look.shadow_color=Color("0b222a30")
	look.shadow_size=5
	look.shadow_offset=Vector2(0,2)
	p.add_theme_stylebox_override("panel",look)
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	p.position=rect.position
	p.size=rect.size
	return p

# A whole page with a painted band along the top for its title.
static func sheet(page,title,width=560):
	var back=paper(page,Rect2(Vector2.ZERO,page.size),28,Color("efe2c0"))
	back.get_theme_stylebox("panel").shadow_size=16
	back.get_theme_stylebox("panel").border_width_bottom=6
	var band=Panel.new()
	var look=StyleBoxFlat.new()
	look.bg_color=Color("2f625c")
	look.corner_radius_top_left=28
	look.corner_radius_top_right=28
	look.corner_detail=10
	look.border_color=Color("f4bd50")
	look.border_width_bottom=4
	band.add_theme_stylebox_override("panel",look)
	band.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.add_child(band)
	band.size=Vector2(page.size.x,76)
	if title!="":name_of(page,title,Rect2(30,8,width,58),31,Style.CREAM,HORIZONTAL_ALIGNMENT_LEFT)

# Like text, in the lettering used for names.
static func name_of(parent,words,rect,font_size,color,align=HORIZONTAL_ALIGNMENT_CENTER):
	var l=text(parent,words,rect,font_size,color,align)
	l.add_theme_font_override("font",Style.HEAD)
	return l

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

# The back button of the phone.
func back():
	if id>=0:turned.emit(area,-1)
	else:closed.emit()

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
	sheet(page,"Fish book" if id<0 else Fish.PLACES[area])
	if id<0:spread(page)
	else:portrait(page)

func button(page,words,rect,action,gold=false):
	var b=Style.button(page,words,action,gold)
	b.custom_minimum_size=Vector2.ZERO
	b.position=rect.position
	b.size=rect.size
	return b

func spread(page):
	# The sea stays a secret until the story reaches it.
	var tabs=5 if data.chapter>=5 or data.open or Fish.known_in(4,data.journal)>0 else 4
	var stars=Fish.trophies(data.best)
	var total="%d of %d species"%[Fish.known(data.journal),tabs*8]
	if stars>0 or data.chapter>=6:total+="   •   %d of %d stars"%[stars,Fish.ALL_TROPHIES]
	var older=Fish.older(data.journal)
	if older:total+="   •   %d from earlier waters"%older
	text(page,total,Rect2(240,10,650,56),20,Color("cfe0cf"))
	button(page,"Back",Rect2(946,9,112,54),func():closed.emit(),true)
	var wide=1040./tabs
	for i in tabs:
		# With every fish in the book, the tabs count stars instead.
		var hunting=data.chapter>=6
		var words="%s   %d/%d"%([Fish.PLACES[i],Fish.trophies_in(i,data.best),Fish.heavy(i)] if hunting else [Fish.PLACES[i],Fish.known_in(i,data.journal),8])
		var tab=button(page,words,Rect2(22+i*wide,86,wide-8,52),func():turned.emit(i,-1),i==area)
		tab.add_theme_font_size_override("font_size",16 if tabs==5 else 19)
		tab.clip_text=true
		if hunting:
			Style.with_icon(tab,"star",20)
			tab.add_theme_constant_override("h_separation",3)
			tab.add_theme_font_size_override("font_size",15)
			for state in ["normal","hover","pressed"]:
				var face=tab.get_theme_stylebox(state).duplicate()
				face.content_margin_left=8
				face.content_margin_right=6
				tab.add_theme_stylebox_override(state,face)
		tab.size=Vector2(wide-8,52)
	for i in 8:
		slot(page,i,Rect2(22+(i%4)*260,146+(i/4)*230,252,220))

func slot(page,i,rect):
	var kind=Fish.info(area,i)
	var caught=data.journal.has(kind.name)
	var card=Button.new()
	card.name="Fish%d"%i
	for state in ["normal","hover","pressed","focus","disabled"]:
		var look=StyleBoxFlat.new()
		look.bg_color=Color("fcf5e3") if caught else Color("ddcfa8")
		if state=="pressed":look.bg_color=Color("fffaf0")
		look.set_corner_radius_all(16)
		look.border_color=Color("d9c89a")
		look.border_width_bottom=5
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
	name_of(card,kind.name if caught else "Not caught yet",Rect2(4,126,244,32),21 if caught else 18,INK if caught else FAINT)
	if caught:
		if area==4 and i>=5:
			text(card,Fish.grams(kind.max),Rect2(4,156,244,30),20,RUST)
			text(card,"Met once, and that was enough",Rect2(4,184,244,26),15,FAINT)
		else:
			var has=data.best.has(kind.name)
			text(card,"%s of %s"%[Fish.grams(data.best[kind.name]),Fish.grams(kind.max)] if has else "Can reach "+Fish.grams(kind.max),Rect2(4,156,244,28),19,RUST)
			meter(card,kind,Rect2(22,188,150,14),17)
			if Fish.is_trophy(kind,data.best):star(card,Rect2(204,8,38,38))
	else:
		text(card,Fish.rarity(i,area),Rect2(4,156,244,28),16,FAINT)
		if Fish.when(area,i)>=0:text(card,"Bites %s, %s"%[Daytime.PARTS[Fish.when(area,i)],Weather.words(Fish.likes(area,i),area)],Rect2(4,182,244,28),16,RUST)

# How close his best one is to the biggest there is. The notch is where the star waits.
func meter(parent,kind,rect,font_size):
	var share=Fish.share(kind,data.best)
	var bar=Control.new()
	bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(bar)
	bar.position=rect.position
	bar.size=rect.size
	var groove=Style.skin("d9c89a",int(rect.size.y/2))
	var fill=Style.skin("f4bd50" if share>=Fish.TROPHY else "3e7a72",int(rect.size.y/2))
	groove.shadow_size=0
	fill.shadow_size=0
	bar.draw.connect(func():
		bar.draw_style_box(groove,Rect2(Vector2.ZERO,rect.size))
		if share>0:bar.draw_style_box(fill,Rect2(Vector2.ZERO,Vector2(maxf(rect.size.y,rect.size.x*share),rect.size.y)))
		var x=rect.size.x*Fish.TROPHY
		bar.draw_line(Vector2(x,-2),Vector2(x,rect.size.y+2),Color("8a5a1c"),2.5))
	text(parent,"%d%%"%int(share*100+.01),Rect2(rect.end.x+6,rect.position.y-8,font_size*3.2,rect.size.y+16),font_size,INK,HORIZONTAL_ALIGNMENT_LEFT)

func star(parent,rect):
	var s=TextureRect.new()
	s.texture=Style.icon("star")
	s.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	s.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(s)
	s.position=rect.position
	s.size=rect.size

func record(kind):
	return "Record "+Fish.grams(data.best[kind.name]) if data.best.has(kind.name) else "No record yet"

func portrait(page):
	var kind=Fish.info(area,id)
	button(page,"Back",Rect2(946,9,112,54),func():turned.emit(area,-1),true)
	paper(page,Rect2(30,96,620,492),22,Color("fcf5e3"))
	var legend=area==4 and id>=5
	var picture=(preload("res://boss_view.gd") if legend else Picture).new()
	if not legend:picture.area=area
	picture.id=id
	picture.position=Vector2(50,110 if legend else 150)
	picture.size=Vector2(580,450 if legend else 350)
	page.add_child(picture)
	name_of(page,kind.name,Rect2(672,92,380,60),40,INK,HORIZONTAL_ALIGNMENT_LEFT)
	text(page,Fish.rarity(id,area)+("" if legend else "   •   %d caught"%data.journal.get(kind.name,0)),Rect2(672,148,380,30),20,FAINT,HORIZONTAL_ALIGNMENT_LEFT)
	if legend:
		text(page,Fish.grams(kind.max),Rect2(672,192,380,44),30,RUST,HORIZONTAL_ALIGNMENT_LEFT)
		text(page,"Met once, and that was enough",Rect2(672,240,380,32),22,INK,HORIZONTAL_ALIGNMENT_LEFT)
	else:
		text(page,record(kind),Rect2(672,184,380,44),30,RUST,HORIZONTAL_ALIGNMENT_LEFT)
		meter(page,kind,Rect2(672,238,290,20),22)
		var won=Fish.is_trophy(kind,data.best)
		if won:star(page,Rect2(560,112,74,74))
		text(page,"The biggest there is: "+Fish.grams(kind.max),Rect2(672,268,380,30),21,INK,HORIZONTAL_ALIGNMENT_LEFT)
		text(page,"A star for a real giant" if won else "Star from "+Fish.grams(kind.max*Fish.TROPHY),Rect2(672,298,380,30),21,INK,HORIZONTAL_ALIGNMENT_LEFT)
		text(page,"Bites %s, and %s"%[Daytime.PARTS[Fish.when(area,id)],Weather.words(Fish.likes(area,id),area)],Rect2(672,328,380,30),21,INK,HORIZONTAL_ALIGNMENT_LEFT)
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
