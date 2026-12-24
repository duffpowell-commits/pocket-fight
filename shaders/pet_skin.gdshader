shader_type spatial;
// The blended pet's skin: one painted sheet for hair, scales and bare skin together.
// The mesh tangent is the way the coat grows (nose to tail), so scales and hair share one direction.
render_mode cull_back, depth_draw_opaque;

uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D coat_tex : filter_linear_mipmap_anisotropic, repeat_disable;   // r strand, g scale, ba scale tilt
uniform vec3 rim_color : source_color = vec3(1.0, 0.86, 0.66);
uniform float rim = 0.22;
uniform float root_shade = 1.0;                 // 0 when the fur is off: the skin is what you see, so it isn't in the hair's shade

uniform vec3 raw = vec3(0.0);                   // legs, neck, claws or snout: 1 = broken, the skin there is raw
uniform float flash = 0.0;                      // a blow just landed

vec3 wound(vec3 c, vec2 at, float grain) {
	float w = max(max(at.x, 0.0) * raw.x, max(max(-at.x, 0.0) * raw.y, at.y * raw.z));
	return mix(c, vec3(0.115, 0.010, 0.008) * (0.5 + 1.0 * grain), smoothstep(0.30, 0.95, w + (grain - 0.5) * 0.7) * 0.8);
}

void fragment() {
	vec3 c = texture(color_tex, UV).rgb;
	c = wound(c, UV2, fract(UV.x * 61.0 + UV.y * 97.0) * 0.4 + 0.3);
	vec4 k = texture(coat_tex, UV);
	float fur = smoothstep(0.06, 0.32, COLOR.r) * (1.0 - k.g);
	ALBEDO = c * mix(0.94, mix(1.0, 0.66, root_shade), fur);          // hair roots sit in their own shade
	vec3 n = normalize(NORMAL + TANGENT * (k.b - 0.5) * 2.6 * k.g + BINORMAL * (k.a - 0.5) * 2.6 * k.g);
	NORMAL = n;
	ROUGHNESS = mix(0.85, 0.5, k.g);
	SPECULAR = mix(0.2, 0.32, k.g);
	EMISSION = c * rim_color * rim * pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(ALBEDO, vec3(1.0), flash * 0.45);
	EMISSION += vec3(1.0, 0.92, 0.8) * flash * 0.30;
}
