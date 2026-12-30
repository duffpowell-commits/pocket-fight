extends SceneTree
## Turns what docs/people/source/wardrobe.py made (name.bin + name.json, outside the game) into assets/people/parts/*.res and copies its sheets.
##   godot --headless --path . --script tools/build_wardrobe.gd -- --src=/path/to/out
const Part = preload("res://scripts/people/person_part.gd")
const Bones = preload("res://scripts/people/people_bones.gd")
const TO := "res://assets/people/parts"


func _pts(f: PackedFloat32Array) -> PackedVector3Array:       # made z up and facing +x; the game is y up, facing -z
	var p := PackedVector3Array()
	p.resize(f.size() / 3)
	for i in p.size():
		p[i] = Vector3(-f[i * 3 + 1], f[i * 3 + 2], -f[i * 3])
	return p


func _uv(f: PackedFloat32Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	p.resize(f.size() / 2)
	for i in p.size():
		p[i] = Vector2(f[i * 2], f[i * 2 + 1])
	return p


func _initialize() -> void:
	var src := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--src="):
			src = a.trim_prefix("--src=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TO))
	for file in DirAccess.get_files_at(src):
		if file.ends_with(".png"):
			DirAccess.copy_absolute(src + "/" + file, ProjectSettings.globalize_path(TO + "/" + file))
		if not file.ends_with(".bin"):
			continue
		var nm := file.trim_suffix(".bin")
		var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + "/" + nm + ".json"))
		var raw := FileAccess.get_file_as_bytes(src + "/" + file)
		var get_ := func(k: String) -> PackedByteArray: return raw.slice(int(info.at[k][0]), int(info.at[k][0]) + int(info.at[k][1]) * 4)
		var p := Part.new()
		for i in int(info.fits):
			p.fits.append(_pts((get_.call("v%d" % i) as PackedByteArray).to_float32_array()))
		p.normals = _pts((get_.call("n") as PackedByteArray).to_float32_array())
		for i in int(info.get("sizes", 0)):
			p.sizes.append(_pts((get_.call("m%d" % i) as PackedByteArray).to_float32_array()))
			p.size_normals.append(_pts((get_.call("q%d" % i) as PackedByteArray).to_float32_array()))
		p.uv = _uv((get_.call("uv") as PackedByteArray).to_float32_array())
		if info.at.has("uv2"):
			p.uv2 = _uv((get_.call("uv2") as PackedByteArray).to_float32_array())
		var c := (get_.call("c") as PackedByteArray).to_float32_array()
		for i in c.size() / 4:
			p.marks.append(Color(c[i * 4] / 255.0, c[i * 4 + 1] / 255.0, 0, c[i * 4 + 3]))
		p.bones = (get_.call("b") as PackedByteArray).to_int32_array()
		p.weights = (get_.call("w") as PackedByteArray).to_float32_array()
		var f := (get_.call("f") as PackedByteArray).to_int32_array()
		for i in f.size() / 3:
			p.index.append_array(PackedInt32Array([f[i * 3], f[i * 3 + 2], f[i * 3 + 1]]))
		p.cols = PackedStringArray(info.cols)
		var err := ResourceSaver.save(p, "%s/%s.res" % [TO, nm], ResourceSaver.FLAG_COMPRESS)
		print("PART %s %d points, %d fits, err=%d" % [nm, p.normals.size(), p.fits.size(), err])
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + "/bones.json"))
	var b := Bones.new()
	b.names = PackedStringArray(j.names)
	for q: float in j.parents:
		b.parents.append(int(q))
	for w: Dictionary in j.builds:
		var at := PackedVector3Array()
		for q: Array in w.pos:
			at.append(Vector3(-q[1], q[2], -q[0]))
		b.at.append(at)
		b.scale.append(w.scale)
	for w: Array in j.moves:
		var by := PackedVector3Array()
		for q: Array in w:
			by.append(Vector3(-q[1], q[2], -q[0]))
		b.sizes.append(by)
	var hl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + "/hairlines.json"))
	for k: String in hl:
		b.hairlines[k] = PackedFloat32Array(hl[k])
	print("BONES err=%d" % ResourceSaver.save(b, TO + "/bones.res", ResourceSaver.FLAG_COMPRESS))
	quit()
