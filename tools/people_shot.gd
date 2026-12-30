extends SceneTree
## The four people in the meadow, standing and walking, from any side:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x700 --script tools/people_shot.gd -- --out=/tmp/p.png [--speed=0] [--turn=0.4] [--phase=0.2] [--who=all]
const Person = preload("res://scripts/person.gd")
const Meadow = preload("res://scripts/meadow.gd")


func _initialize() -> void:
	var o := {"out": "/tmp/p.png", "speed": "0", "turn": "0.4", "phase": "0.15", "who": "all", "tall": "1.75", "at": "0.86"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	await process_frame
	var s := Node3D.new()
	root.add_child(s)
	Meadow.build(s, false)
	var who: Array = Person.WHO if o.who == "all" else [o.who]
	var n := who.size()
	for i in n:
		var p := Person.new()
		p.style = who[i]
		s.add_child(p)
		p.position = Vector3((i - (n - 1) * 0.5) * 0.95, 0, 0)
		p.rotation.y = PI + float(o.turn)
		p.face = p.rotation.y
		p.speed = float(o.speed)
		p._t = 1.0
		for k in 40:
			p.pose(1.0 / 60.0)
		p._phase = float(o.phase) + i * 0.13
		p.pose(0.0)
	var cam := Camera3D.new()
	s.add_child(cam)
	cam.fov = 20.0
	var far := float(o.tall) * 0.5 / tan(deg_to_rad(10.0)) * 1.06
	cam.look_at_from_position(Vector3(0, float(o.at) + 0.25, far), Vector3(0, float(o.at), 0))
	cam.make_current()
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(o.out)
	print("PEOPLE ", o.out)
	quit()
