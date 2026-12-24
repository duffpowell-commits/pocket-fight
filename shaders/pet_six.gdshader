shader_type spatial;
// WILDMADE'S LOOK (Duff, Dec 24 2026, "take number 6 ... improve the details"): flat cartoon colour, tattoo dots, brush lines that draw each animal's own coat, a clean pen for folds and edges, glass in the wings, gold where two animals meet.
// Every mark is read off the pet's own sheets, so it sits where that animal is and rides on the body.
render_mode cull_disabled, depth_draw_opaque, specular_disabled, ambient_light_disabled;
#include "res://shaders/pet_look.gdshaderinc"
#include "res://shaders/pet_six.gdshaderinc"
