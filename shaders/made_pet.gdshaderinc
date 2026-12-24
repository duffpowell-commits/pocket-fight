// WILDMADE'S LOCKED LOOK (Dec 24 2026), for pets grown on the device. Same ink, dots, two tones and gold as pet_six.gdshader,
// but nothing is read from picture sheets: color comes from where a point sits on the animal, lines from small marks lying on the skin.
uniform sampler3D grain_tex : filter_linear, repeat_enable;   // random lattice, made once in made_pet.gd
uniform sampler2D dot_tex : filter_linear_mipmap, repeat_enable; // distance to the nearest needle point
uniform float mark = 1.0;                                     // 1 up close; larger for the fight camera, so marks hold their size on screen
const vec3 INK = vec3(0.028, 0.018, 0.028);
const vec3 LUM = vec3(0.30, 0.59, 0.11);
float n3(vec3 p) { vec3 i = floor(p); vec3 f = p - i; f = f * f * (3.0 - 2.0 * f); return textureLod(grain_tex, (i + f + 0.5) / 32.0, 0.0).r; }
vec3 vivid(vec3 c, float s) { float l = dot(c, LUM); return max(vec3(0.0), vec3(l) + (c - l) * s); }
vec2 lay(vec3 at) { vec3 a = abs(normalize(cross(dFdx(at), dFdy(at)) + vec3(1e-9))); return a.x > a.y && a.x > a.z ? at.zy : (a.y > a.z ? at.xz : at.xy); }
float view_form(vec3 n) { return dot(n, normalize(vec3(-0.45, 0.75, 0.55))) * 0.5 + 0.5; }
// tattoo dots in soft steps: they touch in the dark and thin out toward the light
float dots(vec3 at, float px, float tone, float face) {
	float z = 0.0088 * mark; float s = texture(dot_tex, lay(at) / (z * 12.0)).r * 1.5; float fine = smoothstep(0.40, 0.85, px / z); float t6 = tone * 7.0; float step_ = (floor(t6) + smoothstep(0.25, 0.75, fract(t6))) / 7.0;
	float d = mix(tone, step_, 0.7) * 0.86 * (smoothstep(0.05, 0.42, face) * 0.5 + 0.5) + 0.15; float need = 0.27 + 0.40 * clamp(1.0 - s * 1.35, 0.0, 1.0); return 1.0 - mix(smoothstep(need - 0.045, need + 0.045, d), smoothstep(0.25, 0.75, d), fine);
}
// a raised gold seam with an ink rim. a = metres from the join
vec3 gild(vec3 c, float a, vec3 at, float tone, inout float shine) {
	a /= 0.10; float r = n3(at * 34.0) - 0.5; float w = (0.145 + 0.085 * r) * mark; float ed = abs(n3(at * 15.0 + 3.0) - 0.5) * 3.2; float run = smoothstep(0.75, 0.30, a / max(mark, 1.0) + 0.7 * (n3(at * 11.0) - 0.35)); float cr = smoothstep(0.13, 0.07, ed / mark) * run;
	float g = max(smoothstep(w, w - 0.05, a), cr); float rim = max(smoothstep(w + 0.075 * mark, w + 0.045 * mark, a), smoothstep(0.26, 0.18, ed / mark) * run); float ridge = max(smoothstep(w * 0.95, w * 0.15, a), cr * 0.7); float sh = clamp(ridge * 0.55 + (tone - 0.5) * 0.9 + 0.22 + 0.30 * (n3(at * 120.0) - 0.5), 0.0, 1.0);
	vec3 au = mix(mix(vec3(0.22, 0.085, 0.010), vec3(0.72, 0.36, 0.045), smoothstep(0.12, 0.40, sh)), vec3(1.0, 0.80, 0.36), smoothstep(0.58, 0.70, sh)); shine = g; return mix(mix(c, INK, rim), au, g);
}
vec3 two_tone(vec3 n, vec3 l, float att, float shine) { float sun = clamp(dot(n, l) * 0.5 + 0.5, 0.0, 1.0) * mix(0.55, 1.0, att); return mix(mix(vec3(0.74, 0.63, 0.72), vec3(0.95), shine), vec3(1.06), smoothstep(0.48, 0.52, sun)); }
