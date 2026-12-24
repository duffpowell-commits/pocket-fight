extends SceneTree
## Turns a baked pet (pet.bin + pet.json, made outside the game) into assets/pets/<name>/pet.res:
## one ArrayMesh with skin weights, plus the bone list the game builds its skeleton from.
##   godot --headless --path . --script tools/build_pet.gd -- --src=/path/to/bake --out=res://assets/pets/name
## The bake uses z-up, nose at +x, left side at +y. Godot wants y-up and the pet walking toward -z.

const Baked := preload("res://scripts/pet_data.gd")


func _v(x: float, y: float, z: float) -> Vector3:
	return Vector3(-y, z, -x)


func _initialize() -> void:
	var src := ""
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--src="):
			src = a.trim_prefix("--src=")
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + "/pet.json"))
	var f := FileAccess.open(src + "/pet.bin", FileAccess.READ)
	var mesh := ArrayMesh.new()
	for s in info["surfaces"]:
		var n := int(s["nv"])
		var nf := int(s["nf"])
		var pos := f.get_buffer(n * 12).to_float32_array()
		var nor := f.get_buffer(n * 12).to_float32_array()
		var tan := f.get_buffer(n * 16).to_float32_array()
		var uv := f.get_buffer(n * 8).to_float32_array()
		var col := f.get_buffer(n * 16).to_float32_array()
		var bon := f.get_buffer(n * 16).to_int32_array()
		var wei := f.get_buffer(n * 16).to_float32_array()
		var idx := f.get_buffer(nf * 12).to_int32_array()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var vp := PackedVector3Array()
		var vn := PackedVector3Array()
		var vt := PackedFloat32Array()
		var vu := PackedVector2Array()
		var vc := PackedColorArray()
		for i in n:
			vp.append(_v(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]))
			vn.append(_v(nor[i * 3], nor[i * 3 + 1], nor[i * 3 + 2]))
			var t := _v(tan[i * 4], tan[i * 4 + 1], tan[i * 4 + 2])
			vt.append_array(PackedFloat32Array([t.x, t.y, t.z, 1.0]))
			vu.append(Vector2(uv[i * 2], uv[i * 2 + 1]))
			vc.append(Color(col[i * 4], col[i * 4 + 1], col[i * 4 + 2], col[i * 4 + 3]))
		# the axis change is a rotation, so only Godot's clockwise front faces need the flip
		var ix := PackedInt32Array()
		for i in nf:
			ix.append_array(PackedInt32Array([idx[i * 3], idx[i * 3 + 2], idx[i * 3 + 1]]))
		a[Mesh.ARRAY_VERTEX] = vp
		a[Mesh.ARRAY_NORMAL] = vn
		a[Mesh.ARRAY_TANGENT] = vt
		a[Mesh.ARRAY_TEX_UV] = vu
		a[Mesh.ARRAY_COLOR] = vc
		a[Mesh.ARRAY_BONES] = bon
		a[Mesh.ARRAY_WEIGHTS] = wei
		a[Mesh.ARRAY_INDEX] = ix
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.surface_set_name(mesh.get_surface_count() - 1, s["name"])
	var d := Baked.new()
	d.mesh = mesh
	for b in info["bones"]:
		d.bone_names.append(b["name"])
		d.bone_parents.append(int(b["parent"]))
		d.bone_pos.append(_v(b["pos"][0], b["pos"][1], b["pos"][2]))
	var look: Variant = JSON.parse_string(FileAccess.get_file_as_string(src + "/look.json")) if FileAccess.file_exists(src + "/look.json") else null
	if look is Dictionary:
		d.look = {"iris": look["iris"], "pupil": Vector2(look["pw"], look["ph"]), "moth": look["moth"]}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var err := ResourceSaver.save(d, out + "/pet.res", ResourceSaver.FLAG_COMPRESS)
	print("PET SAVED %s err=%d surfaces=%d bones=%d" % [out, err, mesh.get_surface_count(), d.bone_names.size()])
	quit(0 if err == OK else 1)
