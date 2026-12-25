shader_type spatial;
// The outline: the body a little fatter, seen from behind, heavier underneath (pet_line.gdshader with the locked look's numbers).
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;
uniform vec3 ink = vec3(0.028, 0.018, 0.028); uniform float width = 0.0066;
void vertex() {
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); vec3 p = CUSTOM0.xyz * 9.0; float wander = 0.5 + 0.5 * sin(p.x + 2.1 * sin(p.y + 1.7 * p.z)); float under = clamp(0.5 - 0.5 * (MODEL_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
	float w = 1.0 + 0.75 * (under * 2.0 - 0.7) + 0.12 * (wander * 2.0 - 1.0); VERTEX += NORMAL * width * max(w, 0.35) * mix(1.0, d * 0.35, 0.8);
	float K = mod(UV2.x, 10.0); if (K > 0.9 && K < 3.6 || UV2.y < 0.0) VERTEX = vec3(0.0);                   // feathers, glass and drawn lines carry their own ink
}
void fragment() { ALBEDO = ink; }
