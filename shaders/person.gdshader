shader_type spatial;
// THE PEOPLE, in Wildmade's look: flat cartoon color in two tones, tattoo dots where the shade starts, and pen lines drawn on their own sheet.
// Smooth and clean on purpose (Duff, Dec 30 2026): a face takes one shadow from the light, and never a patchy one from hair or leaves.
render_mode cull_disabled, depth_draw_opaque, specular_disabled, ambient_light_disabled;
uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int detail = 2;                      // 2 with dots, 1 and 0 without
uniform float dots = 1.0;                    // 0 on the head: dots along a jaw read as stubble
uniform float cast = 1.0;                    // how much of other things' shadows lands here
#include "res://shaders/see_through.gdshaderinc"
varying vec3 at; varying vec3 way; varying vec3 world;
vec2 rnd2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
vec2 lay() { vec3 a = abs(way); return a.x > a.y && a.x > a.z ? at.zy : (a.y > a.z ? at.xz : at.xy); }
float stipple(vec2 p, float size) { p /= size; vec2 i = floor(p); float b = 9.0; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 c = i + vec2(float(x), float(y)); b = min(b, length(p - c - 0.25 - 0.5 * rnd2(c + 41.0))); } return b; }
void vertex() { at = CUSTOM0.xyz; way = CUSTOM1.xyz; world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (see_r > 0.0 && (in_the_way(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy) || too_close(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy))) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = texture(color_tex, UV).rgb;
	float form = dot(NORMAL, normalize(vec3(-0.45, 0.75, 0.55))) * 0.5 + 0.5; float w = fwidth(form);
	float lit = smoothstep(0.47 - w, 0.47 + w, form);
	vec3 shade = c * vec3(0.66, 0.54, 0.62);
	if (detail > 1 && dots > 0.0) {              // the shade doesn't just stop: it breaks up into a few dots
		float z = 0.0105; float s = stipple(lay(), z); float big = clamp((0.585 - form) / 0.115, 0.0, 1.0) * 0.46; float far = smoothstep(0.35, 0.80, length(fwidth(at)) / z); float e = max(fwidth(s), 0.02);
		lit = min(lit, mix(smoothstep(big - e, big + e, s), 1.0, far));
	}
	ALBEDO = mix(shade, c, lit);
}
void light() {
	float s = mix(1.0, smoothstep(0.35, 0.65, ATTENUATION), cast);
	DIFFUSE_LIGHT += mix(vec3(0.74, 0.64, 0.74), vec3(1.05), s) * LIGHT_COLOR / PI * 0.86;
}
