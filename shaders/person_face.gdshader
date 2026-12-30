shader_type spatial;
// A face: skin, with eyes, brows, nose and mouth drawn on it like cel animation. The sheets hold how much of each color a spot takes, so
// one drawing of an eye does for every eye color. `spare` is room for a mark on the skin later (a tattoo): alpha says where.
render_mode cull_disabled, depth_draw_opaque, specular_disabled, ambient_light_disabled;
#include "res://shaders/person_light.gdshaderinc"
uniform sampler2D eyes_a : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;    // ink, white, iris, iris light
uniform sampler2D eyes_b : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;    // brow, shade of the lid on the white, skin shade
uniform sampler2D mouth_tex : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black; // ink, skin shade, lip
uniform sampler2D marks_tex : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black; // freckles, the tuft on the chin
uniform sampler2D stubble_tex : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform vec3 skin; uniform vec3 shade; uniform vec3 lip; uniform vec3 hair; uniform vec3 brow; uniform vec3 iris; uniform vec3 iris2;
uniform float freckles = 0.0; uniform float stubble = 0.0;
uniform float line_[65];                     // how high the hair starts, all the way round
const vec4 CARD = vec4(-0.075, 0.150, 0.147, 0.135);        // the drawn part of the card: left, wide, top, high, in metres
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (hides_it(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = skin; float high = UV.y * 0.236; vec2 card = vec2(((UV2.x - 0.5) * 0.2 - CARD.x) / CARD.y, (CARD.z - (1.0 - UV2.y) * 0.24) / CARD.w);
	float on = step(abs(UV.x - 0.5), 0.23) * step(abs(card.x - 0.5), 0.499) * step(abs(card.y - 0.5), 0.499);
	c = mix(c, hair, texture(stubble_tex, UV).r * stubble);
	vec4 m = texture(marks_tex, card) * on; c = mix(c, vec3(0.659, 0.314, 0.173), m.r * freckles); c = mix(c, hair, m.g * stubble);
	vec4 t = texture(mouth_tex, card) * on; c = c * clamp(1.0 - t.r - t.g - t.b, 0.0, 1.0) + PEN * t.r + shade * t.g + lip * t.b;
	vec4 a = texture(eyes_a, card) * on; vec4 b = texture(eyes_b, card) * on;
	c = c * clamp(1.0 - a.r - a.g - a.b - a.a - b.r - b.g - b.b, 0.0, 1.0) + PEN * a.r + vec3(0.992, 0.965, 0.918) * a.g + iris * a.b + iris2 * a.a + brow * b.r + vec3(0.725, 0.651, 0.706) * b.g + shade * b.b;
	float k = UV.x * 64.0; int i = int(clamp(k, 0.0, 63.0)); float hl = mix(line_[i], line_[i + 1], clamp(k - float(i), 0.0, 1.0)); float e = max(fwidth(high), 0.0005);
	c = mix(c, hair, smoothstep(-e, e, high - hl));
	float form = dot(NORMAL, normalize(vec3(-0.45, 0.75, 0.55))) * 0.5 + 0.5; float w = fwidth(form);
	ALBEDO = mix(c * vec3(0.66, 0.54, 0.62), c, smoothstep(0.47 - w, 0.47 + w, form));
}
void light() { DIFFUSE_LIGHT += vec3(1.05) * LIGHT_COLOR / PI * 0.86; }
