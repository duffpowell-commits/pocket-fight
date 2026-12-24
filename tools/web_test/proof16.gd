extends SceneTree
## Vig's open points on #16, frame by frame, in the real fight scene of the frozen commit. The game decides everything after the first
## placement; nothing here changes its code. --what=roll|throw|sides|walk|win --out=DIR
var g: Node
var out := "/tmp/proof"
var n := 0
const DT := 1.0 / 60.0
func snap(tag: String) -> void:
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, tag]); n += 1
func run(k: int) -> void:
	for i in k: g._process(DT)
func place(pet: Vector3, boar: Vector3, boar_face: float) -> void:
	g._begin(); g.sim._pause = 99.0; g.sim.rng.seed = 4
	g._say("", "", 0.0)
	g.sim.boar.at = boar; g.sim.boar.face = boar_face; g.sim.pet.at = pet
	g.sim.pet.face = atan2(-(boar - pet).x, -(boar - pet).z); g._yaw = g.sim.pet.face + 0.35
	for i in 25: g.sim._pause = 99.0; g._process(DT)
func _initialize() -> void:
	var what := "roll"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--what="): what = a.trim_prefix("--what=")
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	root.get_node("Settings").values["tier"] = 0
	load("res://scripts/brawl.gd").pretend()
	change_scene_to_file("res://scenes/brawl.tscn")
	for i in 3: await process_frame
	g = current_scene; g.set_process(false); g._bot_stick = Vector2.ZERO
	var s: Node = g.sim
	match what:
		"roll", "hook":
			var m := "charge" if what == "roll" else "hook"
			place(Vector3(0, 0, 0.9 if m == "charge" else 0.2), Vector3(0, 0, -3.2 if m == "charge" else -2.0), PI)
			var hp: float = s.pet.f.hp
			s.begin(s.boar, m); run(14); await snap("tell")
			var i := 0
			var down := "bowled" if m == "charge" else "tossed"
			while s.pet.move != down and i < 200: s._pause = 99.0; run(1); i += 1
			print("LOG %s hit after %d frames, hp %.0f -> %.0f, state %s" % [m, i, hp, s.pet.f.hp, s.pet.move])
			await snap("hit"); var step := 0; var turned := 0.0; var high := 0.0
			while s.pet.move == down and step < 300:
				s._pause = 99.0; run(1); step += 1; turned = maxf(turned, absf(s.pet.b.spin.z)); high = maxf(high, s.pet.air)
				if step % 11 == 0 and n < 10: await snap("turn%03d" % int(rad_to_deg(s.pet.b.spin.z)))
			print("LOG down for %d frames, turned %.0f degrees, %.2f m up" % [step, rad_to_deg(turned), high])
			for k in 30: s._pause = 99.0; run(1)
			await snap("up"); print("LOG up again: idle %s spin %s air %.2f" % [s.pet.idle(), s.pet.b.spin, s.pet.air])
		"throw":
			g._begin(); run(1); var first := [g.cam.global_transform, g.cam.fov, g.cam.v_offset]; await snap("fresh_fight")
			for again in ["RESUME", "START OVER"]:
				place(Vector3(0, 0, 0.2), Vector3(0, 0, -2.0), PI); s.begin(s.boar, "hook")
				var i := 0
				while not (s.pet.move == "tossed" and s.pet.air > 0.5) and i < 300: s._pause = 99.0; run(1); i += 1
				await snap("in_the_air"); g.pause(); var air: float = s.pet.air; run(60); await snap("paused_in_the_air")
				print("LOG paused with the pet %.2f m up, %.2f m after 60 more frames, hp %.0f" % [air, s.pet.air, s.pet.f.hp])
				for b: Button in g._sheet.find_children("*", "Button", true, false):
					if b.text == again: b.pressed.emit(); break
				if again == "RESUME":
					run(12); await snap("resumed_falling")
					for k in 150: s._pause = 99.0; run(1)
					await snap("resumed_landed"); print("LOG resumed: idle %s air %.2f spin %s" % [s.pet.idle(), s.pet.air, s.pet.b.spin])
				else:
					run(1); await snap("started_over")
					print("LOG started over: camera the same as a fresh fight %s, spin %s, air %.2f, flash %.2f, hp %.0f of %.0f, boar %.0f of %.0f" % [g.cam.global_transform.is_equal_approx(first[0]) and is_equal_approx(g.cam.fov, first[1]) and is_equal_approx(g.cam.v_offset, first[2]), s.pet.b.spin, s.pet.air, s.pet.b.flash, s.pet.f.hp, s.pet.f.max_hp, s.boar.f.hp, s.boar.f.max_hp])
		"bite", "strike", "pounce", "dive":
			for side: Array in [["front", 0.0], ["its_left", PI / 2], ["its_right", -PI / 2]]:
				place(Vector3(sin(side[1]), 0, cos(side[1])) * 2.3, Vector3.ZERO, PI)
				var before: float = s.boar.f.hp; var parts: Dictionary = s.boar.f.parts.duplicate()
				g.press(what); var i := 0
				while s.boar.f.hp == before and i < 140: s._pause = 99.0; run(1); i += 1
				await snap("%s_hit" % side[0]); var most := {"body": Vector3.ZERO, "turn": Vector3.ZERO, "neck": Vector3.ZERO}
				for k in 14:
					s._pause = 99.0; run(1)
					for c: String in most:
						if (s.boar.b._jolt[c] as Vector3).length() > (most[c] as Vector3).length(): most[c] = s.boar.b._jolt[c]
					if k == 6: await snap("%s_gives" % side[0])
				var got := []
				for p: String in parts: if s.boar.f.parts[p] < parts[p]: got.append(p)
				print("LOG %s from %s: boar %.0f -> %.0f, parts hit %s, body pushed (sideways %+.2f, back %+.2f) m, turned (yaw %+.2f, roll %+.2f) rad, neck %s" % [what, side[0], before, s.boar.f.hp, got, most.body.x, most.body.z, most.turn.y, most.turn.z, most.neck])
		"walk":
			place(Vector3(0, 0, 3.6), Vector3(-2.4, 0, -2.6), PI); s.pet.at = Vector3(3.0, 0, 2.6)
			for k in 8:
				var was: Vector3 = s.boar.at
				
				for q in 9: s._pause = 99.0; run(1)
				print("LOG walk %d: boar went %.2f m, doing '%s'" % [k, was.distance_to(s.boar.at), s.boar.move]); await snap("walk")
		"win":
			place(Vector3(0, 0, 0.2), Vector3(0, 0, -2.0), PI); s.boar.f.hp = 2.0; g.press("bite")
			for k in 90: s._pause = 99.0; run(1); if s.over != "": break
			await snap("last_blow")
			for k in 1500:
				await process_frame; g._process(DT)
				if g._sheet != null: break
			for k in 20: await process_frame
			await snap("win_card"); run(600); await create_timer(1.5).timeout; await snap("win_card_left_alone")
			print("LOG win: over '%s', card up %s" % [s.over, g._sheet != null])
	quit()
