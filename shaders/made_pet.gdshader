shader_type spatial;
// The skin of a pet grown on the device, and (marks = true) the locks, scales and feathers that lie on it.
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
uniform vec3 raw = vec3(0.0);                                 // wounds: legs, neck, snout (beast.gd)
uniform float flash = 0.0;                                    // a blow just landed
varying vec3 at; varying float ey; varying vec4 v1; varying vec4 v2; varying vec4 v3; varying vec2 kd; varying float shine;
float h1(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
void vertex() {
	at = CUSTOM0.xyz; ey = CUSTOM0.w; v1 = CUSTOM1; v2 = CUSTOM2; v3 = CUSTOM3; kd = UV2;
	if (marks) { vec3 e = normalize((inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz - VERTEX); VERTEX += e * 0.0035; }     // a hair closer to you, so the skin never swallows it
}
// metres from the line where f passes zero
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
	// WHOSE COAT IS THIS, and what is painted on it
	float n = n3(at * 9.0) - 0.5; float n2 = n3(at * 26.0) - 0.5; float fh = v2.w + n * (joined.x > 0.5 ? 0.26 : 0.55) - 0.51; float ft = v3.x + (joined.y > 0.5 ? n * 0.30 : n * 0.75 + n2 * 0.25) - 0.50; float leg = v1.w; float ear = v3.y;
	float hw = joined.x > 0.5 ? step(0.0, fh) : smoothstep(-0.21, 0.21, fh); float tw = joined.y > 0.5 ? step(0.0, ft) : smoothstep(-0.38, 0.38, ft); if (marks && (K == 1.0 || K == 2.0)) { hw = step(0.5, hw); tw = step(0.5, tw); }
	vec3 b = mix(mix(Bb, Tb, tw), Hb, hw); vec3 l = mix(mix(Bl, Tl, tw), Hl, hw); vec3 m = mix(mix(Bm, Tm, tw), Hm, hw); vec4 cc = mix(mix(Bc, Tc, tw), Hc, hw); vec4 q = mix(mix(Bp, Tp, tw), Hp, hw); float fr = mix(mix(fq.y, fq.z, tw), fq.x, hw);
	float up = v1.y; float s = v1.x; float a = atan(v1.z, up); float und = smoothstep(-0.30, -0.55, up + n * 0.3) * (1.0 - leg * 0.6) * (1.0 - hw); vec3 c = mix(b, l, und * 0.95);
	float wob = n * 1.3 + n2 * 0.35; float st = sin((s + 0.06 * abs(a) * (1.0 - leg)) * fr * 6.283 * 0.62 + wob * 1.7); st = mix(st, sin(at.z * fr * 6.283 * 0.72 + wob), leg); float str = smoothstep(0.02, 0.14, st) * q.x * (1.0 - und * 0.75) * mix(1.0, smoothstep(-1.4, 0.1, v2.z + abs(v2.y) * 0.2) * 0.85, hw);
	float bg = step(fr, 4.6); vec2 sc = vec2(s * 9.0, a * 1.55) * mix(1.0, 0.62, bg); vec2 sr = floor(sc); float so = h1(vec3(sr, 3.0)); vec2 sf = fract(sc) - 0.5 + (vec2(so, fract(so * 7.0)) - 0.5) * 0.45; float sp = mix(smoothstep(0.32, 0.27, length(sf * vec2(1.0, 1.15)) + n2 * 0.08) * step(0.25, so), smoothstep(0.45, 0.42, max(abs(sf.x) * 1.02 + abs(sf.y) * 0.35, abs(sf.y)) + n2 * 0.10), bg) * q.y * (1.0 - leg) * (1.0 - und * (1.0 - bg * 0.4)) * (1.0 - hw * 0.8);
	float di = abs(fract(s * 4.2) - 0.5) * 2.0 + abs(a) * 0.72; float dm = (smoothstep(0.92, 0.84, di) - smoothstep(0.52, 0.44, di) * 0.75) * q.z * (1.0 - leg) * (1.0 - hw * 0.7); float ds = smoothstep(0.62, 0.90, up + n * 0.25) * (1.0 - smoothstep(1.15, 1.5, up)) * q.w * (1.0 - hw * 0.6) * (1.0 - leg);
	c = mix(c, m, clamp(max(max(str, dm), ds * 0.8), 0.0, 1.0)); c = mix(c, m, sp * 0.92); c = mix(c, m, smoothstep(0.42, 0.22, at.z / 0.42 + n * 0.25) * leg * clamp(sock, 0.0, 1.0) * 0.92); c = mix(c, l, leg * clamp(-sock, 0.0, 1.0)); c = mix(c, tip > 0.0 ? m : l, smoothstep(0.70, 0.76, v3.w + n * 0.10) * v3.x * abs(tip));
	// the face
	float lo = smoothstep(0.06, -0.10, v2.z - line - abs(v2.y) * 0.10 + max(0.0, v2.x - 0.6) * 0.02 + n * 0.12) * hw * (1.0 - ear); c = mix(c, l, lo * 0.95);
	if (facem.x > 0.5) { float d = length(vec2(abs(v2.y) - 0.42, (v2.z - 0.02) * 0.95)); float kf = smoothstep(0.88, 0.82, d) * smoothstep(-0.1, 0.25, v2.x) * (1.0 - ear) * hw; c = mix(c, l * (0.90 + 0.10 * cos(d * 34.0)), kf * 0.92); c = mix(c, m, smoothstep(0.08, 0.03, abs(d - 0.86)) * smoothstep(-0.1, 0.25, v2.x) * hw * (1.0 - ear) * 0.8); }
	if (facem.y > 0.5) c = mix(c, m, smoothstep(0.26, 0.20, abs(v2.z - 0.10 + abs(v2.y) * 0.18 + n * 0.10)) * smoothstep(0.15, 0.45, v2.x + abs(v2.y) * 0.35) * smoothstep(0.95, 0.70, v2.x) * hw * (1.0 - ear) * 0.95);
	if (facem.z > 0.0) c = mix(c, pc, smoothstep(0.96, 0.88, length(vec2((v2.x + 0.14) / 0.44, (v2.z - 0.26) / 0.22)) + step(abs(v2.y), 0.35)) * hw * (1.0 - ear) * step(0.5, facem.z + 0.01));
	c = mix(c, mix(l, vec3(0.55, 0.30, 0.24), 0.35), smoothstep(0.70, 0.92, ear) * 0.75); if (!marks) c = mix(c, mix(b, vec3(0.75, 0.28, 0.06), 0.35), smoothstep(0.85, 0.25, ey) * 0.38);       // warmth round the eye
	// CARTOON: few brightness steps, strong clean color
	float lum = sqrt(max(dot(c, LUM), 0.0001)); float s5 = lum * 5.0; float sm = (floor(s5) + smoothstep(0.30, 0.70, fract(s5))) / 5.0; c = vivid(c * (mix(lum, sm, 0.6) * mix(lum, sm, 0.6) + 0.004) / max(lum * lum, 0.004), 1.05) * 1.18; c *= min(1.0, 0.86 / max(max(c.r, c.g), max(c.b, 0.001)));
	c = mix(c, vec3(0.42, 0.035, 0.030), 0.75 * clamp(max(raw.x * leg, raw.y * smoothstep(0.2, 0.6, v2.w) * step(v2.x, 0.2)), 0.0, 1.0) * smoothstep(0.42, 0.60, n3(at * 17.0)));
	float dark = smoothstep(0.050, 0.018, dot(c, LUM));                 // a dark coat: its lines turn light, like a scratched board, or they'd vanish
	if (marks) { float id = fract(kd.y * 5.3) - 0.5; if (K == 1.0 || K == 2.0) c *= 1.0 + id * 0.26; if (K > 4.5) c = mix(c, l, 0.25); c *= 1.0 - 0.36 * under * (1.0 - 0.6 * dark) * step(0.5, K); c = mix(c, min(c * 1.45 + 0.03, vec3(0.95)), streak * 0.62 * smoothstep(0.35, 0.70, form)); }
	else if (cc.w > 0.55) c = mix(c, min(c * 1.6 + 0.05, vec3(0.95)), smoothstep(0.86, 0.90, form + n * 0.10) * 0.55 * (cc.w - 0.3));      // wet or polished skin gets one hard light
	float dk = dots(at, px, tone, face); c = mix(c, INK, dk * 0.62 * (1.0 - 0.75 * dark)); float solid = smoothstep(0.0, 0.035, 0.235 - tone); c = mix(c, INK, solid * (1.0 - dark));
	vec3 lc = mix(INK, vivid(c, 1.2) * 2.6 + vec3(0.045, 0.055, 0.085), dark * 0.85); if (marks) c = mix(c, lc, clamp(inkv, 0.0, 1.0) * mix(0.96, 0.80, dark));
	// GOLD where two animals meet
	float sd = 9.0; if (joined.x > 0.5) sd = seam(fh, px); if (joined.y > 0.5 && v2.w < 0.4) sd = min(sd, seam(ft, px)); if (joined.z > 0.5) sd = min(sd, (abs(at.z - ankle + n * 0.05)) + (1.0 - smoothstep(0.2, 0.6, leg)) * 0.3); if (joined.w > 0.5) sd = min(sd, seam(ear - 0.30, px) + step(ear, 0.001) * 0.3);
	if (sd < 0.09) { if (marks && sd < 0.022 && K != 1.0 && K != 2.0) discard; c = gild(c, sd, at, tone, shine); }
	c = scarred(c, cut, INK, tone);
	ALBEDO = mix(c, vec3(1.0, 0.95, 0.85), flash * 0.30);
}
void light() { DIFFUSE_LIGHT += two_tone(NORMAL, LIGHT, ATTENUATION, shine) * LIGHT_COLOR / PI * 0.86; }
