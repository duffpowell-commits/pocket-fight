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
	var N: GDScript = load("res://scripts/new_pet.gd"); var B: GDScript = load("res://scripts/brawl.gd"); var draft := ProjectSettings.globalize_path(N.DRAFT); DirAccess.remove_absolute(draft); B.forget_fight(); Concept.force = true; Concept.ending = false; Concept.Stage.bare = true
	var S: PackedScene = load(Concept.SCENE); var c: Node = S.instantiate(); tree.root.add_child(c)
	check.call("FIND YOUR ANIMAL" in buttons(c) and words(c).contains("concept test") and words(c).contains("full game"), "it opens on one button and says what it is: %s | %s" % [buttons(c), words(c)]); c.free()
	# the quiz, the myth maker, and what's kept
	N.own = false; var m: Node = load("res://scenes/new_pet.tscn").instantiate(); tree.root.add_child(m); check.call(m.way_out() == Concept.SCENE, "backing out of the quiz goes back to the test's own page")
	for i in 40:
		if m.page != "ask": break
		m.answer(m.Quiz.next(m.log), i % 4)
	check.call(m.page == "meet" and "THE MYTH MAKER" in buttons(m) and m.pet.names.all(func(k: String) -> bool: return k in Recipe.SHAPED), "ten answers make an animal out of the shaped ones: %s" % [m.pet.get("names")])
	m.edit(); check.call(not words(m).contains("Moves"), "the myth maker is about the animal, not the fight"); m.sure(); m.keep(); var r: Dictionary = My.recipe(); check.call(m.page == "done" and "MEET THE BOAR" in buttons(m) and r.get("v", 0) == 2, "a kept one goes to meet the boar"); m.free()
	My.adopt(r, My.MadePet.data(My.Maker.build(r, 3.0)))       # a rough body will do for the fight
	# the fight ends on a way on, whoever won
	for won: bool in [true, false]:
		var g: Node = load("res://scenes/brawl.tscn").instantiate(); tree.root.add_child(g); g.set_process(false); g.checkpoint(); check.call(not B.saved_fight().is_empty() and B.whose() == Recipe.mark_of(My.path) and B.whose() != "", "a fight knows whose it is"); g.sim.over = "won" if won else "lost"; g._card(won, [1, int(won)]); var b := buttons(g._sheet)
		check.call("CARRY ON" in b and "FIGHT AGAIN" in b and not "TITLE" in b and Concept.ending and Concept.won == won, "%s: %s" % ["won" if won else "lost", b]); g.free(); B.forget_fight()
		c = S.instantiate(); tree.root.add_child(c); var w := words(c)
		check.call("MAKE ANOTHER ANIMAL" in buttons(c) and "MYTH MAKER" in buttons(c) and w.contains("beat the boar" if won else "boar won") and w.contains("full game") and w.contains(Recipe.code(r)), "the ending is fair, says a full game is coming and offers another animal: %s | %s" % [buttons(c), w]); c.free()
	Concept.force = false; Concept.Stage.bare = false; Concept.ending = false; N.own = false; B.forget_fight(); My.let_go(); DirAccess.remove_absolute(file); DirAccess.remove_absolute(draft); My.path = had


## The page is made again when the words get bigger or the picture changes shape, and the sheet on top of it stays open.
static func page_keeps_up(check: Callable, tree: SceneTree) -> void:
	var My: GDScript = Concept.MyPet; var had: String = My.path; My.path = "user://test_concept_page.json"; Recipe.store(Recipe.fresh(["octopus", "fox"], "octopus", "octopus"), My.path); Concept.force = true; Concept.Stage.bare = true; Concept.ending = false
	var v := SubViewport.new(); v.size = Vector2i(1320, 540); tree.root.add_child(v); var c: Node = load(Concept.SCENE).instantiate(); v.add_child(c); var s: Node = tree.root.get_node("Settings"); var was: int = s.get_value("text_size")
	press(check, c, "SETTINGS"); await tree.process_frame; s.set_value("text_size", 3); for i in 4: await tree.process_frame
	check.call(tree.get_nodes_in_group("sheet").any(func(n: Node) -> bool: return c.is_ancestor_of(n) and not n.is_queued_for_deletion()), "SETTINGS stays open when the words get bigger")
	for n: Node in tree.get_nodes_in_group("sheet"): n.queue_free()
	for wide: int in [1320, 960, 1170]:
		v.size = Vector2i(wide, 540); for i in 5: await tree.process_frame
		var l: Array = c.find_children("*", "Label", true, false).filter(func(q: Label) -> bool: return q.text.contains("concept test") and not q.is_queued_for_deletion()); var b: Array = c.find_children("*", "Button", true, false).filter(func(q: Button) -> bool: return q.text == "SETTINGS" and not q.is_queued_for_deletion())
		check.call(l.size() == 1 and b.size() == 1 and Rect2(0, 0, wide, 541).encloses(l[0].get_global_rect()) and Rect2(0, 0, wide, 540).encloses(b[0].get_global_rect()), "%d wide, huge words: it still says what it is, and SETTINGS is whole: %s" % [wide, l.map(func(q: Label) -> Rect2: return q.get_global_rect())])
	s.set_value("text_size", was); v.free(); Concept.force = false; Concept.Stage.bare = false; DirAccess.remove_absolute(ProjectSettings.globalize_path(My.path)); My.let_go(); My.path = had


static func press(check: Callable, n: Node, text: String) -> void:
	for b: Button in n.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree() and not b.is_queued_for_deletion():
			b.pressed.emit()
			return
	check.call(false, "there's a button %s: %s" % [text, buttons(n)])


## The animal you have is safe until another one is kept, whatever fails and wherever you turn back (Codex, PR 24, Dec 31 2026). Nothing is cleared
## to make room: a kept pet is one write in one step, and a fight knows whose it is. `block`: a folder where the new file should go, so no write works.
static func back_and_forth(check: Callable, tree: SceneTree) -> void:
	var My: GDScript = Concept.MyPet; var N: GDScript = load("res://scripts/new_pet.gd"); var B: GDScript = load("res://scripts/brawl.gd"); var Q: GDScript = N.Quiz
	var had: String = My.path; var fight: String = B.save_path; My.path = "user://test_concept_back.json"; B.save_path = "user://test_concept_fight.json"; Concept.force = true; Concept.Stage.bare = true; Concept.ending = false; N.own = false
	var s: Node = N.SaveFile.new(); var full := []
	for i in Q.TOTAL: full.append([Q.next(full), i % 4])
	var mine: Dictionary = Recipe.clean(Q.pet(full)); mine.name = "Biscuit"
	var put := func(p: String, d: Dictionary) -> void: s.path = p; s.clear(); check.call(d.is_empty() or s.write(d), "written: " + p)
	var all := func() -> Array: return [N.DRAFT, N.TRIED, My.path, B.save_path].map(func(p: String) -> String: return FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else "none")
	var block := func(p: String, on: bool) -> void:
		var d := ProjectSettings.globalize_path(p + ".tmp")
		if on: DirAccess.make_dir_recursive_absolute(d.path_join("x"))
		else: DirAccess.remove_absolute(d.path_join("x")); DirAccess.remove_absolute(d)
	var screen := func() -> Node: var m: Node = load("res://scenes/new_pet.tscn").instantiate(); tree.root.add_child(m); return m
	var there := func(want: String) -> bool: return tree.current_scene != null and tree.current_scene.scene_file_path == want
	for left: int in [-1, 3, Q.TOTAL]:                       # what's there of an interview: nothing, a short one, a whole one
		var how := "%d answers left" % left
		put.call(My.path, mine); put.call(N.TRIED, {}); put.call(N.DRAFT, {} if left < 0 else {"log": full.slice(0, left), "pet": {}, "held": {}}); put.call(B.save_path, {"fight": {"half": "way"}, "whose": B.whose()}); var was: Array = all.call()
		N.straight = true; var m: Node = screen.call()
		check.call(m.page == "edit" and m.pet == mine, "%s: the myth maker opens on your animal: %s" % [how, m.page])
		m.colors(); m.back(); check.call(m.page == "edit", "%s: BACK from the colors is the myth maker" % how)
		m._change(Recipe.paint(m.pet, "all", 0, Recipe.Maker.COLORS.keys()[0]))
		m.back(); check.call(m.page == "edit", "%s: BACK from there never opens a quiz result: %s" % [how, m.page]); await tree.process_frame; m.free(); await tree.process_frame
		check.call(there.call(Concept.SCENE) and "BACK TO THE BOAR" in buttons(tree.current_scene), "%s: it's the test's own page" % how); tree.unload_current_scene()
		var now: Array = all.call(); now[1] = was[1]; check.call(now == was, "%s: looking changes nothing: your animal, its fight and the interview are as they were" % how)
		N.straight = true; m = screen.call(); check.call(m.page == "edit" and not m.pet.colors.is_empty(), "%s: what you were trying is still there" % how)
		block.call(My.path, true); m.sure(); m.keep(); check.call(m.page == "sure" and words(m).contains("couldn’t save") and My.recipe() == mine and not B.saved_fight().is_empty(), "%s: a full phone: it says so, and your animal and its fight are whole: %s" % [how, m.page]); block.call(My.path, false)
		m.keep(); check.call(m.page == "done" and My.recipe().colors == m.pet.colors and not My.recipe().colors.is_empty() and not B.saved_fight().is_empty(), "%s: other colors are kept, and it's still the same animal in the same fight" % how); await tree.process_frame; m.free()
	# kept again with nothing changed, then with another part: only then is it another animal, and the boar starts over
	put.call(My.path, mine); put.call(N.TRIED, {}); N.straight = true; var k: Node = screen.call(); k.sure(); k.keep(); check.call(My.recipe() == mine and not B.saved_fight().is_empty(), "kept as it was, its fight goes on"); await tree.process_frame; k.free()
	N.straight = true; k = screen.call(); k._change(Recipe.swap(k.pet, 1, Recipe.SHAPED.filter(func(q: String) -> bool: return not q in mine.names)[0])); k.sure(); k.keep(); check.call(Recipe.code(My.recipe()) != Recipe.code(mine) and B.saved_fight().is_empty(), "with another animal in it, the old fight isn't its own"); await tree.process_frame; k.free()
	# another animal: its own finished interview is started over; one left half way goes on; a full phone changes nothing; and BACK loses nothing
	for q: Array in [["nothing", {}, 0], ["its own", {"log": full, "pet": mine, "held": {}}, 0], ["half of one", {"log": full.slice(0, 3), "pet": {}, "held": {}}, 3]]:
		put.call(My.path, mine); put.call(B.save_path, {"fight": {"half": "way"}, "whose": B.whose()}); put.call(N.DRAFT, q[1]); var was: Array = all.call()
		var c: Node = load(Concept.SCENE).instantiate(); tree.root.add_child(c)
		if q[0] == "its own":
			block.call(N.DRAFT, true); press(check, c, "ANOTHER ANIMAL"); check.call(words(c).contains("nothing has changed") and all.call() == was, "a full phone: it says nothing has changed, and nothing has: " + words(c)); block.call(N.DRAFT, false); press(check, c, "OK")
		press(check, c, "ANOTHER ANIMAL"); await tree.process_frame; c.free(); await tree.process_frame; var m: Node = tree.current_scene
		check.call(there.call("res://scenes/new_pet.tscn") and m.page == "ask" and m.log.size() == q[2], "%s: a new interview, from question %d: %s" % [q[0], q[2] + 1, m.get("log")])
		for i in 4: if m.page == "ask" and there.call("res://scenes/new_pet.tscn") and tree.current_scene == m: m.back(); await tree.process_frame; await tree.process_frame; if not is_instance_valid(m): break
		check.call(there.call(Concept.SCENE) and My.recipe() == mine and "BACK TO THE BOAR" in buttons(tree.current_scene), "%s: and all the way BACK, your animal and its fight are still there" % q[0]); tree.unload_current_scene()
	# keeping the new one is what replaces the old, and it says so. If that can't be saved, the old one stays, or there's still none
	for first: bool in [false, true]:
		put.call(My.path, {} if first else mine); put.call(N.DRAFT, {"log": full.slice(0, Q.TOTAL - 1), "pet": {}, "held": {}}); var m: Node = screen.call(); m.answer(Q.next(m.log), (full[-1][1] + 1) % 4); m.edit(); m._change(Recipe.swap(m.pet, 1, Recipe.SHAPED.filter(func(q: String) -> bool: return not q in m.pet.names and not q in mine.names)[0])); m.sure()
		check.call(words(m).contains("Biscuit goes when you keep this one") != first, "it says what happens to the one you have: " + words(m))
		block.call(My.path, true); m.keep(); check.call(m.page == "sure" and My.recipe() == ({} if first else mine), "it couldn't be saved, so nothing was replaced"); block.call(My.path, false); m.keep_draft(); await tree.process_frame; var r: Dictionary = m.pet; m.free()
		m = screen.call(); check.call(m.page == "edit" and Recipe.code(m.pet) == Recipe.code(r), "and the new one is still there to keep"); m.sure(); m.keep(); check.call(Recipe.code(My.recipe()) == Recipe.code(r) and B.saved_fight().is_empty(), "then it is"); await tree.process_frame; m.free()
	# a pet and its fight from before there were marks: they belong together, through a new name and a failed swap, until another pet is kept. And a
	# pet put together again just like the first is still another one (Codex, PR 24, review 6579388075)
	var part: String = Recipe.SHAPED.filter(func(q: String) -> bool: return not q in mine.names)[0]; var other := Recipe.swap(mine, 1, part)
	var swap := func(to: Dictionary, works: bool) -> void:
		N.straight = true; var m: Node = screen.call(); m._change(to); m.sure(); block.call(My.path, not works); m.keep(); block.call(My.path, false); check.call((m.page == "done") == works, "kept: %s" % works); await tree.process_frame; m.free()
	for old: bool in [true, false]:
		put.call(N.TRIED, {}); put.call(My.path, mine)
		if not old: put.call(My.path, {}); check.call(Recipe.store(mine, My.path), "kept with a mark")
		var g: Node = load("res://scenes/brawl.tscn").instantiate(); tree.root.add_child(g); g.set_process(false); g.checkpoint(); g.free()
		if old: s.path = B.save_path; var d: Dictionary = s.read(); d.erase("whose"); check.call(B.whose() == "" and s.write(d), "as an older version left it")
		var way := "from before marks" if old else "marked"
		check.call(not B.saved_fight().is_empty(), way + ": its own fight opens"); var before: Array = all.call()
		var named := mine.duplicate(true); named.name = "Crumb"; await swap.call(named, true); check.call(My.recipe().name == "Crumb" and not B.saved_fight().is_empty(), way + ": a new name, the same fight")
		await swap.call(other, false); check.call(My.recipe().name == "Crumb" and not B.saved_fight().is_empty() and all.call()[3] == before[3], way + ": a swap that couldn't be saved changes nothing")
		await swap.call(other, true); check.call(Recipe.code(My.recipe()) == Recipe.code(other) and B.saved_fight().is_empty(), way + ": the new one never walks into the old one's fight")
		g = load("res://scenes/brawl.tscn").instantiate(); My.let_go(); check.call(g.saved_fight().is_empty(), way + ": nor after a restart"); g.free()
		await swap.call(mine, true); check.call(Recipe.code(My.recipe()) == Recipe.code(mine) and B.saved_fight().is_empty(), way + ": nor does one put together again just like the first")
	# the same answers again make the same animal, but it's a new one: the page said the old one goes (Codex, PR 24, review 6579470851)
	for old: bool in [true, false]:
		var way := "from before marks" if old else "marked"; var twin: Dictionary = Recipe.clean(Q.pet(full)); put.call(N.TRIED, {}); put.call(N.DRAFT, {}); put.call(My.path, {} if not old else twin)
		if not old: check.call(Recipe.store(twin, My.path), "kept with a mark")
		var g: Node = load("res://scenes/brawl.tscn").instantiate(); tree.root.add_child(g); g.set_process(false); g.checkpoint(); g.free(); var mark: String = B.whose()
		N.straight = true; var t: Node = screen.call(); t._change(Recipe.paint(t.pet, "all", 0, Recipe.Maker.COLORS.keys()[0])); await tree.process_frame; t.free()
		var m: Node = screen.call()
		for a: Array in full: m.answer(a[0], a[1])
		check.call(m.page == "meet" and Recipe.code(m.pet) == Recipe.code(twin), way + ": the same answers, the same animal"); m.edit(); m.sure(); check.call(words(m).contains("goes when you keep this one"), "and it says what happens to the first"); var before: Array = all.call()
		block.call(My.path, true); m.keep(); block.call(My.path, false); check.call(m.page == "sure" and all.call() == before and B.whose() == mark and not B.saved_fight().is_empty(), way + ": not saved, so the first one and its fight are whole")
		m.keep(); check.call(m.page == "done" and My.recipe() == twin and B.whose() != mark and B.saved_fight().is_empty(), way + ": kept, it's a new one, and the fight of the first isn't its own"); await tree.process_frame; m.free()
		N.straight = true; t = screen.call(); check.call(t.pet == twin, way + ": nor is what you were trying on the first"); mark = B.whose()
		g = load("res://scenes/brawl.tscn").instantiate(); tree.root.add_child(g); g.set_process(false); g.checkpoint(); g.free(); t.sure(); t.keep(); check.call(B.whose() == mark and not B.saved_fight().is_empty(), way + ": and kept again as it is, it's the same one in the same fight"); await tree.process_frame; t.free()
	for p: String in [N.DRAFT, N.TRIED, My.path, B.save_path]: put.call(p, {})
	s.free(); Concept.force = false; Concept.Stage.bare = false; N.straight = false; My.let_go(); B.save_path = fight; My.path = had
