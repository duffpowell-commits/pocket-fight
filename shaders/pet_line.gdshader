shader_type spatial;
// The outline for the mixed styles: a line with a hand in it. rough = how much its width wanders, low = how much heavier it is underneath.
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;
uniform vec3 ink : source_color = vec3(0.10, 0.06, 0.08);
uniform float width = 0.0042;
uniform float rough = 0.0;
uniform float low = 0.0;
uniform float grain = 0.0;
uniform bool rest_ok = true;
uniform bool near_too = false;     // and it goes when it is right up to the camera, with the body it is round
uniform bool by_color = false;      // a person: the skin says where no line goes (vertex color alpha), round the eyes and beside the nose
#include "res://shaders/see_through.gdshaderinc"
varying vec3 world;
varying flat vec2 before;
varying vec3 at;
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() {
	at = rest_ok ? CUSTOM0.xyz : VERTEX; float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); float under = clamp(0.5 - 0.5 * (MODEL_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
	float w = 1.0 + low * (under * 2.0 - 0.7) + rough * (n3(at * 14.0) * 2.0 - 1.0);
	VERTEX += NORMAL * (by_color ? COLOR.a : 1.0) * width * max(w, 0.15) * mix(1.0, d * 0.35, 0.8);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	before = before_them(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD);
}
void fragment() { if (in_the_way(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy, before) || (near_too && too_close(world, CAMERA_POSITION_WORLD, FRAGCOORD.xy))) discard; if (grain > 0.0 && n3(at * 120.0) < grain) discard; ALBEDO = ink; }
