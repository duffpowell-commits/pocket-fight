// Shared by the three looks: the pet's sheets, and ways to read them calmer than the photos they came from.
uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D coat_tex : filter_linear_mipmap_anisotropic, repeat_disable;   // r strand, g scale, ba scale tilt
uniform bool part = false;                      // a wing: its own sheet times the point's colour, no coat sheet
uniform bool plain = false;                     // eyes, claws, whiskers: the point's colour alone
const vec3 LUM = vec3(0.30, 0.59, 0.11);

vec2 rnd2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
vec3 to_lin(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 vivid(vec3 c, float s) { float l = dot(c, LUM); return max(vec3(0.0), vec3(l) + (c - l) * s); }

// one brush dab per cell: the whole dab takes the colour under its middle, a touch lighter or darker, warmer or cooler than its neighbours
vec3 dab(vec2 uv, float cells, float lod, float loose) {
	vec2 g = uv * cells; vec2 i = floor(g); float best = 9.0; vec2 at = uv; vec2 id = i;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = i + vec2(float(x), float(y)); vec2 q = c + 0.15 + 0.7 * rnd2(c); vec2 d = g - q; float a = rnd2(c + 7.0).x * 6.28;
		d = vec2(cos(a) * d.x + sin(a) * d.y, (cos(a) * d.y - sin(a) * d.x) * 1.9); float r = dot(d, d);   // long, turned dabs
		if (r < best) { best = r; at = q / cells; id = c; }
	}
	vec2 v = rnd2(id + 19.0) - 0.5; float edge = smoothstep(0.55, 0.15, best);      // paint is thinner at a dab's rim
	return textureLod(color_tex, at, lod).rgb * (1.0 + v.x * loose + (edge - 0.6) * loose * 0.35) * mix(vec3(1.0), vec3(1.0 + v.y * 0.35, 1.0, 1.0 - v.y * 0.45), loose);
}
// how much darker this spot is than its surroundings: finds diamonds, bars and stripes, not whole dark legs
float marking(vec2 uv, float near, float far, float gain) {
	return clamp((dot(textureLod(color_tex, uv, far).rgb, LUM) - dot(textureLod(color_tex, uv, near).rgb, LUM)) * gain, 0.0, 1.0);
}
