shader_type spatial;
// Everything hard on a grown pet: horns and claws, feathers, glass wings, shells and drawn lines. UV2.x says which (pet_parts.gd hard_mesh).
render_mode cull_disabled, depth_draw_opaque, specular_disabled, ambient_light_disabled;
#include "res://shaders/made_pet.gdshaderinc"
uniform sampler2D swap : filter_nearest, repeat_disable;   // what a group's colors turn into, by lightness (made_pet.gd, swaps)
float lightness(vec3 c) { vec3 m = pow(max(vec3(dot(c, vec3(0.4122214708, 0.5363325363, 0.0514459929)), dot(c, vec3(0.2119034982, 0.6806995451, 0.1073969566)), dot(c, vec3(0.0883024619, 0.2817188376, 0.6299787005))), 0.0), vec3(1.0 / 3.0)); return dot(m, vec3(0.2104542553, 0.7936177850, -0.0040720468)); }
uniform vec3 gold_ = vec3(0.86, 0.56, 0.10); uniform vec3 mark_ = vec3(0.02, 0.05, 0.03);
uniform float flash = 0.0;                                    // a blow just landed
varying vec3 at; varying vec2 kd; varying float shine;
void vertex() { at = CUSTOM0.xyz; kd = UV2; }
float blade(float u) { return u < 0.28 ? mix(0.34, 1.0, u / 0.28) : (u < 0.72 ? mix(1.0, 0.86, (u - 0.28) / 0.44) : mix(0.86, 0.10, (u - 0.72) / 0.28)); }
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float px = length(fwidth(at)) * 0.7071; float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float form = view_form(NORMAL); vec3 c = COLOR.rgb * COLOR.rgb; shine = 0.0; float ink = 0.0; int g = int(kd.x * 0.1 + 0.02); float K = kd.x - 10.0 * float(g); float amt = 0.62;
	if (g > 0) { float l = clamp(lightness(c), 0.0, 1.0) * 31.0; int i = min(int(l), 30); vec4 q = mix(texelFetch(swap, ivec2(i, g), 0), texelFetch(swap, ivec2(i + 1, g), 0), l - float(i)); if (q.a > 0.5) c = q.rgb * q.rgb; }
	if (K < 0.5) { c = c * mix(0.62, 1.12, smoothstep(0.50, 0.56, form)); c = mix(c, c * 1.5 + 0.06, smoothstep(0.80, 0.84, form) * 0.8); ink = smoothstep(0.20, 0.12, abs(fract(UV.y * 9.0 + n3(at * 20.0) * 0.5) - 0.5)) * smoothstep(0.55, 0.35, form) * 0.7; amt = 0.45; }
	else if (K < 1.75) {                                  // each feather is a pane: deep at the root, clear toward the tip
		float w = abs(UV.x - 0.5) * 2.0; float u = UV.y; float id = kd.y; float r = w; if (K < 1.25) { r = w / blade(u); if (r > 1.0) discard; } c = vivid(c, 1.08) * (0.66 + 0.62 * id) * mix(0.62, 1.30, smoothstep(0.10, 0.85, u));
		ink = max(smoothstep(0.76, 0.90, r), smoothstep(0.90, 0.97, u)) * 0.97; ink = max(ink, smoothstep(0.09, 0.045, w) * step(u, 0.92) * 0.95); ink = max(ink, smoothstep(0.30, 0.10, abs(fract(u * 9.0 + w * 1.3) - 0.5)) * step(0.15, r) * 0.42 * step(px, 0.006)); form = mix(form, 0.80, 0.30); amt = 0.40;
	} else if (K < 2.5) {                                 // GLASS: clear panes with dark lead along the veins, thinner toward the edge
		float j = UV.x * 11.0; float r = UV.y; float vein = abs(fract(j) - 0.5) * 2.0; float ring = r * 3.4 + 0.35 * sin(j * 2.1); float cross_ = abs(fract(ring) - 0.5) * 2.0; float id = fract(sin(dot(vec2(floor(j), floor(ring) + kd.y * 7.0), vec2(12.99, 78.23))) * 43758.5); float width = mix(0.30, 0.13, r);
		c = vivid(c, 1.15) * (0.74 + 0.52 * id) * 1.10; ink = max(smoothstep(1.0 - width, 1.0 - width * 0.45, vein) * step(0.02, r), smoothstep(1.0 - width * 0.55, 1.0 - width * 0.2, cross_) * step(0.18, r)); ink = max(ink, smoothstep(0.955, 0.98, r)); ink = max(ink, smoothstep(0.985, 0.998, abs(UV.x * 2.0 - 1.0)));
		float sh = fract(id * 3.0 + at.z * 5.0 + at.x * 3.0); c = mix(c, min(c * 1.5 + 0.05, vec3(0.95)), (1.0 - ink) * smoothstep(0.62, 0.70, sh) * smoothstep(0.82, 0.74, sh) * 0.45); form = mix(0.52, 0.95, form); amt = 0.35;
	} else if (K < 3.5) { c = INK; amt = 0.0; }
	else if (K > 5.5 && K < 6.5) {                        // PROOF: a centipede's plate. One row of patches carries on over it, then a hard edge
		float u = UV.x; float t = UV.y; float au = abs(u); float edge = min(min((1.0 - au) * 0.9, (1.0 - t) * 0.55), 1.0); float nn = n3(at * 26.0) - 0.5; float cell = min(abs(au - 0.36 + nn * 0.04) * 1.4, 9.0); vec2 q = vec2((au < 0.36 ? u / 0.36 : (au - 0.68) / 0.32), (t - 0.52) / 0.42); float dm = max(abs(q.x) * 0.80 + abs(q.y) * 0.42, abs(q.y)) + nn * 0.10;
		vec3 G = c; float line_ = smoothstep(0.86, 0.80, dm); c = mix(gold_, mix(G, mark_, 0.12 + 0.5 * kd.y), line_); c = mix(c, mark_ * 0.8, smoothstep(0.46, 0.36, dm) * 0.75); ink = smoothstep(0.045, 0.02, abs(dm - 0.84)) * 0.85; ink = max(ink, smoothstep(0.050, 0.025, edge)); ink = max(ink, smoothstep(0.10, 0.0, t) * 0.8); c = mix(c, gold_, smoothstep(0.11, 0.085, edge) * (1.0 - ink) * 0.0);
		c = mix(c, min(c * 1.6 + 0.06, vec3(0.95)), smoothstep(0.80, 0.84, form) * smoothstep(0.95, 0.90, form) * 0.65); c = vivid(c, 1.12) * mix(0.72, 1.10, smoothstep(0.46, 0.52, form)); amt = 0.55; }
	else {                                                // a shell: plates drawn in ink, or a beetle's two wing cases
		vec2 q = UV + (vec2(n3(at * 14.0), n3(at * 14.0 + 7.0)) - 0.5) * 0.035; float r = length(UV); float w = 0.030; float ay = abs(q.y);
		if (K < 4.5) {
			float s = q.x * 2.4 + 0.5; float zig = abs(fract(s) - 0.5) * 2.0; float mid = 0.27 + 0.10 * (1.0 - zig); float across = abs(fract(s + 0.5) - 0.5) / 2.4; float seam = ay < mid ? min(across, mid - ay) : min(abs(fract(s) - 0.5) / 2.4, ay - mid);
			if (r > 0.90) { float k = abs(fract(atan(q.y, q.x) * 3.5014) - 0.5) / 3.5014; seam = min(k, r - 0.90); } else seam = min(seam, 0.90 - r);
			ink = smoothstep(w, w * 0.45, seam); ink = max(ink, smoothstep(0.012, 0.004, abs(seam - 0.075)) * 0.55 * step(px, 0.007)); c *= mix(0.80, 1.18, smoothstep(0.03, 0.12, seam));
		} else { ink = smoothstep(w * 0.9, w * 0.4, ay); ink = max(ink, smoothstep(0.16, 0.08, abs(fract(ay * 6.0) - 0.5)) * 0.45 * step(0.08, ay)); ink = max(ink, smoothstep(0.96, 0.99, r)); }
		c = vivid(c, 1.3) * mix(0.75, 1.08, smoothstep(0.46, 0.52, form)); c = mix(c, min(c * 1.7 + 0.06, vec3(0.95)), smoothstep(0.88, 0.91, form) * 0.7); }
	c *= min(1.0, 0.86 / max(max(c.r, c.g), max(c.b, 0.001))); float tone = clamp(form, 0.0, 1.0); c = mix(c, INK, dots(at, px, tone, face) * amt); c = mix(c, INK, clamp(ink, 0.0, 1.0) * 0.96); if (COLOR.a < 0.95) c = gild(c, abs(COLOR.a - 0.22) * 0.075, at, tone, shine); ALBEDO = mix(c, vec3(1.0, 0.95, 0.85), flash * 0.30);
}
void light() { DIFFUSE_LIGHT += two_tone(NORMAL, LIGHT, ATTENUATION, shine) * LIGHT_COLOR / PI * 0.86; }
