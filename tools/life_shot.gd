extends SceneTree
## Pictures of who lives in the Forest: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --script tools/life_shot.gd -- --out=/tmp/life
func _initialize() -> void:
	var out := "/tmp/life"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	root.get_node("Settings").values["tier"] = 2
	var F := load("res://scripts/forest.gd")
	F.forest_path = "user://life_shot.json"
	change_scene_to_file("res://scenes/forest.tscn")
	for i in 4: await process_frame
	var g := current_scene
	g.set_process(false)
	for c in g.get_children():
		if c is CanvasLayer or c is Control:
			c.visible = false
	var cam := Camera3D.new()
	g.add_child(cam)
	cam.fov = 40.0
	cam.make_current()
	var M: GDScript = g.Map
	var moss: Vector3 = M.MOSS
	for q: Array in [["moss_asleep", moss + Vector3(-7, 1.9, 5.5), moss + Vector3(0.6, 1.2, 0.6), Vector3(0, 0, 10), 9.0, 0.0], ["moss_awake", moss + Vector3(-5.0, 1.4, 3.6), moss + Vector3(0.3, 1.0, 0.2), moss + Vector3(-3.6, 0, 2.2), 17.5, 4.0],
			["otter", Vector3.INF, Vector3.INF, Vector3(-14, 0, 8), 10.0, 5.0], ["bat", Vector3.INF, Vector3.INF, Vector3(0, 0, 10), 21.8, 3.0]]:
		g.place.at(q[4])
		for i in int(q[5] * 30.0) + 2:
			g.life.live(1.0 / 30.0, q[3], g.sim.pet.at, q[4] > 20.0, q[4])
		g.sim.pet.at = q[3]
		g.sim.pet.b.position = q[3]
		var to: Vector3 = moss - q[3]
		g.sim.pet.b.rotation.y = atan2(-to.x, -to.z)
		g.person.position = q[3] + Vector3(-1.4, 0, 0.8)
		var from: Vector3 = q[1]
		var at: Vector3 = q[2]
		if q[0] == "otter":
			at = g.life.otter.position + Vector3(0, 0.35, 0); from = at + Vector3(1.4, 0.7, 3.4)
		if q[0] == "bat":
			at = g.life.bat.position + Vector3(0, 0.4, 0); from = at + Vector3(2.4, -1.4, 4.2)
		cam.look_at_from_position(from, at)
		g.life.otter.visible = true
		g.place.open_to(at, at)
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, q[0]])
	print("LIFE ", out)
	quit()
