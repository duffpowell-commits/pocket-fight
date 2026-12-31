// Trees that would hide your pet or what it's fighting break up into dots along the way, so you always see both.
uniform vec3 see_a = vec3(0.0);
uniform vec3 see_b = vec3(0.0);
uniform vec3 see_c = vec3(0.0);               // your pet's face
uniform vec3 see_d = vec3(0.0);               // and you
uniform int see_n = 2;                        // how many of the four count
uniform float see_r = 0.0;                    // how wide the gap is; 0 = never
uniform float see_stop = 0.45;                // and how far short of them it ends
bool in_the_way(vec3 p, vec3 eye, vec2 screen) {
	if (see_r <= 0.0) return false;
	float gap = 9.0;
	for (int i = 0; i < see_n; i++) {
		vec3 to = (i == 0 ? see_a : i == 1 ? see_b : i == 2 ? see_c : see_d) - eye; float len = length(to); vec3 way = to / len; float along = dot(p - eye, way);
		if (along < len - see_stop) gap = min(gap, length(p - eye - way * max(along, 0.0)) / see_r);
	}
	if (gap > 1.25) return false;
	vec2 q = fract(screen / 7.0) - 0.5;          // tattoo dots: few in the middle, more toward the edge
	return length(q) > smoothstep(0.55, 1.25, gap) * 0.72;
}
// Whoever walks right up to the camera does the same, before you see the inside of their head.
bool too_close(vec3 p, vec3 eye, vec2 screen) {
	return length(fract(screen / 7.0) - 0.5) > smoothstep(1.2, 2.1, distance(p, eye)) * 0.72;
}
