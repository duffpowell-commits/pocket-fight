shader_type spatial;
// The stream: flat panes of blue-green like the wings' glass, with lead-dark ripples that drift along and a cream line where it meets the bank.
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
varying vec2 w;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float side = abs(UV.y * 2.0 - 1.0); vec2 q = vec2(w.x * 0.55 - TIME * 0.35, UV.y * 5.0);
	float a = n(q * vec2(1.0, 1.2) + n(q * 0.7) * 1.5); vec3 deep = vec3(0.035, 0.150, 0.165); vec3 mid = vec3(0.070, 0.255, 0.250); vec3 light = vec3(0.190, 0.430, 0.360);
	vec3 c = mix(deep, mid, smoothstep(0.36, 0.38, a)); c = mix(c, light, smoothstep(0.64, 0.66, a) * (1.0 - smoothstep(0.75, 0.85, side)));
	float line = 1.0 - smoothstep(0.012, 0.030, abs(fract(a * 3.0 + 0.1) - 0.5) * 0.35); c = mix(c, vec3(0.030, 0.045, 0.060), line * 0.55 * smoothstep(0.95, 0.80, side));
	float bank = side + (n(w * 3.0) - 0.5) * 0.14; c = mix(c, vec3(0.78, 0.74, 0.55), smoothstep(0.86, 0.88, bank) * (1.0 - smoothstep(0.92, 0.94, bank))); c = mix(c, vec3(0.045, 0.040, 0.055), smoothstep(0.935, 0.95, bank));
	ALBEDO = c;
}
void light() { DIFFUSE_LIGHT += mix(vec3(0.45, 0.42, 0.55), vec3(1.0), smoothstep(0.45, 0.55, ATTENUATION)) * LIGHT_COLOR / PI * 0.86; }
