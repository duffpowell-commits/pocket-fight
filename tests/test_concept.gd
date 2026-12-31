extends RefCounted
## The public concept test (scripts/concept.gd): the quiz, your animal, the myth maker, the boar, and a fair ending. The real game never sees it.
const Concept := preload("res://scripts/concept.gd")
const Recipe := preload("res://scripts/pets/pet_recipe.gd")


static func buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.is_queued_for_deletion()).map(func(b: Button) -> String: return b.text)
static func words(n: Node) -> String:
	return " ".join(n.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree() and not l.is_queued_for_deletion()).map(func(l: Label) -> String: return l.text))


static func whole_way(check: Callable, tree: SceneTree) -> void:
	check.call(not Concept.on(), "the real game never opens the concept test by itself")
	var My: GDScript = Concept.MyPet; var had: String = My.path; My.path = "user://test_concept_pet.json"; var file := ProjectSettings.globalize_path(My.path); DirAccess.remove_absolute(file); My.let_go()
	var N: GDScript = load("res://scripts/new_pet.gd"); var B: GDScript = load("res://scripts/brawl.gd"); var draft := ProjectSettings.globalize_path(N.DRAFT); DirAccess.remove_absolute(draft); B.forget_fight(); Concept.force = true; Concept.ending = false
	var S: PackedScene = load(Concept.SCENE); var c: Node = S.instantiate(); tree.root.add_child(c)
	check.call("FIND YOUR ANIMAL" in buttons(c) and words(c).contains("concept test") and words(c).contains("full game"), "it opens on one button and says what it is: %s | %s" % [buttons(c), words(c)]); c.free()
	# the quiz, the myth maker, and what's kept
	N.own = false; var m: Node = load("res://scenes/new_pet.tscn").instantiate(); tree.root.add_child(m); check.call(m.way_out() == Concept.SCENE, "backing out of the quiz goes back to the test's own page")
	for i in 40:
		if m.page != "ask": break
		m.answer(m.Quiz.next(m.log), i % 4)
	check.call(m.page == "meet" and "THE MYTH MAKER" in buttons(m) and m.pet.names.all(func(k: String) -> bool: return k in Recipe.SHAPED), "ten answers make an animal out of the shaped ones: %s" % [m.pet.get("names")])
	m.edit(); check.call(not words(m).contains("Moves"), "the myth maker is about the animal, not the fight"); m.sure(); m.keep(); var r: Dictionary = My.recipe(); check.call(m.page == "done" and "MEET THE BOAR" in buttons(m) and r.get("v", 0) == 2, "a kept one goes to meet the boar"); m.free()
	# the fight ends on a way on, whoever won
	for won: bool in [true, false]:
		var g: Node = load("res://scenes/brawl.tscn").instantiate(); tree.root.add_child(g); g.set_process(false); g.sim.over = "won" if won else "lost"; g._card(won, [1, int(won)]); var b := buttons(g._sheet)
		check.call("CARRY ON" in b and "FIGHT AGAIN" in b and not "TITLE" in b and Concept.ending and Concept.won == won, "%s: %s" % ["won" if won else "lost", b]); g.free(); B.forget_fight()
		c = S.instantiate(); tree.root.add_child(c); var w := words(c)
		check.call("MAKE ANOTHER ANIMAL" in buttons(c) and "MYTH MAKER" in buttons(c) and w.contains("beat the boar" if won else "boar won") and w.contains("full game") and w.contains(Recipe.code(r)), "the ending is fair, says a full game is coming and offers another animal: %s | %s" % [buttons(c), w]); c.free()
	Concept.force = false; Concept.ending = false; N.own = false; B.forget_fight(); My.let_go(); DirAccess.remove_absolute(file); DirAccess.remove_absolute(draft); My.path = had


static func press(check: Callable, n: Node, text: String) -> void:
	for b: Button in n.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree() and not b.is_queued_for_deletion():
			b.pressed.emit()
			return
	check.call(false, "there's a button %s: %s" % [text, buttons(n)])


## Myth maker, BACK, however much of the quiz is still there; and a save that won't go (Codex, PR 24, Dec 31 2026). `STUCK` is a file nobody can remove.
static func back_and_forth(check: Callable, tree: SceneTree) -> void:
	const STUCK := "/proc/version"
	var My: GDScript = Concept.MyPet; var N: GDScript = load("res://scripts/new_pet.gd"); var B: GDScript = load("res://scripts/brawl.gd"); var Q: GDScript = N.Quiz
	var had: String = My.path; var fight: String = B.save_path; My.path = "user://test_concept_back.json"; B.save_path = "user://test_concept_fight.json"; Concept.force = true; Concept.ending = false; N.own = false
	var s: Node = N.SaveFile.new(); var full := []
	for i in Q.TOTAL: full.append([Q.next(full), i % 4])
	var mine: Dictionary = Recipe.clean(Q.pet(full)); mine.name = "Biscuit"
	for left: int in [-1, 3, Q.TOTAL]:                          # no draft at all, a short one, a whole one
		var how := "%d answers left" % left
		s.path = N.DRAFT; s.clear(); check.call(Recipe.store(mine, My.path), "it's kept")
		if left >= 0: s.write({"log": full.slice(0, left), "pet": {}, "held": {}})
		s.path = B.save_path; s.write({"fight": {"half": "way"}})
		N.straight = true; var m: Node = load("res://scenes/new_pet.tscn").instantiate(); tree.root.add_child(m)
		check.call(m.page == "edit" and m.pet.names == mine.names, "%s: the myth maker opens on your animal: %s" % [how, m.page])
		m.colors(); m.back(); check.call(m.page == "edit", "%s: BACK from the colors is the myth maker" % how)
		m._change(Recipe.paint(m.pet, "all", 0, Recipe.Maker.COLORS.keys()[0]))
		m.back(); check.call(m.page == "edit", "%s: BACK from there never opens a quiz result: %s" % [how, m.page]); await tree.process_frame; m.free(); await tree.process_frame
		check.call(tree.current_scene != null and tree.current_scene.scene_file_path == Concept.SCENE and "BACK TO THE BOAR" in buttons(tree.current_scene), "%s: it's the test's own page" % how); tree.unload_current_scene()
		check.call(My.recipe() == mine and not B.saved_fight().is_empty(), "%s: looking changes nothing: your animal and its fight are still there" % how)
		N.straight = true; m = load("res://scenes/new_pet.tscn").instantiate(); tree.root.add_child(m)
		check.call(m.page == "edit" and not m.pet.colors.is_empty(), "%s: what you were trying is still there" % how)
		B.save_path = STUCK; m.sure(); m.keep(); check.call(m.page == "sure" and words(m).contains("couldn’t save") and My.recipe() == mine, "%s: an old fight that won't go: it says so, and the kept one stays: %s" % [how, m.page]); B.save_path = "user://test_concept_fight.json"
		m.keep(); check.call(m.page == "done" and My.recipe().colors == m.pet.colors and My.recipe().name == m.pet.name and B.saved_fight().is_empty(), "%s: keeping it does change it, and the boar starts over" % how); await tree.process_frame; m.free()
	# another animal: asked first, and all of the old one goes or none of it
	check.call(Recipe.store(mine, My.path), "it's kept"); s.path = N.DRAFT; s.write({"log": full, "pet": mine, "held": {}}); var before := FileAccess.get_file_as_string(N.DRAFT); var kept := FileAccess.get_file_as_string(My.path)
	B.save_path = STUCK; var c: Node = load(Concept.SCENE).instantiate(); tree.root.add_child(c)
	press(check, c, "ANOTHER ANIMAL"); check.call(words(c).contains("Biscuit makes room"), "it asks first: " + words(c)); press(check, c, "KEEP BISCUIT"); check.call(FileAccess.get_file_as_string(My.path) == kept and not c._screen.has_node("Sorry"), "and no is no")
	press(check, c, "ANOTHER ANIMAL"); press(check, c, "YES, A NEW ONE")
	check.call(words(c).contains("nothing has changed") and "OK" in buttons(c), "it won't promise a new one it can't start: " + words(c))
	check.call(FileAccess.get_file_as_string(N.DRAFT) == before and FileAccess.get_file_as_string(My.path) == kept and My.recipe() == mine, "and the old one is whole"); c.free()
	B.save_path = "user://test_concept_fight.json"; s.path = B.save_path; s.write({"fight": {"half": "way"}})
	check.call(N.SaveFile.clear_all([N.DRAFT, My.path, B.save_path]) and My.recipe().is_empty() and B.saved_fight().is_empty(), "when it can, all three go")
	s.path = N.DRAFT; s.clear(); s.free(); Concept.force = false; N.straight = false; My.let_go(); B.save_path = fight; My.path = had
