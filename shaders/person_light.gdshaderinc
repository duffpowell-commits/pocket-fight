// One clean shadow for people. Colors are the numbers a painter would type, mixed as they are: in the Compatibility renderer (the only one we use)
// a sheet's colors arrive the same way, so nothing is turned to light and back.
const vec3 PEN = vec3(0.165, 0.110, 0.141);
vec2 rnd2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float stipple(vec2 p, float size) { p /= size; vec2 i = floor(p); float b = 9.0; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 c = i + vec2(float(x), float(y)); b = min(b, length(p - c - 0.25 - 0.5 * rnd2(c + 41.0))); } return b; }
#include "res://shaders/see_through.gdshaderinc"
varying vec3 world;
// In the Forest a person between your pet and the camera breaks up into dots (Person.open_to). Never on the maker's screen.
bool hides_it(vec3 p, vec3 eye, vec2 screen) { return see_r > 0.0 && (in_the_way(p, eye, screen, vec2(0.0)) || too_close(p, eye, screen)); }
