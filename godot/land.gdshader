shader_type spatial;
render_mode specular_disabled;
// Meadows, beaches and lake beds. Soft colours, quiet facets, and clouds passing over.
uniform sampler2D grain : filter_linear, repeat_enable;
varying float cloud;
// The same soft noise as before, but the four corners come from one look in the picture.
float noise(vec2 v) {
	vec2 a=floor(v),b=v-a;
	return texture(grain,(a+b*b*(3.-2.*b)+.5)/256.).r;
}
void vertex() {
	vec2 spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	cloud = 0.2 * smoothstep(0.52, 0.78, noise(spot * 0.055 + vec2(0.021, 0.013) * TIME));
}
void fragment() {
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = normalize(mix(NORMAL, face * sign(dot(face, VIEW)), 0.55));
	vec3 c = pow(COLOR.rgb, vec3(1.42));
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.9);
	ALBEDO = c * (1.0 - cloud) * COLOR.a;
	ROUGHNESS = 1.0;
}
