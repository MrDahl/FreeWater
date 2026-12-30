shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled;
// The foam behind the boat: two soft arms that spread and break up, and churned water between them.
uniform float strength=0.;
uniform float run=0.;

float hash(vec2 p){
	p=fract(p*vec2(.1031,.1030));
	p+=dot(p,p.yx+33.33);
	return fract((p.x+p.y)*p.x);
}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}

void fragment(){
	// x goes across in metres, and far from the stern (0) to where it is gone (1).
	float x=(UV.x-.5)*6.;
	float far=UV.y;
	vec2 q=vec2(x*1.9+17.,far*13.-run*4.5+40.);
	float torn=noise(q)*.6+noise(q*2.3)*.4;
	float arm=.55+far*1.75;
	float wide=.13+far*.34;
	float arms=1.-smoothstep(wide*.3,wide,abs(abs(x)-arm+(torn-.5)*.3));
	float churn=(1.-smoothstep(.1,.62,abs(x)))*(1.-smoothstep(.05,.6,far));
	float foam=arms*smoothstep(.2+far*.35,.55+far*.35,torn)+churn*smoothstep(.42,.75,torn)*.8;
	ALBEDO=vec3(.8,.89,.87);
	ALPHA=clamp(foam,0.,1.)*.62*strength*smoothstep(0.,.07,far)*(1.-smoothstep(.45,1.,far));
}
