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
