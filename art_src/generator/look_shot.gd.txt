extends SceneTree
## --pet=res://.. --looks=,painted,cartoon,spirit --views=game,quarter,face --size
const Pet = preload("res://scripts/pet_3d.gd")
const Ink = preload("res://scripts/mix_look.gd")
const V := {"side": [PI/2, 0.06, 4.6, 26.0, 0.5, 0.05], "quarter": [PI - 0.75, 0.14, 4.2, 26.0, 0.55, 0.05], "face": [PI - 0.62, 0.10, 1.9, 34.0, 0.98, 0.0], "game": [0.85, 0.40, 5.24, 40.0, 0.30, -0.6]}
func _initialize() -> void:
	var a := {"pet": "res://assets/pets/fso_owl", "looks": ",painted,cartoon,spirit", "views": "game,quarter,face", "wing": "0", "a": "33d9ff", "b": "9e5cff", "tag": "", "calm": "3.4", "ground": "", "moth": ""}
	for q in OS.get_cmdline_user_args():
		var kv := q.trim_prefix("--").split("=")
		a[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute("/tmp/look")
	await process_frame
	root.get_node("Settings").set_value("tier", 2)
	var s: Node = load("res://scenes/pet_test.tscn").instantiate()
	root.add_child(s)
	current_scene = s
	s.set_process(false)
	for c in s.get_children():
		if c is CanvasLayer: c.visible = false
	var cam: Camera3D = s.cam
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	s.pet.free()
	s.pet = Pet.new()
	s.pet.folder = a.pet
	s.add_child(s.pet)
	s.pet.set_process(false)
	s.pet.set_wing(float(a.wing))
	s.pet.set_shells(0)
	if a.ground != "": preload("res://scripts/mix_look.gd").dress_meadow(s, a.ground)
	for look in a.looks.split(","):
		if not look in Pet.MIXES and not look in Ink.INKS and look != "six": s.pet.set_look(look, Color(a.a), Color(a.b))
		for v in a.views.split(","):
			var k: Array = V[v]
			var f := Vector3(0, k[4], k[5])
			if v == "face": f = s.pet.skeleton.global_transform * s.pet.skeleton.get_bone_global_pose(s.pet.skeleton.find_bone("head")).origin + Vector3(0, 0.04, -0.08)
			if look == "six": Ink.dress_six(s.pet.body, s.pet._wings, a.pet, 1.5 if v == "game" else 1.0)
			elif look in Ink.INKS: Ink.dress_ink(s.pet.body, s.pet._wings, a.pet, look, 1.5 if v == "game" else 1.0, float(a.calm), a.moth == "")
			elif look in Pet.MIXES: s.pet.set_mix(look, 1.55 if v == "game" else 1.0, float(a.calm))
			cam.fov = k[3]
			cam.position = f + Vector3(sin(k[0]) * cos(k[1]), sin(k[1]), cos(k[0]) * cos(k[1])) * k[2]
			cam.look_at(f)
			for i in 2: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/look/%s%s_%s.png" % [a.tag, look if look != "" else "now", v])
	print("LOOK SHOTS")
	quit()
