extends Control
# Line tension meter shown during a fight.
const Style=preload("res://ui_style.gd")
var value = 0.0
var running = false
var metres = 0.0
var shown = 0.0
var hook = Style.icon("fish")

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(460, 100)

func pill(rect, color, left=true, right=true):
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.corner_radius_top_left = 13 if left else 0
	s.corner_radius_bottom_left = 13 if left else 0
	s.corner_radius_top_right = 13 if right else 0
	s.corner_radius_bottom_right = 13 if right else 0
	draw_style_box(s, rect)

func _draw():
	shown = lerpf(shown, value, .35)
	var danger = running or value > .8
	var plate = Style.skin("fbf1d8", 22)
	plate.border_color = Color("dd5b3c") if danger else Color("d3bd8a")
	plate.set_border_width_all(4 if danger else 0)
	plate.border_width_bottom = 5
	draw_style_box(plate, Rect2(Vector2.ZERO, size))
	var text = "LET GO!" if danger else ("Hold to pull it in" if value < .6 else "Careful...")
	draw_string(Style.HEAD, Vector2(24, 38), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color("c9402a") if danger else Style.INK)
	draw_string(Style.HEAVY, Vector2(size.x - 124, 37), "%.0f m" % metres, HORIZONTAL_ALIGNMENT_RIGHT, 100, 23, Color("7b6c48"))
	var bar = Rect2(24, 55, size.x - 48, 26)
	var zones = [[0.0, .6, "7fb56c"], [.6, .8, "f0b443"], [.8, 1.0, "dd5b3c"]]
	for i in 3:
		var z = zones[i]
		var faint = Color(z[2]).lerp(Color("efe0b9"), .62)
		pill(Rect2(bar.position.x + bar.size.x * z[0], bar.position.y, bar.size.x * (z[1] - z[0]), bar.size.y), faint, i == 0, i == 2)
		var stop = clampf(shown, z[0], z[1])
		if shown > z[0] + .005: pill(Rect2(bar.position.x + bar.size.x * z[0], bar.position.y, bar.size.x * (stop - z[0]), bar.size.y), Color(z[2]), i == 0, i == 2 and shown >= 1)
	draw_rect(Rect2(bar.position + Vector2(8, 4), Vector2(bar.size.x - 16, 4)), Color(1, 1, 1, .22))
	# The fish on the line shows where it stands.
	var at = Vector2(bar.position.x + bar.size.x * clampf(shown, 0, 1), bar.get_center().y)
	draw_circle(at + Vector2(0, 2), 21, Color("0b222a33"), true, -1, true)
	draw_circle(at, 20, Color("dd5b3c") if danger else Style.INK, true, -1, true)
	draw_circle(at, 17, Color("fff6e0"), true, -1, true)
	draw_texture_rect(hook, Rect2(at - Vector2(13, 13), Vector2(26, 26)), false)
