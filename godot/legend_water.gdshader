shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// UV encodes bend amplitude and phase. The centre stays over the bite target.
void vertex() {
	float phase = TIME * 2.2 - UV.y;
	VERTEX.xz += UV.x * vec2(sin(phase), 0.52 * cos(phase));
}

void fragment() {
	// Only a shape in the deep, until it bites.
	ALBEDO = mix(vec3(.01, .05, .09), COLOR.rgb, .12);
	ALPHA = 0.62;
}
