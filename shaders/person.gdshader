shader_type spatial;
// THE PEOPLE, in Wildmade's look: flat cartoon color in two tones, tattoo dots where the shade starts, and pen lines drawn on their own sheet.
// Smooth and clean on purpose (Duff, Dec 30 2026). This is for hair, clothes and small things; a face has its own (person_face).
// Nothing is baked in color: the sheet says where ink goes (red) and where a point's second color goes (green).
render_mode cull_disabled, depth_draw_opaque, specular_disabled, ambient_light_disabled;
#include "res://shaders/person_light.gdshaderinc"
uniform sampler2D marks_tex : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform vec3 cols[12];
uniform int detail = 2;                      // 2 with dots, 1 and 0 without
uniform float dots = 1.0;                    // 0 on hair and small things
varying vec3 at; varying vec3 way; varying flat ivec2 mine;
void vertex() { at = CUSTOM0.xyz; way = CUSTOM1.xyz; mine = ivec2(COLOR.rg * 255.0 + 0.5); world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (hides_it(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 m = texture(marks_tex, UV).rgb;
	vec3 c = mix(mix(cols[mine.x], cols[mine.y], m.g), PEN, m.r);
	float form = dot(NORMAL, normalize(vec3(-0.45, 0.75, 0.55))) * 0.5 + 0.5; float w = fwidth(form);
	float lit = smoothstep(0.47 - w, 0.47 + w, form);
	if (detail > 1 && dots > 0.0) {              // the shade doesn't just stop: it breaks up into a few dots
		vec3 a = abs(way); vec2 lay = a.x > a.y && a.x > a.z ? at.zy : (a.y > a.z ? at.xz : at.xy);
		float z = 0.0105; float s = stipple(lay, z); float big = clamp((0.585 - form) / 0.115, 0.0, 1.0) * 0.46; float far = smoothstep(0.35, 0.80, length(fwidth(at)) / z); float e = max(fwidth(s), 0.02);
		lit = min(lit, mix(smoothstep(big - e, big + e, s), 1.0, far));
	}
	ALBEDO = mix(c * vec3(0.66, 0.54, 0.62), c, lit);
}
void light() { DIFFUSE_LIGHT += vec3(1.05) * LIGHT_COLOR / PI * 0.86; }      // other things' shadows never land on them: they made patches
