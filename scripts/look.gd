extends RefCounted
## WILDMADE'S LOOK, locked by Duff on Dec 24 2026 ("Lock that in to theres our art style for the game"): a cartoon animal inked like a tattoo, with
## stained glass wings and gold where its animals join. Anything that draws an animal or a place in this game dresses it here, so there is one look.
## Rules for new animals and places: docs/ART_LOCK.md.
##   dress(body, wings, folder, info)   an animal baked with its ink sheets. `info` is PetData.look: eye colour, pupil, kind of wing
##   ground(), blades(), round_hill(m)  the field

const FULL := preload("res://shaders/pet_six.gdshader")
const LITE := preload("res://shaders/pet_six_lite.gdshader")       # no dots, no dry brush: for low graphics, and for a fight that can't keep up
const EYE := preload("res://shaders/pet_eye.gdshader")
const LINE := preload("res://shaders/pet_line.gdshader")
const GROUND := preload("res://shaders/meadow_mix.gdshader")
const BLADES := preload("res://shaders/grass_mix.gdshader")
const INK := Color(0.05, 0.04, 0.06)
## How detailed to draw: OUTLINED and up have the ink outline, FULL has the dots.
enum {BARE, OUTLINED, INKED}

static var _kept := {}            # mesh -> the same mesh that remembers its standing pose


## A copy of a mesh that also remembers where each point stood and faced before any bone moved it, so ink rides on the skin and never swims.
static func with_rest(src: Mesh) -> ArrayMesh:
	if _kept.has(src):
		return _kept[src]
	var out := ArrayMesh.new()
	var from := src as ArrayMesh
	if from != null:
		out.blend_shape_mode = from.blend_shape_mode
		for i in from.get_blend_shape_count():
			out.add_blend_shape(from.get_blend_shape_name(i))
	var as_rgb := (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	for i in src.get_surface_count():
		var a := src.surface_get_arrays(i)
		a[Mesh.ARRAY_CUSTOM0] = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array().to_float32_array()
		a[Mesh.ARRAY_CUSTOM1] = (a[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array().to_float32_array()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, from.surface_get_blend_shape_arrays(i) if from != null else [], {}, as_rgb)
		out.surface_set_name(i, from.surface_get_name(i) if from != null else "s%d" % i)
	_kept[src] = out
	return out


## The ink outline: a line with a hand in it, heavier underneath.
static func outline(width: float, mark: float, rest := true) -> ShaderMaterial:
	var h := ShaderMaterial.new()
	h.shader = LINE
	h.set_shader_parameter("ink", INK)
	h.set_shader_parameter("width", width * lerpf(1.0, mark, 0.5))
	h.set_shader_parameter("rough", 0.12)
	h.set_shader_parameter("low", 0.75)
	h.set_shader_parameter("rest_ok", rest)
	return h


static func _paint(detail: int, mark: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FULL if detail == INKED else LITE
	m.set_shader_parameter("mark", mark)
	return m


## `mark` is how big the marks and the gold are drawn: 1 up close, 1.5 from the fight's camera.
static func dress(body: MeshInstance3D, wings: Array, folder: String, info: Dictionary, detail := INKED, mark := 1.5) -> void:
	for i in body.mesh.get_surface_count():
		var nm := (body.mesh as ArrayMesh).surface_get_name(i)
		if nm == "eye":
			var e := ShaderMaterial.new()
			e.shader = EYE
			e.set_shader_parameter("iris", Color(info["iris"]))
			e.set_shader_parameter("pupil", info["pupil"])
			body.set_surface_override_material(i, e)
			continue
		var m := _paint(detail, mark)
		if nm in ["body", "head"]:
			var s := 0 if nm == "body" else 1
			m.set_shader_parameter("color_tex", load(folder + "/pet_%d_color.png" % s))
			m.set_shader_parameter("ink_tex", load(folder + "/pet_%d_ink.png" % s))
			m.set_shader_parameter("ink2_tex", load(folder + "/pet_%d_ink2.png" % s))
		else:
			m.set_shader_parameter("plain", true)
		if detail > BARE and nm != "whiskers":
			m.next_pass = outline(0.0058 if nm in ["body", "head"] else 0.0040, mark)
		body.set_surface_override_material(i, m)
	for w: MeshInstance3D in wings:
		var m := _paint(detail, mark)
		m.set_shader_parameter("part", true)
		if info.get("moth", false):                       # a moth's wing is cut from a photo; a feather is drawn, and needs no sheet
			m.set_shader_parameter("moth", 1.0)
			m.set_shader_parameter("color_tex", load(folder + "/wings_color.png"))
			m.set_shader_parameter("ink_tex", load(folder + "/wings_ink.png"))
		if detail > BARE:
			m.next_pass = outline(0.0048, mark)
		w.material_override = m


static func ground(low: bool) -> ShaderMaterial:
	var g := ShaderMaterial.new()
	g.shader = GROUND
	g.set_shader_parameter("dots", not low)
	return g


static func blades() -> ShaderMaterial:
	var g := ShaderMaterial.new()
	g.shader = BLADES
	g.set_shader_parameter("ink", INK)
	return g


## A far hill: flat colour with the same line round it.
static func hill_line() -> ShaderMaterial:
	var h := outline(0.0012, 1.0, false)
	h.set_shader_parameter("rough", 0.35)
	return h
