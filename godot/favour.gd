extends RefCounted
# What somebody asked for, as a picture, a count and one short line of help.
# Nobody should have to read the conversation to know what to do.
const Fish=preload("res://fish.gd")
const Scrap=preload("res://scrap.gd")
const ScrapArt=preload("res://scrap_art.gd")
const Picture=preload("res://fish_picture.gd")
const Quests=preload("res://quests.gd")
const Daytime=preload("res://daytime.gd")
const Book=preload("res://book.gd")
const Style=preload("res://ui_style.gd")
const GREEN=Color("4f7347")

# The thing itself: a fish, a piece of scrap, wood, or the sonar.
static func picture(parent,quest,area,rect):
	var art
	match quest.kind:
		"fish":
			art=Picture.new()
			art.area=area
			art.id=quest.id
		"scrap":
			art=Control.new()
			art.draw.connect(func():ScrapArt.paint(art,quest.id,Rect2(Vector2.ZERO,art.size)))
		_:
			art=TextureRect.new()
			art.texture=Style.icon("wood" if quest.kind=="wood" else "sonar")
			art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	art.position=rect.position
	art.size=rect.size
	return art

# The one thing worth knowing about how to get it.
static func how(quest,area,data):
	match quest.kind:
		"fish":
			var best=Daytime.PARTS[Fish.when(area,quest.id)]
			return "Small ones do not count. Bites best %s"%best if quest.has("kg") else "Lives right here. Bites best %s"%best
		"scrap":return "Lies on the bottom. Use the bottom rod"
		"wood":return "Sail into the logs that float about"
	return "Build a sonar at the hut first" if data.up.get("sonar",0)==0 else "Sail to each mark, then tap Scan here"

# One ring for each, filled as they come in. Many are shown as a bar.
static func count(parent,have,need,rect,color=GREEN):
	var art=Control.new()
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	art.position=rect.position
	art.size=rect.size
	art.draw.connect(func():
		var r=rect.size.y/2-2
		var y=rect.size.y/2
		if need>5:
			var wide=rect.size.x
			art.draw_style_box(Style.flat("d9c89a",int(r)),Rect2(0,y-r*.6,wide,r*1.2))
			if have>0:art.draw_style_box(Style.flat(color.to_html(false),int(r)),Rect2(0,y-r*.6,maxf(r*1.2,wide*have/need),r*1.2))
			return
		for i in need:
			var p=Vector2(r+2+i*(r*2+7),y)
			art.draw_circle(p,r,color if i<have else Color("e6d8b0"),true,-1,true)
			art.draw_circle(p,r,color.darkened(.2) if i<have else Color("bda873"),false,2,true)
			if i<have:art.draw_polyline(PackedVector2Array([p+Vector2(-.45,.02)*r,p+Vector2(-.1,.38)*r,p+Vector2(.5,-.35)*r]),Color("fff8e6"),maxf(2,r*.24),true))
	return art

# The whole slip of paper, shown next to whoever is asking.
static func card(parent,data,area,who,rect):
	var quest=Quests.current(data,area,who)
	var need=Quests.need(quest)
	var have=mini(Quests.have(data,area,who),need) if Quests.active(data,area,who) or quest.kind in ["scrap","wood"] else 0
	var paper=Book.paper(parent,rect,20,Color("fffaf0"))
	paper.name="Favour"
	Book.paper(paper,Rect2(14,14,176,rect.size.y-28),14,Color("dcebe4"))
	picture(paper,quest,area,Rect2(24,22,156,rect.size.y-44))
	var x=208.
	var wide=rect.size.x-x-12
	Book.name_of(paper,Quests.task(quest,area),Rect2(x,12,wide,36),24,Book.INK,HORIZONTAL_ALIGNMENT_LEFT).clip_text=true
	count(paper,have,need,Rect2(x,52,150 if need>5 else wide,30))
	if need>5:Book.text(paper,"%d of %d"%[have,need],Rect2(x+162,52,110,30),19,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	var help=Book.text(paper,"",Rect2(x,82,wide,46),17,Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
	help.custom_minimum_size=Vector2(wide,46)
	help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	help.text=how(quest,area,data)
	help.size=Vector2(wide,46)
	var pay=HBoxContainer.new()
	pay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pay.add_theme_constant_override("separation",16)
	paper.add_child(pay)
	pay.position=Vector2(x,rect.size.y-43)
	Style.chip(pay,"coin",19).text="+"+preload("res://gear.gd").coins(quest.coins)
	Style.chip(pay,"map",19).text="+1 piece"
	return paper
