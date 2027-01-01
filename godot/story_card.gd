extends Control
# Shows one scene of the story, page by page. A tap turns the page.
signal closed
const Story=preload("res://story.gd")
const Stage=preload("res://stage.gd")
const Style=preload("res://ui_style.gd")
const Book=preload("res://book.gd")
var id="prologue"
var page=0
var age=0.
var picture=Stage.new()
var words
var number

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box=Control.new()
	box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.size=Vector2(980,168)
	box.position=Vector2((size.x-980)/2,size.y-190)
	Book.paper(box,Rect2(Vector2.ZERO,box.size),22,Color("fbf1d8f5"))
	Book.name_of(box,Story.SCENES[id].title,Rect2(28,10,700,30),20,Color("a5552a"),HORIZONTAL_ALIGNMENT_LEFT)
	number=Book.text(box,"",Rect2(752,10,200,30),17,Book.FAINT,HORIZONTAL_ALIGNMENT_RIGHT)
	words=Book.text(box,"",Rect2(28,42,924,116),24,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	words.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	words.custom_minimum_size=Vector2(924,116)
	words.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	words.size=Vector2(924,116)
	var skip=Style.button(self,"Skip",func():closed.emit())
	skip.position=Vector2(size.x-150,20)
	skip.size=Vector2(106,58)
	show_page()

func show_page():
	age=0.
	words.text=Story.pages(id)[page][1]
	number.text="%d / %d     Tap"%[page+1,Story.pages(id).size()]
	# Which of the shots of this place it is: the first time, the second time...
	var n=0
	while page-n>0 and Story.pages(id)[page-n-1][0]==Story.pages(id)[page][0]:n+=1
	picture.show_set(Story.pages(id)[page][0],n)

# The back button of the phone.
func back():
	if page>0:
		page-=1
		show_page()

func turn():
	if page+1<Story.pages(id).size():
		page+=1
		show_page()
	else:closed.emit()

func _process(dt):
	age+=dt

func _gui_input(event):
	if age>.35 and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		turn()

func _unhandled_key_input(event):
	if age>.35 and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		turn()
