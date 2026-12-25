// Wildmade's locked color rule, one texel at a time. Values come from ColorRule.uniforms(). In and out: the sRGB color as painted.
uniform vec4 rule_rows[24];
uniform vec4 rule_own;          // darkest, lightest, middle of this part, and the leader's coat

vec3 color_rule(vec3 c) {
	vec3 k = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
	vec3 m = pow(max(vec3(dot(k, vec3(0.4122214708, 0.5363325363, 0.0514459929)), dot(k, vec3(0.2119034982, 0.6806995451, 0.1073969566)), dot(k, vec3(0.0883024619, 0.2817188376, 0.6299787005))), 0.0), vec3(1.0 / 3.0));
	float l = dot(m, vec3(0.2104542553, 0.7936177850, -0.0040720468));
	float lo = rule_rows[0].x;
	float hi = rule_rows[23].x;
	float gain = clamp((hi - lo) / (rule_own.y - rule_own.x + 1e-6), 1.0, 1.35);
	l = clamp(rule_own.z + 0.75 * max(0.0, rule_own.w - rule_own.z) + (l - rule_own.z) * gain, lo, hi);
	float f = (l - lo) / max(hi - lo, 1e-6) * 23.0;
	int i = min(int(f), 22);
	vec4 q = mix(rule_rows[i], rule_rows[i + 1], f - float(i));
	vec2 d = normalize(q.yz) * q.w;
	vec3 t = vec3(l + 0.3963377774 * d.x + 0.2158037573 * d.y, l - 0.1055613458 * d.x - 0.0638541728 * d.y, l - 0.0894841775 * d.x - 1.2914855480 * d.y);
	t = t * t * t;
	t = clamp(vec3(dot(t, vec3(4.0767416621, -3.3077115913, 0.2309699292)), dot(t, vec3(-1.2684380046, 2.6097574011, -0.3413193965)), dot(t, vec3(-0.0041960863, -0.7034186147, 1.7076147010))), 0.0, 1.0);
	return mix(t * 12.92, 1.055 * pow(t, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, t));
}
