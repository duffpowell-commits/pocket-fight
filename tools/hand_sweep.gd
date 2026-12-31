extends SceneTree
## Every mix of the hand-shaped animals: each pair both ways round, each three in every order of leader and face, and a spread of fours and fives.
## Grown at full size, each one has to be one closed skin on its bones, light enough for a phone, out of the ground, with something of every animal
## in it. Needs no picture. Long, so it's done in slices, side by side:
##   godot --headless --path . --script tools/hand_sweep.gd -- <slice> <of> [quick] [with:elephant] [lead:turtle]        prints BAD lines, then SWEEP PASS or FAIL

const Recipe = preload("res://scripts/pets/pet_recipe.gd")
const Maker = preload("res://scripts/pets/pet_maker.gd")
const Check = preload("res://tests/test_hand_pets.gd")


static func mixes() -> Array:
	var K := Recipe.open(); var L: Array = []
	for i in K.size():
		for j in range(i + 1, K.size()):
			for q in 2: L.append([[K[i], K[j]], [K[i], K[j]][q], [K[i], K[j]][1 - q]])
			for k in range(j + 1, K.size()):
				for l in 3: for f in 3: var n := [K[i], K[j], K[k]]; L.append([n, n[l], n[f]])
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for z in 300:
		var n := K.duplicate(); var o: Array = []
		for q in 4 + z % 2: o.append(n.pop_at(rng.randi() % n.size()))
		L.append([o, o[0], o[1 + rng.randi() % 2]])
	return L


func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var from := int(a[0]) if a.size() > 0 else 0; var of := int(a[1]) if a.size() > 1 else 1; var quick := "quick" in a; var L := mixes(); var n := 0; var bad := 0; var most := 0; var slow := 0; var t0 := Time.get_ticks_msec()
	for w: String in a:
		if w.begins_with("with:"): L = L.filter(func(q: Array) -> bool: return w.trim_prefix("with:") in q[0])
		if w.begins_with("lead:"): L = L.filter(func(q: Array) -> bool: return w.trim_prefix("lead:") == q[1])
	for i in range(from, L.size(), of):
		var q: Array = L[i]; var r := Recipe.fresh(q[0], q[1], q[2]); var t := Time.get_ticks_msec(); var g := Maker.build(r, 2.0) if quick else Maker.whole(r, false); t = Time.get_ticks_msec() - t; n += 1; slow = maxi(slow, t)
		var tri: int = (g.I.size() + g.marks.I.size() + g.extra.I.size() + g.eye.I.size()) / 3; most = maxi(most, tri); var why := Check.trouble(g)
		if tri > Maker.BUDGET: why += " %d triangles" % tri
		for k: String in q[0]: if Recipe.words(r, k).is_empty(): why += " nothing of the " + k
		if why != "": bad += 1; print("BAD %s | %s leads | %s face: %s" % ["+".join(q[0]), q[1], q[2], why])
	print("SWEEP %s slice %d of %d: %d of %d mixes, %d bad, most triangles %d, slowest %d ms, %d s" % ["PASS" if bad == 0 else "FAIL", from, of, n, L.size(), bad, most, slow, (Time.get_ticks_msec() - t0) / 1000]); quit(1 if bad > 0 else 0)
