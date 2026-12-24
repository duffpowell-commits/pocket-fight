shader_type spatial;
// The same look for a phone that struggles. What it leaves out is marked LITE in pet_six.gdshaderinc.
#define LITE
render_mode cull_disabled, depth_draw_opaque, specular_disabled, ambient_light_disabled;
#include "res://shaders/pet_look.gdshaderinc"
#include "res://shaders/pet_six.gdshaderinc"
