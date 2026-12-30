extends Control
# One fish drawn to fit this control. Unknown fish show only a silhouette.
const Art=preload("res://fish_art.gd")
var area=0
var id=0
var unknown=false
var stretch_to=1.0 # Smaller catches are drawn a little smaller

func _init():
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _draw():
	var box=Rect2(Vector2.ZERO,size)
	box=box.grow_individual(-size.x*(1-stretch_to)/2,-size.y*(1-stretch_to)/2,-size.x*(1-stretch_to)/2,-size.y*(1-stretch_to)/2)
	Art.paint(self,area,id,box,Color("8f8a70") if unknown else null)
