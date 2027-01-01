extends RefCounted
## Tests for the hand-shaped pets (scripts/pets/hand/). run_tests.gd calls run(check) and counts them.

const Maker = preload("res://scripts/pets/pet_maker.gd")
const Made = preload("res://scripts/pets/made_pet.gd")
const Recipe = preload("res://scripts/pets/pet_recipe.gd")


const BONES := ["hips", "mid", "chest", "neck1", "neck2", "head", "tail0", "tail1", "tail2", "tail3", "tail4", "tail5", "tail6", "tail7", "FL0", "FL1", "FL2", "FL3", "FR0", "FR1", "FR2", "FR3", "HL0", "HL1", "HL2", "HL3", "HR0", "HR1", "HR2", "HR3", "earL", "earR", "wingL", "wingR"]      # what the walk and the fight reach for, by number


## What's wrong with a grown body, in words, or "" when it's whole: one closed skin, every point held by its bones, no foot in the ground.
static func trouble(g: Dictionary) -> String:
	var P: PackedVector3Array = g.P; var I: PackedInt32Array = g.I; var W: PackedFloat32Array = g.A.w; var why: Array = []; var ed := {}; var link := PackedInt32Array(range(P.size())); var low := 9.0; var off := 0; var far := g.bones.size() as int; var lost := 0
	for k in range(0, I.size(), 3):
		for q in 3:
			var a := I[k + q]; var b := I[k + (q + 1) % 3]; var key := mini(a, b) * 1000000 + maxi(a, b); ed[key] = ed.get(key, 0) + 1
			while link[a] != a: link[a] = link[link[a]]; a = link[a]
			while link[b] != b: link[b] = link[link[b]]; b = link[b]
			link[maxi(a, b)] = mini(a, b)
	var open := 0; for k in ed: open += ed[k] & 1
	var roots := {}
	for k in P.size():
		var a := k
		while link[a] != a: a = link[a]
		roots[a] = roots.get(a, 0) + 1; low = minf(low, P[k].z)
		if not P[k].is_finite(): lost += 1
		if absf(W[k * 4] + W[k * 4 + 1] + W[k * 4 + 2] + W[k * 4 + 3] - 1.0) > 0.002 or minf(minf(W[k * 4], W[k * 4 + 1]), minf(W[k * 4 + 2], W[k * 4 + 3])) < -0.0001: off += 1
	for q: Dictionary in [g.extra, g.marks]: for p: Vector3 in q.P: lost += int(not p.is_finite())
	for b: int in g.extra.bone: lost += int(b < 0 or b >= far)
	if open > 0: why.append("%d open edges" % open)
	var room := {}      # a loose chip counts, but not a pocket the skin closed up inside itself between two haunches: that one's inside out, and nobody can see it
	for k in range(0, I.size(), 3):
		var a := I[k]
		while link[a] != a: a = link[a]
		room[a] = room.get(a, 0.0) + P[I[k]].dot(P[I[k + 1]].cross(P[I[k + 2]]))
	var whole: float = room[roots.find_key(roots.values().max())]; var chips := 0
	for a: int in roots: if roots[a] < (roots.values().max() as int) and room[a] * whole > 0.0: chips += roots[a]
	if chips > 24 or P.size() - (roots.values().max() as int) > 200: why.append("the skin is in %d pieces, %d points loose" % [roots.size(), chips])
	if off > 0: why.append("%d points hang on nothing" % off)
	if lost > 0: why.append("%d points are nowhere" % lost)
	if range(34).any(func(q: int) -> bool: return g.bones[q].n != BONES[q]): why.append("a bone is out of its place")
	var names := {}; for q: Dictionary in g.bones: names[q.n] = true
	if names.size() != g.bones.size(): why.append("%d bones have a name that's taken, so what hangs on them goes with another" % (g.bones.size() - names.size()))
	if low < -0.04: why.append("%.0f mm in the ground" % (low * -1000.0))
	var t := torn(g); if t[0] > 0.14: why.append("the skin tears %.0f mm between %s and %s" % [t[0] * 1000.0, t[1], t[2]])
	return ", ".join(why)


## Head down to strike, tail up, a leg forward: how much longer one edge of the skin gets, and which bones pull on it. A peacock's shark fin
## hung half on its neck, and came out like a sail when it pecked (Dec 31 2026).
static func torn(g: Dictionary) -> Array:
	var bend := {"neck1": 45.0, "neck2": 35.0, "head": 20.0, "tail0": -25.0, "tail1": -20.0, "tail3": -20.0, "FL0": 30.0, "FR0": -30.0, "HL0": -30.0, "HR0": 30.0, "FL1": -35.0, "HR1": -35.0}
	var few := 1.0 - smoothstep(0.16, 0.40, (g.bones[5].at as Vector3).distance_to(g.bones[3].at)); for b in ["neck1", "neck2", "head"]: bend[b] *= lerpf(1.0, 0.62, few)      # pet_3d.gd, _reach: hardly any neck bends less
	var M: Array[Transform3D] = []; var G: Array[Transform3D] = []; var P: PackedVector3Array = g.P; var I: PackedInt32Array = g.I; var B: PackedInt32Array = g.A.b; var W: PackedFloat32Array = g.A.w; var Q := PackedVector3Array(); Q.resize(P.size())
	for b: Dictionary in g.bones:
		var l := Transform3D(Basis(Vector3(0, 1, 0), deg_to_rad(bend.get(b.n, 0.0))), b.at if b.p < 0 else (b.at as Vector3) - (g.bones[b.p].at as Vector3)); G.append(l if b.p < 0 else G[b.p] * l); M.append(G[-1] * Transform3D(Basis(), -(b.at as Vector3)))
	for i in P.size():
		var v := Vector3.ZERO
		for q in 4: if W[i * 4 + q] > 0.0: v += (M[B[i * 4 + q]] * P[i]) * W[i * 4 + q]
		Q[i] = v
	var out := [0.0, "", ""]
	for k in range(0, I.size(), 3):
		for q in 3:
			var a := I[k + q]; var b := I[k + (q + 1) % 3]; var d := Q[a].distance_to(Q[b]) - P[a].distance_to(P[b])
			if d > out[0]:
				out = [d, a, b]
	if out[0] > 0.0:
		for z in 2:
			var i: int = out[z + 1]; var m := 0
			for q in 4: if W[i * 4 + q] > W[i * 4 + m]: m = q
			out[z + 1] = "%s (%.2f, %.2f, %.2f)" % [g.bones[B[i * 4 + m]].n, P[i].x, P[i].y, P[i].z]
	return out


## Every one of them leads, wears another's face and lends its own parts, whole each time. (tools/hand_sweep.gd does every mix there is.)
static func every_one_grows(check: Callable) -> void:
	var K := Recipe.open(); check.call(K.size() == Recipe.SHAPED.size(), "the shaped animals are all animals the game knows")
	check.call(trouble(Maker.build(Recipe.fresh(["scorpion", "centipede"], "scorpion", "scorpion"), 2.0)) == "", "a scorpion walks on its own legs and a centipede's, each on bones of its own")
	for i in K.size():
		var n := [K[i], K[(i + 5) % K.size()], K[(i + 9) % K.size()]]; var r := Recipe.fresh(n, n[0], n[i % 3]); var g := Maker.build(r, 2.0); var why := trouble(g); check.call(r.v == 2 and why == "", "%s: %s" % ["+".join(n), why])
		var need := ["hips", "mid", "chest", "neck1", "neck2", "head"]; for j in 8: need.append("tail%d" % j)
		for l: String in ["FL", "FR", "HL", "HR"]: for j in 4: need.append(l + str(j))
		need += ["earL", "earR", "wingL", "wingR"]; check.call(range(34).all(func(q: int) -> bool: return g.bones[q].n == (need.slice(0, 14) + need.slice(14))[q]), "+".join(n) + " has the bones the walk and the fight use, in their places")
		for k: String in n: check.call(not Recipe.words(r, k).is_empty(), "%s gives %s something you can see" % [k, "+".join(n)])


## Whatever it's doing, no more than a paw's fur of it is in the ground.
static func they_stay_above_ground(check: Callable, tree: SceneTree) -> void:
	var Beast: GDScript = load("res://scripts/beast.gd")
	for q: Array in [["fox", "snake", "owl"], ["giraffe", "elephant", "scorpion"], ["snake", "octopus", "peacock"], ["centipede", "shark", "fox"], ["turtle", "porcupine", "elephant"]]:
		var g := Maker.build(Recipe.fresh(q, q[0], q[0]), 2.4); var b: Node3D = Beast.new(); b.made = Made.data(g); tree.root.add_child(b); var low := sink(b); b.free(); check.call(low[0] > -0.05, "%s, %s: its %s goes %.0f mm into the ground" % ["+".join(q), low[1], low[2], low[0] * -1000.0])


## The lowest this pet gets in any of its moves: [height, move, bone].
static func sink(b: Node3D, moves := ["", "bite", "strike", "pounce", "dive", "dodge", "hurt", "stun", "down", "win"]) -> Array:
	var sk: Skeleton3D = b.skeleton; var S: Array = []; var out := [9.0, "", ""]
	for i in b.body.mesh.get_surface_count(): if b.body.mesh.surface_get_name(i) in ["body", "claws"]: S.append(b.body.mesh.surface_get_arrays(i))
	for m: String in moves:
		b.still(); b.move = m; b.air = 0.0
		for t in 48:
			b.phase = "tell" if t < 18 else "live"; b.air = 0.7 * sin(PI * clampf((t - 18) / 24.0, 0.0, 1.0)) if m in ["pounce", "dive"] else 0.0; b.drive(1.0 / 60.0, 2.5 if m == "" else 0.0, 0.0)
			if t % 8 != 7: continue
			var M: Array[Transform3D] = []
			for i in sk.get_bone_count(): M.append(sk.global_transform * sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse())
			for a: Array in S:
				for k in range(0, a[0].size(), 6):
					var y := 0.0; var most: int = k * 4
					for j in range(k * 4, k * 4 + 4):
						if a[11][j] > 0.0: y += (M[a[10][j]] * a[0][k]).y * a[11][j]
						if a[11][j] > a[11][most]: most = j
					if y < out[0]: out = [y, m if m != "" else "running", sk.get_bone_name(a[10][most])]
	return out


## A pet kept before the hand-shaped ones came keeps its look, whatever animals are in it; a new one is made of the shaped ones only.
static func old_pets_stay_as_they_were(check: Callable) -> void:
	var old := {"v": 1, "names": ["fox", "owl", "snake"], "lead": "fox", "face": "fox"}; var r := Recipe.clean(old); check.call(r.v == 1 and not Maker.by_hand(r), "a kept fox, owl and snake stays the pet it was"); check.call(Recipe.clean({"names": ["fox", "owl"]}).v == 1, "a save from before versions, too")
	var n := Recipe.clean(JSON.parse_string(JSON.stringify(Recipe.fresh(["fox", "owl", "snake"], "fox", "fox")))); check.call(n.v == 2 and Maker.by_hand(n) and Recipe.body_of(n) != Recipe.body_of(r), "a new one is hand-shaped, and still is when it comes back from its file")
	check.call(Recipe.clean({"v": 2, "names": ["fox", "wolf"]}).v == 1 and Recipe.swap(n, 1, "wolf").v == 1, "an animal that isn't shaped yet grows the old way")
	for p: String in Recipe.PARTS: check.call(Recipe.offers(p).all(func(k: String) -> bool: return k in Recipe.SHAPED), "the myth maker offers shaped animals only")


## In a browser the slow half is worked out beforehand, a slice at a time (hand_maker.gd, slowly): the same pet has to come out.
static func browser_grows_the_same_pet(check: Callable) -> void:
	var H: GDScript = Maker._hand(); var r := Recipe.fresh(["shark", "fox", "octopus"], "shark", "fox"); var a: Dictionary = H.build(r, 2.4, false); var f := {"ask": true}; var none: Dictionary = H.build(r, 2.4, false, f); f.erase("ask")
	check.call(none.is_empty() and f.bz > 4, "asking what there is to do grows nothing yet"); f.layers = range(f.bz).map(func(z: int) -> Array: return Maker._layer(f.flat, f.lo, f.g, f.bx, f.by, z, f.sure))
	var b: Dictionary = H.build(r, 2.4, false, f); check.call(a.P == b.P and a.I == b.I and a.marks.P == b.marks.P and a.A.w == b.A.w, "slice by slice makes the same animal")


## Pick another animal, or leave, while one grows in a browser: the old one is dropped at the next slice, never shown, and nothing runs on behind
## the next screen (Codex, PR 24, Dec 31 2026).
static func change_your_mind_while_it_grows(check: Callable, tree: SceneTree) -> void:
	var H: GDScript = Maker._hand(); var S: GDScript = load("res://scripts/pets/pet_stage.gd"); var a := Recipe.fresh(["elephant", "fox"], "elephant", "elephant"); var b := Recipe.fresh(["snake", "owl"], "snake", "snake")
	var s: Node3D = S.new(); s.sliced = true; tree.root.add_child(s); var seen := []; s.grew.connect(func(_real: bool) -> void: seen.append(s.shown)); s.show_pet(a)
	for i in 5: await tree.process_frame
	check.call(seen.is_empty() and s._busy, "the elephant is still growing"); s.show_pet(b); var t := Time.get_ticks_msec()
	while seen.is_empty() and Time.get_ticks_msec() - t < 30000: await tree.process_frame
	check.call(seen == [Recipe.body_of(b)] and s.shown == Recipe.body_of(b), "only the one you picked last is ever shown: %s" % [seen])
	s.show_pet(a); await tree.process_frame; s.free(); await tree.process_frame; await tree.process_frame      # gone with the elephant half grown: a script error here fails the test
	var asked := [0]; var g: Dictionary = await H.slowly(a, 1.55, tree, func() -> bool: asked[0] += 1; return asked[0] < 3)
	check.call(g.is_empty() and asked[0] == 3, "nobody waiting: it stops there and then, after %d looks" % asked[0])
	asked[0] = 0; t = Time.get_ticks_msec(); g = await H.slowly(a, 1.0, tree, func() -> bool: asked[0] += 1; return asked[0] < 3); check.call(g.is_empty() and asked[0] == 3, "the full-size one too")


## Where every bit of its skin is in the middle of its walk, or while it only stands there: points, as the pet itself sees them.
static func living(p: Node3D, walk: bool) -> PackedVector3Array:
	var sk: Skeleton3D = p.skeleton; var out := PackedVector3Array(); var S: Array = []; p.set_process(false); p.treadmill = walk
	for i in p.body.mesh.get_surface_count(): S.append(p.body.mesh.surface_get_arrays(i))
	for t in 200:
		p._process(1.0 / 30.0)
		if t < 60 or t % 20 != 0: continue
		var M: Array[Transform3D] = []
		for i in sk.get_bone_count(): M.append(p.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse())
		for a: Array in S:
			var w: int = a[Mesh.ARRAY_BONES].size() / a[0].size()
			for k in range(0, a[0].size(), 13):
				var v := Vector3.ZERO
				for j in range(k * w, k * w + w): if a[Mesh.ARRAY_WEIGHTS][j] > 0.0: v += (M[a[Mesh.ARRAY_BONES][j]] * a[0][k]) * a[Mesh.ARRAY_WEIGHTS][j]
				out.append(v)
	return out


## Turn it all the way round and none of it leaves the left half, where it stands beside the menu: a claw went off the edge and a tail behind the
## page (Vig, PR 24, Dec 31 2026). Alive, walking and standing: a shark swims from nose to tail, and stiff as a board it fitted.
static func turns_in_its_own_half(check: Callable, tree: SceneTree, mixes := [["shark", "scorpion"], ["turtle", "giraffe"], ["octopus", "fox", "shark"], ["snake", "octopus", "peacock"], ["elephant", "scorpion", "peacock"], ["centipede", "giraffe", "scorpion"], ["porcupine", "giraffe"], ["porcupine", "shark"]]) -> float:
	var S: GDScript = load("res://scripts/pets/pet_stage.gd"); var v := SubViewport.new(); v.size = Vector2i(1170, 540); tree.root.add_child(v); var s: Node3D = S.new(); s.shift = S.BESIDE; v.add_child(s); var tight := 999.0
	for q: Array in mixes:
		var r := Recipe.fresh(q, q[0], q[0])
		for p: String in Recipe.PARTS.slice(2): for k: String in q: if k in Recipe.gives(p) and r[p] == null: r[p] = k
		var d: Resource = Made.data(Maker.build(r, 3.0)); s._box = S.room_for(d); s._out_to = S.reach(d, s._box.get_center().z); var small := 9.0; var seen := Rect2(292, 270, 0, 0)
		for walk: bool in [false, true]:
			var p: Node3D = S.Pet.new(); p.made = d; v.add_child(p); p.spread(true); p.set_wing(1.0); var pts := living(p, walk); p.free()
			for a in 16:
				s.yaw = TAU * a / 16.0; s._frame(1.0); var one := Rect2(s.cam.unproject_position(pts[0]), Vector2.ZERO)
				for at: Vector3 in pts: one = one.expand(s.cam.unproject_position(at))
				seen = seen.merge(one); small = minf(small, maxf(one.size.x / 585.0, one.size.y / 540.0))
		var air := minf(minf(seen.position.x, 585.0 - seen.end.x), minf(seen.position.y, 540.0 - seen.end.y)); tight = minf(tight, air)
		check.call(air >= 8.0, "%s stays in its half all the way round, alive: %.0f to the nearest edge, %s" % ["+".join(q), air, seen])
		check.call(small > 0.30, "%s isn't a speck in it: %.2f" % ["+".join(q), small])
	v.free(); return tight


## A fan as wide as the screen stood between you and the boar. It closes for a fight and goes up again when you've won.
static func a_fan_closes_for_a_fight(check: Callable, tree: SceneTree) -> void:
	var g := Maker.build(Recipe.fresh(["peacock", "fox"], "peacock", "peacock"), 2.6); var b: Node3D = load("res://scripts/beast.gd").new(); b.made = Made.data(g); tree.root.add_child(b)
	check.call(g.fan.size() == 7 and b.fan_open == 1.0, "a peacock's fan is in seven pieces, open"); var back := func() -> float: # how far each piece points behind it
		var least := 9.0
		for f: Array in g.fan: var d: Vector3 = b.skeleton.get_bone_pose_rotation(f[0]) * (Transform3D(Made.TURN, Vector3.ZERO) * (f[1] as Vector3).normalized()); least = minf(least, d.z)
		return least
	var open: float = back.call()
	for i in 60: b.drive(1.0 / 60.0, 0.0, 0.0)
	check.call(open < 0.45 and back.call() > 0.9, "in a fight it all points behind: %.2f, was %.2f" % [back.call(), open]); b.move = "win"
	for i in 60: b.drive(1.0 / 60.0, 0.0, 0.0)
	check.call(back.call() < 0.45, "and it's up again to celebrate: %.2f" % back.call()); b.free()


## Broad wings stood straight up on a pet that had fainted. They fold flat, and come back.
static func wings_fold_when_its_out(check: Callable, tree: SceneTree) -> void:
	var b: Node3D = load("res://scripts/beast.gd").new(); b.made = Made.data(Maker.build(Recipe.fresh(["centipede", "owl"], "centipede", "centipede"), 2.6)); tree.root.add_child(b); var i: int = b.skeleton.find_bone("wingL"); var tall: Array = []
	for m: String in ["", "down", ""]:
		b.move = m; b.phase = "live" if m != "" else "rest"
		for k in 60: b.drive(1.0 / 60.0, 0.0, 0.0)
		tall.append((b.skeleton.get_bone_pose_rotation(i) * Vector3(-0.60, 0.78, 0.18).normalized()).y)
	check.call(tall[0] > 0.55 and tall[1] < 0.25 and tall[2] > 0.55, "half open, flat when it's out, half open again: %s" % [tall]); b.free()
