shader_type spatial;
// Anything in the place that isn't an animal: its colour in two flat tones, cut by the light, like the animals.
render_mode ambient_light_disabled, specular_disabled;
uniform vec3 color : source_color = vec3(0.5);
void fragment() { ALBEDO = color * COLOR.rgb; }
void light() {
	float s = smoothstep(0.48, 0.52, clamp(dot(NORMAL, LIGHT) * 0.5 + 0.5, 0.0, 1.0) * mix(0.55, 1.0, ATTENUATION));
	DIFFUSE_LIGHT += mix(vec3(0.62, 0.55, 0.64), vec3(1.06), s) * LIGHT_COLOR / PI * 0.86;
}
