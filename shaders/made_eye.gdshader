shader_type spatial;
// The locked look's eye (pet_eye.gdshader), on a ball instead of a picture: an ink ring, short strokes in the iris, a crisp pupil in that animal's shape, one small light.
render_mode cull_back, unshaded;
uniform vec3 iris = vec3(1.0, 0.45, 0.03); uniform vec4 pupil = vec4(0.5, 0.8, 0.0, 0.0);   // width, height, tilt, 1 = many small eyes in one, 2 = a spider's
varying vec3 rn; varying vec4 g4;
void vertex() { rn = CUSTOM0.xyz; g4 = CUSTOM1; }
void fragment() {
	vec3 N = normalize(rn); vec3 g = normalize(g4.xyz); vec3 r = normalize(cross(vec3(0.0, 0.0, 1.0), g)); vec3 u = normalize(cross(g, r)); float tl = -pupil.z * sign(g4.w) * 0.6; float x0 = dot(N, r); float y0 = dot(N, u); vec2 p = vec2(cos(tl) * x0 + sin(tl) * y0, cos(tl) * y0 - sin(tl) * x0) / 0.86; float f = dot(N, g); float d = length(p);
	vec3 ink = vec3(0.022, 0.014, 0.022); vec3 c = iris * mix(0.62, 1.18, smoothstep(-0.55, 0.55, p.y)); float a = atan(p.y, p.x); float st = abs(fract(a * 6.0 + 0.25 * sin(a * 5.0)) - 0.5) * 2.0; float outer = smoothstep(0.52, 0.86, d + 0.18 * (st - 0.6)); c = mix(c, iris * 0.30, smoothstep(0.35, 0.65, outer)); c = mix(c, iris * 1.5 + 0.10, smoothstep(0.80, 0.95, st) * smoothstep(0.34, 0.46, d) * smoothstep(0.74, 0.62, d) * 0.55);
	vec2 w = pupil.xy * vec2(0.66, 0.86); float slit = min(w.x, w.y) / max(w.x, w.y); float e = length(p / w); if (slit < 0.6 && w.x < w.y) e = abs(p.x) / (w.x * sqrt(max(1.0 - (p.y / w.y) * (p.y / w.y), 0.0001))); c = mix(c, ink, smoothstep(1.05, 0.97, e));
	if (pupil.w > 0.5) { float hx = 0.5 + 0.5 * sin(p.x * 30.0) * sin((p.y + p.x * 0.5) * 30.0) * sin((p.y - p.x * 0.5) * 30.0); c = pupil.w > 1.5 ? mix(vec3(0.006), iris * 1.3, smoothstep(0.55, 0.95, d) * 0.8) : mix(vec3(0.02, 0.015, 0.02), iris * 2.0 + vec3(0.03), smoothstep(0.45, 0.60, hx) * 0.65); }
	c = mix(c, ink, smoothstep(0.80, 0.86, d)); c = mix(c, c * 0.45, smoothstep(0.42, 0.62, p.y)); c = mix(c, vec3(0.98, 0.95, 0.88), smoothstep(0.155, 0.125, length(p - vec2(0.27, 0.33)))); if (f < 0.10) c = ink; ALBEDO = c * 0.95;
}
