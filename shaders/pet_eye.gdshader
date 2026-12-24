shader_type spatial;
// The eye, drawn: an ink ring, short tattoo strokes in the iris, a crisp pupil in that animal's own shape and one small light. UV is the eye's own disc.
render_mode cull_back, unshaded;
uniform vec3 iris : source_color = vec3(1.0, 0.7, 0.2);
uniform vec2 pupil = vec2(0.5, 0.8);
uniform float toe = 0.13;
uniform float flash = 0.0;
varying float side;
void vertex() { side = sign(CUSTOM0.x); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); vec2 g = p - vec2(side * toe, 0.0);                    // both pupils sit a little toward the nose, so the pair looks at one thing
	 vec3 ink = vec3(0.022, 0.014, 0.022); vec3 i3 = pow(iris, vec3(1.0));
	vec3 c = i3 * mix(0.62, 1.18, smoothstep(0.55, -0.55, p.y)); float a = atan(p.y, p.x); float st = abs(fract(a * 6.0 + 0.25 * sin(a * 5.0)) - 0.5) * 2.0;
	float outer = smoothstep(0.52, 0.86, r + 0.18 * (st - 0.6)); c = mix(c, i3 * 0.30, smoothstep(0.35, 0.65, outer)); c = mix(c, i3 * 1.5 + 0.10, smoothstep(0.80, 0.95, st) * smoothstep(0.34, 0.46, r) * smoothstep(0.74, 0.62, r) * 0.55);
	c = mix(c, ink, smoothstep(0.80, 0.85, r)); vec2 w = pupil * vec2(0.62, 0.86); float slit = min(w.x, w.y) / max(w.x, w.y); float e = length(g / w); if (slit < 0.6) e = abs(g.x) / (w.x * sqrt(max(1.0 - (p.y / w.y) * (p.y / w.y), 0.0001)));
	c = mix(c, ink, smoothstep(1.05, 0.97, e)); c = mix(c, c * 0.45, smoothstep(0.42, 0.62, p.y));                                     // the lid's shade
	c = mix(c, vec3(0.98, 0.95, 0.88), smoothstep(0.155, 0.125, length(p - vec2(-0.27, 0.33)))); if (UV.x > 2.0) c = ink; ALBEDO = mix(c * 0.95, vec3(1.0, 0.97, 0.90), flash * 0.12);
}
