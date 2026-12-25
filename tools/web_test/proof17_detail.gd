extends SceneTree
func _initialize() -> void:
	await process_frame
	var S := root.get_node("Settings"); var Q = load("res://scripts/quality.gd")
	load("res://scripts/brawl.gd").pretend()
	Q.apply(self, 2)
	change_scene_to_file("res://scenes/brawl.tscn")
	for i in 3: await process_frame
	var g := current_scene; g.set_process(false); g._bot_stick = Vector2.ZERO
	g.sim.rng.seed = 4; g._begin(); g._say("", "", 0.0)
	for i in 25: g.sim._pause = 99.0; g._last_us = 0; g._process(1.0 / 60.0)
	g.sim._pause = 99.0; g.sim.pet.at = Vector3(0, 0, 0.9); g.sim.boar.at = Vector3(0, 0, -1.6)
	for i in 40: g.sim._pause = 99.0; g._last_us = 0; g._process(1.0 / 60.0)
	for t in 3:
		Q.apply(self, t)
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		print("LOG tier %d: pet detail %d, boar %d, outline %s, 3D scale %.2f" % [t, g.sim.pet.b.detail, g.sim.boar.b.detail, g.sim.pet.b.body.get_surface_override_material(0).next_pass != null, root.scaling_3d_scale])
		root.get_texture().get_image().save_png("/tmp/lv/t%d.png" % t)
	root.scaling_3d_scale = 1.0
	for t in 3:
		for b in [g.sim.pet.b, g.sim.boar.b]: b.set_detail(t)
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/lv/s%d.png" % t)
	quit()
