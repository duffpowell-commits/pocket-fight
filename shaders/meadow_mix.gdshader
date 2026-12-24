shader_type spatial;
// The field in the locked look: three flat greens with hand-cut edges, and ink dots where a patch goes dark.
render_mode ambient_light_disabled, specular_disabled;
uniform bool dots = true;                    // low graphics leaves them out
varying vec2 w;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
vec2 h2(vec2 p) { return vec2(h(p), h(p + 7.7)); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float a = n(w * 0.55) * 0.62 + n(w * 1.9) * 0.30 + n(w * 8.0) * 0.08; float px = length(fwidth(w)); float near = 0.0;
	vec3 light = vec3(0.330, 0.400, 0.120); vec3 mid = vec3(0.185, 0.275, 0.085); vec3 deep = vec3(0.085, 0.140, 0.055); float m = 0.0;
	if (dots) { near = smoothstep(0.022, 0.009, px); vec2 q = w / 0.040; vec2 i = floor(q); float b = 9.0; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 c = i + vec2(float(x), float(y)); b = min(b, length(q - c - 0.2 - 0.6 * h2(c))); } m = clamp(1.0 - b * 1.3, 0.0, 1.0); }
	vec3 c = mix(mid, light, smoothstep(0.52, 0.535, a)); float k = smoothstep(0.40, 0.18, a);              // k = how deep into a dark patch
	float full = k * 0.85; c = mix(c, deep, mix(full * 0.6, step(1.0 - k * 0.95, m * 0.9 + 0.05) * 0.85, near)); ALBEDO = c;
}
void light() { DIFFUSE_LIGHT += mix(vec3(0.20, 0.18, 0.28), vec3(1.0), smoothstep(0.45, 0.55, ATTENUATION)) * LIGHT_COLOR / PI * 0.86; }
