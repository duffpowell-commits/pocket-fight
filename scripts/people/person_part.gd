extends Resource
## One thing a person can wear or have: a head, a hairstyle, a jacket. Made by tools/build_wardrobe.gd, put together by person.gd.
## `fits` holds its points once for each of the four heads (heads, hair, glasses) or the four builds (clothes): the same thing, cut to size.

@export var fits: Array[PackedVector3Array] = []
@export var normals: PackedVector3Array
@export var sizes: Array[PackedVector3Array] = []           # for each body size after the slim one: how far every point moves
@export var size_normals: Array[PackedVector3Array] = []    # and which way it faces then
@export var uv: PackedVector2Array
@export var uv2: PackedVector2Array             # a face: where each point is on the drawn card
@export var marks: PackedColorArray             # r and g: which two of `cols` are this point's; a: how wide the ink is here
@export var bones: PackedInt32Array
@export var weights: PackedFloat32Array
@export var index: PackedInt32Array
@export var cols: PackedStringArray             # names of the colors it uses, wardrobe.gd says what they are

static var _cut := {}


## The mesh for one fit in one body size (0 = as it was made). It also remembers where each point stood at rest, so dots and ink ride on the cloth.
func cut(fit: int, size := 0) -> ArrayMesh:
	size = mini(size, sizes.size())
	var k := "%s:%d:%d" % [resource_path, fit, size]
	if _cut.has(k) and resource_path != "":
		return _cut[k]
	if _cut.size() > 60:                          # somebody trying everything on: let go of what isn't worn
		_cut.clear()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var p: PackedVector3Array = fits[mini(fit, fits.size() - 1)]
	var n := normals
	if size > 0:
		p = p.duplicate()
		n = size_normals[size - 1]
		var by := sizes[size - 1]
		for i in p.size():
			p[i] += by[i]
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty():
		a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_COLOR] = marks
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	a[Mesh.ARRAY_INDEX] = index
	a[Mesh.ARRAY_CUSTOM0] = p.to_byte_array().to_float32_array()
	a[Mesh.ARRAY_CUSTOM1] = n.to_byte_array().to_float32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	_cut[k] = m
	return m
