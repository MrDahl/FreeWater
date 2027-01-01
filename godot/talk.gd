extends Control
# A chat from boat to boat.
signal closed
const Quests=preload("res://quests.gd")
const Style=preload("res://ui_style.gd")
const Book=preload("res://book.gd")
const Face=preload("res://people_art.gd")
const Gear=preload("res://gear.gd")
var game
var data
var area=0
var who=0
var given=-1 # The map piece just received
var thanks=""
var box

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	fill()

func fill():
	for old in get_children():
		old.hide()
		old.queue_free()
	var someone=Quests.PEOPLE[area][who]
	var quest=Quests.current(data,area,who)
	box=Control.new()
	box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.size=Vector2(1040,286)
	box.position=Vector2((size.x-1040)/2,size.y-306)
	Book.paper(box,Rect2(Vector2.ZERO,box.size),24,Color("fbf1d8"))
	var face=Control.new()
	face.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(face)
	face.position=box.position+Vector2(6,-54)
	face.size=Vector2(270,338)
	face.clip_contents=true
	face.draw.connect(func():Face.paint(face,someone.face,Rect2(Vector2(0,60),Vector2(270,278))))
	Book.name_of(box,someone.name,Rect2(290,14,500,36),27,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	Book.text(box,someone.who,Rect2(290,48,500,24),17,Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
	var words="The fish are biting, the coffee is hot. Come by whenever you like."
	if given>=0:words=thanks
	elif quest!=null:words=quest.ask
	var speech=Book.text(box,"",Rect2(290,82,724,116),22,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	speech.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	speech.custom_minimum_size=Vector2(724,116)
	speech.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	speech.text=words
	speech.size=Vector2(724,116)
	if given>=0:
		button("Look at the map",Rect2(290,212,260,58),func():game.after_talk(area,who,true),true).name="Map"
		button("Sail on",Rect2(562,212,180,58),func():game.after_talk(area,who,false)).name="On"
		return
	if quest==null:
		button("Sail on",Rect2(290,212,180,58),func():game.after_talk(area,who,false),true).name="On"
		return
	var active=Quests.active(data,area,who)
	var facts=Quests.task(quest,area)
	if active or quest.kind in ["scrap","wood"]:facts+="   •   %d of %d"%[mini(Quests.have(data,area,who),Quests.need(quest)),Quests.need(quest)]
	if quest.kind=="scan" and data.up.get("sonar",0)==0:facts+="   •   Build a sonar first"
	var side=Book.text(box,"%s\n%s coins and a piece of the map"%[facts,Gear.coins(quest.coins)],Rect2(690,206,330,68),16,Book.RUST)
	side.custom_minimum_size=Vector2.ZERO
	if not active:
		button("I will help",Rect2(290,212,200,58),func():game.accept_quest(area,who);fill(),true).name="Accept"
		button("Not now",Rect2(500,212,170,58),func():closed.emit()).name="On"
	elif Quests.done(data,area,who):
		button("Here you are",Rect2(290,212,240,58),deliver,true).name="Deliver"
	else:
		button("I am on it",Rect2(290,212,200,58),func():closed.emit(),true).name="On"

func deliver():
	thanks=Quests.current(data,area,who).thanks
	given=game.deliver_quest(area,who)
	fill()

func button(words,rect,action,gold=false):
	var b=Style.button(box,words,action,gold)
	b.custom_minimum_size=Vector2.ZERO
	b.position=rect.position
	b.size=rect.size
	return b
