shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled;
// Broken rings of foam around something large that has just come up.
uniform float strength=0.;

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
	vec2 q=UV*2.-1.;
	float r=length(q);
	float a=atan(q.y,q.x);
	float torn=noise(vec2(a*5.+20.,r*9.-TIME*.9))*.6+noise(q*9.+TIME*.3+7.)*.4;
	float ring=smoothstep(.35,.62,r)*(1.-smoothstep(.66,.98,r));
	ALBEDO=vec3(.82,.91,.9);
	ALPHA=ring*smoothstep(.42,.68,torn)*.7*strength;
}
