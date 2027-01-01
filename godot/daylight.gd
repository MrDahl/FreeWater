extends CanvasLayer
# Dawn, dusk and night, laid over the finished picture as one tinted sheet with holes of light in it.
# Nothing in the world needs to know, so water, land and boats can be redrawn freely.
const Daytime=preload("res://daytime.gd")
const Quests=preload("res://quests.gd")
const MOST=10
const SMALL=6. # The light is soft, so it is worked out on a sheet this many times smaller
var sheet=TextureRect.new()
var small=SubViewport.new()
var lights=ColorRect.new()
var paint=ShaderMaterial.new()
var shown=-1. # The hour on screen. It runs quickly through the hours he spent by the fire.
var time=0.

func _ready():
	layer=0
	small.disable_3d=true
	small.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(small)
	small.add_child(lights)
	add_child(sheet)
	sheet.texture=small.get_texture()
	sheet.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	sheet.stretch_mode=TextureRect.STRETCH_SCALE
	sheet.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var over=CanvasItemMaterial.new()
	over.blend_mode=CanvasItemMaterial.BLEND_MODE_MUL
	sheet.material=over
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	paint.shader=Shader.new()
	paint.shader.code="""
shader_type canvas_item;
render_mode unshaded;
uniform vec3 tint = vec3(1.0);
uniform vec2 area = vec2(1152.0, 648.0);
uniform int count = 0;
uniform vec4 lights[10]; // x, y, radius, strength
void fragment() {
	vec2 p = UV * area;
	float lit = 0.0;
	for (int i = 0; i < count; i++) {
		vec2 d = (p - lights[i].xy) * vec2(1.0, 1.35);
		float k = max(0.0, 1.0 - dot(d, d) / (lights[i].z * lights[i].z));
		lit += k * k * lights[i].w;
	}
	COLOR = vec4(mix(tint, vec3(1.0, 0.95, 0.82), min(lit, 1.0)), 1.0);
}
"""
	lights.material=paint

func tick(game,dt):
	time+=dt
	var hour=game.data.hour
	if shown<0:shown=hour
	var gap=fposmod(hour-shown,24.)
	shown=hour if gap<.05 or gap>23.9 else fposmod(shown+minf(gap,dt*(3.+gap*1.6)),24.)
	var tone=Daytime.tint(shown)*game.showers.tint
	sheet.visible=tone!=Color.WHITE
	small.render_target_update_mode=SubViewport.UPDATE_ALWAYS if sheet.visible else SubViewport.UPDATE_DISABLED
	if not sheet.visible:return
	var fit=Vector2i((sheet.size/SMALL).ceil())
	if small.size!=fit:
		small.size=fit
		lights.size=fit
	var dark=Daytime.dark(shown)
	var cam=game.world.cam
	var view=sheet.size
	var metre=view.y/cam.size
	var list=PackedVector4Array()
	if dark>0:
		for l in lamps(game):
			var p=cam.unproject_position(l[0])
			var far=l[1]*metre
			if list.size()<MOST and Rect2(Vector2.ZERO,view).grow(far).has_point(p):list.append(Vector4(p.x,p.y,far,l[2]*dark))
	paint.set_shader_parameter("tint",Vector3(tone.r,tone.g,tone.b))
	paint.set_shader_parameter("area",view)
	paint.set_shader_parameter("count",list.size())
	list.resize(MOST)
	paint.set_shader_parameter("lights",list)

# Everything that shines, as [place, reach in metres, strength]. The most important first.
func lamps(game):
	var rod=game.rod
	var list=[[rod.stand+Vector3.UP,7.5 if game.data.up.get("lamp",0)>0 else 4.2,.85]]
	if rod.state>game.Rod.AIM:list.append([rod.spot,3.4,.8])
	# The legends shine a little from below, so he can tell who is coming before the bite.
	if game.data.area==4:
		if rod.boss!=null:list.append([rod.boss.pos+Vector3.UP*2.5*rod.boss.model.up,9.5,.75+.1*sin(time*1.3)])
	if game.data.area==0:
		var flicker=.12*sin(time*7.)+.07*sin(time*12.3)
		list.append([preload("res://lakeside.gd").FIRE+Vector3.UP*.6,6.+flicker*2.,.95+flicker*.4])
		list.append([Vector3(-3,1.8,-3.4),3.6 if game.data.up.get("hut",0)==0 else 5.,.7])
		if game.data.levels[2]>0:list.append([Vector3(-11.5,6.5,-5.7),9.,.9])
	# The lighthouse in Freewater harbour.
	if game.data.area==4:list.append([Vector3(-10,7.1,-2.14),9.+sin(time*.9),1.])
	for home in game.life.HOMES.get(int(game.data.area),[]):list.append([home[1],3.8,.75])
	for i in game.people.spots.size():
		var cargo=Quests.PEOPLE[game.data.area][i].boat[2]
		var strong=cargo in ["lanterns","beacon"]
		list.append([game.people.spots[i]+Vector3.UP*1.8,6.5 if strong else 4.3,.9 if strong else .7])
	return list
