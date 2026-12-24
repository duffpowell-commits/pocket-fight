extends SceneTree
## Turns baked wings (wings.bin + wings.json + wings_color.png) into <out>/wings.res: one mesh a side, with the fold as blend shapes.
##   godot --headless --path . --script tools/build_part.gd -- --src=/path/to/bake --out=res://assets/pets/fso_owl

const Part := preload("res://scripts/pet_part.gd")


func _v(a: PackedFloat32Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in a.size() / 3:
		o.append(Vector3(-a[i * 3 + 1], a[i * 3 + 2], -a[i * 3]))
	return o


func _initialize() -> void:
	var src := ""
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--src="):
			src = a.trim_prefix("--src=")
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + "/wings.json"))
	var f := FileAccess.open(src + "/wings.bin", FileAccess.READ)
	var part := Part.new()
	part.bone = info["bone"]
	for p in info["parts"]:
		var n := int(p["nv"])
		var nf := int(p["nf"])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v(f.get_buffer(n * 12).to_float32_array())
		a[Mesh.ARRAY_NORMAL] = _v(f.get_buffer(n * 12).to_float32_array())
		var uv := f.get_buffer(n * 8).to_float32_array()
		var vu := PackedVector2Array()
		for i in n:
			vu.append(Vector2(uv[i * 2], uv[i * 2 + 1]))
		a[Mesh.ARRAY_TEX_UV] = vu
		var idx := f.get_buffer(nf * 12).to_int32_array()
		for i in nf:
			var t := idx[i * 3 + 1]
			idx[i * 3 + 1] = idx[i * 3 + 2]
			idx[i * 3 + 2] = t
		a[Mesh.ARRAY_INDEX] = idx
		if p.has("color"):                      # the body's own coat colour, so the wing has no edge where it starts
			var cf := f.get_buffer(n * 16).to_float32_array()
			var cs := PackedColorArray()
			for i in n:
				cs.append(Color(cf[i * 4], cf[i * 4 + 1], cf[i * 4 + 2]))
			a[Mesh.ARRAY_COLOR] = cs
		var m := ArrayMesh.new()
		m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED        # the shapes are whole poses, not offsets
		var shapes := []
		for s in p["shapes"]:
			m.add_blend_shape(s)
			var b := []
			b.resize(3)
			b[0] = _v(f.get_buffer(n * 12).to_float32_array())
			b[1] = _v(f.get_buffer(n * 12).to_float32_array())
			shapes.append(b)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, shapes)
		m.surface_set_name(0, p["name"])
		part.meshes.append(m)
	var err := ResourceSaver.save(part, out + "/wings.res", ResourceSaver.FLAG_COMPRESS)
	print("PART SAVED %s err=%d meshes=%d" % [out, err, part.meshes.size()])
	quit(0 if err == OK else 1)
