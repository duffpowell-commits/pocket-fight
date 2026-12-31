extends RefCounted
## Every screen a player can reach, by name, each built into a given node. test_wide_screens_fit
## (tests/run_tests.gd) measures them at wide phone shapes. A new screen goes in here.
## Wide since Dec 22 2026: height is what a wide phone lacks.

const Sheet = preload("res://scripts/settings_sheet.gd")


static func _root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


static func _scene(v: Node, path: String) -> Node:
	var s: Node = load(path).instantiate()
	v.add_child(s)
	return s


const MyPet = preload("res://scripts/pets/my_pet.gd")


## A pet with five animals and the longest name: the fullest these screens get.
static func _keep() -> void:
	var r: Dictionary = MyPet.Recipe.fresh(["fox", "owl", "snake", "deer", "octopus"], "fox", "fox")
	r.name = "WWWWWWWWWWWWWWWW"
	MyPet.Recipe.store(r, MyPet.path)


static func _mine(v: Node) -> Node:
	_keep()
	load("res://scripts/new_pet.gd").own = true
	return _scene(v, "res://scenes/new_pet.tscn")


## The public concept test's own pages: the fullest pet there is, in the middle of a fight. test_wide_screens_fit switches the test on for these.
static func _concept(v: Node, over: bool, kept := true) -> void:
	const Concept = preload("res://scripts/concept.gd")
	if kept:
		_keep()
		var s: Node = Concept.SaveFile.new()
		s.path = load("res://scripts/brawl.gd").save_path
		s.write({"fight": {"half": "way"}, "whose": load("res://scripts/brawl.gd").whose()})
		s.free()
	Concept.ending = over
	Concept.won = false
	_scene(v, Concept.SCENE)


static func _maker(v: Node) -> Node:
	_keep()
	load("res://scripts/new_pet.gd").straight = true
	return _scene(v, "res://scenes/new_pet.tscn")


static func all() -> Dictionary:
	return {
		"concept opening": func(v): _concept(v, false),
		"concept first opening": func(v): _concept(v, false, false),
		"concept ending": func(v): _concept(v, true),
		"concept another": func(v): _maker(v).sure(),
		"concept myth maker": func(v): _maker(v),
		"concept colors": func(v): _maker(v).colors(),
		"title": func(v): _scene(v, "res://scenes/title.tscn"),
		"title with a save": func(v):
			_root().get_node("Save").write({"monster": preload("res://scripts/monster.gd").fresh()})
			_scene(v, "res://scenes/title.tscn"),
		"intro": func(v): _scene(v, "res://scenes/intro.tscn"),
		"creator": func(v): _scene(v, "res://scenes/game.tscn"),
		"creator shape": func(v): _scene(v, "res://scenes/game.tscn").pick_field("shape"),
		"describe": func(v): _scene(v, "res://scenes/game.tscn").describe_sheet(),
		"rename": func(v): _scene(v, "res://scenes/game.tscn")._name_sheet(),
		"old fight": func(v): _scene(v, "res://scenes/game.tscn").open_fight(),
		"creator pause": func(v): _scene(v, "res://scenes/game.tscn").pause(),
		"blended pet": func(v): _scene(v, "res://scenes/pet_test.tscn"),
		"speed test": func(v): _scene(v, "res://scenes/speed_test.tscn"),
		"speed test card": func(v):
			var s := _scene(v, "res://scenes/speed_test.tscn")
			s.results = [["LOW", 120, 98], ["MEDIUM", 90, 60], ["FULL", 61, 44]]
			s._done(),
		"boar fight": func(v): _scene(v, "res://scenes/brawl.tscn"),
		"boar fight pause": func(v): _scene(v, "res://scenes/brawl.tscn").pause(),
		"boar fight card": func(v):
			var s := _scene(v, "res://scenes/brawl.tscn")
			for f: Variant in [s.sim.pet.f, s.sim.boar.f]:
				for part: String in f.parts:
					f.parts[part] = 0.0                  # everything broke: the longest card there is
			s._card(true, [12, 7]),
		"title more": func(v):
			_root().get_node("Save").write({"monster": preload("res://scripts/monster.gd").fresh()})
			_scene(v, "res://scenes/title.tscn")._more(),
		"interview": func(v): _scene(v, "res://scenes/new_pet.tscn"),
		"your animal": func(v): _mine(v),
		"your animal colors": func(v): _mine(v).colors(),
		"start over": func(v):
			_keep()
			_scene(v, "res://scenes/title.tscn")._start_over(),
		"forest": func(v): _scene(v, "res://scenes/forest.tscn"),
		"forest pause": func(v): _scene(v, "res://scenes/forest.tscn").pause(),
		"forest card": func(v):
			var s := _scene(v, "res://scenes/forest.tscn")
			for f: Variant in [s.sim.pet.f, s.sim.boar.f]:
				for part: String in f.parts:
					f.parts[part] = 0.0
			s._card(false, []),
		"settings": func(v): Sheet.open(v),
		"settings credits": func(v): Sheet._open_credits(v),
		"controls": func(v): Sheet.open_controls(v),
		"bug report": func(v): preload("res://scripts/bug_report.gd").open(v),
		"dev menu": func(v):
			var m: Node = load("res://scripts/debug_menu.gd").new()
			v.add_child(m)
			m.enabled = true
			m.open(),
		"tune": func(v): preload("res://scripts/tune_panel.gd").open(v, {}, func(): pass),
		"character test": func(v): _scene(v, "res://scenes/character_test.tscn"),
	}
