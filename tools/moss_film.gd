extends SceneTree
## Old Moss's fight on film or in stills, played by the bot:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x540 --script tools/moss_film.gd -- --out=/tmp/moss --how=good --seed=3 --fps=20 --every=1 --from=0 --upto=400
## --end=1 starts with one blow left in him, and goes on after the card: he yields, gets up, the flowers. --every=10 keeps one frame in ten: a quick look. --moves=1 shows each of his moves once, from the side, in place of a fight.
const Bot = preload("res://scripts/brawl_bot.gd")
var o := {"out": "/tmp/moss", "how": "good", "seed": "3", "fps": "20", "every": "1", "from": "0", "upto": "400", "moves": "0", "end": "0"}
var n := 0
var g: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2: o[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(o.out)
	await process_frame
	root.get_node("Settings").values["tier"] = 2
	seed(int(o.seed))
	var F := load("res://scripts/forest.gd")
	F.pretend()
	F.forest_path = "user://moss_film_%s.json" % o.seed
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F.forest_path))
	change_scene_to_file("res://scenes/forest.tscn")
	for i in 4: await process_frame
	g = current_scene
	g.set_process(false)
	g.sim.rng.seed = int(o.seed)
	g.sim.story.said = {"wake": 1, "hide": 1, "near": 1}
	g.sim._moss_calm(0.2)
	g.sim.pet.at = g.Map.TREE + Vector3(-6.5, 0, 1.5)
	g.sim.pet.face = -PI / 2
	g._yaw = -0.9
	g._settle()
	g.sim._moss_fight(false)
	for b in [g.sim.pet.b, g.sim.moss.b]: b.set_detail(2)
	var fps := int(o.fps)
	if o.end == "1":
		g.sim.moss_watched = true
		g.sim.moss.f.hp = 6.0
	if o.moves == "1":
		await _moves(fps)
	else:
		var bot := Bot.new(o.how, int(o.seed))
		for i in int(o.upto):
			bot.think(g.sim, 1.0 / fps)
			g._bot_stick = g.sim.stick.rotated(g._yaw)
			g._process(1.0 / fps)
			if g.sim.over != "":
				await create_timer(0.02).timeout
			await _frame(i)
			if g._sheet != null and i > int(o.from) and i % int(o.every) == 0:
				if o.end == "0":
					break
				for k in 12:
					await _frame(i)
					i += 1
				g._walk_on()
				bot = null
				g._bot_stick = Vector2.ZERO
				for k in fps * 14:
					g._bot_stick = Vector2(0.0, 0.5) if k > fps * 7 and k < fps * 9 else Vector2.ZERO
					g._process(1.0 / fps)
					await _frame(i)
					i += 1
				break
	print("MOSS %d frames, %s after %.0f s, pet %.0f, him %.0f" % [n, g.sim.over, g.sim.time, g.sim.pet.f.hp, g.sim.moss.f.hp])
	quit()


func _moves(fps: int) -> void:
	var cam := Camera3D.new()
	g.add_child(cam)
	cam.fov = 40.0
	cam.make_current()
	g._hud.visible = false
	g.person.visible = false
	var i := 0
	for m: String in ["shove", "gore", "slam", "bellow", "hurt", "stun", "down"]:
		g.sim.moss.at = g.Map.TREE + Vector3(-5.0, 0, 5.0)
		g.sim.moss.face = -PI / 2
		g.sim.pet.at = g.sim.moss.at + g.sim.moss.fwd() * 3.4
		g.sim.pet.safe = 9.0
		g.sim._free(g.sim.moss)
		if m in ["hurt", "stun", "down"]:
			g.sim._start(g.sim.moss, m, "live", 1.4)
			g.sim.moss.b.jolt(Vector3(-1, 0, 0.3), 0.9, "antlers")
		else:
			g.sim.begin(g.sim.moss, m)
		for k in int(2.0 * fps):
			g.sim._pause = 9.0
			g.sim.pet.safe = 9.0
			g._bot_stick = Vector2.ZERO
			g._process(1.0 / fps)
			cam.look_at_from_position(g.sim.moss.at + Vector3(1.2, 1.7, 7.4), g.sim.moss.at + Vector3(1.0, 1.35, 0))
			cam.make_current()
			g.place.open_to(cam.position, cam.position, cam.position, cam.position)
			await _frame(i)
			i += 1


func _frame(i: int) -> void:
	if i < int(o.from) or i >= int(o.upto) or i % int(o.every) != 0:
		if i % 20 == 0: await process_frame
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [o.out, n], 0.88)
	n += 1
