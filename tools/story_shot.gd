extends SceneTree
## Pictures of the Forest's story: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --script tools/story_shot.gd -- --out=/tmp/story --only=round,push
## Old Moss walking round, at the ladder, sitting under it, the roar, the marks on the post, and the narrator's words.
var out := "/tmp/story"
var only := []
var g: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	root.get_node("Settings").values["tier"] = 2
	var F := load("res://scripts/forest.gd")
	F.pretend()
	F.forest_path = "user://story_shot.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F.forest_path))
	change_scene_to_file("res://scenes/forest.tscn")
	for i in 4: await process_frame
	g = current_scene
	g.set_process(false)
	var tree: Vector3 = g.Map.TREE
	var cam := Camera3D.new()
	g.add_child(cam)
	cam.fov = 40.0
	await _shot("words", Vector3(0.4, 0, 17.4), Vector2.ZERO, 6.0)
	_at(tree + Vector3(-4.0, 0, 5.2), 0.15)
	g.sim._moss_calm(0.86)
	await _shot("rounds_words", Vector3.INF, Vector2.ZERO, 3.4)
	for q: Array in [["hide_round", 0.6, 3.0], ["hide_push", 0.895, 3.0], ["hide_sit", 0.895, 11.0]]:
		_at(Vector3(14.9, 0, -6.0), 0.9)
		g._peek = 0.0
		g.sim.moss_watched = false
		g.sim._moss_calm(q[1])
		await _shot(q[0], Vector3.INF, Vector2.ZERO, q[2])
	_at(Vector3(12.6, 0, -3.6), -0.3)
	g.sim._moss_calm(0.895)
	await _shot("hide_far", Vector3.INF, Vector2.ZERO, 3.4)
	var free := func(what: String, from: Vector3, to: Vector3) -> void:
		if not only.is_empty() and not what in only: return
		cam.look_at_from_position(from, to)
		cam.make_current()
		g.place.open_to(from, from, from, from)
		g._hud.visible = false
		g.narrator.visible = false
		await _save(what)
		g._hud.visible = true
		g.cam.make_current()
	for q: Array in [["round", 0.12, 1.0], ["push", 0.9, 2.2], ["up", 0.9, 3.8], ["sit", 0.9, 8.5]]:
		_at(tree + Vector3(-4.0, 0, 5.4), 0.15)
		g.sim._moss_calm(q[1])
		_go(Vector2.ZERO, q[2])
		var from := tree + Vector3(-6.0, 1.7, 6.0)
		await free.call(q[0], from, tree + Vector3(0, 1.4, 0.6))
		await free.call(q[0] + "_side", tree + Vector3(5.5, 1.5, 5.5), tree + Vector3(-0.4, 1.3, 1.6))
	g.sim._moss_calm(0.5)
	await free.call("marks", tree + Vector3(-4.2, 1.6, -1.7), tree + Vector3(0, 1.6, 0))
	await free.call("marks_far", tree + Vector3(-6.5, 1.5, -2.6), tree + Vector3(0, 1.8, 0))
	_at(tree + Vector3(-6.4, 0, 2.0), -1.2)
	g.sim._moss_calm(0.2)
	g.sim.moss_notice = 1.0
	for s in 6:
		_go(Vector2.ZERO, 0.45)
		await _shot("roar%d" % s, Vector3.INF, Vector2.ZERO, 0.0)
	_go(Vector2.ZERO, 1.5)
	await _shot("guard", Vector3.INF, Vector2.ZERO, 0.0)
	print("STORY ", out)
	quit()


func _at(p: Vector3, face: float) -> void:
	g.sim.pet.at = p
	g.sim.pet.face = face
	g._yaw = face + 0.25
	g._settle()


func _go(stick: Vector2, secs: float) -> void:
	g._bot_stick = stick
	for i in int(secs * 30.0):
		g._process(1.0 / 30.0)


func _shot(what: String, at: Vector3, stick: Vector2, secs: float) -> void:
	if at != Vector3.INF:
		_at(at, 0.0)
	_go(stick, secs)
	if only.is_empty() or what in only or what.trim_suffix(what.right(1)) in only:
		await _save(what)


func _save(what: String) -> void:
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, what], 0.9)
