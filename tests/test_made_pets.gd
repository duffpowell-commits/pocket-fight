extends RefCounted
## Tests for the pet maker, the quiz and the hand edit. run_tests.gd calls run(check) and counts them.

const Maker = preload("res://scripts/pets/pet_maker.gd")
const Made = preload("res://scripts/pets/made_pet.gd")
const Recipe = preload("res://scripts/pets/pet_recipe.gd")
const Arms = preload("res://tools/arm_check.gd")
const Quiz = preload("res://scripts/pets/pet_quiz.gd")


## The quiz in the game gives what the quiz page gives: same questions, same animals, same parts, same reasons (400 saved interviews).
static func quiz_matches_the_page(check: Callable) -> void:
	var cases: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/pet_quiz_page.json")); var bad := 0; var first := ""
	for c in cases:
		var log: Array = []
		for l in c.log:
			var q := Quiz.next(log)
			if q != int(l[0]): bad += 1; first = "question" if first == "" else first
			log.append([int(l[0]), int(l[1])])
		var p := Quiz.pet(log); var ok: bool = p.names == c.pet.names and Quiz.reasons(log, p.names) == c.why and Quiz.notes(log) == c.notes
		for k in ["lead", "face", "eyes", "ears", "tail", "wings", "horns", "back", "arms", "coat", "feet"]: ok = ok and p[k] == c.pet[k]
		if not ok: bad += 1; first = str(p, " page ", c.pet) if first == "" else first
	check.call(cases.size() == 400 and bad == 0, "%d of 400 interviews differ from the page: %s" % [bad, first])


## Whatever a save or a friend's code holds, what comes out is a pet that follows the rules, or nothing.
static func recipes_stay_in_the_rules(check: Callable) -> void:
	for d in [null, 3, "fox", {}, {"names": []}, {"names": ["fox"]}, {"names": ["fox", "fox"]}, {"names": ["dragon", "fox"]}, {"names": "fox"}]: check.call(Recipe.clean(d).is_empty(), "%s is not a pet" % str(d))
	var wild := Recipe.clean({"names": ["fox", "owl", "snake", "deer", "shark", "bee", 7], "lead": "bee", "face": 9, "eyes": "wolf", "wings": "snake", "horns": null, "colors": {"all": ["Blue", "zz", 4], "wings": "Red", "nose": ["Red"], "eyes": ["Gold", "Red"]}, "name": "  a\nb" + "x".repeat(40), "fight": ["fox", "fox", "bee", "deer", "owl", "shark"]}); check.call(wild.names.size() == 5 and wild.lead == "fox" and wild.face == "fox", "five animals at most, and the lead is one of them"); check.call(wild.eyes in wild.names and wild.wings != "snake" and wild.horns == null, "every part comes from an animal in the pet that has one")
	check.call(wild.colors == {"all": ["Blue", "", ""], "eyes": ["Gold"]} and wild.name.length() == 16 and not "\n" in wild.name, "odd colors and long names are cut down"); check.call(wild.fight == ["fox", "deer", "owl"], "three moves, no repeats, none from outside")
	var r := Recipe.fresh(["fox", "owl", "snake"], "fox", "fox"); var j: Variant = JSON.parse_string(JSON.stringify(r)); check.call(Recipe.clean(j) == Recipe.clean(r), "a recipe comes back from a file the same"); check.call(JSON.stringify(r).length() < 400, "a saved pet is a short list of choices, never a model")


## The hand edit: any animal, any part, up to five, and always a whole pet afterwards.
static func hand_edit_keeps_a_whole_pet(check: Callable) -> void:
	var r := Recipe.fresh(["fox", "owl", "snake"], "fox", "fox"); check.call(r.wings == "owl" and r.tail == "snake", "the owl brings wings, the snake its tail"); var g := Recipe.give(Recipe.give(r, "face", "owl"), "horns", "goat"); check.call(g.face == "owl" and g.horns == "goat" and g.names.size() == 4 and r.names.size() == 3, "an owl face can wear goat horns, and the old pet is untouched")
	var f := Recipe.give(g, "back", "shark"); check.call(f.names.size() == 5 and Recipe.give(f, "arms", "octopus") == f and Recipe.swap(f, 5, "bear") == f, "a sixth animal can't get in"); var s := Recipe.swap(r, 2, "croc"); check.call(s.tail == "croc" and s.back == "croc" and not "snake" in s.names, "a swap takes over the old animal's parts and brings its own")
	check.call(Recipe.swap(Recipe.swap(r, 1, ""), 0, "").names.size() == 2, "never fewer than two"); check.call(Recipe.fighters(f).size() == 3 and Recipe.fighters(r) == r.names, "three moves at most"); var t := Recipe.toggle(Recipe.toggle(f, "owl"), "shark"); check.call(Recipe.fighters(t) == ["fox", "snake", "shark"], "one move sits out, another goes in")
	var rng := RandomNumberGenerator.new(); rng.seed = 5; var bad := ""; var ids := Recipe.order()
	for n in 1500:
		match rng.randi() % 3:
			0: r = Recipe.swap(r, rng.randi() % 6, "" if rng.randf() < 0.25 else ids[rng.randi() % ids.size()])
			1:
				var p: String = Recipe.PARTS[rng.randi() % 11]; var o := Recipe.gives(p); r = Recipe.give(r, p, "" if rng.randf() < 0.2 else o[rng.randi() % o.size()])
			2: r = Recipe.toggle(r, r.names[rng.randi() % r.names.size()])
		var ok: bool = r.names.size() >= 2 and r.names.size() <= 5 and Recipe.fighters(r).size() == mini(3, r.names.size())
		for p: String in Recipe.PARTS: var k: Variant = Recipe.who(r, p); ok = ok and (k in r.names and k in Recipe.gives(p) or k == null and p in Recipe.OFF)
		if not ok and bad == "": bad = str(r)
	check.call(bad == "", "1,500 random edits left a pet that breaks a rule: " + bad)


## A pet saved is the same pet opened again, and a broken file is no pet, not a crash.
static func pet_file(check: Callable) -> void:
	var path := "user://test_pet.json"; var r := Recipe.fresh(["cat", "eagle", "deer"], "cat", "cat"); r.name = "Vig"; check.call(Recipe.store(r, path), "saved"); check.call(Recipe.kept(path) == Recipe.clean(r), "the same pet comes back"); var f := FileAccess.open(path, FileAccess.WRITE); f.store_string("{no"); f.close(); check.call(Recipe.kept(path).is_empty(), "a broken file is no pet"); DirAccess.remove_absolute(ProjectSettings.globalize_path(path)); check.call(Recipe.kept(path).is_empty(), "no file is no pet")


## Grown bodies: one closed skin, level eyes, the bones the walk and the fight ask for, and the same body from the same recipe.
static func bodies_are_whole(check: Callable) -> void:
	for names in [["fox", "owl", "snake"], ["snake", "orca", "moth"], ["zebra", "octopus", "bee"], ["bear", "bat", "croc", "deer", "peacock"]]:
		var r := Recipe.fresh(names, names[0], names[0]); r.v = 1; var g := Maker.build(r, 1.55); var I: PackedInt32Array = g.I; var P: PackedVector3Array = g.P; var tag := "+".join(names) + ": "; var ed := {}; var link := PackedInt32Array(range(P.size()))
		for k in range(0, I.size(), 3):
			for q in 3:
				var a := I[k + q]; var b := I[k + (q + 1) % 3]; var key := mini(a, b) * 1000000 + maxi(a, b); ed[key] = ed.get(key, 0) + 1
				while link[a] != a: a = link[a]
				while link[b] != b: b = link[b]
				link[maxi(a, b)] = mini(a, b)
		var open := 0
		for k in ed: open += ed[k] & 1
		var roots := {}
		for k in P.size():
			var a := k
			while link[a] != a: a = link[a]
			roots[a] = roots.get(a, 0) + 1
		var small: int = P.size() - roots.values().max(); check.call(open == 0, tag + "%d open edges in the skin" % open); check.call(small <= 24, tag + "the skin is in pieces"); var e: Array = g.eyes; check.call(absf(e[0].c.y + e[1].c.y) < 0.001 and absf(e[0].c.z - e[1].c.z) < 0.002, tag + "eyes are level")
		var w: PackedFloat32Array = g.A.w; var off := 0
		for k in range(0, w.size(), 4): off += int(absf(w[k] + w[k + 1] + w[k + 2] + w[k + 3] - 1.0) > 0.001)
		check.call(off == 0, tag + "%d points hang on nothing" % off); var d := Made.data(g); var need := ["hips", "mid", "chest", "neck1", "neck2", "head", "earL", "earR"]
		for i in 8: need.append("tail%d" % i)
		for l in ["FL", "FR", "HL", "HR"]: for i in 4: need.append(l + str(i))
		check.call(need.all(func(n: String) -> bool: return n in d.bone_names), tag + "has every bone the fight uses"); check.call(d.bone_pos[d.bone_names.find("head")].z < d.bone_pos[0].z and d.bone_pos[d.bone_names.find("FL0")].x < 0.0, tag + "faces -z, left on the left")
	var r := Recipe.fresh(["cat", "bee", "goat"], "cat", "cat"); check.call(Maker.build(r, 2.5).P == Maker.build(r, 2.5, false).P, "the same recipe grows the same body, on one thread or many")


## Every one of the 48 can lead a pet without an error or a hole.
static func every_animal_grows(check: Callable) -> void:
	var bad: Array = []
	for k: String in Recipe.order():
		var other: String = "owl" if k != "owl" else "fox"; var was := Recipe.fresh([k, other], k, k); was.v = 1; var g := Maker.build(was, 3.0)      # as a pet kept before the hand-shaped ones
		if g.P.size() < 500 or g.I.size() < 3000 or g.marks.count < 20 or g.bones.size() != 34 + 6 * g.limbs.size(): bad.append(k)
	check.call(Recipe.order().size() == 48 and bad.is_empty(), "these don't grow: " + ", ".join(bad))


## The whole screen: ten answers, a changed mind, an edit, the app closed half way, and one pet kept.
## A shell's dome stays outside the skin and its lip turns under into it, all the way round, on slim bodies and wide ones.
static func shells_sit_on_the_body(check: Callable) -> void:
	for lead: String in ["fox", "wolf", "bear", "elephant", "giraffe", "snake", "turtle"]:
		for who: String in ["turtle", "beetle"]:
			var r := Recipe.fresh([lead] if lead == who else [lead, who], lead, lead); r.back = who; r.v = 1; var g := Maker.build(r, 3.0); var x: Dictionary = g.extra; var first := -1; var poke := 0; var gap := 0
			for i in x.P.size():
				if fmod(x.uv2[i].x, 10.0) > 3.5: first = i; break
			if first < 0: check.call(false, "%s has no %s shell" % [lead, who]); continue
			for row in 21:
				for j in 37:
					var d := Maker.field(g.shapes, x.P[first + row * 37 + j])
					if row < 19 and d < 0.0: poke += 1
					if row == 20 and d > 0.0: gap += 1
			check.call(poke == 0 and gap == 0, "%s shell on a %s: the body pokes through at %d spots and there is a gap at %d" % [who, lead, poke, gap])


## An octopus's arms lie on the floor, never under it, whatever the body does; and standing still they lie the way they were drawn.
static func octopus_arms_stay_up(check: Callable, tree: SceneTree) -> void:
	var Own: GDScript = Arms.Own; var was: String = Own.path; Own.path = "user://test_arms.json"
	for lead: String in ["five", "snake", "giraffe"]:
		var r: Dictionary = Arms.five() if lead == "five" else Recipe.fresh([lead, "octopus"], lead, lead); r.arms = "octopus"; r.v = 1; var g := Maker.build(Recipe.clean(r), 3.0)
		check.call(g.limbs.size() == 8 and g.bones.size() == 82 and g.bones[33].n == "wingR" and g.bones[34].p == 2, lead + ": eight arms, six joints each, after every bone the fight knows")
		for q: Dictionary in Arms.measure(tree.root, r, ["stand", "run", "pounce", "dive", "dodge"]): check.call(q.ok, lead + " with octopus arms: " + q.line)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Own.path)); Own.path = was
	check.call(Maker.build(Recipe.fresh(["fox", "owl"], "fox", "fox"), 3.0).limbs.is_empty(), "no octopus, no extra joints")


## However many animals are in it and however big they are, a pet stays light enough to carry two of on a phone, with its ink and parts whole.
static func pets_fit_a_phone(check: Callable) -> void:
	for q: Array in [["fox", "owl", "snake", "deer", "octopus"], ["rhino", "elephant", "bear"], ["giraffe", "spider", "lionfish", "goat", "hyena"], ["deer", "snake", "toucan"], ["cat", "bee"]]:
		var r := Recipe.fresh(q, q[0], q[0])
		for p: String in ["wings", "horns", "back", "arms"]:
			for k: String in q: if k in Recipe.gives(p): r[p] = k
		var g := Maker.whole(r); var n: int = (g.I.size() + g.marks.I.size() + g.extra.I.size() + g.eye.I.size()) / 3; check.call(n <= Maker.BUDGET, "%s: %d triangles, %d is the most" % ["+".join(q), n, Maker.BUDGET])


## A trunk, a wing or a tail doesn't go into the ground either: it lifts from its root.
static func made_pets_stay_above_ground(check: Callable, tree: SceneTree) -> void:
	var Own: GDScript = Arms.Own; var was: String = Own.path; Own.path = "user://test_ground.json"
	for q: Array in [["elephant", "pounce", ["neck1", "neck2", "head", "tail6", "tail7"]], ["elephant", "stun", ["neck1", "neck2", "head", "tail6", "tail7"]], ["fox", "down", ["wingL", "wingR", "mid", "chest"]]]:
		Recipe.store(Recipe.fresh([q[0], "owl"], q[0], q[0]), Own.path); var s: Node = Arms.Sim.new(); tree.root.add_child(s); var b: Node3D = s.pet.b; var a: Array = b.body.mesh.surface_get_arrays(0); var sk: Skeleton3D = b.skeleton
		s.reset(); s._pause = 99.0; s.pet.at = Vector3(0, 0, -2.4); s.pet.face = PI
		if q[1] == "pounce": s.press("pounce")
		var low := 9.0; var who := ""
		for t in 60:
			if q[1] == "pounce": s.step(1.0 / 60.0)
			else: b.move = q[1]; b.phase = "live"; b.drive(1.0 / 60.0, 0.0, 0.0)
			if t % 6 != 3: continue
			var M: Array[Transform3D] = []
			for i in sk.get_bone_count(): M.append(sk.global_transform * sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse())
			for k in range(0, a[0].size(), 5):
				var y := 0.0; var most: int = k * 4
				for j in range(k * 4, k * 4 + 4):
					y += (M[a[10][j]] * a[0][k]).y * a[11][j]
					if a[11][j] > a[11][most]: most = j
				var n := sk.get_bone_name(a[10][most])
				if n in q[2] and y < low: low = y; who = n
		check.call(low > -0.04, "%s, %s: its %s goes %.0f mm into the ground" % [q[0], q[1], who, -low * 1000.0]); s.free(); Own.let_go()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Own.path)); Own.path = was


## Folding a wing moves the wing. A haunch wider than the chest once went with it and tore.
static func wings_move_alone(check: Callable) -> void:
	for q: Array in [["wolf", "penguin"], ["bear", "penguin"], ["fox", "owl"], ["elephant", "bat"]]:
		var r := Recipe.fresh(q, q[0], q[0]); r.wings = q[1]; var g := Maker.build(r, 2.0); var B: PackedInt32Array = g.A.b; var W: PackedFloat32Array = g.A.w; var pull := PackedFloat32Array(); var far := 0
		for i in g.P.size():
			var w := 0.0
			for k in 4: if B[i * 4 + k] == g.wb or B[i * 4 + k] == g.wb + 1: w += W[i * 4 + k]
			pull.append(w)
			if w > 0.02:
				var near := 9.0
				for t in g.shapes.tubes.size():
					if g.shapes.ttag[t] == "wing":
						for s in range(0, g.shapes.tubes[t].size() - 5, 5): near = minf(near, Maker.seg_d(g.P[i], g.shapes.tubes[t], s, g.shapes.tlat[t]))
				if near > 0.08: far += 1
		check.call(far == 0, "%s with %s wings: folding them drags %d points of the body along" % [q[0], q[1], far])


## The lead animal's colors all over, then whatever the player changed, one part at a time, and back again.
static func colors_follow_the_lead(check: Callable) -> void:
	var r := Recipe.fresh(["fox", "owl", "snake"], "fox", "fox"); var c := Maker.colors_of(r); var fox := Maker.colors_of(Recipe.fresh(["fox", "cat"], "fox", "fox"))
	check.call(c.all == fox.all and c.face == c.all and c.how.face == Maker.OWN and c.how.wings == Maker.MATCH, "the fox's own skin keeps its own colors")
	for i in 3:
		var h := Maker.Rule.lab(Maker.screen(c.tail[i])); var near := 9.0
		for q: Vector3 in fox.all: var f := Maker.Rule.lab(Maker.screen(q)); near = minf(near, absf(angle_difference(atan2(h.z, h.y), atan2(f.z, f.y))))
		check.call(near < 0.35, "color %d of the snake's tail is a fox color" % i)
	check.call(c.eyes != fox.eyes, "eyes keep their own color"); var b := Maker.colors_of(Recipe.paint(r, "all", 0, "Blue")); check.call(b.tail[0] != c.tail[0] and b.all[0] != c.all[0] and b.all[1] == c.all[1], "a new main color goes everywhere and leaves the second alone")
	var w := Recipe.paint(Recipe.paint(r, "wings", 0, "Teal"), "all", 0, "Plum"); var d := Maker.colors_of(w); check.call(d.wings[0] == Maker.hexc(Maker.COLORS.Teal) and d.wings[1] == d.all[1] and d.how.tail == Maker.MATCH and d.how.wings == Maker.PICKED, "one part can keep a color of its own"); check.call(Recipe.match_again(w, "wings").colors == {"all": ["Plum", "", ""]} and r.colors.is_empty(), "and go back to matching")
	check.call(Recipe.paint(r, "all", 0, "zz") == r and Recipe.paint(r, "nose", 0, "Red") == r and Recipe.paint(r, "eyes", 1, "Red") == r, "only colors from the box, only on parts that take them"); check.call(Recipe.clean(JSON.parse_string(JSON.stringify(w))) == w, "colors are saved with the pet")
	for k: String in Recipe.order(): var q := Maker.colors_of(Recipe.fresh([k, "fox" if k != "fox" else "owl"], k, k)); check.call(absf(Maker.light_of(q.all[0]) - Maker.light_of(q.all[2])) >= 0.10, "you can see markings on a %s" % k)
	var gray := 0; for l: String in Recipe.order(): # as vivid as the leader, never grayer: the art lane's stag with red wings
		var m := Maker.colors_of(Recipe.fresh([l, "moth" if l != "moth" else "fox"], l, l)); var red := Maker.Rule.lab(Maker.Rule.move(Color("a83a2c"), m.rule, Vector3(0.25, 0.75, 0.5))); var own := Maker.Rule.lab(Maker.screen(m.all[0])); if Vector2(own.y, own.z).length() > 0.03 and Vector2(red.y, red.z).length() < Vector2(own.y, own.z).length() * 0.6: gray += 1
	check.call(gray == 0, "%d leaders turn a borrowed wing gray" % gray)
	for part: String in ["wings", "horns", "back", "arms"]: # what the screen offers is what the maker can color
		for k: String in Recipe.gives(part):
			var lead := "fox" if k != "fox" else "cat"; var p := Recipe.fresh([lead, k], lead, lead); p[part] = k; var g := Maker.build(p, 4.0); var id: int = {"wings": 1, "horns": 2, "back": 3, "arms": 4}[part]; check.call((g.extra.span[id].y > 0.0) == (part in Recipe.targets(p)), "%s from a %s: offered %s" % [part, k, part in Recipe.targets(p)])


static func new_pet_screen(check: Callable, tree: SceneTree) -> void:
	var real := FileAccess.get_file_as_string("user://pet.json"); for f in ["user://new_pet.json", "user://pet.json"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var S: PackedScene = load("res://scenes/new_pet.tscn"); var m: Node = S.instantiate(); tree.root.add_child(m); check.call(m.page == "ask", "it opens on the interview"); m.answer(Quiz.next(m.log), 1); m.answer(0, 2); check.call(m.log == [[0, 1]], "a double tap answers once"); m.back(); check.call(m.log.is_empty(), "BACK takes the last answer away")
	for a in [1, 1, 1, 3, 0, 1, 2]: m.answer(Quiz.next(m.log), a)
	m.keep_draft(); m.free(); m = S.instantiate(); tree.root.add_child(m); check.call(m.log.size() == 7, "it comes back to question eight")
	for a in [1, 2, 3]: m.answer(Quiz.next(m.log), a)
	check.call(m.page == "meet" and m.pet.names == ["octopus", "owl", "snake"], "ten answers make a pet: %s" % str(m.pet.get("names"))); m.edit(); m._change(Recipe.give(m.pet, "horns", "giraffe")); check.call(m.pet.horns == "giraffe" and m.born.horns == null, "the edit changes the pet, not what the quiz made"); m.colors(); m._whose = "tail"; m._slot = 0; m._change(Recipe.paint(m.pet, "tail", 0, "Teal")); check.call(m.page == "colors" and m._changed(), "a new color leaves you on the color page"); m.back(); check.call(m.page == "edit", "BACK goes from the colors to the edit"); m.keep_draft(); m.free(); m = S.instantiate(); tree.root.add_child(m)
	check.call(m.page == "edit" and m.pet.horns == "giraffe" and m.pet.colors == {"tail": ["Teal", "", ""]}, "the edit is still there after the app closes"); m.pet.name = "Vig"; m.sure(); check.call(Recipe.kept().is_empty(), "nothing is kept until you say so"); m.keep(); var k := Recipe.kept(); check.call(m.page == "done" and k.name == "Vig" and k.horns == "giraffe", "the pet is saved"); check.call(not FileAccess.file_exists("user://new_pet.json"), "the half-finished file is gone"); m.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://pet.json"))
	if real != "": var f := FileAccess.open("user://pet.json", FileAccess.WRITE); f.store_string(real); f.close()


## What you see is what you keep, and nothing you did is thrown away on the way there.
static func new_pet_keeps_what_you_did(check: Callable, tree: SceneTree) -> void:
	var Own: GDScript = Arms.Own; var was: String = Own.path; Own.path = "user://test_keeps.json"; var draft := ProjectSettings.globalize_path("user://new_pet.json")
	for f in [draft, ProjectSettings.globalize_path(Own.path)]: DirAccess.remove_absolute(f)
	var S: PackedScene = load("res://scenes/new_pet.tscn"); var m: Node = S.instantiate(); tree.root.add_child(m)
	for a in [1, 1, 1, 3, 0, 1, 2, 1, 2]: m.answer(Quiz.next(m.log), a)
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://new_pet.json")); var n: int = d.log.size() if d is Dictionary else 0; check.call(n == 9, "every answer is saved as it's given: %d of 9" % n)
	m.answer(Quiz.next(m.log), 3); m.edit(); m._change(Recipe.give(m.pet, "horns", "deer")); m._change(Recipe.paint(m.pet, "all", 0, "Teal")); m.back()
	check.call(m.page == "meet" and m.pet.horns == "deer" and m.pet.colors.all[0] == "Teal", "BACK from the edit keeps the edit"); m.edit(); check.call(m.pet.horns == "deer", "and it's there when you go on"); m.back(); m.back(); check.call(m.page == "ask" and m.log.size() == 9, "one answer back")
	m.answer(Quiz.next(m.log), 3); check.call(m.pet.horns == "deer", "the same answer again makes the same animal, with your changes on it"); m.back(); m.keep_draft(); m.free(); m = S.instantiate(); tree.root.add_child(m); m.answer(Quiz.next(m.log), 3); check.call(m.pet.horns == "deer", "even after the app closes in between")
	m.stage.pet = m.stage.Pet.new(); m.stage.full = true; m.stage.shown = Recipe.body_of(m.pet); check.call(m.stage.has(m.pet), "the grown body is this animal"); var two := Recipe.fresh(["wolf", "owl", "deer", "bee"], "wolf", "wolf"); two.fight = ["wolf", "owl", "bee"]; m.pet = two; m.stage.shown = Recipe.body_of(two); m.stage._wish = two.duplicate(true)
	m._change(Recipe.swap(two, 3, "")); check.call(m.stage._wish.names == m.pet.names, "taking an animal out grows a new body even when it was one of the fighters: %s, on screen %s" % [m.pet.names, m.stage._wish.names]); check.call(not m.stage.has(m.pet), "the old body is never taken for the new animal")
	m.stage.pet.free(); m.stage.pet = null; m.free(); for f in [draft, ProjectSettings.globalize_path(Own.path)]: DirAccess.remove_absolute(f)
	Own.path = was
	var N: GDScript = load("res://scripts/new_pet.gd"); N.after = "res://scenes/forest.tscn"; m = S.instantiate(); tree.root.add_child(m); check.call(m.way_out() == "res://scenes/title.tscn", "backing out of the first question goes to the title, not into the Forest with no animal"); m.free(); N.after = "res://scenes/title.tscn"; DirAccess.remove_absolute(draft)
