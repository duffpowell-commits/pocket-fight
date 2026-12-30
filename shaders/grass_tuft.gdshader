shader_type spatial;
// Grass in the locked look: each blade one flat stroke, dark at the root like a pen pressed down.
render_mode cull_disabled, unshaded, shadows_disabled;
uniform vec3 day : source_color = vec3(1.0);     // how lit the world is: these blades take no light of their own
uniform float tall = 1.0;                      // long grass sways further
uniform vec3 ink : source_color = vec3(0.05, 0.04, 0.06);
void vertex() { vec3 at = MODEL_MATRIX[3].xyz; VERTEX.x += sin(TIME * 1.7 + at.x * 1.3 + at.z) * 0.018 * tall * COLOR.r; }
void fragment() { ALBEDO = mix(mix(ink, vec3(0.06, 0.10, 0.04), 0.6), vec3(0.42, 0.50, 0.15), step(0.45, COLOR.r)) * day; }
