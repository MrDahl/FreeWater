extends Control
# An evening by the fire. Finn says something, and the hours pass.
signal closed
const Daytime=preload("res://daytime.gd")
const Fish=preload("res://fish.gd")
const Style=preload("res://ui_style.gd")
const Book=preload("res://book.gd")
const Art=preload("res://story_art.gd")
const ORDER=["Dawn","Midday","Dusk","Night"]
const TALK=[
	"\"Wood pops because it has opinions,\" said Finn. They listened to a few of them.",
	"Finn asked what a deadline was. The old man explained. Finn laughed until he had to put his cup down.",
	"\"The fish don't own a watch,\" said Finn. \"They still come on time.\"",
	"Nobody said anything for an hour. It was a very good hour.",
	"The old man counted stars. When he reached 255 he began again from zero, out of habit.",
]
var game
var data

# One fish that is still missing, and when to look for it. Or just the two of them and the fire.
static func words(data):
	var area=clampi(data.chapter-1,0,4)
	var missing=[]
	for id in 8:
		if Fish.when(area,id)>=0 and not data.journal.has(Fish.info(area,id).name):missing.append(id)
	if missing.is_empty() or data.chapter>5:return TALK[data.fires%TALK.size()]
	var id=missing[data.fires%missing.size()]
	return "\"Still no %s?\" said Finn. \"Go to %s %s. That is when they get careless.\""%[Fish.info(area,id).name.to_lower(),Fish.PLACES[area],["at dawn","in the middle of the day","at dusk","at night"][Fish.when(area,id)]]

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var picture=Control.new()
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	picture.clip_contents=true
	add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Lifted, so the fire burns above the text.
	picture.draw.connect(func():
		picture.draw_rect(Rect2(Vector2.ZERO,picture.size),Color("2f3d35"))
		Art.paint(picture,"fire",Rect2(0,0,picture.size.x,picture.size.y-150)))
	var back=Style.button(self,"Back",func():closed.emit())
	back.position=Vector2(size.x-150,20)
	back.size=Vector2(106,58)
	var box=Control.new()
	box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.size=Vector2(980,178)
	box.position=Vector2((size.x-980)/2,size.y-194)
	Book.paper(box,Rect2(Vector2.ZERO,box.size),22,Color("f3e9d1f2"))
	var speech=Book.text(box,"",Rect2(28,12,924,68),22,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	speech.custom_minimum_size=Vector2(924,68)
	speech.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	speech.text=words(data)
	speech.size=Vector2(924,68)
	Book.text(box,"Stay until",Rect2(28,98,120,58),20,Book.RUST,HORIZONTAL_ALIGNMENT_LEFT)
	for i in 4:
		var b=Style.button(box,ORDER[i],func():game.rest(i),true)
		b.name=ORDER[i]
		b.custom_minimum_size=Vector2.ZERO
		b.position=Vector2(150+i*202,98)
		b.size=Vector2(194,58)
		b.disabled=Daytime.part(data.hour)==i
		b.add_theme_stylebox_override("disabled",Style.skin("d3c6a3"))
		b.add_theme_color_override("font_disabled_color",Color("6b6750"))
