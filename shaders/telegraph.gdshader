shader_type spatial;
// What the boar is about to do, painted on the ground: a lane, a fan or a circle that fills up as the blow gets
// close. When it's full, it lands. Lies flat with the boar at its middle, facing -z.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(0.9, 0.28, 0.3, 1.0);
uniform float full = 0.0;        // 0 just started, 1 now
uniform float len = 4.0;         // metres ahead
uniform float wide = 0.6;        // lane: half its width. fan: half its angle
uniform bool fan = false;
uniform float start = 0.4;
varying vec2 at;
void vertex() { at = vec2(VERTEX.x, -VERTEX.z); }
void fragment() {
	float d = fan ? length(at) : at.y;
	float side = fan ? abs(atan(at.x, at.y)) / wide : abs(at.x) / wide;
	if (d < start || d > len || side > 1.0 || (fan && at.y < 0.0)) { discard; }
	float along = (d - start) / (len - start);
	float edge = max(smoothstep(0.86, 0.97, side), smoothstep(0.95, 0.985, along));
	float on = step(along, full);
	float stripe = step(0.5, fract((d - full * 2.5) * 1.6 + side * 0.5));
	ALBEDO = tint.rgb * (0.8 + 0.4 * on);
	ALPHA = clamp(0.14 + 0.30 * on + 0.10 * stripe * on + 0.6 * edge, 0.0, 0.85) * tint.a;
}
