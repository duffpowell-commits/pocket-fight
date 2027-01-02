shader_type spatial;
// The skin of a hand-shaped pet: every animal's markings keep their pattern. Otherwise made_pet.gdshader: the skin of a pet grown on the device, and (marks = true) the locks, scales and feathers that lie on it.
render_mode cull_disabled, depth_draw_opaque, specular_disabled, ambient_light_disabled;
#include "res://shaders/made_pet.gdshaderinc"
#include "res://shaders/scars.gdshaderinc"
uniform bool marks = false;
uniform vec3 Hb; uniform vec3 Hl; uniform vec3 Hm; uniform vec3 Bb; uniform vec3 Bl; uniform vec3 Bm; uniform vec3 Tb; uniform vec3 Tl; uniform vec3 Tm;   // head, body, tail: coat, belly, markings
uniform vec4 Hc; uniform vec4 Bc; uniform vec4 Tc;            // fur, scale, feather, gloss
uniform vec4 Hp; uniform vec4 Bp; uniform vec4 Tp;            // stripe, spot, diamond, dark back
uniform vec3 fq; uniform float line; uniform vec4 facem;      // facem: disc, mask, patch, unused
uniform vec3 pc; uniform float tip; uniform float sock; uniform vec4 joined;   // joined: head, tail, feet, ears come from another animal
uniform float ankle = 0.12;
uniform vec3 zone = vec3(0.0); uniform vec4 edge = vec4(-9.0, 99.0, 0.16, 0.3);      // markings of the front, middle and last animal: 0 plain, 1 patches, 2 diamonds, 3 flecks. Where the front one ends, where the last begins, and how far each runs into the next
uniform vec2 trousers = vec2(0.0);     // an owl's barred legs behind this x
uniform float patchy = 0.0;      // a giraffe's own patches are the dark part of its coat
uniform float big = 1.0;     // under 1: fewer, larger diamonds
uniform vec4 disc = vec4(0.0); uniform float tear = 0.0; uniform float facekind = 0.0; uniform float knee = 0.2;      // an owl's round face (where, how wide), a fox's dark line from eye to lip, how high the stockings go
uniform vec3 raw = vec3(0.0);                                 // wounds: legs, neck, snout (beast.gd)
uniform float flash = 0.0;                                    // a blow just landed
varying vec3 at; varying float ey; varying vec4 v1; varying vec4 v2; varying vec4 v3; varying vec2 kd; varying float shine;
float h1(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
void vertex() {
	at = CUSTOM0.xyz; ey = CUSTOM0.w; v1 = CUSTOM1; v2 = CUSTOM2; v3 = CUSTOM3; kd = UV2;
	if (marks) { vec3 e = normalize((inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz - VERTEX); VERTEX += e * 0.0035; }     // a hair closer to you, so the skin never swallows it
}

// One net of patches from head to tail. q = steps along the back, steps round it (ten to a turn). Centres sit on a diamond grid; `loose` pulls
// them about: 1 gives a giraffe's crooked patches, 0 a snake's even diamonds. x = how far to the nearest edge, y = which patch, z = to its middle.
vec3 net(vec2 q, float loose) {
	vec2 b = floor(q); vec2 c1 = vec2(0.0); vec2 c2 = vec2(0.0); float d1 = 9.0; float d2 = 9.0; float id = 0.0;
	for (int x = -2; x <= 2; x++) for (int y = -2; y <= 2; y++) {
		vec2 g = b + vec2(float(x), float(y)); if (abs(mod(g.x + g.y, 2.0) - 0.0) > 0.5) continue; float r = h1(vec3(g.x, mod(g.y, 10.0), 5.0));
		vec2 p = g + (vec2(r, fract(r * 57.0)) - 0.5) * 1.25 * loose - q; float d = dot(p, p); if (d < d1) { d2 = d1; c2 = c1; d1 = d; c1 = p; id = r; } else if (d < d2) { d2 = d; c2 = p; } }
	return vec3(dot((c1 + c2) * 0.5, normalize(c2 - c1)), id, sqrt(d1));
}
vec3 net3(vec3 q) {      // the same on legs and face, where there is no along and round
	vec3 b = floor(q); vec3 c1 = vec3(0.0); vec3 c2 = vec3(0.0); float d1 = 9.0; float d2 = 9.0; float id = 0.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 g = b + vec3(float(x), float(y), float(z)); float r = h1(g + 9.0); vec3 p = g + 0.5 + (vec3(r, fract(r * 57.0), fract(r * 131.0)) - 0.5) * 0.8 - q; float d = dot(p, p); if (d < d1) { d2 = d1; c2 = c1; d1 = d; c1 = p; id = r; } else if (d < d2) { d2 = d; c2 = p; } }
	return vec3(dot((c1 + c2) * 0.5, normalize(c2 - c1)), id, sqrt(d1));
}
// metres from the line where f passes zero
float fc_(float k) { return 1.0 - step(0.5, abs(k - 1.0)); }
float seam(float f, float px) { return abs(f) * px / max(fwidth(f), 1e-5); }
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float px = length(fwidth(at)) * 0.7071; float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0); float form = view_form(NORMAL); float tone = clamp(form, 0.0, 1.0); shine = 0.0;
	// THE MARK'S OWN SHAPE first: most of a lock of fur is see-through
	float inkv = 0.0; float under = 0.0; float streak = 0.0; float K = floor(kd.x + 0.5);
	if (marks) {
		float t = UV.x; float w = UV.y; float rnd = kd.y; float aw = max(fwidth(w), 0.001);
		if (K < 0.5 || K > 4.5) {                                  // a lock: a pointed blade, inked at its tip and edges
			float wp = sqrt(max(1.0 - pow(abs(2.0 * pow(t, 0.8) - 1.0), 1.25), 0.0)); float r = abs(w) / max(wp, 0.02); if (r > 1.0) discard;
			float ti = smoothstep(0.38, 0.85, t); float thick = (0.13 + 0.10 * ti) * (0.8 + 0.4 * rnd) + aw * 0.8; float e = (1.0 - r) * wp; inkv = smoothstep(thick, thick * 0.55, e) * (0.42 + 0.58 * ti) * smoothstep(0.10, 0.36, t);
			{ float o = 0.55 * (rnd - 0.5); inkv = max(inkv, smoothstep(0.07 + aw, 0.02, abs(w - o * (1.0 - 0.55 * t))) * smoothstep(0.45, 0.62, t) * smoothstep(0.98, 0.84, t) * (0.25 + 0.45 * fract(rnd * 7.3))); }
			streak = smoothstep(0.22, 0.05, abs(w + 0.12)) * smoothstep(0.46, 0.66, t) * smoothstep(0.98, 0.84, t) * step(0.45, rnd); under = smoothstep(0.55, 0.15, t);
		} else if (K < 1.5) {                                      // a scale: a full diamond, heavy at the back edge, with a keel
			float g = abs(w) + abs(2.0 * t - 1.0) * 0.96; if (g > 1.0) discard; float u = t - 0.5; float th = 0.15 + 0.12 * smoothstep(-0.2, 0.5, u) + aw * 0.6; inkv = smoothstep(1.0 - th, 1.0 - th * 0.55, g); inkv = max(inkv, smoothstep(0.09 + aw, 0.03, abs(w)) * smoothstep(-0.30, -0.12, u) * smoothstep(0.32, 0.10, u) * 0.75);
			under = smoothstep(0.34, 0.05, t) * 0.9; streak = exp(-pow((w - 0.22) / 0.16, 2.0) - pow((u + 0.08) / 0.18, 2.0));
		} else if (K < 2.5) {                                      // a feather: a rounded blade with a shaft and barbs
			float wp = sqrt(max(1.0 - pow(abs(2.0 * pow(t, 0.8) - 1.0), 3.2), 0.0)); float r = abs(w) / max(wp, 0.02); if (r > 1.0) discard; inkv = smoothstep(0.74 - aw, 0.90, r); inkv = max(inkv, smoothstep(0.10 + aw, 0.04, abs(w)) * smoothstep(0.15, 0.3, t) * smoothstep(0.96, 0.85, t)); inkv = max(inkv, smoothstep(0.30, 0.10, abs(fract(t * 9.0 + abs(w) * 1.3) - 0.5)) * step(0.18, r) * 0.42 * step(aw, 0.12));
			under = smoothstep(0.60, 0.25, t); streak = smoothstep(0.26, 0.08, abs(abs(w) - 0.42)) * smoothstep(0.5, 0.7, t) * smoothstep(0.98, 0.86, t);
		} else {                                                   // a crease in bare skin
			float r = abs(w + 0.35 * sin(t * 3.1 + rnd * 6.0)); inkv = smoothstep(0.30 * sin(3.14159 * t) + aw, 0.05, r) * step(0.25, rnd);
		}
		float bare = smoothstep(0.0, 0.35, ey) ; if (K > 4.5) bare = 1.0; if (K < 0.5 || (K > 2.5 && K < 3.5)) { float swell = n3(at * 20.0); float n = mix(0.24, 0.52, tone) + (swell - 0.5) * 0.22; float dry = n3(at * vec3(300.0, 210.0, 70.0)); inkv = smoothstep(n - 0.05, n + 0.06, inkv * bare) * mix(1.0, smoothstep(0.14, 0.34, dry), smoothstep(0.55, 0.92, tone) * 0.40); if (inkv < 0.35 && streak * step(K, 0.5) < 0.5) discard; }
	}
	vec2 cut = scars > 0 ? scar(at, mark) : vec2(0.0); if (marks && cut.x + cut.y > 0.3) discard;      // nothing grows back over a scar
	// WHOSE COAT IS THIS, and what is painted on it. Colors: one palette, the leader's. Markings: each animal's own, and they run on into the next.
	float n = n3(at * 9.0) - 0.5; float n2 = n3(at * 26.0) - 0.5; float m = v3.z; float leg = v1.w; float ear = v3.y; float up = v1.y; float a = atan(v1.z, up); float L = step(0.5, leg);
	float ff = edge.x - m + n * 0.10 + n2 * 0.03; float fr_ = m - edge.y + n * 0.10 + n2 * 0.03; float hw = max(step(0.0, ff), step(0.5, v2.w) * step(v2.x, 9.0)) * (1.0 - L); float tw = step(0.0, fr_) * (1.0 - L); float face_ = smoothstep(-1.25, -0.75, v2.x + v2.z * 0.35) * step(0.4, v2.w);
	vec3 G = mix(mix(Bb, Tb, tw), Hb, hw); vec3 l = mix(mix(Bl, Tl, tw), Hl, hw); vec3 D = mix(mix(Bm, Tm, tw), Hm, hw); vec4 cc = mix(mix(Bc, Tc, tw), Hc, hw);
	float s1 = smoothstep(edge.x - edge.z, edge.x + edge.z, m); float s2 = smoothstep(edge.y - edge.w, edge.y + 0.05, m); s2 = max(s2 * smoothstep(-0.4, 0.5, up + s2 * 0.9), tw); vec3 isn = step(vec3(0.5), zone) * step(zone, vec3(2.5)); vec3 lz = step(zone, vec3(1.5)) * 0.95;
	float pr = mix(mix(isn.x, isn.y, s1), isn.z, s2) * (1.0 - L * step(zone.y, 1.5) * step(1.5, zone.z)); float wsum = isn.x * (1.0 - s1) * (1.0 - s2) + isn.y * s1 * (1.0 - s2) + isn.z * s2; float loose = wsum > 0.001 ? (lz.x * isn.x * (1.0 - s1) * (1.0 - s2) + lz.y * isn.y * s1 * (1.0 - s2) + lz.z * isn.z * s2) / wsum : 0.0; float dia = 1.0 - loose / 0.95;
	float arm_ = smoothstep(1.12, 1.40, abs(v1.z)) * (1.0 - leg) * (1.0 - step(0.5, v2.w)); pr *= 1.0 - arm_;      // the arm of a wing wears the plain coat
	float aa = clamp(px * 12.0, 0.015, 0.10);
	// the plain coat: pale underneath, dark stockings, a dark line down the back
	float bib = smoothstep(-0.18, -0.42, up + n * 0.5 - 0.25 * hw) * (1.0 - leg) * (1.0 - tw * step(1.5, zone.z)) * (1.0 - step(0.5, face_)); vec3 c = mix(G, l, bib * 0.95); c = mix(c, D, smoothstep(0.80, 0.98, up + n * 0.3) * mix(mix(Bp.w, Tp.w, tw), Hp.w, hw) * 0.55 * (1.0 - leg) * (1.0 - arm_) * (1.0 - step(0.5, face_)));
	c = mix(c, D, smoothstep(knee + 0.16, knee - 0.02, at.z + n * 0.22) * leg * clamp(sock, 0.0, 1.0) * 0.95); c = mix(c, l, leg * clamp(-sock, 0.0, 1.0) * smoothstep(knee + 0.2, knee, at.z + n * 0.2));
	if (trousers.x > 0.5) { float q = L * step(at.x, trousers.y); c = mix(c, mix(l, D, smoothstep(0.20, 0.12, abs(fract(at.z * 15.0 + abs(n2) * 0.8 + abs(fract(at.x * 13.0) - 0.5) * 0.7) - 0.5)) * 0.85), q * smoothstep(edge.w * 0.0 + 0.56, 0.44, at.z + n * 0.12)); }
	c = mix(c, tip > 0.0 ? D : l, smoothstep(0.70, 0.76, v3.w + n * 0.16 + n2 * 0.10) * tw * step(edge.y, 90.0) * abs(tip)); if (edge.y > 90.0) c = mix(c, tip > 0.0 ? D : l, smoothstep(0.66, 0.72, v3.w + n * 0.16 + n2 * 0.10) * v3.x * abs(tip));
	// the net: patches or diamonds, shrinking to nothing where a plain coat takes over
	float gf = fc_(facekind) * step(0.5, face_); if (gf > 0.5) { pr = 1.0 - smoothstep(0.05, 0.62, v2.x + n * 0.3); pr *= 1.0 - ear; loose = 0.95; dia = 0.0; }
	if (pr > 0.02 && (face_ < 0.5 || gf > 0.5)) {
		vec2 q2 = vec2(v1.x * big, a * 1.5915494 * big + 1000.0) + vec2(n2 * 0.30, n * 0.45) * (1.0 - dia * 0.85); vec3 w = net(q2, loose); if (L > 0.5) w = net3(at * vec3(9.0, 11.0, 7.5) + n2 * 0.25); if (gf > 0.5) w = net3(at * 17.0 + n2 * 0.25);
		float full = mix(0.105, 0.085, dia); float lw = mix(0.60, full, smoothstep(0.0, 1.0, pr)); float ph = smoothstep(lw - aa, lw + aa, w.x); vec3 cell = mix(mix(G, Bb, loose * (1.0 - step(0.01, patchy))), D, max((0.02 + 0.38 * w.y) * loose, patchy * (0.75 + 0.5 * w.y) * loose)); cell = mix(cell, D * 0.80, smoothstep(lw + 0.20, lw + 0.28, w.x + (1.0 - dia) * -9.0) ); cell = mix(cell, l, smoothstep(0.60, 0.67, w.x) * dia * tw);
		if (dia > 0.5 && pr < 0.98) cell = mix(cell, D * 0.85, smoothstep(0.95, 0.70, pr));
		float rim = smoothstep(lw - 0.115 - aa, lw - 0.115 + aa, w.x) * (1.0 - ph); float keep = mix(1.0, smoothstep(knee + 0.02, knee + 0.20, at.z + n * 0.10), L) * smoothstep(0.03, 0.25, pr); float und = smoothstep(-0.50, -0.64, up) * step(0.5, dia) * (1.0 - leg) * step(0.5, tw + step(1.5, zone.y) * step(zone.y, 2.5)); keep *= 1.0 - und;
		c = mix(c, mix(l, Bl, loose * (1.0 - step(0.01, patchy))), max(rim, step(0.98, pr) * (1.0 - ph)) * keep); c = mix(c, cell, ph * keep); if (!marks) c = mix(c, INK, smoothstep(0.030 + aa * 0.4, 0.010, abs(w.x - lw)) * 0.80 * keep);
		float sc_ = abs(fract(m * 15.0) - 0.5) * 2.0; c = mix(c, l, und); if (!marks) c = mix(c, INK, und * smoothstep(0.80, 0.94, sc_) * 0.75); }
	// flecks: an owl's pale spots, and short dark bars on its pale front
	float fk = mix(mix(step(2.5, zone.x), step(2.5, zone.y), s1), step(2.5, zone.z), s2) * (1.0 - step(0.5, face_)); if (fk > 0.02) { vec3 w = net(vec2(v1.x * 1.9, (a * 1.5915494) * 2.0 + 1000.0), 0.55); c = mix(c, l, smoothstep(0.26, 0.20, w.z * (1.0 + bib)) * fk * (1.0 - bib) * step(0.35, w.y) * (1.0 - leg)); c = mix(c, D, smoothstep(0.30, 0.22, abs(fract(m * 13.0 + abs(v1.z) * 0.8) - 0.5)) * bib * fk * 0.75 * step(0.0, sin(a * 11.0))); }
	// the rest of the patterns, each as strong as its animal is here
	vec3 zw = vec3((1.0 - s1) * (1.0 - s2), s1 * (1.0 - s2), s2); float fc = step(0.5, face_); float on[6]; for (int i = 0; i < 6; i++) { vec3 e = 1.0 - step(0.5, abs(zone - float(i + 4))); on[i] = mix(dot(zw, e), 1.0 - step(0.5, abs(facekind - float(i + 4))), fc) * (1.0 - arm_); }
	if (on[0] > 0.03 && !marks) { float cr = abs(n3(at * vec3(9.0, 9.0, 30.0)) - 0.5); float cr2 = abs(n3(at.zxy * vec3(22.0, 9.0, 11.0) + 7.0) - 0.5); c = mix(c, D * 0.55, max(smoothstep(0.045, 0.012, cr), smoothstep(0.030, 0.008, cr2) * 0.7) * on[0] * 0.75); }      // wrinkles
	if (on[1] > 0.03) { vec3 w = net3(at * 17.0); vec3 q = mix(mix(G, D, 0.15 + 0.6 * w.y), l, smoothstep(0.11, 0.05, w.x) * 0.85); float st = smoothstep(0.35, 0.22, abs(fract(a * 1.9) - 0.5)) * (1.0 - leg); q = mix(q, l, st * 0.75 * (1.0 - fc)); c = mix(c, q, on[1]); if (!marks) c = mix(c, INK, smoothstep(0.030, 0.012, abs(w.x - 0.10)) * on[1] * 0.6); }      // a cobbled skin
	if (on[2] > 0.03) { float sg = fract(m * 7.5); vec3 q = mix(G, D, smoothstep(0.42, 0.62, sg) * 0.75); q = mix(q, l, smoothstep(-0.25, -0.50, up) * (1.0 - fc)); c = mix(c, q, on[2] * (1.0 - leg)); if (!marks) c = mix(c, INK, smoothstep(0.07, 0.03, min(sg, 1.0 - sg)) * on[2] * (1.0 - leg) * (1.0 - fc) * 0.9); }      // rings of armor
	if (on[3] > 0.03) { float e = up + n * 0.22 + n2 * 0.06 + 0.10; vec3 q = mix(l, mix(G, D, smoothstep(0.35, 0.95, up + n * 0.5)), smoothstep(-0.03, 0.03, e)); if (fc > 0.5) { e = v2.z + 0.06 + 0.10 * abs(v2.y) + n * 0.10; q = mix(l, mix(G, D, smoothstep(0.2, 0.6, v2.z)), smoothstep(-0.02, 0.02, e)); } if (leg > 0.3) { q = mix(G, D, smoothstep(0.3, 0.1, at.z)); e = 9.0; } c = mix(c, q, on[3]); if (!marks) c = mix(c, INK, smoothstep(0.035, 0.012, abs(e)) * on[3] * 0.55); }      // dark above, white below, one clean line
	if (on[4] > 0.03) { vec3 w = net3(at * 8.5 + n2 * 0.3); float r = w.z + n2 * 0.08; float k = step(0.35, w.y); float pale = smoothstep(-0.35, -0.65, up) * (1.0 - fc); vec3 q = mix(G, l, pale * 0.8); q = mix(q, D, smoothstep(0.36, 0.30, r) * k * 0.85); q = mix(q, l, smoothstep(0.21, 0.16, r) * k * 0.9); q = mix(q, D, smoothstep(0.09, 0.05, r) * k); c = mix(c, q, on[4]); }      // rings within rings
	if (on[5] > 0.03) { vec2 q2 = vec2(v1.x * 1.6, a * 1.5915494 * 1.6 + 1000.0); vec3 w = net(q2, 0.1); vec3 q = mix(G, l, smoothstep(0.55, 0.15, w.z) * (0.45 + 0.4 * smoothstep(0.2, -0.6, up))); q = mix(q, D, smoothstep(0.10, 0.04, w.x) * 0.8); if (fc > 0.5) q = mix(G, l, 0.0); c = mix(c, q, on[5] * (1.0 - leg * 0.6)); if (fc > 0.5) { c = mix(c, vec3(0.93, 0.92, 0.88), (1.0 - step(0.5, abs(facekind - 9.0))) * smoothstep(0.34, 0.28, length(vec2((v2.x - 0.22) * 0.8, abs(v2.z - 0.05) * 1.5))) * step(0.2, abs(v2.y))); } }      // small bright scallops, and white round the eye
	// the face
	float lo = smoothstep(0.06, -0.10, v2.z - line - abs(v2.y) * 0.10 + max(0.0, v2.x - 0.6) * 0.16 + n * 0.12) * step(0.5, face_) * (1.0 - ear); if (tear > 0.5) lo = smoothstep(0.05, -0.05, v2.z + 0.14 + 0.17 * max(0.0, v2.x - 0.3) + n * 0.05 + n2 * 0.04) * step(0.5, face_) * (1.0 - ear); if (tear > 0.5) lo = max(lo, smoothstep(0.42, 0.56, abs(v2.y) - max(0.0, v2.z) * 0.5 + n * 0.12) * smoothstep(-0.75, -0.4, v2.x) * smoothstep(0.08, -0.06, v2.z + n * 0.15) * step(0.5, face_) * (1.0 - ear)); c = mix(c, l, lo * 0.97);
	if (tear > 0.5) { float t = clamp((v2.x - disc.x * 0.9) / 0.95, 0.0, 1.0); float d = abs(v2.z - mix(disc.z - 0.10, -0.36, t)) + abs(abs(v2.y) - mix(disc.y, 0.16, t)) * 0.55; c = mix(c, D * 0.75, smoothstep(0.15, 0.09, d + t * 0.05) * step(disc.x * 0.8, v2.x) * step(v2.x, 1.35) * 0.9 * step(0.5, face_)); }
	if (disc.w > 0.01) { vec3 e = vec3(v2.x - disc.x, abs(v2.y) - disc.y, v2.z - disc.z); float d = length(e) / disc.w; float an = atan(e.z, e.y); float ray = smoothstep(0.35, 0.10, abs(fract(an * 5.1) - 0.5)) * smoothstep(0.42, 0.60, d); float kf = smoothstep(1.0, 0.95, d + n2 * 0.05) * (1.0 - ear); c = mix(c, mix(l, G, smoothstep(0.5, 1.0, d) * 0.35), kf * 0.95); if (!marks) c = mix(c, D * 0.6, ray * kf * 0.55); c = mix(c, D * 0.55, smoothstep(0.10, 0.05, abs(d - 0.95)) * (1.0 - ear) * 0.95); }
	c = mix(c, mix(l, vec3(0.62, 0.26, 0.24), 0.35), smoothstep(0.70, 0.92, ear) * 0.75); c = mix(c, D * 0.45, smoothstep(0.30, 0.42, ear) * smoothstep(0.66, 0.56, ear) * clamp(sock + tear, 0.0, 1.0) * 0.92); if (!marks) c = mix(c, D * 0.35, smoothstep(0.62, 0.12, ey) * 0.75 * step(0.5, face_));       // black behind the ears, a dark rim round the eye
	// CARTOON: few brightness steps, strong clean color
	float lum = sqrt(max(dot(c, LUM), 0.0001)); float s5 = lum * 5.0; float sm = (floor(s5) + smoothstep(0.30, 0.70, fract(s5))) / 5.0; c = vivid(c * (mix(lum, sm, 0.6) * mix(lum, sm, 0.6) + 0.004) / max(lum * lum, 0.004), 1.05) * 1.18; c *= min(1.0, 0.86 / max(max(c.r, c.g), max(c.b, 0.001)));
	c = mix(c, vec3(0.42, 0.035, 0.030), 0.75 * clamp(max(raw.x * leg, raw.y * smoothstep(0.2, 0.6, v2.w) * step(v2.x, 0.2)), 0.0, 1.0) * smoothstep(0.42, 0.60, n3(at * 17.0)));
	float dark = smoothstep(0.050, 0.018, dot(c, LUM));                 // a dark coat: its lines turn light, like a scratched board, or they'd vanish
	if (marks) { float id = fract(kd.y * 5.3) - 0.5; if (K == 1.0 || K == 2.0) c *= 1.0 + id * 0.26; if (K > 4.5) c = mix(c, l, 0.25); c *= 1.0 - 0.36 * under * (1.0 - 0.6 * dark) * step(0.5, K); c = mix(c, min(c * 1.45 + 0.03, vec3(0.95)), streak * 0.62 * smoothstep(0.35, 0.70, form)); }
	else if (cc.w > 0.55) c = mix(c, min(c * 1.6 + 0.05, vec3(0.95)), smoothstep(0.86, 0.90, form + n * 0.10) * 0.55 * (cc.w - 0.3));      // wet or polished skin gets one hard light
	float dk = dots(at, px, tone, face); c = mix(c, INK, dk * 0.62 * (1.0 - 0.75 * dark)); float solid = smoothstep(0.0, 0.035, 0.235 - tone); c = mix(c, INK, solid * (1.0 - dark));
	vec3 lc = mix(INK, vivid(c, 1.2) * 2.6 + vec3(0.045, 0.055, 0.085), dark * 0.85); if (marks) c = mix(c, lc, clamp(inkv, 0.0, 1.0) * mix(0.96, 0.80, dark));
	// GOLD where two animals meet
	float sd = 9.0; if (joined.x > 0.5) sd = max(abs(ff), seam(ff, px)) + max(L, step(0.5, v2.w)) * 0.3; if (joined.y > 0.5) sd = min(sd, max(abs(fr_), seam(fr_, px)) + L * 0.3); if (joined.w > 0.5) sd = min(sd, seam(ear - 0.30, px) + step(ear, 0.001) * 0.3);
	if (sd < 0.09) { if (marks && sd < 0.026) discard; c = gild(c, sd, at, tone, shine); }
	c = scarred(c, cut, INK, tone);
	ALBEDO = mix(c, vec3(1.0, 0.95, 0.85), flash * 0.30);
}
void light() { DIFFUSE_LIGHT += two_tone(NORMAL, LIGHT, ATTENUATION, shine) * LIGHT_COLOR / PI * 0.86; }
