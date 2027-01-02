extends SceneTree
## Losing, on film or in stills: the last blow, the card, the walk home, the scar in the morning.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x540 --script tools/home_film.gd -- --out=/tmp/home --by=moss --fps=20 --every=10 --part=neck --side=1
## --every=10 keeps one frame in ten. --pet=giraffe,fox grows one in place of the first pet.
const MyPet = preload("res://scripts/pets/my_pet.gd")
const Recipe = preload("res://scripts/pets/pet_recipe.gd")
var o := {"out": "/tmp/home", "by": "boar", "fps": "20", "every": "1", "part": "legs", "side": "1", "pet": "", "x": "", "z": "", "after": "9"}
var n := 0
var g: Node


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2: o[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(o.out)
	await process_frame
	root.get_node("Settings").values["tier"] = 2
	var F := load("res://scripts/forest.gd")
	F.pretend()
	F.forest_path = "user://home_film.json"
	MyPet.path = "user://home_film_pet.json"
	for p: String in [F.forest_path, MyPet.path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if o.pet != "":
		var who: Array = Array(o.pet.split(","))
		var recipe := Recipe.fresh(who, who[0], who[0])
		if recipe.v != 2 or not Recipe.store(recipe, MyPet.path):
			push_error("Expected a saved hand-shaped pet")
			quit(1)
			return
	change_scene_to_file("res://scenes/forest.tscn")
	for i in 4: await process_frame
	g = current_scene
	g.set_process(false)
	g.sim.story.said = {"wake": 1, "hide": 1, "near": 1, "boar_seen": 1}
	var fps := int(o.fps)
	var s: Node = g.sim
	if o.by == "moss":
		s.pet.at = g.Map.TREE + Vector3(-5.0, 0, 3.0)
		s._moss_calm(0.2)
		s.moss.at = s.pet.at + Vector3(2.0, 0, -1.0)
		s._moss_fight(false)
	else:
		s.pet.at = Vector3(1.0, 0, -9.0)
		s.hog.at = s.pet.at + Vector3(0.6, 0, -2.0)
		s.wake(false)
	if o.x != "": s.pet.at = Vector3(float(o.x), 0, float(o.z)); s.boar.at = s.pet.at + Vector3(0, 0, -2)
	s.pet.face = 0.4
	g._yaw = 0.8
	g._settle()
	for i in fps: await _frame()
	s.pet.f.hp = 1.0
	s._start(s.boar, "shove", "live", 0.3)
	s._land(s.boar, {"part": o.part, "at": s.pet.at + Vector3(cos(0.4), 0, -sin(0.4)) * 0.3 * float(o.side) + Vector3(0, 0.5, 0)})
	for i in int(fps * 1.2): await _frame()
	var deadline := Time.get_ticks_msec() + 12000
	while g._sheet == null and Time.get_ticks_msec() < deadline:
		await create_timer(0.05).timeout
	if g._sheet == null or s.over != "lost" or (o.pet != "" and not s.pet.b._by_hand):
		push_error("Missing loss card or hand-shaped fixture")
		quit(1)
		return
	for i in fps: await _frame()
	g._carry()
	while g._home != null: await _frame()
	OS.delay_msec(5)
	for i in fps * int(o.after): await _frame()
	if s.scars.size() != 1 or s.pet.b.scars != s.scars:
		push_error("The morning is missing its scar")
		quit(1)
		return
	print("HOME ", o.out, " ", n, " frames, scars ", s.scars, " hand ", s.pet.b._by_hand)
	quit()


func _frame() -> void:
	g._process(1.0 / float(o.fps))
	n += 1
	if n % int(o.every) != 0:
		return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [o.out, n], 0.92)
