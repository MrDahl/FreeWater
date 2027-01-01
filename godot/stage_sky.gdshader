shader_type spatial;
render_mode unshaded,fog_disabled,shadows_disabled,depth_draw_never;
// The painted sky behind a scene: colours from top to horizon, a sun or moon, stars and slow clouds.
uniform vec3 top:source_color=vec3(.4,.6,.8);
uniform vec3 low:source_color=vec3(.9,.85,.7);
uniform float horizon=.45; // Where the sky ends, as a share of the picture from its top
uniform vec2 sun=vec2(.7,.3);
uniform vec3 sun_color:source_color=vec3(1.,.9,.7);
uniform float sun_size=.05;
uniform float glow=.6;
uniform float crescent=0.;
uniform float stars=0.;
uniform float clouds=.5;
uniform float wide=1.8;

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
	vec2 p=vec2(UV.x*wide,UV.y);
	float h=clamp(UV.y/horizon,0.,1.);
	vec3 c=mix(top,low,pow(h,1.35));
	vec2 s=vec2(sun.x*wide,sun.y);
	float d=distance(p,s);
	// Long soft clouds
	float n=noise(p*vec2(2.2,8.)+vec2(TIME*.006,0.))*.6+noise(p*vec2(5.5,19.)+vec2(TIME*.011,3.))*.4;
	float puff=smoothstep(.5,.82,n)*clouds*smoothstep(0.,.25,h)*(1.-.5*h);
	c=mix(c,mix(low,vec3(1.),.45),puff*.75);
	c+=sun_color*glow*(.42*exp(-d*d*9.)+.3*exp(-d*3.4));
	float ball=1.-smoothstep(sun_size-.0025,sun_size+.0025,d);
	float bite=1.-smoothstep(sun_size-.0025,sun_size+.0025,distance(p,s+vec2(.42,-.28)*sun_size*2.));
	c=mix(c,sun_color,ball*(1.-bite*crescent));
	if(stars>0.){
		vec2 g=p*46.;
		vec2 cell=floor(g);
		float r=hash(cell+7.);
		vec2 at=vec2(hash(cell+1.3),hash(cell+4.1))*.7+.15;
		float twinkle=.65+.35*sin(TIME*(1.+2.*r)+r*40.);
		float star=(1.-smoothstep(.02,.02+.07*r,distance(fract(g),at)))*step(.72,r)*twinkle;
		c+=vec3(1.,.97,.88)*star*stars*(1.-h*.9)*(1.-ball);
	}
	ALBEDO=c;
}
