extends SceneTree
## Renders the picture behind the title from the game itself: the Forest late in the day, and the first pet in it.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1760x800 --script tools/title_art.gd -- --out=/tmp/title.png [--hour=17.6]


func _initialize() -> void:
	var o := {"out": "/tmp/title.png", "hour": "17.4", "x": "1", "z": "9", "yaw": "2.6", "cam": "0.9,0.62,2.9", "at": "0.75,0.85,0", "fov": "42"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	await process_frame
	root.get_node("Settings").values["tier"] = 2
	var F := load("res://scripts/forest.gd")
	F.forest_path = "user://title_art.json"
	load("res://scripts/pets/my_pet.gd").path = "user://title_art_none.json"
	change_scene_to_file("res://scenes/forest.tscn")
	for i in 4: await process_frame
	var g := current_scene
	g.set_process(false)
	for c in g.get_children():
		if c is CanvasLayer or c is Control:
			c.visible = false
	var s: Node = g.sim
	var v := func(t: String) -> Vector3: var q := t.split_floats(","); return Vector3(q[0], q[1], q[2])
	s.pet.at = Vector3(float(o.x), 0, float(o.z))
	s.pet.face = float(o.yaw)
	s.boar.at = s.pet.at + Vector3(-3.0, 0, -12.0)
	g.place.at(float(o.hour))
	g.person.visible = false
	var cam := Camera3D.new()
	g.add_child(cam)
	cam.fov = float(o.fov)
	cam.look_at_from_position(s.pet.at + v.call(o.cam), s.pet.at + v.call(o.at))
	cam.make_current()
	g.place.open_to(s.pet.at + Vector3(0, 0.7, 0), s.pet.at + Vector3(0, 0.7, 0))
	s.pet.b.mark = 1.0
	s.pet.b.set_detail(2)
	s.pet.b.set_wing(0.0)
	for h in [s.pet, s.boar]:
		h.b.position = h.at
		h.b.rotation.y = h.face
	s.pet.b.look = cam.global_position
	for i in 40:
		s.pet.b.drive(1.0 / 30.0, 0.0, 0.0)
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(o.out)
	print("ART ", o.out)
	quit()
