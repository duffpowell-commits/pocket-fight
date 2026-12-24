extends SceneTree
## A whole fight on the frozen commit, from the first second to the card, played only by finger events on the stick and the buttons
## (the bot that decides sees what a player sees). Nothing is staged: full health on both sides, no placement.
## Every hit is logged with where the pet stood around the boar at the moment of contact: 0 = its nose, 90 = its flank, 180 = its tail.
const Bot = preload("res://scripts/brawl_bot.gd")
var _held := {}
func _initialize() -> void:
	var o := {"out": "/tmp/pf2", "as": "good", "seed": "3"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2: o[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(o["out"])
	await process_frame
	root.get_node("Settings").values["tier"] = 0
	load("res://scripts/brawl.gd").pretend()
	change_scene_to_file("res://scenes/brawl.tscn")
	for i in 3: await process_frame
	var g := current_scene
	seed(int(o["seed"])); g.sim.rng.seed = int(o["seed"]); g._begin()
	for b in [g.sim.pet.b, g.sim.boar.b]: b.set_shells(4)
	print("LOG start: pet %.0f of %.0f, boar %.0f of %.0f" % [g.sim.pet.f.hp, g.sim.pet.f.max_hp, g.sim.boar.f.hp, g.sim.boar.f.max_hp])
	var bot := Bot.new(o["as"], int(o["seed"])); var stick := Vector2.ZERO
	_finger(g, 0, g.pad.home(), "down"); root.disable_3d = true
	var boar_hp: float = g.sim.boar.f.hp; var pet_hp: float = g.sim.pet.f.hp; var shots := 0; var shoot := 0; var tag := ""; var bins := {}
	for i in 30 * 150:
		var keep: Array = [g.sim.stick, g.sim._want, g.sim._want_left]
		g.sim._want = ""; bot.think(g.sim, 1.0 / 30.0)
		var want: String = g.sim._want; var way: Vector2 = g.sim.stick.rotated(g._yaw)
		g.sim.stick = keep[0]; g.sim._want = keep[1]; g.sim._want_left = keep[2]
		stick = stick.lerp(way, 0.45); _finger(g, 0, g.pad.home() + stick * g.pad.RADIUS, "drag")
		if want != "" and not _held.has(1): _finger(g, 1, g.pad.spot(want), "down"); _held[1] = [want, 2]
		elif _held.has(1):
			_held[1][1] -= 1
			if _held[1][1] <= 0: _finger(g, 1, g.pad.spot(_held[1][0]), "up"); _held.erase(1)
		await process_frame
		if g.sim.boar.f.hp < boar_hp:
			var to: Vector3 = (g.sim.pet.at - g.sim.boar.at) * Vector3(1, 0, 1); var f: Vector3 = g.sim.boar.fwd()
			var ang := rad_to_deg(f.signed_angle_to(to.normalized(), Vector3.UP)); var side := "front" if absf(ang) < 50 else "tail" if absf(ang) > 130 else "left flank" if ang > 0 else "right flank"
			var j: Dictionary = g.sim.boar.b._jolt
			bins[g.sim.pet.move + " " + side] = bins.get(g.sim.pet.move + " " + side, 0) + 1
			print("LOG %5.1f s  %-6s lands from its %-11s %4.0f degrees, boar %.0f -> %.0f" % [g.sim.time, g.sim.pet.move, side, ang, boar_hp, g.sim.boar.f.hp])
			if "flank" in side and shots < 11 and bins[g.sim.pet.move + " " + side] <= 2: shoot = 5; tag = "%s_%s_%d" % [g.sim.pet.move, side.replace(" ", "_"), int(ang)]
		boar_hp = g.sim.boar.f.hp
		if g.sim.pet.f.hp < pet_hp: print("LOG %5.1f s  the boar's %s takes the pet to %.0f" % [g.sim.time, g.sim.boar.move, g.sim.pet.f.hp])
		pet_hp = g.sim.pet.f.hp
		if shoot > 0:
			if shoot == 5 or shoot == 1:
				root.disable_3d = false; await RenderingServer.frame_post_draw; await process_frame; await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%02d_%s%s.png" % [o["out"], shots, tag, "" if shoot == 5 else "_gives"]); shots += 1; root.disable_3d = true
			shoot -= 1
		if g.sim.over != "" and g._sheet != null: break
	root.disable_3d = false
	for k in 40: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/90_card.png" % o["out"])
	var words := []
	if g._sheet != null: words = g._sheet.find_children("*", "Label", true, false).map(func(l): return l.text)
	print("LOG end after %.1f s: over '%s', pet %.0f, boar %.0f, card %s" % [g.sim.time, g.sim.over, g.sim.pet.f.hp, g.sim.boar.f.hp, words]); print("LOG hits by side: ", bins)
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
