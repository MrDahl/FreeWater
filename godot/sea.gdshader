shader_type spatial;
render_mode unshaded, depth_draw_never;

uniform bool open_sea = false;
uniform float sea_time = 0.;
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
// Keep the casting plane flat. Cross swells carry broken crests shoreward.
// Broad moving showers follow the same wind, independent of the lighting clock.
vec3 offshore(vec2 pos, float depth, vec3 base, float detail) {
	float t=sea_time;
	float rain=smoothstep(.22,.86,sin(t*.096+pos.x*.057+pos.y*.031));
	float front=noise(pos*.084+vec2(.08,.02)*t);
	float phase=pos.y*1.9+pos.x*.52+1.65*t+front*2.4;
	float long_wave=sin(phase);
	float cross_wave=sin(pos.y*2.44-pos.x*.72+t*2.21);
	float swell=.68*long_wave+.32*cross_wave;
	float broken=smoothstep(.26,.64,detail+front*.64);
	float crest=smoothstep(.72,.99,swell)*broken;
	float wash=1.-smoothstep(.0,.022,abs(depth-.061-.028*long_wave));
	vec3 sea=base+vec3(.014,.054,.062)*swell;
	sea=mix(sea,vec3(.17,.32,.36),rain*(.16+.42*front));
	sea+=vec3(.60,.78,.72)*(crest*(.27+.24*rain)+wash*(.3+.36*front));
	// Short rain streaks fade with the passing shower.
	vec2 streak=pos*vec2(4.,1.4)+vec2(-2.2,-4.5)*t;
	float drop=step(.88,hash(floor(streak)))*(1.-smoothstep(.02,.09,abs(fract(streak.x)-.5)));
	return sea+vec3(.17,.22,.21)*drop*rain*smoothstep(.25,.5,fract(streak.y))*(1.-smoothstep(.5,.8,fract(streak.y)));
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
	if (open_sea) { ALBEDO=offshore(p,depth,ALBEDO,waves); }
	ALPHA=mix(.43,1.,smoothstep(.04,.77,depth+.04*waves));
}
