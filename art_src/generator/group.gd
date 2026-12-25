extends SceneTree
const Pet = preload("res://scripts/pet_3d.gd")
const Ink = preload("res://scripts/mix_look.gd")
func _initialize() -> void:
	await process_frame
	root.get_node("Settings").set_value("tier", 2)
	var s: Node = load("res://scenes/pet_test.tscn").instantiate()
	root.add_child(s)
	current_scene = s
	s.set_process(false)
	for c in s.get_children():
		if c is CanvasLayer: c.visible = false
	s.pet.free()
	Ink.dress_meadow(s, "tattoo")
	var spots := {"7": [-1.85, -0.75, 0.75], "S": [-0.80, 0.55, 0.62], "8": [0.85, 0.55, -0.62], "9": [1.90, -0.75, -0.75], "boar": [0.10, -1.55, 0.70]}
	for k: String in spots:
		var p := Pet.new()
		p.folder = "res://assets/pets/_rev_" + k
		s.add_child(p)
		p.set_process(false)
		p.position = Vector3(spots[k][0], 0, spots[k][1])
		p.rotation.y = PI + spots[k][2]
		if k == "boar": p.scale = Vector3.ONE * 1.15
		p.set_shells(0)
		Ink.dress_six(p.body, p._wings, p.folder, 1.25)
	var cam: Camera3D = s.cam
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	for v: Array in [["front", Vector3(0.0, 1.35, 4.9), Vector3(0, 0.62, -0.35), 36.0], ["high", Vector3(-2.6, 2.6, 4.4), Vector3(0, 0.45, -0.5), 36.0]]:
		cam.position = v[1]
		cam.look_at(v[2])
		cam.fov = v[3]
		for i in 2: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/look/group_%s.png" % v[0])
	quit()
