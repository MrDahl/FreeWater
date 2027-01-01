extends Control
# The map on the wall of the hut. Pick a water to fish in.
signal closed
const Progress=preload("res://progress.gd")
const Fish=preload("res://fish.gd")
const Style=preload("res://ui_style.gd")
const Book=preload("res://book.gd")
const Stage=preload("res://stage.gd")
const Sets=preload("res://sets.gd")
var game
var data
var page=Control.new()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var veil=ColorRect.new()
	veil.color=Color("1c2d25")
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	page.size=Vector2(1080,616)
	page.position=(size-page.size)/2
	Book.sheet(page,"Where to today?")
	var land=Stage.new()
	land.which="realm"
	land.rise=0.
	land.data=data
	land.position=Vector2(12,80)
	land.size=Vector2(1056,522)
	page.add_child(land)
	var back=Style.button(page,"Back",func():closed.emit(),true)
	back.custom_minimum_size=Vector2.ZERO
	back.position=Vector2(946,9)
	back.size=Vector2(112,54)
	for i in 5:
		var open=Progress.is_open(data,i)
		var words="Chapter %d"%(i+1)
		if open:words=Fish.PLACES[i]+"\n%d of 8 species"%Fish.known_in(i,data.journal)
		var b=Style.button(page,words,func():game.travel(i),i==data.area and open)
		b.name="Go%d"%i
		b.add_theme_font_size_override("font_size",17)
		b.custom_minimum_size=Vector2.ZERO
		b.size=Vector2(172,64)
		# Just below its place in the landscape
		var p=land.cam.unproject_position(Sets.TOWNS[i])*land.size/Vector2(land.view.size)
		b.position=(land.position+p+Vector2(-86,30)).clamp(Vector2(22,90),Vector2(886,534))
		b.disabled=not open
