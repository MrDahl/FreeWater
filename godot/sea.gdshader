shader_type spatial;
render_mode unshaded, depth_draw_never;

uniform bool open_sea = false;
uniform float sea_time = 0.;
uniform vec3 deep_color = vec3(.28,.43,.50);
uniform sampler2D bank_depth : filter_linear, repeat_disable;
uniform vec4 depth_rect;
uniform sampler2D grain : filter_linear, repeat_enable;
uniform bool sparkle = true;
uniform float falling = 0.;
// Broad, slow things are worked out at the corners of the sheet, not at every point.
varying vec2 p;
varying vec2 warp;
varying float cloud;
varying float front;

float hash(vec2 v) {
	return texelFetch(grain,ivec2(mod(v,256.)),0).r;
}
// The same soft noise as before, but the four corners come from one look in the picture.
float noise(vec2 v) {
	vec2 a=floor(v),b=v-a;
	return texture(grain,(a+b*b*(3.-2.*b)+.5)/256.).r;
}
// Where drops have just landed: one small ring in each square, at its own time and place.
float landed(vec2 q) {
	vec2 cell=floor(q);
	float own=hash(cell);
	float age=fract(TIME*1.3+own*7.);
	vec2 o=fract(q)-.5-.5*(vec2(hash(cell+37.),hash(cell+91.))-.5);
	return step(own,.25+.75*falling)*(1.-age)*smoothstep(.06,.0,abs(length(o)-.04-.24*age));
}
// Keep the casting plane flat. Cross swells carry broken crests shoreward.
// Broad moving showers follow the same wind, independent of the lighting clock.
vec3 offshore(vec2 pos, float depth, vec3 base, float detail) {
	float t=sea_time;
	float rain=smoothstep(.22,.86,sin(t*.096+pos.x*.057+pos.y*.031));
	float phase=pos.y*1.9+pos.x*.52+1.65*t+front*2.4;
	float long_wave=sin(phase);
	float cross_wave=sin(pos.y*2.44-pos.x*.72+t*2.21);
	float swell=.68*long_wave+.32*cross_wave;
	float broken=smoothstep(.26,.64,detail+front*.64);
	// Foam is torn into thin streaks, and gathers in some places more than others.
	float lace=noise(pos*vec2(1.15,4.6)+vec2(.35,.9)*t);
	float crest=smoothstep(.62,.97,swell)*broken*smoothstep(.45,.85,lace)*smoothstep(.3,.75,noise(pos*.17+5.));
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
	// The sheet follows the boat, but the waves stay where they are on the map.
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	warp=.18*vec2(noise(p*.31),noise(p*.31+7.));
	cloud=.13*smoothstep(.52,.78,noise(p*.055+vec2(.021,.013)*TIME));
	front=open_sea?noise(p*.084+vec2(.08,.02)*sea_time):0.;
}
void fragment() {
	float depth=texture(bank_depth,(p-depth_rect.xy)/depth_rect.zw).r;
	// Broad, quiet facets like folded paper, lit from one side.
	vec2 slow=p+vec2(.10,.06)*TIME;
	vec2 tile=vec2(p.x+.5*p.y,p.y*.87)*.46+warp;
	float face=step(1.,fract(tile.x)+fract(tile.y));
	float own=hash(floor(tile)*2.+face);
	float facets=(own-.5)*(.75+.25*sin(TIME*.5+own*6.3));
	vec2 drift=p+vec2(.13,.08)*TIME;
	float waves=noise(drift*vec2(.55,1.3))-.5;
	float slope=smoothstep(.05,.95,depth+.05*waves+.02*facets);
	vec3 shallow=mix(vec3(.62,.70,.60),deep_color*1.2+vec3(.06,.10,.06),smoothstep(.0,.5,depth+.03*waves));
	vec3 water=mix(shallow,deep_color,slope);
	float ripple=depth+.012*waves+.010*sin(TIME*1.1+p.x*1.1+p.y*.7);
	float foam=(1.-smoothstep(.001,.011,abs(ripple-.022)))*smoothstep(-.38,.2,waves);
	foam+=.45*(1.-smoothstep(.001,.009,abs(ripple-.085)))*smoothstep(-.05,.35,waves);
	// Long soft streaks, and here and there a wink of sun.
	float glint=0.;
	float wink=0.;
	if (sparkle) {
		glint=smoothstep(.80,.98,noise(slow*vec2(.9,4.6))+.04*sin(TIME*1.3+p.x+p.y));
		wink=smoothstep(.955,.99,noise(slow*vec2(5.3,9.1)+TIME*.35))*smoothstep(.1,.4,depth);
	}
	ALBEDO=(water+(open_sea?.03:.065)*facets+.035*waves)*(1.-cloud)+vec3(.34,.35,.32)*foam+.075*glint+.3*wink;
	if (open_sea) { ALBEDO=offshore(p,depth,ALBEDO,waves); }
	if (falling>0.) { ALBEDO+=vec3(.30,.34,.34)*landed(p*1.9)*smoothstep(.02,.1,depth); }
	ALPHA=mix(.1,1.,smoothstep(.0,.72,depth+.03*waves))+.6*foam;
}
