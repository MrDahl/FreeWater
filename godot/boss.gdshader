shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
// The three legends. Colours come with the vertices.
// UV: how far out on a limb (0 to 1), and its phase. UV2: how much it sways, and how: 0 tentacle, 1 tail, 2 wing.
uniform float glow=0.;
uniform float fury=0.; // 0 calm, 1 fighting

void vertex(){
	float t=UV.x;
	float pace=mix(1.,2.1,fury);
	float a=UV2.x*t*t*mix(1.,1.45,fury);
	if(UV2.y<.5)VERTEX+=a*vec3(sin(TIME*1.1*pace+UV.y-t*3.6),.45*sin(TIME*1.5*pace+UV.y*1.7-t*3.),cos(TIME*.9*pace+UV.y-t*3.2));
	else if(UV2.y<1.5)VERTEX.y+=a*sin(TIME*1.5*pace-t*1.6);
	else VERTEX+=a*vec3(0.,sin(TIME*1.1*pace),.55*cos(TIME*1.1*pace));
}

void fragment(){
	ALBEDO=COLOR.rgb*.8;
	ROUGHNESS=.62;
	SPECULAR=.35;
	// Wet skin catches the light along its edge.
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	EMISSION=COLOR.rgb*(rim*.28+glow);
}
