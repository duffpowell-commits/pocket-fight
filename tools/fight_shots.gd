extends SceneTree
## Every move of the boar fight, frozen at its wind-up and its blow, for judging the look:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 780x360 --script tools/fight_shots.gd -- --out=/tmp/f --who=pet
const DT := 1.0 / 60.0


func _initialize() -> void:
	var out := "/tmp/f"
	var who := "pet"
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--who="): who = a.trim_prefix("--who=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	root.get_node("Settings").values["tier"] = 0
	load("res://scripts/brawl.gd").pretend()                     # its own save: never the player's
	change_scene_to_file("res://scenes/brawl.tscn")
	for i in 3: await process_frame
	var g := current_scene
	g.set_process(false)
	g.sim.pet.b.set_detail(2)
	g.sim.boar.b.set_detail(2)
	var moves: Array = {"pet": ["bite", "pounce", "strike", "dive", "dodge"], "boar": ["shove", "hook", "charge", "fling"]}[who]
	for m: String in moves:
		if only != "" and m != only:
			continue
		g.sim.reset()
		g.sim._pause = 99.0
		var far: float = {"bite": 2.1, "strike": 2.7, "pounce": 3.2, "dive": 3.2, "charge": 4.2, "fling": 3.6}.get(m, 2.2)
		g.sim.pet.at = Vector3(0, 0, far * 0.5)
		g.sim.boar.at = Vector3(0, 0, -far * 0.5)
		for i in 20: _step(g)
		if who == "pet": g.sim.press(m)
		else: g.sim.begin(g.sim.boar, m)
		var s: Variant = g.sim.get(who)
		var i := 0
		var last := ""
		var shot := {}
		while i < 200 and shot.size() < 3:
			_step(g)
			i += 1
			var k: float = 1.0 - s.left / s.full
			for w: Array in [["tell", 0.88], ["live", 0.55], ["rest", 0.10]]:
				if s.phase == w[0] and s.move == m and k >= w[1] and not shot.has(w[0]):
					shot[w[0]] = true
					g._camera(1.0, 0.0)
					g._telegraph()
					await process_frame
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("%s/%s_%s_%d.png" % [out, who, m, shot.size()])
			if s.move == "" and i > 5 and last != "":
				break
			last = s.move
		print("SHOT ", m, " ", shot.keys())
	quit()


func _step(g: Node) -> void:
	g.sim.step(DT)
	for e in g.sim.events:
		if e.kind == "hit": print("  hit ", e.move, " -> ", e.part)
	g.sim.events.clear()
	g.sim.freeze = 0.0
