shader_type spatial;
// Soft painted grass ground: three greens in big and small patches.
varying vec2 w;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float a = n(w * 0.45) * 0.6 + n(w * 1.7) * 0.4;
	float b = n(w * 9.0) * 0.6 + n(w * 31.0) * 0.4;
	vec3 c = mix(vec3(0.115, 0.185, 0.050), vec3(0.235, 0.300, 0.085), a);
	ALBEDO = c * (0.72 + 0.5 * b);
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
