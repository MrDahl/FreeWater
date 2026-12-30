extends Control
# Who asked for what, and the torn map. Drag the pieces you have been given into place.
signal closed
const Quests=preload("res://quests.gd")
const Fish=preload("res://fish.gd")
const Progress=preload("res://progress.gd")
const Style=preload("res://ui_style.gd")
const Book=preload("res://book.gd")
const Face=preload("res://people_art.gd")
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
	Book.paper(page,Rect2(Vector2.ZERO,page.size),26,Color("e4d6b4"))
	Book.text(page,Fish.PLACES[area],Rect2(28,10,300,56),28,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	Book.text(page,"In Freewater they call you: "+Quests.RANKS[clampi(data.chapter,0,6)],Rect2(330,10,600,56),18,Book.FAINT)
	var back=Style.button(page,"Back",func():closed.emit(),true)
	back.position=Vector2(966,10)
	back.size=Vector2(112,56)
	setup_board(page)
	for who in 3:person(page,who,Rect2(696,78+who*177,382,169))

func setup_board(page):
	status=Book.text(page,"",Rect2(28,520,648,80),20,Book.INK)
	Book.paper(page,Rect2(20,72,664,448),10,Color("8a7048"))
	page.add_child(board)
	board.position=Vector2(28,80)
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
	var p=Book.paper(page,rect,16,Color("f6eedb"))
	var face=Control.new()
	face.mouse_filter=Control.MOUSE_FILTER_IGNORE
	face.clip_contents=true
	p.add_child(face)
	face.position=Vector2(8,8)
	face.size=Vector2(112,rect.size.y-10)
	face.draw.connect(func():Face.paint(face,someone.face,Rect2(Vector2.ZERO,face.size)))
	Book.text(p,someone.name,Rect2(128,10,246,32),23,Book.INK,HORIZONTAL_ALIGNMENT_LEFT)
	Book.text(p,someone.who,Rect2(128,40,246,24),15,Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
	var quest=Quests.current(data,area,who)
	var words="Both favours done. Thank you!"
	var tone=Color("4f7347")
	if quest!=null and not Quests.active(data,area,who):
		words="Has something to ask you."
		tone=Book.RUST
	elif quest!=null:
		var have=mini(Quests.have(data,area,who),Quests.need(quest))
		words=Quests.task(quest,area)+"\n"+("Done! Sail over and tell." if Quests.done(data,area,who) else "%d of %d"%[have,Quests.need(quest)])
		if not Quests.done(data,area,who):tone=Book.INK
	var note=Book.text(p,"",Rect2(128,72,246,60),18,tone,HORIZONTAL_ALIGNMENT_LEFT)
	note.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	note.custom_minimum_size=Vector2(246,60)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.text=words
	note.size=Vector2(246,60)
	var step=Quests.state(data,area,who)[0]
	Book.text(p,"%d of 2 map pieces"%step,Rect2(128,rect.size.y-32,246,24),15,Book.FAINT,HORIZONTAL_ALIGNMENT_LEFT)
