extends Control
# The first thing he sees: everybody in one picture, and the name of the game.
# The phone shows the same picture as a still while the game loads (brand/splash.png).
signal closed
const Stage=preload("res://stage.gd")
const Style=preload("res://ui_style.gd")
var age=0.
var still=false # For the picture itself, without the words at the bottom
var tap
var picture=Stage.new()

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	picture.which="cover"
	picture.rise=0.
	add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.veil.hide() # The still picture was just there, so nothing fades
	words("FreeWater",Rect2(0,14,size.x,140),118,Style.HEAD,26)
	tap=words("Tap to go fishing",Rect2(0,size.y-78,size.x,50),32,Style.HEAD,9)
	tap.visible=not still

# The back button of the phone.
func back():get_tree().quit()

func words(text,rect,font_size,font,edge):
	var l=Label.new()
	l.text=text
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",Style.CREAM)
	l.add_theme_color_override("font_outline_color",Color("17414c"))
	l.add_theme_constant_override("outline_size",edge)
	l.add_theme_color_override("font_shadow_color",Color("0b222a66"))
	l.add_theme_constant_override("shadow_offset_y",int(edge*.3))
	l.add_theme_constant_override("shadow_outline_size",edge)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.position=rect.position
	l.size=rect.size
	return l

func _process(dt):
	age+=dt
	# A squarer screen sees more sky and water, so nobody at the sides is left out.
	picture.fov=rad_to_deg(2.*atan(tan(deg_to_rad(32.)/2.)*maxf(1.,2.2*size.y/size.x)))
	tap.modulate.a=smoothstep(.6,1.2,age)*(.88+.12*sin(age*2.6))

func _gui_input(event):
	if age>.5 and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		Style.tap()
		closed.emit()

func _unhandled_key_input(event):
	if age>.5 and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		closed.emit()
