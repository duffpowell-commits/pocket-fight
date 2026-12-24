extends SceneTree
## A film of one fight, played by real fingers on the real buttons, for judging how it feels:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 780x360 --fixed-fps 30 --script tools/fight_film.gd -- --out=/tmp/film --secs=20 --as=ok --seed=3
const Bot = preload("res://scripts/brawl_bot.gd")
var _held := {}


func _initialize() -> void:
	var o := {"out": "/tmp/film", "secs": "20", "as": "ok", "seed": "3", "skip": "0", "shells": "4"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(o["out"])
	await process_frame
	root.get_node("Settings").values["tier"] = 0
	load("res://scripts/brawl.gd").pretend()                     # its own save: never the player's
	change_scene_to_file("res://scenes/brawl.tscn")
	for i in 3: await process_frame
	var g := current_scene
	seed(int(o["seed"]))
	g.sim.rng.seed = int(o["seed"])
	g._begin()
	for b in [g.sim.pet.b, g.sim.boar.b]:
		b.set_shells(int(o["shells"]))
	var bot := Bot.new(o["as"], int(o["seed"]))
	var stick := Vector2.ZERO
	_finger(g, 0, g.pad.home(), "down")
	var want := ""
	var n := 0
	var skip := int(float(o["skip"]) * 30.0)
	root.disable_3d = skip > 0
	for i in int(float(o["secs"]) * 30.0) + skip:
		if i == skip: root.disable_3d = false
		# the bot decides, fingers do it
		var keep: Array = [g.sim.stick, g.sim._want, g.sim._want_left]
		g.sim._want = ""
		bot.think(g.sim, 1.0 / 30.0)
		want = g.sim._want
		var way: Vector2 = g.sim.stick.rotated(g._yaw)
		g.sim.stick = keep[0]; g.sim._want = keep[1]; g.sim._want_left = keep[2]
		stick = stick.lerp(way, 0.45)
		_finger(g, 0, g.pad.home() + stick * g.pad.RADIUS, "drag")
		if want != "" and not _held.has(1):
			_finger(g, 1, g.pad.spot(want), "down")
			_held[1] = [want, 2]
		elif _held.has(1):
			_held[1][1] -= 1
			if _held[1][1] <= 0:
				_finger(g, 1, g.pad.spot(_held[1][0]), "up")
				_held.erase(1)
		await process_frame
		if i >= skip:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [o["out"], n], 0.9)
			n += 1
	print("FILM %d frames, %s after %.1f s" % [n, g.sim.over, g.sim.time])
	quit()


func _finger(g: Node, id: int, at: Vector2, what: String) -> void:
	var e: InputEvent
	if what == "drag":
		e = InputEventScreenDrag.new()
	else:
		e = InputEventScreenTouch.new()
		e.pressed = what == "down"
	e.index = id
	e.position = root.get_final_transform() * at
	Input.parse_input_event(e)
