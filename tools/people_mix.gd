extends SceneTree
## A row of made-up people, to look for anything poking through:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 2000x700 --script tools/people_mix.gd -- --out=/tmp/m.png --n=6 [--seed=1] [--set=hair] [--on=locs] [--turn=0.4] [--close=1] [--speed=0]
## --set=hair shows every choice of one kind on the same person (--on); without it they are random.
const Person = preload("res://scripts/person.gd")
const Wardrobe = preload("res://scripts/people/wardrobe.gd")
const Meadow = preload("res://scripts/meadow.gd")


func _initialize() -> void:
	var o := {"out": "/tmp/m.png", "n": "6", "seed": "1", "set": "", "on": "ponytail", "turn": "0.4", "close": "0", "speed": "0", "with": ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	await process_frame
	var s := Node3D.new()
	root.add_child(s)
	Meadow.build(s, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(o.seed)
	var all: Array = []
	for i in (Wardrobe.CHOICES[o.set].size() if o.set != "" else int(o.n)):
		var d := Wardrobe.anyone(rng) if o.set == "" else Wardrobe.start(o.on)
		if o.set != "":
			d[o.set] = Wardrobe.CHOICES[o.set].keys()[i]
		for kv: String in o.with.split(",", false):
			var v: String = kv.get_slice(":", 1)
			d[kv.get_slice(":", 0)] = v == "true" if v in ["true", "false"] else v
		all.append(d)
	var close: bool = o.close == "1"
	var gap := 0.42 if close else 0.92
	for i in all.size():
		var p := Person.new()
		p.style = all[i].from
		s.add_child(p)
		p.dress(all[i])
		p.position = Vector3((i - (all.size() - 1) * 0.5) * gap, 0, 0)
		p.rotation.y = PI + float(o.turn)
		p.face = p.rotation.y
		p.speed = float(o.speed)
		p._t = 1.0
		for k in 60:
			p.pose(1.0 / 60.0)
		p._phase = 0.2 + i * 0.13
		p.pose(0.0)
	var cam := Camera3D.new()
	s.add_child(cam)
	cam.fov = 14.0
	var tall := 0.60 if close else 1.95
	var mid := 1.52 if close else 0.90
	cam.look_at_from_position(Vector3(0, mid + 0.05, tall * 0.5 / tan(deg_to_rad(7.0))), Vector3(0, mid, 0))
	cam.make_current()
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(o.out)
	print("PEOPLE ", o.out)
	quit()
