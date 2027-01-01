extends CanvasLayer
signal flashed(strength)
# Rain, snow, fog and lightning, laid over the finished picture. The rules are in weather.gd.
# One drawing for everything that falls, and one for the fog. In clear weather nothing is drawn at all.
const Weather=preload("res://weather.gd")
const Daytime=preload("res://daytime.gd")
const Quality=preload("res://quality.gd")
const DROPS=[150,260,380]
var drops=MultiMeshInstance2D.new()
var fog=ColorRect.new()
var flash=ColorRect.new()
var fall=0.
var thick=0.
var rock=0.
var tint=Color.WHITE
var clock=0.
var next_flash=8.
var dice=RandomNumberGenerator.new()

# The words first, then the material. The other way round everything is drawn white.
func skin(code):
	var shader=Shader.new()
	shader.code=code
	var material=ShaderMaterial.new()
	material.shader=shader
	return material

func _ready():
	layer=0
	dice.randomize()
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE
	drops.multimesh=MultiMesh.new()
	drops.multimesh.mesh=quad
	drops.multimesh.instance_count=DROPS[2]
	for i in DROPS[2]:drops.multimesh.set_instance_transform_2d(i,Transform2D())
	drops.material=skin("""
shader_type canvas_item;
render_mode unshaded;
uniform vec2 area = vec2(1152.0, 648.0);
uniform float clock = 0.0;
uniform float shown = 0.0;
uniform float snow = 0.0;
varying float strength;
float rnd(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
void vertex() {
	float i = float(INSTANCE_ID);
	float a = rnd(i + 1.0), b = rnd(i + 57.0), near = rnd(i + 113.0);
	vec2 room = area + vec2(240.0, 120.0);
	// Rain comes slanting and fast, the nearest fastest. Snow takes its time.
	vec2 speed = mix(vec2(-210.0, 1050.0) * (0.75 + 0.6 * near), vec2(-38.0, 74.0) * (0.7 + near), snow);
	vec2 at = mod(vec2(a, b) * room + speed * clock, room) - vec2(60.0, 60.0);
	at.x += snow * 14.0 * sin(clock * (0.7 + a) + i);
	vec2 size = mix(vec2(1.5 + near, 26.0 + 26.0 * near), vec2(3.5 + 5.0 * near), snow);
	vec2 down = normalize(speed);
	vec2 v = VERTEX * size;
	vec2 leaning = vec2(-down.y, down.x) * v.x + down * v.y;
	VERTEX = at + mix(leaning, v, snow);
	if (i >= shown) { VERTEX = vec2(-9000.0); }
	strength = mix(0.27 + 0.24 * near, 0.6 + 0.35 * near, snow);
}
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float soft = mix((1.0 - d.x * d.x) * (1.0 - d.y), 1.0 - smoothstep(0.55, 1.0, length(d)), snow);
	COLOR = vec4(mix(vec3(0.80, 0.90, 0.96), vec3(1.0), snow), strength * soft);
}
""")
	RenderingServer.canvas_item_set_custom_rect(drops.get_canvas_item(),true,Rect2(-100,-100,6000,4000))
	fog.material=skin("""
shader_type canvas_item;
render_mode unshaded;
uniform vec2 area = vec2(1152.0, 648.0);
uniform vec2 origin = vec2(0.0); // Where the middle of the water is on the screen
uniform vec2 me = vec2(0.5);
uniform float metre = 30.0;
uniform float clock = 0.0;
uniform float thick = 0.0;
uniform vec3 light = vec3(1.0);
uniform sampler2D grain : filter_linear, repeat_enable;
float noise(vec2 v) {
	vec2 a = floor(v), b = v - a;
	return texture(grain, (a + b * b * (3.0 - 2.0 * b) + 0.5) / 256.0).r;
}
void fragment() {
	vec2 p = UV * area;
	vec2 w = (p - origin) / metre * vec2(1.0, 1.5);
	float banks = 0.62 * noise(w * 0.13 + vec2(0.10, 0.03) * clock) + 0.38 * noise(w * 0.37 - vec2(0.06, 0.05) * clock);
	// He always sees what is close to him.
	float away = smoothstep(2.5, 11.0, length((p - me) / metre * vec2(1.0, 1.3)));
	COLOR = vec4(vec3(0.90, 0.93, 0.92) * light, thick * (0.08 + 0.68 * away * smoothstep(0.0, 0.85, banks)));
}
""")
	fog.material.set_shader_parameter("grain",Quality.grain())
	flash.color=Color(.93,.95,1.,0.)
	for sheet in [fog,drops,flash]:add_child(sheet)
	for sheet in [fog,flash]:
		sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE

# Everything slides over to the new weather in a few seconds. quick is for pictures and arrivals.
func tick(game,dt,quick=false):
	var look=Weather.LOOK[game.data.weather]
	var k=1. if quick else 1.-exp(-dt*.55)
	fall=lerpf(fall,look.fall,k)
	thick=lerpf(thick,look.fog,k)
	rock=lerpf(rock,look.rock,k)
	tint=tint.lerp(Color(look.tint),k)
	if look.tint=="ffffff" and tint.get_luminance()>.992:tint=Color.WHITE
	clock=fmod(clock+dt,3600.)
	var white=game.data.area==Weather.SNOW
	game.world.surface.set_shader_parameter("falling",0. if white or fall<.02 else fall)
	drops.visible=fall>.02
	fog.visible=thick>.02
	var view=fog.size
	if drops.visible:
		var m=drops.material
		m.set_shader_parameter("area",view)
		m.set_shader_parameter("clock",clock)
		m.set_shader_parameter("shown",DROPS[Quality.level]*fall)
		m.set_shader_parameter("snow",1. if white else 0.)
	if fog.visible:
		var cam=game.world.cam
		var m=fog.material
		m.set_shader_parameter("area",view)
		m.set_shader_parameter("metre",view.y/cam.size)
		m.set_shader_parameter("origin",cam.unproject_position(Vector3.ZERO))
		m.set_shader_parameter("me",cam.unproject_position(game.rod.stand if game.rod.state<game.Rod.WAIT else (game.rod.stand+game.rod.spot)/2.))
		m.set_shader_parameter("clock",clock)
		m.set_shader_parameter("thick",thick)
		# Fog is as dark as the night it lies in.
		var day=Daytime.tint(game.daylight.shown if game.daylight.shown>=0 else game.data.hour)
		m.set_shader_parameter("light",Vector3(day.r,day.g,day.b))
	# Far away, soft, and never more than one at a time.
	flash.color.a=move_toward(flash.color.a,0.,dt*.55)
	flash.visible=flash.color.a>0.
	if game.data.weather!=Weather.STORM or white:return
	next_flash-=dt
	if next_flash<0:
		next_flash=dice.randf_range(9.,26.)
		flash.color.a=dice.randf_range(.16,.3)
		flashed.emit(flash.color.a)
