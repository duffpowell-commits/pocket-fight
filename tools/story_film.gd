extends SceneTree
## Films of the Forest's story, played by the stick, for Duff to judge the moves before a merge. One scene a run, so several can be made at once:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x540 --script tools/story_film.gd -- --out=/tmp/film --scene=watch
## --fps=20 frames a second, --from=100 --upto=200 draws only those frames, so a long scene can be made in pieces.
## Scenes: morning (home, and out to the stream), watch (the tall grass by the treehouse), walkin (straight up to Old Moss, and away again), close (his moves, near by)
var g: Node
var out := "/tmp/film"
var n := 0
var close_cam: Camera3D
var fps := 20
var from_ := 0
var upto := 1 << 30


func _initialize() -> void:
	var scene := "watch"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--scene="):
			scene = a.trim_prefix("--scene=")
		for k: String in ["fps", "from", "upto"]:
			if a.begins_with("--%s=" % k):
				set("from_" if k == "from" else k, int(a.get_slice("=", 1)))
	DirAccess.make_dir_recursive_absolute(out)
	seed(3)
	await process_frame
	root.get_node("Settings").values["tier"] = 2
	var F := load("res://scripts/forest.gd")
	F.pretend()
	F.forest_path = "user://story_film_%s.json" % scene
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F.forest_path))
	change_scene_to_file("res://scenes/forest.tscn")
	for i in 4: await process_frame
	g = current_scene
	g.set_process(false)
	for b in [g.sim.pet.b, g.sim.boar.b, g.sim.moss.b]:
		b.set_detail(2)
	var tree: Vector3 = g.Map.TREE
	g.sim.boar.at = Vector3(-10, 0, -18)
	match scene:
		"morning":
			await _go(Vector2.ZERO, 6.0)
			await _to([Vector3(1.0, 0, 9.0), Vector3(1.0, 0, 1.6)], 1.0)
			await _go(Vector2.ZERO, 4.0)
		"watch":
			g.sim.story.said = {"wake": 1, "hide": 1, "near": 1}
			_at(Vector3(9.5, 0, 0.5), -0.8)
			g.sim._moss_calm(0.40)
			await _to([Vector3(12.6, 0, -2.6)], 1.0)
			await _to([Vector3(14.9, 0, -6.0)], 0.5)
			await _go(Vector2.ZERO, 16.0)
		"walkin":
			g.sim.story.said = {"wake": 1, "hide": 1, "near": 1}
			g.sim._moss_calm(0.995)
			for i in 200: g.sim.step(1.0 / 30.0)
			g.sim.events.clear()
			_at(tree + Vector3(-12.0, 0, 2.5), -PI / 2)
			await _to([tree + Vector3(-7.0, 0, 3.0)], 1.0, 4.0)
			await _go(Vector2.ZERO, 5.0)
			await _to([Vector3(8, 0, -3), Vector3(2, 0, -2)], 1.0)
			await _go(Vector2.ZERO, 6.0)
		"close":
			close_cam = Camera3D.new()
			g.add_child(close_cam)
			close_cam.fov = 42.0
			g._hud.visible = false
			g.narrator.visible = false
			_at(Vector3(0, 0, -14), 0.0)
			g.sim._moss_calm(0.80)
			g.person.visible = false
			var from := tree + Vector3(-5.6, 1.7, 6.8)
			for i in fps * 18:
				g._process(1.0 / fps)
				g._hud.visible = false
				g.narrator.visible = false
				close_cam.look_at_from_position(from, tree.lerp(g.sim.moss.at, 0.6) + Vector3(0, 1.35, 0))
				close_cam.make_current()
				g.place.open_to(from, from, from, from)
				await _frame()
	print("FILM %d frames" % n)
	quit()


func _at(p: Vector3, face: float) -> void:
	g.sim.pet.at = p
	g.sim.pet.face = face
	g._yaw = face + 0.25
	g._settle()


## Walk there, spot by spot, pushing the stick this hard.
func _to(spots: Array, hard: float, most := 12.0) -> void:
	for p: Vector3 in spots:
		for i in int(most * fps):
			var d: Vector3 = (p - g.sim.pet.at) * Vector3(1, 0, 1)
			if d.length() < 0.4 or g.sim.moss_mood == "guard" and hard == 1.0 and most < 12.0:
				break
			g._bot_stick = Vector2(d.x, d.z).normalized().rotated(g._yaw) * hard
			g._process(1.0 / fps)
			await _frame()


func _go(stick: Vector2, secs: float) -> void:
	g._bot_stick = stick
	for i in int(secs * fps):
		g._process(1.0 / fps)
		await _frame()


func _frame() -> void:
	if n < from_ or n >= upto:
		n += 1
		if n % 20 == 0: await process_frame
		if n > upto: quit()
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [out, n], 0.88)
	n += 1
