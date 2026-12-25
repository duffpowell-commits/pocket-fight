extends RefCounted
## WILDMADE'S LOOK, locked by Duff on Dec 24 2026 ("Lock that in to theres our art style for the game"): flat cartoon colour,
## tattoo dots, brush lines that draw each animal's own coat, glass in the wings, gold where animals meet.
## Every mark is read off the animal's own sheets, so it sits where that animal is and rides on the body.
##
## An animal's folder holds: pet.res, pet_0/1_color (body, head), pet_0/1_ink (r line, g pane edge, b pane, a distance from a
## join), pet_0/1_ink2 (r pen line, g comb, b shade under the next lock, a light streak), look.json (eye), and wings.res +
## wings_color if it has any.

const BODY := preload("res://shaders/pet_look.gdshader")
const LINE := preload("res://shaders/pet_line.gdshader")
const EYE := preload("res://shaders/pet_eye.gdshader")
const INK := Color(0.05, 0.04, 0.06)
## What the phone draws: name, outline round the body.  LOW drops the dots and the outline, MEDIUM only the dots.
const DETAIL := ["LOW", "MEDIUM", "FULL"]

static var _kept := {}                       # a mesh -> the same mesh that remembers its rest


## A copy of a mesh that also remembers where each point stood and faced before any bone moved it, so the ink rides on the skin.
static func with_rest(src: ArrayMesh) -> ArrayMesh:
	if _kept.has(src):
		return _kept[src]
	var out := ArrayMesh.new()
	out.blend_shape_mode = src.blend_shape_mode
	for i in src.get_blend_shape_count():
		out.add_blend_shape(src.get_blend_shape_name(i))
	var f := (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	for i in src.get_surface_count():
		var a := src.surface_get_arrays(i)
		a[Mesh.ARRAY_CUSTOM0] = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array().to_float32_array()
		a[Mesh.ARRAY_CUSTOM1] = (a[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array().to_float32_array()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, src.surface_get_blend_shape_arrays(i), {}, f)
		out.surface_set_name(i, src.surface_get_name(i))
	_kept[src] = out
	return out


## The ink round a shape: a line with a hand in it, heavier underneath.
static func line(width: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = LINE
	for p: Array in [["width", width], ["rough", 0.12], ["low", 0.75], ["ink", INK]]:
		m.set_shader_parameter(p[0], p[1])
	return m


## Dress a body and its wings. `mark` 1 = seen up close; more for the fight camera, so dots and gold hold their size on screen.
static func dress(body: MeshInstance3D, wings: Array, folder: String, mark: float, detail: int) -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + "/look.json"))
	var wide := lerpf(1.0, mark, 0.5)
	for i in body.mesh.get_surface_count():
		var nm: String = body.mesh.surface_get_name(i)
		var m := ShaderMaterial.new()
		if nm == "eye":
			m.shader = EYE
			m.set_shader_parameter("iris", Color(info["iris"]))
			m.set_shader_parameter("pupil", Vector2(info["pw"], info["ph"]))
			body.set_surface_override_material(i, m)
			continue
		_body(m, mark, detail)
		if nm in ["body", "head"]:
			var s := 0 if nm == "body" else 1
			for t: String in ["color", "ink", "ink2"]:
				m.set_shader_parameter(t + "_tex", load("%s/pet_%d_%s.png" % [folder, s, t]))
			if detail > 0:
				m.next_pass = line(0.0058 * wide)
		else:
			m.set_shader_parameter("plain", true)
			if detail > 0 and nm != "whiskers":
				m.next_pass = line(0.0040 * wide)
		body.set_surface_override_material(i, m)
	for w: MeshInstance3D in wings:
		var m := ShaderMaterial.new()
		_body(m, mark, detail)
		m.set_shader_parameter("part", true)
		m.set_shader_parameter("color_tex", load(folder + "/wings_color.png"))
		m.set_shader_parameter("moth", 1.0 if info["moth"] else 0.0)
		if info["moth"]:
			m.set_shader_parameter("ink_tex", load(folder + "/wings_ink.png"))
		if detail > 0:
			m.next_pass = line(0.0048 * wide)
		w.material_override = m


static func _body(m: ShaderMaterial, mark: float, detail: int) -> void:
	m.shader = BODY
	m.set_shader_parameter("mark", mark)
	m.set_shader_parameter("detail", detail)


## Something of the place: a hill, a rock, a trunk. One flat colour in two tones, and the same line round it.
static func thing(c: Color, width := 0.0012) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/thing.gdshader")
	m.set_shader_parameter("color", c)
	var l := line(width)
	l.set_shader_parameter("rest_ok", false)
	m.next_pass = l
	return m
