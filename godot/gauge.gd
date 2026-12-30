extends Control
# Line tension meter shown during a fight.
var value = 0.0
var running = false
var metres = 0.0

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(460, 92)

func _draw():
	var plate = StyleBoxFlat.new()
	plate.bg_color = Color("093b49ee")
	plate.set_corner_radius_all(20)
	draw_style_box(plate, Rect2(Vector2.ZERO, size))
	var font = get_theme_default_font()
	var danger = running or value > .8
	var text = "LET GO!" if danger else ("Hold to pull it in" if value < .6 else "Careful...")
	draw_string(font, Vector2(22, 36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("ffb09c") if danger else Color("fffbec"))
	draw_string(font, Vector2(size.x - 122, 36), "%.0f m" % metres, HORIZONTAL_ALIGNMENT_RIGHT, 100, 25, Color("fffbec"))
	var bar = Rect2(22, 52, size.x - 44, 22)
	draw_rect(bar, Color("052631"))
	for zone in [[0.0, .6, "57c785"], [.6, .8, "ffd05a"], [.8, 1.0, "f2553a"]]:
		var stop = clampf(value, zone[0], zone[1])
		var faint = Color(zone[2])
		faint.a = .25
		draw_rect(Rect2(bar.position.x + bar.size.x * zone[0], bar.position.y, bar.size.x * (zone[1] - zone[0]), bar.size.y), faint)
		if value > zone[0]: draw_rect(Rect2(bar.position.x + bar.size.x * zone[0], bar.position.y, bar.size.x * (stop - zone[0]), bar.size.y), Color(zone[2]))
	draw_rect(Rect2(bar.position.x + bar.size.x * clampf(value, 0, 1) - 3, bar.position.y - 5, 6, bar.size.y + 10), Color.WHITE)
