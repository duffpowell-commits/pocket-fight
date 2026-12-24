extends SceneTree
## The pet's face, front and three-quarter, one row per pet folder:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 640x640 --script tools/face_shot.gd -- --out=/tmp/face --pets=res://assets/pets/fso_owl,...
const Pet = preload("res://scripts/pet_3d.gd")
func _initialize() -> void:
	var out := "/tmp/face"
	var pets := ["res://assets/pets/fso_owl"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--pets="):
			pets = Array(a.trim_prefix("--pets=").split(","))
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	root.get_node("Settings").set_value("tier", 2)
	var s: Node = load("res://scenes/pet_test.tscn").instantiate()
	root.add_child(s)
	current_scene = s
	for c in s.get_children():
		if c is CanvasLayer:
			c.visible = false
	for p in pets:
		s.pet.free()
		s.pet = Pet.new()
		s.pet.folder = p
		s.add_child(s.pet)
		s.pet.set_process(false)
		s.set_process(false)
		for v in [["front", PI, 0.27, true], ["quarter", PI - 0.72, 0.27, true], ["whole", 2.2, 0.72, false]]:
			s.close_up = v[3]
			s.cam_yaw = v[1]
			s.cam_dist = 4.3 * (v[2] / 0.30 if v[3] else v[2])
			s._camera(1.0)
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out + "/" + str(p).get_file() + "_" + v[0] + ".png")
	print("FACE SHOTS ", out)
	quit()
