shader_type spatial;
render_mode unshaded,shadows_disabled;
// Calm water for the scenes. Brighter far away, with small waves and the light of the sky lying on it.
uniform vec3 near_color:source_color=vec3(.2,.42,.48);
uniform vec3 far_color:source_color=vec3(.6,.75,.75);
uniform vec3 shine:source_color=vec3(1.,.9,.7);
uniform vec2 lamp=vec2(0.,-60.); // What is mirrored: a sun on the horizon or a fire on the shore
uniform float lamp_wide=3.;
uniform float shine_amount=.6;
uniform float reach=40.; // How far out the water has taken the colour of the sky
uniform float swell=0.;
varying vec3 at;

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

void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y+=swell*(sin(w.x*.35+TIME*.8)+sin(w.z*.5-TIME*.9+w.x*.15));
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	float away=length(at-CAMERA_POSITION_WORLD);
	float t=clamp(away/reach,0.,1.);
	float a=noise(at.xz*vec2(.55,1.9)+vec2(TIME*.16,TIME*.22));
	float b=noise(at.xz*vec2(1.5,4.6)-vec2(TIME*.24,-TIME*.13));
	float wave=a*.6+b*.4;
	vec3 c=mix(near_color,far_color,pow(t,.8));
	c*=.9+.24*wave+swell*.25*sin(at.z*.5-TIME*.9+at.x*.15);
	c=mix(c,c*1.35+.05,smoothstep(.68,.8,wave)*(1.-t)*.55);
	// A broken path of light towards the one who looks
	vec2 eye=CAMERA_POSITION_WORLD.xz;
	vec2 way=normalize(lamp-eye);
	vec2 q=at.xz-eye;
	float side=abs(dot(q,vec2(-way.y,way.x)));
	float along=dot(q,way);
	float path=(1.-smoothstep(0.,lamp_wide*(.35+away*.035),side))*step(0.,along)*smoothstep(length(lamp-eye)+lamp_wide,length(lamp-eye)-1.,along);
	c+=shine*shine_amount*path*smoothstep(.5,.72,wave+.16*path);
	ALBEDO=c;
	ROUGHNESS=1.;
}
