extends SceneTree
## One move, filmed from the side with a still camera, for judging how a body holds together:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x540 --fixed-fps 60 --script tools/pounce_film.gd -- --out=/tmp/pounce [--move=pounce, or stand, down] [--lead=five] [--every=1] [--cam=side|front|game]
const Own = preload("res://scripts/pets/my_pet.gd")
const Recipe = Own.Recipe


func _initialize() -> void:
	var o := {"out": "/tmp/pounce", "move": "pounce", "lead": "five", "every": "1", "cam": "side", "secs": "1.9", "from": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(o["out"])
	await process_frame
	root.get_node("Settings").values["tier"] = 2
	Own.path = "user://pounce_film.json"
	var r := Recipe.fresh(["fox", "owl", "snake", "deer", "octopus"], "fox", "fox")
	if o["lead"] == "five":
		r.merge({"ears": "deer", "eyes": "owl", "horns": "deer", "tail": "snake", "wings": "owl", "back": null}, true)
	else:
		r = Recipe.fresh([o["lead"], "octopus"], o["lead"], o["lead"])
	r.arms = "octopus"
	Recipe.store(Recipe.clean(r), Own.path)
	load("res://scripts/brawl.gd").pretend()
	change_scene_to_file("res://scenes/brawl.tscn")
	for i in 3: await process_frame
	var g := current_scene
	g.sim.rng.seed = 3
	g._begin()
	for c in g.get_children():
		if c is CanvasLayer or c is Control:
			c.visible = false
	var s: Node = g.sim
	s._pause = 99.0; s.boar.at = Vector3.ZERO; s.boar.face = 0.0; s.t.boar_turn = 0.0; s.t.boar_speed = 0.0
	s.pet.at = Vector3(0, 0, -2.4); s.pet.face = PI
	g._mark.visible = false
	for i in 25: await process_frame
	var cam := Camera3D.new()
	g.add_child(cam)
	if o["cam"] == "side":
		cam.fov = 34.0
		cam.look_at_from_position(Vector3(4.0, 0.80, -2.7), Vector3(0.35, 0.50, -1.75))
	elif o["cam"] == "front":
		cam.fov = 34.0
		cam.look_at_from_position(Vector3(-3.0, 0.8, 1.6), Vector3(0, 0.45, -1.8))
	if o["cam"] != "game":
		cam.make_current()
	if o["move"] == "down":
		s.over = "lost"
		s._start(s.pet, "down", "live", 99.0)
	elif o["move"] != "stand":
		s.press(o["move"])
	var n := 0
	for i in int(float(o["secs"]) * 60.0):
		await process_frame
		if i % int(o["every"]) == 0 and i >= int(o["from"]):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [o["out"], n], 0.92)
			n += 1
	print("FILM %d frames of %s" % [n, o["move"]])
	Own.let_go()
	quit()
