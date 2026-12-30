shader_type spatial;
render_mode unshaded, depth_draw_never;

uniform vec3 deep_color = vec3(.28,.43,.50);
uniform sampler2D bank_depth : filter_linear, repeat_disable;
uniform vec4 depth_rect;
varying vec2 p;

float hash(vec2 v) {
	return fract(sin(dot(mod(v,256.0),vec2(12.9898,78.233)))*4375.21);
}
float noise(vec2 v) {
	vec2 a=floor(v),b=fract(v);
	b=b*b*(3.0-2.0*b);
	return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),mix(hash(a+vec2(0,1)),hash(a+1.0),b.x),b.y);
}
void vertex() {
	p=VERTEX.xz;
}
void fragment() {
	float depth=texture(bank_depth,(p-depth_rect.xy)/depth_rect.zw).r;
	vec2 tile=p*1.1;
	float face=step(1.,fract(tile.x)+fract(tile.y));
	float facets=hash(floor(tile)+face)-.5;
	vec2 drift=p+vec2(.13,.08)*TIME;
	float waves=noise(drift*vec2(.85,1.9))-.5;
	float slope=smoothstep(.03,.94,depth+.045*waves+.035*facets);
	vec3 water=mix(vec3(.48,.65,.62),deep_color,slope);
	float ripple=depth+.012*waves+.009*sin(TIME*1.4+p.x*1.8+p.y);
	float foam=(1.-smoothstep(.001,.012,abs(ripple-.036)))*smoothstep(-.33,.25,waves);
	float glint=smoothstep(.87,.99,noise(drift*vec2(1.7,6.1))+.045*sin(TIME*1.7+p.x+p.y));
	ALBEDO=water+.034*facets+.043*waves+.21*foam+.12*glint;
	ALPHA=mix(.43,1.,smoothstep(.04,.77,depth+.04*waves));
}
