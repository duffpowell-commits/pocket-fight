shader_type spatial;
// One shell of fur. Several of these sit on the skin like sheets of tracing paper; each keeps only
// the strands tall enough to reach it, so together they read as hair without drawing any.
render_mode cull_back, depth_draw_opaque;

uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D coat_tex : filter_linear_mipmap, repeat_disable;
uniform float layer = 0.5;                     // 0 skin, 1 tips
uniform float fur_len = 0.16;
uniform float wind = 0.0;
uniform vec3 rim_color : source_color = vec3(1.0, 0.86, 0.66);
uniform float rim = 0.45;

void vertex() {
	float len = COLOR.r * fur_len;
	float up = mix(0.38, 0.85, COLOR.g);       // the crest stands, the rest lies down
	vec3 side = normalize(TANGENT) * (0.55 + 0.5 * layer);
	vec3 p = VERTEX + (NORMAL * up + side) * len * layer;
	p.y -= len * layer * layer * 0.30 * (1.0 - COLOR.g);
	p.x += sin(TIME * 2.1 + VERTEX.z * 9.0) * len * layer * layer * wind;
	VERTEX = p;
}

uniform vec3 raw = vec3(0.0);                   // legs, neck, claws or snout: 1 = broken, the skin there is raw
uniform float flash = 0.0;                      // a blow just landed

vec3 wound(vec3 c, vec2 at, float grain) {
	float w = max(max(at.x, 0.0) * raw.x, max(max(-at.x, 0.0) * raw.y, at.y * raw.z));
	return mix(c, vec3(0.115, 0.010, 0.008) * (0.5 + 1.0 * grain), smoothstep(0.30, 0.95, w + (grain - 0.5) * 0.7) * 0.8);
}

void fragment() {
	vec4 k = texture(coat_tex, UV);
	float long_fur = smoothstep(0.06, 0.32, COLOR.r);     // short coats stay calm, long ones get depth
	float cut = layer * mix(0.62, 0.80, long_fur) + 0.04;
	ALPHA = step(cut, k.r) * step(k.g, 0.55) * step(0.012, COLOR.r);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 c = texture(color_tex, UV).rgb;
	c = wound(c, UV2, k.r);
	ALBEDO = c * mix(1.0, mix(0.70, 1.15, layer) * (0.92 + 0.16 * k.r), 0.35 + 0.65 * long_fur);
	ROUGHNESS = 0.8;
	SPECULAR = 0.18;
	EMISSION = c * rim_color * rim * layer * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = mix(ALBEDO, vec3(1.0), flash * 0.20);
	EMISSION += vec3(1.0, 0.92, 0.8) * flash * 0.10;
}
