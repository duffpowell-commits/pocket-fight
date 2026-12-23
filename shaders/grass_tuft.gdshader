shader_type spatial;
render_mode cull_disabled;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	VERTEX.x += sin(TIME * 1.7 + at.x * 1.3 + at.z) * 0.018 * COLOR.r;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	ALBEDO = mix(vec3(0.10, 0.16, 0.045), vec3(0.42, 0.47, 0.15), COLOR.r);
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
