extends Control
# Who asked for what, and the torn map. Drag the pieces you have been given into place.
signal closed
const Quests=preload("res://quests.gd")
const Fish=preload("res://fish.gd")
const Progress=preload("res://progress.gd")
const Style=preload("res://ui_style.gd")
const Book=preload("res://book.gd")
const Face=preload("res://people_art.gd")
const Favour=preload("res://favour.gd")
const MapArt=preload("res://map_art.gd")
const SCALE=.9
const CELL=Vector2(240,240)
var game
var data
var area=0
var board=Control.new()
var loose={} # piece number: where it lies now
var shapes=[]
var nodes={}
var dragging=-1
var grip=Vector2.ZERO
var status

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
	page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	page.size=Vector2(1100,616)
	page.position=(size-page.size)/2
	Book.sheet(page,Fish.PLACES[area])
	Book.text(page,"In Freewater they call you: "+Quests.RANKS[clampi(data.chapter,0,6)],Rect2(330,9,600,56),18,Color("cfe0cf"))
	var back=Style.button(page,"Back",func():closed.emit(),true)
	back.custom_minimum_size=Vector2.ZERO
	back.position=Vector2(966,9)
	back.size=Vector2(112,54)
	setup_board(page)
	for who in 3:person(page,who,Rect2(696,86+who*175,382,167))

func setup_board(page):
	status=Book.text(page,"",Rect2(28,532,648,76),20,Book.INK)
	Book.paper(page,Rect2(20,84,664,448),10,Color("8a7048"))
	page.add_child(board)
	board.position=Vector2(28,92)
	board.size=MapArt.SIZE*SCALE
	board.gui_input.connect(drag)
	var view=SubViewport.new()
	view.size=Vector2i(MapArt.SIZE)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	view.disable_3d=true
	var paper=Control.new()
	paper.size=MapArt.SIZE
	paper.draw.connect(func():MapArt.paint(paper,area+1))
	view.add_child(paper)
	add_child(view)
	for i in 6:shapes.append(outline(i))
	# Faint slots show where the pieces belong.
	var slots=Control.new()
	slots.mouse_filter=Control.MOUSE_FILTER_IGNORE
	slots.scale=Vector2.ONE*SCALE
	board.add_child(slots)
	slots.draw.connect(func():
		slots.draw_rect(Rect2(Vector2.ZERO,MapArt.SIZE),Color("b89f70"))
		for s in shapes:
			var ring=s.duplicate()
			ring.append(s[0])
			slots.draw_polyline(ring,Color("9a8055"),2,true))
	var dice=RandomNumberGenerator.new()
	dice.seed=area*9+1
	for i in 6:
		var middle=(cell(i)+Vector2(.5,.5))*CELL
		# Every loose piece gets its own wrong place, so none hides another.
		var lie=(cell((i+2)%6)+Vector2(.5,.5))*CELL+Vector2(dice.randf_range(-22,22),dice.randf_range(-22,22))
		if not Quests.owns(data,area,i):continue
		var node=Node2D.new()
		node.scale=Vector2.ONE*SCALE
		board.add_child(node)
		var shadow=Polygon2D.new()
		shadow.polygon=shapes[i]
		shadow.color=Color(.1,.07,.03,.35)
		shadow.position=Vector2(5,7)
		node.add_child(shadow)
		var skin=Polygon2D.new()
		skin.polygon=shapes[i]
		skin.uv=shapes[i]
		skin.texture=view.get_texture()
		node.add_child(skin)
		var rim=Line2D.new()
		rim.points=shapes[i]
		rim.closed=true
		rim.width=2
		rim.default_color=Color("6b5128")
		node.add_child(rim)
		nodes[i]=node
		if Quests.placed(data,area,i):lay(i)
		else:
			loose[i]=lie-middle
			node.position=loose[i]*SCALE
			node.z_index=1
	tell()

func cell(i):
	return Vector2(i%3,i/3)

# Six pieces with real knobs. Neighbours share the same edge.
func outline(i):
	var a=cell(i)*CELL
	var b=a+CELL
	var points=PackedVector2Array()
	side(points,a,Vector2(b.x,a.y),0 if i<3 else [1,-1,1][i%3])
	side(points,Vector2(b.x,a.y),b,0 if i%3==2 else [1,-1,-1,1][i%3+(i/3)*2])
	side(points,b,Vector2(a.x,b.y),0 if i>2 else -[1,-1,1][i%3])
	side(points,Vector2(a.x,b.y),a,0 if i%3==0 else -[1,-1,-1,1][i%3-1+(i/3)*2])
	return points

func side(points,a,b,knob):
	points.append(a)
	if knob==0:return
	var along=(b-a).normalized()
	var out=along.rotated(-PI/2)*knob
	var middle=(a+b)/2
	for k in 13:
		var t=lerpf(-2.45,2.45,k/12.)
		points.append(middle+out*(20+cos(t)*26)+along*sin(t)*26)

func drag(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			var p=event.position/SCALE
			for i in loose:
				if Geometry2D.is_point_in_polygon(p-loose[i],shapes[i]):
					dragging=i
					grip=p-loose[i]
			if dragging>=0:nodes[dragging].z_index=2
		elif dragging>=0:
			var i=dragging
			dragging=-1
			nodes[i].z_index=1
			if loose[i].length()<62:
				Quests.place(data,area,i)
				loose.erase(i)
				lay(i)
				game.piece_placed(area)
				tell()
	elif event is InputEventMouseMotion and dragging>=0:
		loose[dragging]=(event.position/SCALE-grip).clamp(-MapArt.SIZE,MapArt.SIZE)
		nodes[dragging].position=loose[dragging]*SCALE

func lay(i):
	nodes[i].position=Vector2.ZERO
	nodes[i].z_index=0
	nodes[i].get_child(0).hide()

func tell():
	var n=Quests.pieces(data,area)
	if Quests.complete(data,area):status.text=Quests.MAPS[area]+" is whole again!"
	elif not loose.is_empty():status.text="Drag the piece to where it fits." if loose.size()==1 else "Drag the pieces to where they fit."
	else:status.text="%s   •   %d of 6 pieces\nHelp the people on the water to find the rest."%[Quests.MAPS[area],n]

func person(page,who,rect):
	var someone=Quests.PEOPLE[area][who]
	var p=Book.paper(page,rect,16,Color("fcf5e3"))
	var face=Control.new()
	face.mouse_filter=Control.MOUSE_FILTER_IGNORE
	face.clip_contents=true
	p.add_child(face)
	face.position=Vector2(8,8)
	face.size=Vector2(112,rect.size.y-10)
	face.draw.connect(func():Face.paint(face,someone.face,Rect2(Vector2.ZERO,face.size)))
	Book.name_of(p,someone.name,Rect2(128,8,246,30),22,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	var quest=Quests.current(data,area,who)
	if quest==null or not Quests.active(data,area,who):
		Book.text(p,someone.who,Rect2(128,36,246,24),15,Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
		Book.text(p,"Both favours done. Thank you!" if quest==null else "Wants to ask you something.",Rect2(128,66,246,30),17,Color("4f7347") if quest==null else Book.RUST,HORIZONTAL_ALIGNMENT_LEFT)
		if quest!=null and area==data.area and data.boat:visit(p,who,"Sail over",Rect2(128,104,150,50))
		return
	# A picture, a count, and a word about how.
	var need=Quests.need(quest)
	var have=mini(Quests.have(data,area,who),need)
	var done=Quests.done(data,area,who)
	Book.paper(p,Rect2(128,42,104,72),12,Color("dcebe4"))
	Favour.picture(p,quest,area,Rect2(133,46,94,62))
	var title=Book.text(p,"",Rect2(242,40,134,46),16,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	title.custom_minimum_size=Vector2(134,46)
	title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	title.text=Quests.task(quest,area)
	title.size=Vector2(134,46)
	Favour.count(p,have,need,Rect2(242,90,74 if need>5 else 130,22))
	if need>5:Book.text(p,"%d/%d"%[have,need],Rect2(322,88,54,26),16,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	if done and area==data.area:visit(p,who,"Sail over and tell",Rect2(128,120,240,40))
	else:
		var help=Book.text(p,"",Rect2(128,118,246,42),14,Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
		help.custom_minimum_size=Vector2(246,42)
		help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		help.text="Done! Sail over and tell." if done else Favour.how(quest,area,data)
		help.size=Vector2(246,42)

func visit(p,who,words,rect):
	var b=Style.button(p,words,func():
		closed.emit()
		game.call_on(who),true)
	b.name="Visit%d"%who
	b.custom_minimum_size=Vector2.ZERO
	b.add_theme_font_size_override("font_size",17)
	b.position=rect.position
	b.size=rect.size
