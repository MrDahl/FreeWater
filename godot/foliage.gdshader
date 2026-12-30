shader_type spatial;
render_mode specular_disabled, cull_disabled;
// Everything that grows. UV.x says how far a point swings in the wind.
// Each plant gets its own touch of colour from where it stands.
varying vec3 shade;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float own = fract(sin(dot(at.xz, vec2(12.99, 78.23))) * 43.7);
	float gust = 0.6 + 0.4 * sin(TIME * 0.37 + at.x * 0.06);
	float swing = sin(TIME * 1.35 + at.x * 0.31 + at.z * 0.22 + VERTEX.y * 0.6) * gust + 0.35 * sin(TIME * 3.1 + own * 6.0 + VERTEX.x * 2.0);
	VERTEX.x += UV.x * swing;
	VERTEX.z += UV.x * swing * 0.45;
	shade = COLOR.rgb * mix(vec3(0.9, 0.93, 0.9), vec3(1.1, 1.06, 0.98), own);
}
void fragment() {
	vec3 c = pow(shade, vec3(1.42));
	ALBEDO = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.8);
	// The painted normals already point outward, whichever side is seen.
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ROUGHNESS = 1.0;
}
