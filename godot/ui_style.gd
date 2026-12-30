extends RefCounted
# Shared look of buttons, labels and panels.

static func skin(color,r=19):
	var s=StyleBoxFlat.new()
	s.bg_color=Color(color)
	s.set_corner_radius_all(r)
	s.content_margin_left=18
	s.content_margin_right=18
	s.content_margin_top=8
	s.content_margin_bottom=8
	s.shadow_size=3
	s.shadow_color=Color("09283830")
	return s

static func button(parent,title,action,gold=false):
	var b=Button.new()
	b.text=title
	b.custom_minimum_size=Vector2(0,58)
	b.add_theme_font_size_override("font_size",21)
	for k in ["normal","hover","pressed","focus"]:
		b.add_theme_stylebox_override(k,skin(("dfb875" if gold else "30473eee") if k!="pressed" else "637961"))
		b.add_theme_color_override("font_"+("color" if k=="normal" else k+"_color"),Color("343a30" if gold else "fff9ec"))
	b.pressed.connect(action)
	parent.add_child(b)
	return b

static func label(parent,title,size=20):
	var l=Label.new()
	l.text=title
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color("f6ecd6"))
	l.add_theme_stylebox_override("normal",skin("30473ee8"))
	parent.add_child(l)
	return l
