shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// UV encodes bend amplitude and phase. The centre stays over the bite target.
void vertex() {
	float phase = TIME * 2.2 - UV.y;
	VERTEX.xz += UV.x * vec2(sin(phase), 0.52 * cos(phase));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = 0.82;
}
