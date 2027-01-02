// SCARS (scars.gd): old cuts, healed pale, with an ink rim and the short strokes of a stitch across them. All in the skin's own rest space, so they ride on it.
uniform int scars = 0;
uniform vec4 scar_at[10];        // where, and how many cuts side by side: a tusk 1, a paw 3
uniform vec4 scar_along[10];     // which way it runs, and half how long it is
uniform vec4 scar_out[10];       // away from the body, and how much bigger the skin remembers itself than it is
// x the pale ridge, y the ink round it
vec2 scar(vec3 p, float mark_) {
	vec2 got = vec2(0.0);
	for (int i = 0; i < scars; i++) {
		vec3 d = (p - scar_at[i].xyz) / scar_out[i].w; float len_ = scar_along[i].w;
		if (dot(d, d) > len_ * len_ * 1.9 || abs(dot(d, scar_out[i].xyz)) > 0.085) continue;
		vec3 across = cross(scar_out[i].xyz, scar_along[i].xyz); float u = dot(d, scar_along[i].xyz) / len_; float v = dot(d, across) + (u * u - 0.4) * len_ * 0.16;
		if (scar_at[i].w > 1.5) { float gap = 0.034 * mix(1.0, mark_, 0.6); float n = clamp(floor(v / gap + 0.5), -1.0, 1.0); v -= n * gap; u = u * (1.0 + 0.16 * abs(n)) - n * 0.10; }
		if (abs(u) > 1.12) continue;
		float w = (scar_at[i].w > 1.5 ? 0.0092 : 0.0132) * mix(1.0, mark_, 0.8); float fat = sqrt(max(1.0 - u * u, 0.0)) * w; float rim = sqrt(max(1.0 - u * u / 1.21, 0.0)) * w + 0.0056 * mark_;
		float ink = (1.0 - smoothstep(rim - 0.0022 * mark_, rim, abs(v))) * step(abs(u), 1.1);
		if (scar_at[i].w < 1.5) { float gap = 0.034 * mark_; float t = abs(fract(u * len_ / gap) - 0.5) * gap; ink = max(ink, (1.0 - smoothstep(0.0030 * mark_, 0.0052 * mark_, t)) * step(abs(v), w * 3.0 * (1.0 - 0.45 * abs(u))) * step(abs(u), 0.90)); }
		got = max(got, vec2((1.0 - smoothstep(fat * 0.55, fat + 1e-4, abs(v))) * step(abs(u), 1.0), ink));
	}
	return got;
}
// what the skin looks like with one on it
vec3 scarred(vec3 c, vec2 s, vec3 ink, float light_) { c = mix(c, ink, s.y * 0.92); return mix(c, mix(vec3(0.62, 0.36, 0.32), vec3(0.97, 0.80, 0.72), smoothstep(0.30, 0.60, light_)), s.x); }
