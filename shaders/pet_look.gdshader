shader_type spatial;
// WILDMADE'S LOOK (Duff, Dec 24 2026, "take number 6 ... improve the details"): flat cartoon colour, tattoo dots, brush lines that draw each animal's own coat, a clean pen for folds and edges, glass in the wings, gold where two animals meet.
// Every mark is read off the pet's own sheets, so it sits where that animal is and rides on the body.
render_mode cull_disabled, depth_draw_opaque, specular_disabled, ambient_light_disabled;
uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool part = false;                   // a wing: its own sheet times the point's colour
uniform bool plain = false;                  // claws, hooves, tusks, whiskers: the point's colour alone
const vec3 LUM = vec3(0.30, 0.59, 0.11);
vec2 rnd2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
vec3 to_lin(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 vivid(vec3 c, float s) { float l = dot(c, LUM); return max(vec3(0.0), vec3(l) + (c - l) * s); }
uniform sampler2D ink_tex : filter_linear_mipmap_anisotropic, repeat_disable;     // r line, g pane edge, b pane id, a distance from a join
uniform sampler2D ink2_tex : filter_linear_mipmap_anisotropic, repeat_disable;    // r pen line, g comb, b shade under the next lock, a light streak
uniform float mark = 1.0;                    // 1 up close; larger for the fight camera, so marks and gold hold their size on screen
uniform float lod_base = 1.6;
uniform float feathered = 0.0;               // a wing made of feather blades
uniform float moth = 0.0;                    // a moth or butterfly wing with its own ink sheet
uniform int detail = 2;                       // 2 all of it, 1 no dots, 0 colour, lines and gold only: for phones that struggle
uniform vec3 raw = vec3(0.0);                // legs, neck, claws or snout: 1 = broken, the skin there is raw
uniform float flash = 0.0;                   // a blow just landed
#include "res://shaders/scars.gdshaderinc"
varying vec3 at; varying vec3 way; varying float shine;
const vec3 INK = vec3(0.028, 0.018, 0.028);
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
vec2 lay() { vec3 a = abs(way); return a.x > a.y && a.x > a.z ? at.zy : (a.y > a.z ? at.xz : at.xy); }
float stipple(vec2 p, float size) { p /= size; vec2 i = floor(p); float b = 9.0; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 c = i + vec2(float(x), float(y)); b = min(b, length(p - c - 0.2 - 0.6 * rnd2(c + 41.0))); } return b; }
float blade(float u) { return u < 0.28 ? mix(0.34, 1.0, u / 0.28) : (u < 0.72 ? mix(1.0, 0.86, (u - 0.28) / 0.44) : mix(0.86, 0.10, (u - 0.72) / 0.28)); }
void vertex() { at = CUSTOM0.xyz; way = CUSTOM1.xyz; }
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float same = log2(float(textureSize(color_tex, 0).x) / 2048.0); float far = log2(mark); vec4 k = vec4(0.0, 1.0, 0.5, 1.0); vec4 q = vec4(0.0); vec3 c; float px = length(fwidth(at));
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float form = dot(NORMAL, normalize(vec3(-0.45, 0.75, 0.55))) * 0.5 + 0.5; float pane = 0.0;
	if (plain) {                                       // claws, hooves, antlers, tusks: two flat tones and a streak
		c = to_lin(COLOR.rgb); c = c * mix(0.62, 1.10, smoothstep(0.50, 0.56, form)); c = mix(c, c * 1.5 + 0.06, smoothstep(0.80, 0.84, form) * 0.8);
	} else if (part && moth > 0.5) {
		c = vivid(mix(textureLod(color_tex, UV, 1.2).rgb, textureLod(color_tex, UV, 4.6).rgb, 0.30), 1.75) * 1.05; k = textureLod(ink_tex, UV, 0.0); pane = 1.0;
		c *= (0.72 + 0.46 * k.b) * (0.74 + 0.42 * smoothstep(0.05, 0.75, k.g)); form = mix(0.50, 0.95, form);
	} else if (part) {                                 // each feather is a pane: deep at the root, clear toward the tip
		float w = abs(fract(UV.x * 4.0) - 0.5) / 0.46; float u = clamp((UV.y - 0.02) / 0.96, 0.0, 1.0); float r = w / blade(u); float strip = floor(UV.x * 4.0); float id = h3(vec3(strip, floor(COLOR.r * 140.0), floor(COLOR.g * 90.0)));
		c = vivid(textureLod(color_tex, UV, 1.6).rgb * sqrt(to_lin(COLOR.rgb)), 1.45); c *= (0.66 + 0.62 * id) * mix(0.62, 1.30, smoothstep(0.10, 0.85, u)); c = mix(c, c * vec3(1.25, 0.92, 0.55), 0.55 * id);
		k.r = max(smoothstep(0.76, 0.90, r), smoothstep(0.90, 0.96, u)) * 0.97; k.r = max(k.r, smoothstep(0.09, 0.045, w) * step(u, 0.92) * (strip < 1.5 ? 0.95 : 0.55)); k.r = max(k.r, smoothstep(0.30, 0.10, abs(fract(u * 9.0 + w * 1.3) - 0.5)) * step(0.15, r) * (strip < 1.5 ? 0.42 : 0.0));
		q.b = smoothstep(0.42, 0.10, u) * 0.8; q.a = smoothstep(0.30, 0.10, abs(r - 0.45)) * smoothstep(0.40, 0.6, u) * smoothstep(0.95, 0.8, u) * step(0.5, fract(id * 7.0)); form = mix(form, 0.80, 0.30); pane = 0.5;
	} else {
		c = textureLod(color_tex, UV, max(lod_base + same, 0.0)).rgb; float l = sqrt(max(dot(c, LUM), 0.0001)); float s5 = l * 5.0; float m = (floor(s5) + smoothstep(0.40, 0.60, fract(s5))) / 5.0; c = vivid(c * (m * m + 0.004) / max(l * l, 0.004), 1.28);
		k = texture(ink_tex, UV); q = texture(ink2_tex, UV);
	}
	c *= min(1.0, 0.84 / max(max(c.r, c.g), max(c.b, 0.001)));
	float dark = smoothstep(0.16, 0.05, dot(c, LUM)) * (plain ? 0.0 : 1.0);      // a dark coat: its lines turn light, like a scratched board, or they'd vanish
	// VOLUME: every lock, scale and feather is a little darker where it slides under the next and carries one streak of light
	c *= 1.0 - 0.34 * q.b * (1.0 - 0.6 * dark); c = mix(c, min(c * 1.45 + 0.03, vec3(0.95)), q.a * 0.62 * smoothstep(0.35, 0.70, form));
	// DOTS in soft steps
	float tone = clamp(form, 0.0, 1.0); float t6 = tone * 7.0; float step_ = (floor(t6) + smoothstep(0.25, 0.75, fract(t6))) / 7.0; 
	if (detail > 1) {
		float edge = smoothstep(0.05, 0.42, face); float z = 0.0088 * mark; float s = stipple(lay(), z); float fine = smoothstep(0.40, 0.85, px / z);
	float d = mix(tone, step_, 0.7) * 0.86 * (edge * 0.5 + 0.5) + 0.15; float need = 0.27 + 0.40 * clamp(1.0 - s * 1.35, 0.0, 1.0); float dk = 1.0 - mix(smoothstep(need - 0.045, need + 0.045, d), smoothstep(0.25, 0.75, d), fine);
	c = mix(c, INK, dk * (part ? 0.40 : 0.62) * (1.0 - 0.75 * dark));
	} else c *= mix(0.62, 1.06, step_);
	// SOLID BLACK only where no light reaches, its edge combed into strokes along the body
	float solid = (part || plain) ? 0.0 : smoothstep(0.0, 0.035, (0.27 - tone) - (1.0 - q.g) * 0.10); c = mix(c, INK, solid * (1.0 - dark));
	// BRUSH draws the coat, PEN draws the folds and edges
	float v = part && moth > 0.5 ? k.r : (part ? k.r : max(textureLod(ink_tex, UV, max(1.1 + same + far * 0.6, 0.0)).r * 1.18, 0.0)); float swell = n3(at * 20.0); float dry = detail > 0 ? n3(at * vec3(300.0, 70.0, 210.0)) : 1.0;
	float n = mix(0.30, 0.44, tone) + (swell - 0.5) * 0.20 + 0.05 * far; float line = smoothstep(n - 0.05, n + 0.06, v) * mix(1.0, smoothstep(0.16, 0.34, dry), smoothstep(0.50, 0.90, tone) * 0.40); if (plain) line = 0.0;
	line = max(line, smoothstep(0.30, 0.52, q.r)); vec3 lc = mix(INK, vivid(c, 1.2) * 2.6 + vec3(0.045, 0.055, 0.085), dark * 0.85); c = mix(c, lc, clamp(line, 0.0, 1.0) * mix(0.96, 0.80, dark));
	// GLASS: lead along the veins, tapering to the edge
	if (moth > 0.5 && part) { float lead = smoothstep(0.26, 0.14, k.g) * (0.55 + 0.45 * smoothstep(0.02, 0.10, textureLod(ink_tex, UV, 4.0).g)); c = mix(c, INK, lead); c = mix(c, min(c * 1.5 + 0.05, vec3(0.95)), (1.0 - lead) * smoothstep(0.62, 0.70, fract(k.b * 3.0 + at.y * 5.0 + at.z * 3.0)) * smoothstep(0.82, 0.74, fract(k.b * 3.0 + at.y * 5.0 + at.z * 3.0)) * 0.35); }
	// GOLD: a raised seam with an ink rim, bright along its ridge, and a few cracks running out of it
	shine = 0.0;
	if (!part && !plain) {
		float r = n3(at * 34.0) - 0.5; float w = (0.145 + 0.085 * r) * mark; float run = smoothstep(0.60, 0.30, k.a / max(mark, 1.0) + 0.7 * (n3(at * 11.0) - 0.35)); float cr = smoothstep(0.13, 0.08, k.g / mark) * run; float g = max(smoothstep(w, w - 0.05, k.a), cr); float rim = max(smoothstep(w + 0.075 * mark, w + 0.045 * mark, k.a), smoothstep(0.24, 0.17, k.g / mark) * run);
		float ridge = max(smoothstep(w * 0.95, w * 0.15, k.a), cr * 0.7); float sh = clamp(ridge * 0.55 + (form - 0.5) * 0.9 + 0.22 + 0.30 * (n3(at * 120.0) - 0.5), 0.0, 1.0);
		vec3 au = mix(mix(vec3(0.22, 0.085, 0.010), vec3(0.72, 0.36, 0.045), smoothstep(0.12, 0.40, sh)), vec3(1.0, 0.80, 0.36), smoothstep(0.58, 0.70, sh)); c = mix(c, INK, rim); c = mix(c, au, g); shine = g;
	}
	// A BROKEN PART: raw red with scratches across it, drawn like everything else
	if (!part && !plain && raw != vec3(0.0)) {
		float w = max(max(UV2.x, 0.0) * raw.x, max(max(-UV2.x, 0.0) * raw.y, UV2.y * raw.z)); float torn = n3(at * vec3(26.0, 60.0, 26.0)); float open = smoothstep(0.42, 0.48, w + (torn - 0.5) * 0.7);
		vec3 red = mix(vec3(0.30, 0.012, 0.016), vec3(0.62, 0.050, 0.040), step(0.5, form + (torn - 0.5) * 0.5)); float cut = smoothstep(0.10, 0.04, abs(fract((at.y * 0.8 + at.z) * 17.0 + torn * 0.6) - 0.5));
		c = mix(c, mix(red, INK, cut * 0.9), open); c = mix(c, INK, open * (1.0 - smoothstep(0.50, 0.58, w + (torn - 0.5) * 0.7)));
	}
	if (scars > 0 && !part && !plain) c = scarred(c, scar(at, mark), INK, form);
	ALBEDO = mix(c, vec3(1.0, 0.95, 0.85), flash * 0.30);
}
void light() {
	float sun = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0) * mix(0.55, 1.0, ATTENUATION); float s = smoothstep(0.48, 0.52, sun);
	DIFFUSE_LIGHT += mix(mix(vec3(0.74, 0.63, 0.72), vec3(0.95), shine), vec3(1.06), s) * LIGHT_COLOR / PI * 0.86;
}
