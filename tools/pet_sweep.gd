extends SceneTree
## Does every body land every move? 48 leaders and one five-animal pet, each with BITE, STRIKE, POUNCE and DIVE from two distances and two
## angles. A quarter of them at a time, so four can run side by side:
##   godot --headless --path . --script tools/pet_sweep.gd -- --part=0      (to 3)    Prints a line a pet: "ok" or what it missed.
const Recipe = preload("res://scripts/pets/pet_recipe.gd")
const Maker = preload("res://scripts/pets/pet_maker.gd")
const MadePet = preload("res://scripts/pets/made_pet.gd")
const MyPet = preload("res://scripts/pets/my_pet.gd")
const Sim = preload("res://scripts/brawl_sim.gd")
const TICK := 1.0 / 60.0
func _initialize() -> void:
	await process_frame
	var part := 0
	for a in OS.get_cmdline_user_args(): if a.begins_with("--part="): part = int(a.trim_prefix("--part="))
	var ids := Recipe.order()
	var sets := []
	for i in ids.size():
		sets.append([ids[i], ids[(i + 7) % ids.size()], ids[(i + 19) % ids.size()]])
	sets.append(["fox", "owl", "snake", "deer", "octopus"])
	MyPet.path = "user://sweep.json"
	for i in sets.size():
		if i % 4 != part: continue
		var r := Recipe.fresh(sets[i], sets[i][0], sets[i][0])
		Recipe.store(r, MyPet.path)
		MyPet.adopt(r, MadePet.data(Maker.build(r, 2.6, false)))
		var s := Sim.new(); root.add_child(s)
		var b: Node = s.pet.b
		var miss := []
		for m: Array in [["bite", ""], ["strike", "tusks"], ["pounce", "legs"], ["dive", "snout"]]:
			for d: float in [2.0, 2.4]:
				for an: float in [0.0, 0.5]:
					s.reset(); s._pause = 99.0; s.boar.at = Vector3.ZERO; s.boar.face = 0.0; s.t.boar_turn = 0.0; s.t.boar_speed = 0.0
					s.pet.at = Vector3(-sin(an), 0, -cos(an)) * d; s.pet.face = an + PI
					for k in 12: s.step(TICK)
					s.press(m[0]); var got := "MISS"; var part_hit := ""
					for k in 96:
						s.step(TICK)
						for e: Dictionary in s.events:
							if e.kind == "hit": got = "hit"; part_hit = e.part
						s.events.clear()
						if got == "hit": break
					if got == "MISS" or m[1] != "" and part_hit != m[1]: miss.append("%s@%.1f/%.1f:%s" % [m[0], d, an, got if got == "MISS" else part_hit])
		var h: Vector3 = b._rest["head"]; var c: Vector3 = b._rest["chest"]
		print("SW %-34s head up %.2f fwd %.2f neck %.2f  | %s" % ["+".join(sets[i]), h.y, -h.z, h.distance_to(c), " ".join(miss) if miss else "ok"])
		s.free()
	quit()
