// Trees that would hide your pet or what it's fighting break up into dots along the way, so you always see both.
uniform vec3 see_a = vec3(0.0);
uniform vec3 see_b = vec3(0.0);
uniform vec3 see_c = vec3(0.0);               // your pet's face
uniform vec3 see_d = vec3(0.0);               // and you
uniform int see_n = 2;                        // how many of the four count
uniform float see_r = 0.0;                    // how wide the gap is; 0 = never
uniform float see_stop = 0.45;                // and how far short of them it ends
// Is this whole trunk (or clump, or tent) nearer than your pet's face, and than you? 0 no, 1 well before. Asked of the whole thing and not of each
// dot of it: a trunk that touches a head goes right up to its edge, and one behind it gets no hole.
vec2 before_them(vec3 mid, vec3 eye) {
	vec2 to_c = see_c.xz - eye.xz; vec2 to_d = see_d.xz - eye.xz; vec2 it = mid.xz - eye.xz;
	return see_n < 4 ? vec2(0.0) : smoothstep(vec2(-0.05), vec2(0.20), vec2(length(to_c) - dot(it, normalize(to_c)), length(to_d) - dot(it, normalize(to_d))));
}
bool in_the_way(vec3 p, vec3 eye, vec2 screen, vec2 before) {
	if (see_r <= 0.0) return false;
	float gap = 9.0;
	for (int i = 0; i < see_n; i++) {
		vec3 to = (i == 0 ? see_a : i == 1 ? see_b : i == 2 ? see_c : see_d) - eye; float len = length(to); vec3 way = to / len; float along = dot(p - eye, way);
		float off = length(p - eye - way * max(along, 0.0)) / see_r;
		if (i < 2) { if (along < len - see_stop) gap = min(gap, off); }
		else gap = min(gap, off / max(i == 2 ? before.x : before.y, 0.001));
	}
	if (gap > 1.25) return false;
	vec2 q = fract(screen / 7.0) - 0.5;          // tattoo dots: few in the middle, more toward the edge
	return length(q) > smoothstep(0.55, 1.25, gap) * 0.72;
}
// Whoever walks right up to the camera does the same, before you see the inside of their head.
bool too_close(vec3 p, vec3 eye, vec2 screen) {
	return length(fract(screen / 7.0) - 0.5) > smoothstep(1.2, 2.1, distance(p, eye)) * 0.72;
}
