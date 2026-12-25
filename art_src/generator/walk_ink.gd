extends SceneTree
const Ink = preload("res://scripts/mix_look.gd")
const Pet = preload("res://scripts/pet_3d.gd")
func _initialize() -> void:
	var a := {"pet": "res://assets/pets/fso_owl", "looks": "tattoo,block,comic,story,glass"}
	for q in OS.get_cmdline_user_args():
		var kv := q.trim_prefix("--").split("=")
		a[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute("/tmp/walk")
	await process_frame
	root.get_node("Settings").set_value("tier", 2)
	var s: Node = load("res://scenes/pet_test.tscn").instantiate()
	root.add_child(s)
	current_scene = s
	s.set_process(false)
	for c in s.get_children():
		if c is CanvasLayer: c.visible = false
	var cam: Camera3D = s.cam
	s.pet.free()
	for look in a.looks.split(","):
		var p := Pet.new()
		p.folder = a.pet
		s.add_child(p)
		p.set_process(false)
		p.set_shells(0)
		Ink.dress_ink(p.body, p._wings, a.pet, look, 1.0)
		p.go_to(Vector3(0, 0, -40))
		for i in 50: p._process(1.0 / 60.0)
		cam.fov = 24.0
		for f in 4:
			for i in 5: p._process(1.0 / 60.0)
			var t: Vector3 = p.global_position + Vector3(0, 0.50, 0.0)
			cam.position = t + Vector3(-2.8, 0.75, -1.4)
			cam.look_at(t)
			for i in 2: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/walk/ink_%s_%d.png" % [look, f])
		p.free()
	print("LOOK SHOTS")
	quit()
