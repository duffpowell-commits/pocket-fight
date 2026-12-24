extends SceneTree
## Pictures of the blended pet from the real engine, for docs/renders and for judging the look:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 720x1280 --script tools/pet_shot.gd -- --out=/tmp/pet
func _initialize() -> void:
	var out := "/tmp/pet"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var s: Node = load("res://scenes/pet_test.tscn").instantiate()
	root.add_child(s)
	current_scene = s
	await _go(4)
	for v in [["front", 2.45, false], ["side", 1.57, false], ["back", 0.6, false], ["face", 2.65, true], ["face_front", 3.1, true]]:
		s.cam_yaw = v[1]
		s.close_up = v[2]
		s._camera(1.0)
		await _go(3)
		s._camera(1.0)
		await _snap(out + "/" + v[0] + ".png")
	s.close_up = false
	s.pet.go_to(Vector3(0, 0, -4))
	s.pet._pace = 1.0
	for i in 4:
		s.pet._phase = i / 4.0
		s.pet._pose(0.016)
		s.cam_yaw = 1.57
		s._camera(1.0)
		s.set_process(false)
		s.pet.set_process(false)
		await _snap(out + "/walk%d.png" % i)
	print("PET SHOTS ", out)
	quit()
func _go(n: int) -> void:
	for i in n: await process_frame
func _snap(p: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(p)
