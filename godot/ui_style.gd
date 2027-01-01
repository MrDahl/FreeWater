extends RefCounted
# Shared look of buttons, labels and panels. Change a colour here and it changes everywhere.
const INK=Color("2c3a35")
const CREAM=Color("fff6e0")
const HEAD=preload("res://fonts/bree-serif.woff2") # For names and titles
const HEAVY=preload("res://fonts/nunito-heavy.woff2") # For buttons
# Each kind of button: face, lower edge, words, and the face while it is pressed.
const KINDS={
	"gold":["f4bd50","c88a2b","3d2a10","e5a93a"],
	"teal":["3e7a72","28564f","fff6e0","336760"],
	"cream":["fbf1d8","d3bd8a","2c3a35","ecdcb5"],
	"off":["d9ccab","c5b68f","8a8165","d9ccab"],
}

# Every button answers with a small sound. Loaded late, because sound.gd is not needed to draw one.
static func tap():load("res://sound.gd").tap()

static func icon(name):
	return load("res://icons/%s.svg"%name)

static func skin(color,r=16):
	var s=StyleBoxFlat.new()
	s.bg_color=Color(color)
	s.set_corner_radius_all(r)
	s.corner_detail=10
	s.content_margin_left=16
	s.content_margin_right=16
	s.content_margin_top=7
	s.content_margin_bottom=7
	s.shadow_size=4
	s.shadow_offset=Vector2(0,2)
	s.shadow_color=Color("0b222a33")
	return s

# The same without a shadow or margins, for bars and the like.
static func flat(color,r=16):
	var s=skin(color,r)
	s.shadow_size=0
	return s

# A face with a thick lower edge, like a piece of painted wood. Pressed, it sinks.
static func face(kind,r=16,down=false):
	var k=KINDS[kind]
	var s=skin(k[3] if down else k[0],r)
	s.border_color=Color(k[1])
	s.border_width_bottom=2 if down else 5
	s.content_margin_top=10 if down else 6
	s.content_margin_bottom=7 if down else 11
	return s

static func dress(b,kind,r=16):
	for k in ["normal","hover","focus","pressed","hover_pressed"]:
		b.add_theme_stylebox_override(k,face(kind,r,k.ends_with("pressed")))
		b.add_theme_color_override("font_"+("color" if k=="normal" else k+"_color"),Color(KINDS[kind][2]))
	b.add_theme_stylebox_override("disabled",face("off",r))
	b.add_theme_color_override("font_disabled_color",Color(KINDS.off[2]))
	b.add_theme_color_override("icon_disabled_color",Color(1,1,1,.45))

static func button(parent,title,action,gold=false,picture=""):
	var b=Button.new()
	b.text=title
	b.custom_minimum_size=Vector2(0,58)
	b.add_theme_font_override("font",HEAVY)
	b.add_theme_font_size_override("font_size",20)
	dress(b,"gold" if gold else "teal")
	if picture!="":with_icon(b,picture,36)
	b.pressed.connect(tap)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

static func with_icon(b,picture,wide):
	b.icon=icon(picture)
	b.expand_icon=true
	b.add_theme_constant_override("icon_max_width",wide)
	b.add_theme_constant_override("h_separation",9)

# For the tools on the water: a picture with its name below.
static func tool(parent,title,picture,action,wide=88):
	var b=button(parent,title,action)
	dress(b,"cream",20)
	b.icon=icon(picture)
	b.expand_icon=true
	b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width",46)
	b.add_theme_constant_override("h_separation",0)
	b.add_theme_font_size_override("font_size",15)
	for k in ["normal","hover","focus","pressed","hover_pressed","disabled"]:
		var s=b.get_theme_stylebox(k)
		s.content_margin_left=6
		s.content_margin_right=6
		s.content_margin_top=7 if not k.ends_with("pressed") else 10
		s.content_margin_bottom=9 if not k.ends_with("pressed") else 6
	b.custom_minimum_size=Vector2(wide,82)
	return b

static func label(parent,title,size=20):
	var l=Label.new()
	l.text=title
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",CREAM)
	l.add_theme_stylebox_override("normal",skin("1f4543e6",14))
	parent.add_child(l)
	return l

# A small picture with a number. Returns the label.
static func chip(parent,picture,size=19,color=INK):
	var row=HBoxContainer.new()
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",5)
	parent.add_child(row)
	var art=TextureRect.new()
	art.texture=icon(picture)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size=Vector2(size*1.45,size*1.45)
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_child(art)
	var l=Label.new()
	l.add_theme_font_override("font",HEAVY)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	row.add_child(l)
	return l

# Coins and wood, for the top of a page.
static func purse(parent,coins,wood,pos,size=21,color=CREAM):
	var row=HBoxContainer.new()
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",18)
	parent.add_child(row)
	row.position=pos
	chip(row,"coin",size,color).text=coins
	if wood!="":chip(row,"wood",size,color).text=wood
	return row
