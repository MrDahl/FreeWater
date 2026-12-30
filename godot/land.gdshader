shader_type spatial;
render_mode specular_disabled;
// Meadows, beaches and lake beds. Soft colours, quiet facets, and clouds passing over.
varying vec2 spot;
float hash(vec2 v) { return fract(sin(dot(mod(v, 256.0), vec2(12.9898, 78.233))) * 4375.21); }
float noise(vec2 v) {
	vec2 a = floor(v), b = fract(v);
	b = b * b * (3.0 - 2.0 * b);
	return mix(mix(hash(a), hash(a + vec2(1, 0)), b.x), mix(hash(a + vec2(0, 1)), hash(a + 1.0), b.x), b.y);
}
void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = normalize(mix(NORMAL, face * sign(dot(face, VIEW)), 0.55));
	float cloud = smoothstep(0.52, 0.78, noise(spot * 0.055 + vec2(0.021, 0.013) * TIME));
	vec3 c = pow(COLOR.rgb, vec3(1.42));
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.9);
	ALBEDO = c * (1.0 - 0.2 * cloud);
	ROUGHNESS = 1.0;
}
