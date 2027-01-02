extends SceneTree
## Rule tests, headless: godot --headless --path . --script tests/run_tests.gd
## Last line is "ALL PASS (N)" or "FAILED k of N". Add a test_* function for every rule.
## A new test only counts once you've seen it fail (break the code, watch it go red, restore).

const Config = preload("res://scripts/config.gd")
const UI = preload("res://scripts/ui.gd")
const Updater = preload("res://scripts/updater.gd")
const BugReport = preload("res://scripts/bug_report.gd")
const MadePets = preload("res://tests/test_made_pets.gd")
const HandPets = preload("res://tests/test_hand_pets.gd")
const ConceptTest = preload("res://tests/test_concept.gd")
const Story = preload("res://tests/test_story.gd")

const PARTS := 4                           # Godots at once
## What the slow ones cost, in tenths of a second. They're dealt out heaviest first, each to the part with the least to do; the rest go round.
## A new test over two seconds goes in here, or one part has everybody waiting for it.
const SLOW := {"test_every_animal_grows": 175, "test_octopus_arms_stay_up": 173, "test_wide_screens_fit": 125, "test_colors_follow_the_lead": 117,
	"test_pets_fit_a_phone": 114, "test_made_pets_stay_above_ground": 101, "test_brawl_skill_wins_and_mashing_loses": 93,
	"test_hand_scars": 75, "test_a_real_fight_stays_in_the_picture": 69, "test_long_pets_stay_in_the_picture": 69, "test_shells_sit_on_the_body": 65, "test_every_shaped_pet_can_hit": 75, "test_concept_back_and_forth": 60,
	"test_hand_shaped_every_one_grows": 60, "test_moss_fight": 52, "test_grown_bodies_are_whole": 50, "test_leash_and_trunks": 46,
	"test_a_leap_stays_in_the_picture": 43, "test_one_at_a_time": 42, "test_you_stay_in_the_picture_beside_your_pet": 40, "test_new_pet_screen": 40,
	"test_brawl_bodies_never_share_a_spot": 40, "test_new_pet_keeps_what_you_did": 37, "test_wings_move_alone": 35, "test_hand_shaped_stay_above_ground": 35,
	"test_ladder_whatever_happens": 34, "test_paws_on_the_ladder": 34, "test_moss_yields": 32, "test_long_pet_stays_on_screen_in_every_blow": 30,
	"test_kept_pet_fights_with_any_body": 28, "test_body_sizes": 28, "test_out_of_your_way": 26, "test_brawl_moves_land_on_a_live_boar": 26,
	"test_last_word_is_kept": 25, "test_browser_grows_the_same_pet": 25, "test_pet_grows_behind_the_loading_card": 23, "test_fight_in_his_grass": 21,
	"test_on_his_leash": 21}
const PART := "TESTS_PART"                 # set to "2", "3" and "4" in the ones this starts for itself
static var OWN_FOLDER := "WildmadeTests" + OS.get_environment(PART)

var n := 0
var bad := 0


## A line of script that can't run stops its test there, and nothing after it is checked. The engine only prints that, so it's counted here: the
## test fails, in either half. (tools/test_the_tests.sh breaks the tests on purpose to see that they notice.)
class Broken extends Logger:
	var lock := Mutex.new()
	var times := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _why: String, _editor: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_SCRIPT:
			lock.lock()
			times += 1
			lock.unlock()


var broken := Broken.new()


## Everything these tests save goes in a folder of their own, however they're started and wherever they stop: the game's folder,
## with a player's fight, tally and settings in it, is never opened. This runs before the first autoload reads or writes a file.
func _init() -> void:
	OS.add_logger(broken)
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", OWN_FOLDER)
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	if OS.get_user_data_dir().get_file() != OWN_FOLDER or not DirAccess.dir_exists_absolute(OS.get_user_data_dir()):
		print("FAILED: the tests have no folder of their own, so nothing was run")
		OS.kill(OS.get_process_id())                         # quit() would still let the autoloads open the player's files
	for f in DirAccess.get_files_at("user://"):              # what an interrupted run left there
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))


## The tests are shared out over four Godots at once, each with its own folder: CI gives them 120 seconds, and on a slow day there three needed 119.
## The others write to a file each, which is printed here when they're done. If one doesn't get to its last line, that's a failure too.
func _initialize() -> void:
	await process_frame   # autoloads are ready after the first frame
	var part := maxi(1, int(OS.get_environment(PART)))
	var others := {}                       # process -> its file
	if part == 1 and OS.get_name() == "Linux" and OS.get_environment(PART) == "":
		for k in range(2, PARTS + 1):
			OS.set_environment(PART, str(k))
			var said := OS.get_user_data_dir().get_base_dir().path_join("part_%d_%d.log" % [k, OS.get_process_id()])
			var pid := OS.create_process("/bin/sh", ["-c", "exec \"$0\" --headless --path \"$1\" --script tests/run_tests.gd > \"$2\" 2>&1", OS.get_executable_path(), ProjectSettings.globalize_path("res://"), said])
			if pid > 0:
				others[pid] = said
		OS.unset_environment(PART)
	var alone := part == 1 and others.size() < PARTS - 1          # no room for more of them: every test is run here
	# Each worker opens the same fights and wardrobe many times. Keep only the baked
	# source data alive. Every scene still builds fresh actors, poses and materials.
	var sources: Array[Resource] = []
	for folder: String in ["people/parts", "pets/fso_owl", "pets/boar", "pets/old_moss", "pets/otter", "pets/bat"]:
		var path := "res://assets/" + folder
		for file: String in DirAccess.get_files_at(path):
			if file.get_extension() in ["res", "png"]:
				sources.append(load(path.path_join(file)))
	var dealt := deal()
	var i := -1
	var counted := 0                       # broken lines already laid at a test's door
	for m in get_method_list():
		if m.name.begins_with("test_"):
			i += 1
			if not alone and dealt.get(m.name, i % PARTS) != part - 1:
				continue
			n += 1
			var before := bad
			Engine.max_fps = 0             # nobody is watching: a test that waits for a frame doesn't wait for a sixtieth of a second
			var broke := broken.times
			await call(m.name)
			check(broken.times == broke, "a script broke while it ran: see SCRIPT ERROR above")
			counted += broken.times - broke
			print(("ok   " if bad == before else "FAIL ") + m.name)
	sources.clear()
	root.get_node("Audio").hush()          # or the sounds still playing are counted as leaks
	await create_timer(0.3).timeout        # the sound thread lets go by the clock, not by the frame
	OS.remove_logger(broken)
	check(broken.times == counted, "a script broke before, between or after the tests: see SCRIPT ERROR above")
	if part > 1:
		print("PART %d: %d %d" % [part, n, bad])
		quit(1 if bad > 0 else 0)
		return
	for pid: int in others:
		while OS.is_process_running(pid):
			OS.delay_msec(50)
		var log_ := FileAccess.get_file_as_string(others[pid])
		DirAccess.remove_absolute(others[pid])
		if alone:
			continue
		print(log_)
		var last := RegEx.create_from_string("(?m)^PART (\\d): (\\d+) (\\d+)$").search(log_)
		n += int(last.get_string(2)) if last != null else 1
		bad += int(last.get_string(3)) if last != null else 1
		if last == null:
			print("  failed: one of the parts stopped before its end")
		else:
			check(OS.get_process_exit_code(pid) == (1 if last.get_string(3) != "0" else 0), "part %s ended with %d" % [last.get_string(1), OS.get_process_exit_code(pid)])
	if not others.is_empty() and bad == 0:
		check(n == i + 1, "all %d tests ran, not %d" % [i + 1, n])
	print("ALL PASS (%d)" % n if bad == 0 else "FAILED %d of %d" % [bad, n])
	quit(1 if bad > 0 else 0)


## Which part runs which slow test: the same every time.
static func deal() -> Dictionary:
	var out := {}
	var load_ := []
	load_.resize(PARTS)
	load_.fill(0)
	for name: String in SLOW:                      # written down heaviest first
		var least := load_.find(load_.min())
		out[name] = least
		load_[least] += SLOW[name]
	return out


func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("  failed: " + what)


const MyPet = preload("res://scripts/pets/my_pet.gd")


## As if nobody had made an animal yet.
func _no_pet() -> void:
	MyPet.let_go()
	load("res://scripts/new_pet.gd").own = false
	for p: String in [MyPet.path, "user://new_pet.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


## The pet you kept is the one that fights, and its moves land whatever it's made of: a neck like a giraffe's used to swing right over
## the boar, and a snake sank into the ground and bit behind itself.
func test_kept_pet_fights_with_any_body() -> void:
	const Recipe = MyPet.Recipe
	for names: Array in [["fox", "owl", "snake", "deer", "octopus"], ["giraffe", "bat"], ["snake", "bear"], ["centipede", "eagle"], ["orca", "scorpion"]]:
		_no_pet()
		var r := Recipe.fresh(names, names[0], names[0])
		check(Recipe.store(r, MyPet.path), "kept")
		MyPet.adopt(r, MyPet.MadePet.data(MyPet.Maker.build(r, 2.6)))
		var s := _brawl()
		check(s.pet.b.made != null and s.boar.b.made == null, "%s: the kept pet walks in, the boar is still the boar" % names[0])
		for m: Array in [["bite", ""], ["strike", "tusks"], ["pounce", "legs"], ["dive", "snout"]]:
			for at: Array in [[2.0, 0.0], [2.4, 0.5]]:
				_pose_fight(s, at[0], at[1])
				s.press(m[0])
				var low := 9.0
				var hit := {}
				for i in 96:
					s.step(TICK)
					low = minf(low, s.pet.b.ball(["chest", Vector3.ZERO, 0.0]).y)
					for e: Dictionary in s.events:
						if e.kind == "hit" and hit.is_empty():
							hit = e
					s.events.clear()
					if not hit.is_empty():
						break
				check(not hit.is_empty() and (m[1] == "" or hit.part == m[1]), "%s: %s from %.1f m at %.1f hits %s" % [names[0], m[0], at[0], at[1], hit.get("part", "nothing")])
				check(low > 0.05, "%s: %s leaves its chest above the ground, %.2f m" % [names[0], m[0], low])
		s.free()
	_no_pet()
	var plain := _brawl()
	check(plain.pet.b.made == null, "nobody has made a pet: the first one fights")
	plain.free()


## A pet that still has to grow does it behind the LOADING card, not in a frozen title.
func test_pet_grows_behind_the_loading_card() -> void:
	_no_pet()
	check(not MyPet.first().is_valid(), "no pet, nothing to wait for")
	var r: Dictionary = MyPet.Recipe.fresh(["frog", "bee"], "frog", "frog")
	MyPet.Recipe.store(r, MyPet.path)
	var ld: Node = load("res://scripts/loader.gd").new()
	root.add_child(ld)
	ld.set_process(false)
	var seen := []
	ld._path = "res://scenes/none.tscn"
	ld._first = func() -> void: seen.append([ld._card != null and ld._card.is_inside_tree(), ld._card_frames])
	check(MyPet.first().is_valid(), "a pet that isn't grown yet has to be waited for")
	for i in 2:
		ld._first_step()
	check(seen.is_empty(), "the card gets two frames to be drawn")
	ld._first_step()
	check(seen == [[true, 3]], "then the pet grows, once, with the card up: %s" % [seen])
	ld.free()
	MyPet.body()
	check(not MyPet.first().is_valid(), "and once it's grown there's nothing to wait for")
	_no_pet()


## A new game starts with the interview. Somebody who was already in the Forest goes on there and can make their animal when they like.
func test_title_knows_your_animal() -> void:
	var F := load("res://scripts/forest.gd")
	F.forest_path = "user://test_title_forest.json"
	var words := func() -> Array:
		var t: Node = load("res://scenes/title.tscn").instantiate()
		root.add_child(t)
		var out: Array = t.find_children("*", "Button", true, false).map(func(b): return b.text)
		t.free()
		return out
	_no_pet()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F.forest_path))
	var w: Array = words.call()
	check(w[0] == "MEET YOUR ANIMAL" and not "THE FOREST" in w, "a new game: %s" % [w])
	var save: Node = load("res://scripts/save_game.gd").new()
	save.path = F.forest_path
	save.write({"forest": {"day": 2}})
	w = words.call()
	check(w[0] == "BACK TO THE FOREST" and "MEET YOUR ANIMAL" in w, "in the Forest already, with the first pet: %s" % [w])
	var r: Dictionary = MyPet.Recipe.fresh(["cat", "owl"], "cat", "cat")
	r.name = "Pip"
	MyPet.Recipe.store(r, MyPet.path)
	w = words.call()
	check(w[0] == "BACK TO THE FOREST" and "PIP" in w and not "MEET YOUR ANIMAL" in w, "with a pet of your own: %s" % [w])
	save.clear()
	save.free()
	w = words.call()
	check(w[0] == "THE FOREST" and "PIP" in w, "a pet, and no Forest yet: %s" % [w])
	F.forest_path = "user://forest.json"
	_no_pet()


## The pet on the interview's screens is all there: once only its horns and claws showed, because its skin lost what its paint reads.
func test_grown_pet_shows_on_every_screen() -> void:
	var r: Dictionary = MyPet.Recipe.fresh(["rhino", "shark", "wolf"], "rhino", "rhino")
	var d := MyPet.MadePet.data(MyPet.Maker.build(r, 2.6))
	for make: Callable in [func() -> Node: return Pet.new(), func() -> Node: return load("res://scripts/beast.gd").new()]:
		var p: Node = make.call()
		p.made = d
		root.add_child(p)
		for i in d.mesh.get_surface_count():
			var nm: String = d.mesh.surface_get_name(i)
			check(p.body.mesh.surface_get_format(i) == d.mesh.surface_get_format(i), "%s keeps all it was grown with" % nm)
			var m := p.body.get_surface_override_material(i) as ShaderMaterial
			check(m != null and (m.shader != null or nm == "marks"), "%s is painted" % nm)
		p.free()


## Your animal's own screen: its name, its colors and its moves can change, and are kept. Its body can't.
func test_your_animals_screen() -> void:
	const Recipe = MyPet.Recipe
	_no_pet()
	Recipe.store(Recipe.fresh(["fox", "owl", "snake", "bear"], "fox", "fox"), MyPet.path)
	var N := load("res://scripts/new_pet.gd")
	N.own = true
	var m: Node = load("res://scenes/new_pet.tscn").instantiate()
	root.add_child(m)
	check(m.page == "mine", "it opens on the pet you have")
	check(m.find_child("Lock", true, false) == null and m.find_child("P_tail", true, false) == null and m.find_child("Name", true, false) != null, "a name to change, and no parts")
	m.pet.name = "Bix"
	m._change(Recipe.toggle(m.pet, "owl"))
	m._change(Recipe.toggle(m.pet, "bear"))
	m.colors()
	await process_frame
	await process_frame
	for b: Button in m.find_children("*", "Button", true, false):
		var wide := 0.0
		for line in b.text.split("\n"):
			wide = maxf(wide, b.get_theme_font("font").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x)
		var pad := b.get_theme_stylebox("normal").get_minimum_size().x
		check(wide + pad <= b.size.x + 1.0, "the whole word shows on %s: %.0f in %.0f" % [b.text.replace("\n", " "), wide + pad, b.size.x])
	m._change(Recipe.paint(m.pet, "all", 0, "Blue"))
	m.back()
	check(m.page == "mine", "BACK from the colors comes back here")
	m.keep_draft()
	var k: Dictionary = Recipe.kept(MyPet.path)
	check(k.name == "Bix" and Recipe.fighters(k) == ["fox", "snake", "bear"] and k.colors == {"all": ["Blue", "", ""]} and k.names == ["fox", "owl", "snake", "bear"], "all of it is kept: %s" % [k])
	m.free()
	_no_pet()


func test_quiz_matches_the_page() -> void: MadePets.quiz_matches_the_page(check)
func test_recipes_stay_in_the_rules() -> void: MadePets.recipes_stay_in_the_rules(check)
func test_hand_edit_keeps_a_whole_pet() -> void: MadePets.hand_edit_keeps_a_whole_pet(check)
func test_pet_file() -> void: MadePets.pet_file(check)
func test_grown_bodies_are_whole() -> void: MadePets.bodies_are_whole(check)
func test_every_animal_grows() -> void: MadePets.every_animal_grows(check)
func test_shells_sit_on_the_body() -> void: MadePets.shells_sit_on_the_body(check)
func test_wings_move_alone() -> void: MadePets.wings_move_alone(check)
func test_hand_shaped_every_one_grows() -> void: HandPets.every_one_grows(check)
func test_hand_shaped_stay_above_ground() -> void: HandPets.they_stay_above_ground(check, self)
func test_concept_the_whole_way() -> void: ConceptTest.whole_way(check, self)
func test_concept_page_keeps_up() -> void: await ConceptTest.page_keeps_up(check, self)
func test_concept_back_and_forth() -> void: await ConceptTest.back_and_forth(check, self)
func test_a_fan_closes_for_a_fight() -> void: HandPets.a_fan_closes_for_a_fight(check, self)
func test_wings_fold_when_its_out() -> void: HandPets.wings_fold_when_its_out(check, self)
func test_browser_grows_the_same_pet() -> void: HandPets.browser_grows_the_same_pet(check)
## Two pictures a second, and the card that says who won came up over a pet still on its feet (Vig, PR 24, Jan 1 2027). Ten times as quick here.
func test_you_see_it_fall_before_the_card() -> void:
	var g: Node = load("res://scenes/brawl.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	Engine.time_scale = 10.0
	g.sim.pet.f.hp = 0.0
	g.sim.over = "lost"
	g.sim._start(g.sim.pet, "down", "live", 99.0)
	g.sim._start(g.sim.boar, "win", "live", 99.0)
	var up: float = g.sim.pet.b.body.global_basis.y.y
	g._over(false)
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 300:
		await process_frame
	check(g._sheet == null, "no card yet: it hasn't fallen")
	for i in 20:
		g._process(0.5)
		if g._fell >= g.FALL:
			break
	check(g.sim.pet.b.skeleton.global_basis.y.y < up - 0.3 or g.sim.pet.b.skeleton.get_bone_global_pose(0).basis.y.normalized().y < 0.75, "it's on its side when the card comes")
	for i in 4:
		await process_frame
	check(g._sheet != null and g._fell >= g.FALL, "then the card: %.2f" % g._fell)
	Engine.time_scale = 1.0
	g.free()


func test_change_your_mind_while_it_grows() -> void: await HandPets.change_your_mind_while_it_grows(check, self)
func test_turns_in_its_own_half() -> void: HandPets.turns_in_its_own_half(check, self)
func test_old_pets_stay_as_they_were() -> void: HandPets.old_pets_stay_as_they_were(check)
func test_moss_rounds() -> void: Story.rounds(check, root)
func test_moss_watched() -> void: Story.watched(check, root)
func test_moss_walked_in() -> void: Story.walked_in(check, root)
func test_moss_fight() -> void: Story.moss_fight(check, root)
func test_moss_yields() -> void: Story.yours(check, root)
func test_moss_behind_him() -> void: Story.behind_him(check, root)
func test_narrator_rules() -> void: Story.narrator_rules(check, root)
func test_no_words_in_a_fight() -> void: Story.no_words_in_a_fight(check, root)
func test_his_picture_holds_you() -> void: Story.his_picture_holds_you(check, root)
func test_paws_on_the_ladder() -> void: Story.paws_on_the_ladder(check, root)
func test_ladder_whatever_happens() -> void: Story.ladder_whatever_happens(check, root)
func test_his_picture_is_of_him() -> void: Story.his_picture_is_of_him(check, root)
func test_one_at_a_time() -> void: Story.one_at_a_time(check, root)
func test_last_word_is_kept() -> void: Story.last_word_is_kept(check, root)
func test_on_his_leash() -> void: Story.on_his_leash(check, root)
func test_leash_and_trunks() -> void: Story.leash_and_trunks(check, root)
func test_win_outlives_the_tab() -> void: Story.win_outlives_the_tab(check, root, SlowPage.new())
func test_out_of_your_way() -> void: Story.out_of_your_way(check, root)
func test_fight_in_his_grass() -> void: Story.fight_in_his_grass(check, root)
func test_music_for_both() -> void: Story.music_for_both(check, root)
func test_narrator_strip_fits() -> void: Story.strip_fits(check, root)
## The otter keeps to the water and clear of you. The bat is only out at night. The rope ladder reaches the ground, and folds up on the boards.
func test_forest_life() -> void:
	const Map = preload("res://scripts/forest_map.gd")
	const Life = preload("res://scripts/forest_life.gd")
	check(Map.trees().size() > 50 and Map.trees().all(func(t: Array) -> bool: return t[0].distance_to(Map.TREE) > 5.2), "his clearing is clear, %d trees round it" % Map.trees().size())
	check(Map.push_out(Map.TREE + Vector3(0.2, 0, 0), 0.3).distance_to(Map.TREE) > 0.9, "nobody walks through his tree")
	var l := Life.new()
	root.add_child(l)
	var far := Vector3(0, 0, 18)
	for i in 60:
		l.live(TICK, far, far, false, 9.0)
	check(not l.bat.visible, "no bat by day")
	l.set_ladder(0.0)
	check(l._rungs[-1].global_position.y < 0.35, "down to the ground: %.2f m" % l._rungs[-1].global_position.y)
	l.set_ladder(1.0)
	check(l._rungs.all(func(r: Node3D) -> bool: return r.global_position.y > 2.7), "and up on the boards")
	for i in 1500:
		var you: Vector3 = l.otter.position + Vector3(2.0, 0, 1.0) if i % 300 < 60 else far
		l.live(TICK, you, far, false, 9.0)
		if i % 100 == 0:
			check(Map.wet(l.otter.position) and absf(l.otter.position.x) < 24.0, "the otter stays in the stream")
	l.free()


## WHO ARE YOU?: whoever is picked, all four faces are turned to you, and no button lies over anybody.
func test_who_shows_every_face() -> void:
	for wide: Vector2i in [Vector2i(960, 540), Vector2i(1170, 540), Vector2i(1250, 540)]:
		var v := SubViewport.new()
		v.size = wide
		root.add_child(v)
		var w: Node = load("res://scenes/who.tscn").instantiate()
		v.add_child(w)
		w.set_process(false)
		w.cam.make_current()
		for i in 4:
			w.picked = i
			for k in 90:
				w._process(1.0 / 30.0)
			for n: int in 4:
				var p: Node3D = w.people[n]
				var way: Vector3 = p.global_basis * (p.skeleton.get_bone_global_pose(p._ix["head"]).basis * Vector3.FORWARD)
				var to: Vector3 = w.cam.global_position - p.global_position
				var off := rad_to_deg(Vector2(way.x, way.z).angle_to(Vector2(to.x, to.z)))
				check(absf(off) < 25.0, "%s's face is %.0f degrees away from you when %d is picked" % [p.style, absf(off), i])
				var box: AABB = p.global_transform * _whole(p)          # head to shoes, on the screen
				var on := Rect2(w.cam.unproject_position(box.position), Vector2.ZERO)
				for c in 8:
					on = on.expand(w.cam.unproject_position(box.get_endpoint(c)))
				check(Rect2(Vector2.ZERO, wide).encloses(on), "%s fits a %d wide screen: %s" % [p.style, wide.x, on])
				var me: Control = w.find_child("Me", true, false)
				var spot := Rect2(me.anchor_left * wide.x + me.offset_left, me.anchor_top * wide.y + me.offset_top, me.offset_right - me.offset_left, me.offset_bottom - me.offset_top)
				check(not spot.intersects(on), "THIS IS ME covers %s on a %d wide screen: %s over %s" % [p.style, wide.x, spot, on])
		v.free()


## A person from the soles of their shoes to the top of their hair.
func _whole(p: Node3D) -> AABB:
	var all: AABB = (p.parts["base"] as MeshInstance3D).get_aabb()
	for m: MeshInstance3D in p.parts.values():
		all = all.merge(m.get_aabb())
	return p.skeleton.transform * all


func _tris(p: Node3D) -> int:
	var n := 0
	for m: MeshInstance3D in p.parts.values():
		n += m.mesh.surface_get_array_index_len(0) / 3
	return n


## All four people stand on the ground, on the same bones, light enough for a phone, and their feet stay on it when they walk.
func test_people() -> void:
	const Person = preload("res://scripts/person.gd")
	for who: String in Person.WHO:
		var p := Person.new()
		p.style = who
		root.add_child(p)
		var tris := _tris(p)
		check(tris < 32000 and p.skeleton.get_bone_count() == 19, "%s: %d triangles, %d bones" % [who, tris, p.skeleton.get_bone_count()])
		var tall := _whole(p)
		check(absf(tall.position.y) < 0.03 and tall.end.y > 1.6 and tall.end.y < 1.95, "%s stands on the ground, %.2f to %.2f m" % [who, tall.position.y, tall.end.y])
		for speed: float in [0.0, 1.3, 4.5]:
			p.speed = speed
			var low := 9.0
			for i in 60:
				p.pose(1.0 / 60.0)
				if i > 20:
					for s: String in ["L", "R"]:
						low = minf(low, (p.skeleton.get_bone_global_pose(p._ix["leg%s2" % s])).origin.y)
			check(low > 0.0 and low < 0.22, "%s at %.1f m/s: its lower ankle is %.2f m up" % [who, speed, low])
		p.free()


## Each of them stands their own way, with both feet flat on the ground wherever the hips sway, and walks out of it without a jump.
func test_people_stand_their_own_way() -> void:
	const Person = preload("res://scripts/person.gd")
	var hands := {}
	for who: String in Person.WHO:
		var p := Person.new()
		p.style = who
		root.add_child(p)
		p.speed = 0.0
		var k := p.skeleton
		var off := 0.0
		var tip := 0.0
		var slid := 0.0
		var stood := {}
		for i in 240:
			p.pose(1.0 / 60.0)
			for s: String in ["L", "R"]:
				var foot: int = p._ix["leg%s2" % s]
				var at := k.get_bone_global_pose(foot)
				off = maxf(off, absf(at.origin.y - k.get_bone_global_rest(foot).origin.y))
				tip = maxf(tip, rad_to_deg(at.basis.y.angle_to(Vector3.UP)))
				if s in stood:
					slid = maxf(slid, stood[s].distance_to(at.origin))
				stood[s] = at.origin
		check(off < 0.006 and tip < 2.0 and slid < 0.001, "%s stands flat: ankles %.1f mm off, soles tipped %.1f degrees, slid %.2f mm" % [who, off * 1000.0, tip, slid * 1000.0])
		hands[who] = k.get_bone_global_pose(p._ix["armR2"]).origin
		var most := 0.0
		for foot: float in [0.0, 0.2, 0.4, 0.6, 0.8]:              # whichever foot goes first
			p.speed = 0.0
			p._phase = foot
			p._t = foot * 10.0
			for i in 30:
				p.pose(1.0 / 60.0)
			var was: Vector3 = k.get_bone_global_pose(p._ix["armR2"]).origin
			for i in 40:
				p.speed = move_toward(p.speed, 1.3, 9.0 / 60.0)
				p.pose(1.0 / 60.0)
				var now: Vector3 = k.get_bone_global_pose(p._ix["armR2"]).origin
				most = maxf(most, was.distance_to(now))
				was = now
		check(most < 0.07, "%s walks off smoothly, the hand moves %.0f mm a frame at most" % [who, most * 1000.0])
		p.free()
	check(hands["ponytail"].distance_to(hands["bob"]) > 0.08 and hands["locs"].distance_to(hands["bob"]) > 0.08, "they don't all hold their hands the same way")


## Held upright, all four are in the picture with their own button over them, and in the maker the whole person stands clear of the panel, whatever
## their build. Every button is on the screen and big enough, at any text size.
func test_player_maker_fits_upright() -> void:
	const Who = preload("res://scripts/who.gd")
	var s := root.get_node("Settings")
	var had: Variant = s.values["player"]
	s.values["player"] = {}
	var see := Vector2(960, 2078)
	for size: int in [1, 3]:
		s.values["text_size"] = size
		var v := SubViewport.new()
		v.size = Vector2i(see)
		root.add_child(v)
		var g: Node = load("res://scenes/who.tscn").instantiate()
		v.add_child(g)
		g.set_process(false)
		g.cam.make_current()
		for i in 3:
			await process_frame
		var bounds := func(who: Node3D) -> Rect2:                # from the soles to over the hair, elbow to elbow
			var k: Skeleton3D = who.skeleton
			var r := Rect2(g.cam.unproject_position(k.global_position), Vector2.ZERO)
			for b in k.get_bone_count():
				r = r.expand(g.cam.unproject_position(k.global_transform * k.get_bone_global_pose(b).origin))
			return r.expand(g.cam.unproject_position(k.global_transform * (k.get_bone_global_pose(who._ix["head"]).origin + Vector3(0, 0.24, 0))))
		for i in 60:
			g._process(1.0 / 60.0)
		var top: float = g._root.get_node("Title").get_global_rect().end.y
		for i in g.people.size():
			var at: Rect2 = bounds.call(g.people[i])
			var over: Rect2 = g._root.get_node("Row/P%d" % i).get_global_rect()
			check(Rect2(Vector2.ZERO, see).encloses(at) and at.position.y > top and at.end.y < g._root.get_node("Own").get_global_rect().position.y, "text %d: %s is in the picture: %s" % [size, g.Person.WHO[i], at])
			check(over.has_point(at.get_center()), "text %d: the button over %s is over them: %s, %s" % [size, g.Person.WHO[i], over, at])
		for build: String in ["slim", "heavy"]:
			for high: String in ["tiny", "giant"]:
				var d: Dictionary = g.Wardrobe.start("locs")
				d.size = build
				d.height = g.Wardrobe.CHOICES.height.keys()[0 if high == "tiny" else -1]
				g._make(d)
				for i in 90:
					g._process(1.0 / 60.0)
				await process_frame
				var at: Rect2 = bounds.call(g.people[g.picked])
				var free := Rect2(0, g._root.get_node("Back").get_global_rect().position.y if g._root.has_node("Back") else 0.0, see.x, 0)
				free.end.y = g._root.get_node("Panel").get_global_rect().position.y
				check(g._root.get_node("Panel").get_global_rect().position.y > see.y * 0.4 and free.encloses(at), "text %d, %s and %s: stands clear of the panel: %s in %s" % [size, build, high, at, free])
		for t: String in Who.TABS:
			g.tab = t
			g._show()
			for i in 3:
				await process_frame
			await _check_fits(v, "player maker, %s, upright, text %d" % [t, size])
		g._who()
		for i in 3:
			await process_frame
		await _check_fits(v, "WHO ARE YOU?, upright, text %d" % size)
		v.free()
	s.values["player"] = had
	s.reset_for_tests()


## A jaw you can see (Duff, Dec 30 2026: "jaws arent displaying correctly"): the head is its own shape, and its chin stands well clear of the
## throat, so the ink line runs under it. And no shadow of hair or leaves makes patches on a face.
func test_people_have_a_jaw() -> void:
	const Person = preload("res://scripts/person.gd")
	for who: String in Person.WHO:
		var p := Person.new()
		p.style = who
		root.add_child(p)
		var points := {}
		for slot: String in p.parts:
			points[slot] = p.parts[slot].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var chin := Vector3(0, 9, 0)                      # the lowest point of the front of the head, in the middle
		for v: Vector3 in points["face"]:
			if absf(v.x) < 0.006 and v.z < -0.05 and v.y < chin.y:
				chin = v
		var throat := 0.0
		for v: Vector3 in points["base"]:
			if absf(v.y - chin.y) < 0.02 and absf(v.x) < 0.03:
				throat = minf(throat, v.z)
		check(throat - chin.z > 0.02 and chin.y > 1.3, "%s's chin stands %.0f mm in front of the throat, %.2f m up" % [who, (throat - chin.z) * 1000.0, chin.y])
		p.free()


## The player maker (Duff, Dec 30 2026: "There a way to add the customizable player?" "Yes, start it"). Every part goes on every build, at a
## phone's weight, with its colors; and whatever a save says, somebody stands there.
func test_player_maker_parts() -> void:
	const Person = preload("res://scripts/person.gd")
	const W = preload("res://scripts/people/wardrobe.gd")
	var most := 0
	var p := Person.new()
	p.style = "ponytail"
	root.add_child(p)
	for who: String in W.FROM:
		for k: String in ["face", "hair", "glasses", "earrings", "top", "pants", "shoes"]:
			for n: String in W.CHOICES[k]:
				var d := W.start(who)
				d[k] = n
				p.dress(d)
				most = maxi(most, _tris(p))
				var box := _whole(p)
				check(p.design[k] == n and p.design.size == "slim" and absf(box.position.y) < 0.03 and box.end.y < 2.05, "%s in %s %s stands from %.2f to %.2f m" % [who, k, n, box.position.y, box.end.y])
				for slot: String in ["base", "top", "pants", "shoes"]:                    # cut for this body, not another one
					check((p.parts[slot].get_meta("is") as String).ends_with(":%d:0" % W.FROM.find(who)), "%s's %s is cut for them: %s" % [who, slot, p.parts[slot].get_meta("is")])
				for m: MeshInstance3D in p.parts.values():
					var coat := m.get_surface_override_material(0) as ShaderMaterial
					check(coat != null and coat.shader != null and m.skin != null, "%s's %s has a coat and bones" % [who, m.name])
		p.dress(W.start(who))
	p.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 200:
		var d := W.anyone(rng)
		check(W.clean(d) == d, "RANDOM only makes people the game knows")
	check(most < 34000, "the heaviest of them is %d triangles" % most)
	for part: String in ["top", "pants", "shoes", "base"]:                      # every color name a part asks for means something
		for n: String in (W.CHOICES[part] if part != "base" else {"": ""}):
			var res: Resource = load("res://assets/people/parts/%s.res" % (part if part == "base" else "%s_%s" % [part, n]))
			check(res != null and res.cols.size() <= 12, "%s %s has %d colors" % [part, n, res.cols.size() if res else -1])
			for c: String in res.cols:
				check(W.color(W.start("bob"), "%s_%s" % [part, n], c) is Color, "%s %s's %s" % [part, n, c])


## Body sizes (Duff, Dec 30 2026: "Yes, add body sizes"). Every build, at every height, in everything: the shirt stays outside the waistband, both
## feet stay flat on the ground, and each build is wider than the slim one. The slim one at medium height is the four, untouched.
func test_body_sizes() -> void:
	const Person = preload("res://scripts/person.gd")
	const W = preload("res://scripts/people/wardrobe.gd")
	for who: String in W.FROM:
		var p := Person.new()
		p.style = who
		root.add_child(p)
		check(p.design.size == "slim" and p.design.height == "medium", "%s is as approved" % who)
		var slim := {}
		var covered := {}
		for size_: String in W.SIZES:
			var d := W.start(who)
			d.size = size_
			for t: String in W.TOPS:
				d.top = t
				d.pants = W.PANTS.keys()[W.TOPS.keys().find(t)]
				p.dress(d)
				var under := _under_the_shirt(p)
				if size_ == "slim":
					covered[t] = under
				else:                                            # whatever the shirt covers on the slim one, it covers here too
					var out := 0
					for v: int in covered[t]:
						out += int(not v in under)
					check((covered[t] as Array).size() > 20 and out == 0, "%s, %s: %d of %d points of the %s poke through the %s" % [who, size_, out, covered[t].size(), d.pants, t])
			var wide: float = p.parts["base"].get_aabb().size.x
			if slim.is_empty():
				slim = {"wide": wide}
			else:
				check(wide > slim.wide + 0.01, "%s, %s is wider than slim: %.3f and %.3f m" % [who, size_, wide, slim.wide])
			for h: String in W.HEIGHTS:
				d.height = h
				p.dress(d)
				var k := p.skeleton
				var off := 0.0
				for i in 40:
					p.pose(1.0 / 20.0)
					for s: String in ["L", "R"]:
						var foot: int = p._ix["leg%s2" % s]
						off = maxf(off, absf(k.get_bone_global_pose(foot).origin.y - k.get_bone_global_rest(foot).origin.y))
				var box := _whole(p)
				check(off < 0.006 and absf(box.position.y) < 0.03 and box.end.y > 1.45 and box.end.y < 2.25, "%s, %s, %s: ankles %.1f mm off, %.2f to %.2f m" % [who, size_, h, off * 1000.0, box.position.y, box.end.y])
		p.free()


## Which points of the waistband have shirt outside them: straight out from the middle of the body, is there any shirt? Flat triangles on a round
## belly cost a few millimeters, so a point has to be more than 4 mm out to count as poking through.
func _under_the_shirt(p: Node3D) -> Array:
	var a: Array = p.parts["top"].mesh.surface_get_arrays(0)
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var bag := (load("res://assets/people/parts/%s.res" % p.parts["top"].get_meta("part")).cols as PackedStringArray).find("leather") / 255.0
	var tris: Array[PackedVector3Array] = []
	for i in range(0, ix.size(), 3):
		if absf(a[Mesh.ARRAY_COLOR][ix[i]].r - bag) < 0.001:                    # a bag at the hip isn't a shirt
			continue
		var t := PackedVector3Array([at[ix[i]], at[ix[i + 1]], at[ix[i + 2]]])
		if minf(t[0].y, minf(t[1].y, t[2].y)) < 0.97 and maxf(t[0].y, maxf(t[1].y, t[2].y)) > 0.88:
			tris.append(t)
	var out := []
	var legs: PackedVector3Array = p.parts["pants"].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for v in legs.size():
		var q := legs[v]
		if q.y > 0.925 and q.y < 0.965:                                         # above every hem
			var way := Vector3(q.x, 0, q.z).normalized()
			for t in tris:
				if Geometry3D.ray_intersects_triangle(q - way * 0.004, way, t[0], t[1], t[2]) != null:
					out.append(v)
					break
	return out


func test_player_maker_saves() -> void:
	const Person = preload("res://scripts/person.gd")
	const W = preload("res://scripts/people/wardrobe.gd")
	var s := root.get_node("Settings")
	var was: Dictionary = s.values.duplicate(true)
	for who: String in W.FROM:                                                  # a save from before: a name, and nothing else
		s.values["person"] = who
		s.values["player"] = {}
		check(W.mine() == W.start(who), "an older save's %s is still them" % who)
	s.values["person"] = "somebody_gone"
	check(W.mine() == W.start("ponytail"), "a name nobody knows is the first one")
	for bad: Variant in [null, 3, "bob", [], {"from": 4, "hair": "wings", "size": "tiny", "height": 7}, {"from": "bob", "hair": 9, "top_color": "plaid", "freckles": "yes"}]:
		var d := W.clean(bad)
		check(d == W.start(d.from), "a broken person is one of the four: %s" % [bad])
	var me := W.start("waves")
	me.merge({"hair": "afro", "hair_color": "teal", "skin": "deep", "top": "jacket", "shoes": "boots", "glasses": "square", "size": "heavy", "height": "tall"}, true)
	W.keep(me)
	check(W.mine() == me and s.get_value("person") == "waves", "who you made is saved, and an older game still finds waves")
	var file := ConfigFile.new()                                                # and it's in the file, not just in memory
	check(file.load(s.PATH) == OK and W.clean(file.get_value("settings", "player", {})) == me, "it's in the settings file")
	var p := Person.new()                                                       # nobody asked for by name = yours
	root.add_child(p)
	check(p.design == me and p.parts["hair"].get_meta("part") == "hair_afro" and p.parts["shoes"].get_meta("part") == "shoes_boots", "the person beside your pet is the one you made")
	p.free()
	s.values = was
	s.save_settings()


## What the settings file holds for the player can be anything: the screen opens all the same, on the four or on who was made.
func test_player_maker_opens_on_any_save() -> void:
	const W = preload("res://scripts/people/wardrobe.gd")
	var s := root.get_node("Settings")
	var was: Dictionary = s.values.duplicate(true)
	var me := W.start("waves")
	me.merge({"hair": "afro", "size": "heavy", "height": "tall"}, true)
	for case: Array in [[{}, "locs", "who", "locs"], ["bob", "bob", "who", "bob"], [3, "waves", "who", "waves"], [[1, 2], "bob", "who", "bob"], [null, "somebody_gone", "who", "ponytail"], [true, "bob", "who", "bob"], [{"from": 4, "hair": "wings"}, "bob", "make", "ponytail"], [me, "bob", "make", "waves"]]:
		var file := ConfigFile.new()                                            # the way a player gets there: out of the file, onto the screen
		file.set_value("settings", "player", case[0])
		file.set_value("settings", "person", case[1])
		file.save(s.PATH)
		s.load_settings()
		var w: Node = load("res://scenes/who.tscn").instantiate()
		root.add_child(w)
		check(w.page == case[2] and w.people.size() == 4 and w._root != null and w._root.find_child("Me", true, false) != null, "%s opens on %s, with its button" % [case[0], case[2]])
		check(w.picked >= 0 and w.people[w.picked].design.get("from") == case[3], "%s is %s" % [case[0], case[3]])
		if case[0] is Dictionary and case[0] == me:
			check(w.design == me and w.people[w.picked].design == me, "who was made is there again, whole")
		w.free()
	s.values = was
	s.save_settings()


## Turn the phone while it's open: the four close up or spread out, whole, and each one still answers to the button over them.
func test_player_maker_turns_with_the_phone() -> void:
	var s := root.get_node("Settings")
	var was: Dictionary = s.values.duplicate(true)
	s.values["player"] = {}
	s.values["person"] = "ponytail"
	var v := SubViewport.new()
	v.size = Vector2i(1168, 540)
	root.add_child(v)
	var w: Node = load("res://scenes/who.tscn").instantiate()
	v.add_child(w)
	w.set_process(false)
	w.cam.make_current()
	for see: Vector2i in [Vector2i(1168, 540), Vector2i(960, 2078), Vector2i(1168, 540), Vector2i(960, 2078)]:
		v.size = see
		for i in 3:
			await process_frame
		for k in 90:
			w._process(1.0 / 30.0)
		for i in 4:
			var who_: Node3D = w.people[i]
			var box: AABB = who_.global_transform * _whole(who_)
			var on := Rect2(w.cam.unproject_position(box.get_center()), Vector2.ZERO)
			for c in 8:
				on = on.expand(w.cam.unproject_position(box.get_endpoint(c)))
			check(on.position.x > 0.0 and on.end.x < see.x and on.position.y > 0.0 and on.end.y < see.y, "%s: person %d is all in the picture: %s" % [see, i, on])
			var b: Rect2 = w._root.find_child("P%d" % i, true, false).get_global_rect()
			check(b.has_point(w.cam.unproject_position(box.get_center())), "%s: the button over person %d is over them: %s" % [see, i, b])
	v.free()
	s.values = was


## Vig, build 70: people in the row got in each other's way when one was picked. Stepping back plays the walk backwards, and the easing out of a
## stance ran away with it: legs went 80 cm to the side. Whoever is picked, nobody reaches past their own place.
func test_nobody_in_the_row_reaches_the_next() -> void:
	var s := root.get_node("Settings")
	var was: Dictionary = s.values.duplicate(true)
	s.values["player"] = {}
	s.values["person"] = "ponytail"
	for see: Vector2i in [Vector2i(960, 2078), Vector2i(1168, 540)]:
		var v := SubViewport.new()
		v.size = see
		root.add_child(v)
		var w: Node = load("res://scenes/who.tscn").instantiate()
		v.add_child(w)
		w.set_process(false)
		w.cam.make_current()
		var reach := 0.0
		var gap := INF
		for who: int in [0, 1, 2, 3, 1, 0]:
			w.pick(who)
			for k in 80:
				w._process(1.0 / 60.0)
				var before := -INF                       # how far right the one before them comes, on the screen
				for p: Node3D in w.people:
					var lo := INF
					var hi := -INF
					for b in p.skeleton.get_bone_count():
						var at: Vector3 = p.skeleton.global_transform * p.skeleton.get_bone_global_pose(b).origin
						reach = maxf(reach, absf(at.x - p.position.x))
						lo = minf(lo, w.cam.unproject_position(at - Vector3(0.08, 0, 0)).x)
						hi = maxf(hi, w.cam.unproject_position(at + Vector3(0.08, 0, 0)).x)
					gap = minf(gap, lo - before)
					before = hi
		check(reach < 0.32 and gap > 0.0, "%s: arms and legs go %.0f cm to the side at most, and there's %.0f between two people" % [see, reach * 100.0, gap])
		v.free()
	s.values = was


## Vig, build 70: on an upright screen the player stood half off the right edge in the Forest, for as long as they rested there. Walking and
## resting, the picture is of the two of you.
func test_you_stay_in_the_picture_beside_your_pet() -> void:
	const Recipe = MyPet.Recipe
	var F := load("res://scripts/forest.gd")
	F.pretend()
	var had: String = MyPet.path
	var settings := root.get_node("Settings")
	var set_: Dictionary = settings.values.duplicate(true)
	settings.reset_for_tests()                 # the first person on the list, whoever the tests before this one made
	MyPet.path = "user://test_beside.json"
	var r := Recipe.fresh(["fox", "owl"], "fox", "fox")
	Recipe.store(r, MyPet.path)
	MyPet.adopt(MyPet.recipe(), MyPet.MadePet.data(MyPet.Maker.build(r, 2.6)))
	for see: Vector2i in [Vector2i(960, 2078), Vector2i(1168, 540)]:
		var v := SubViewport.new()
		v.size = see
		root.add_child(v)
		var g: Node = load("res://scenes/forest.tscn").instantiate()
		v.add_child(g)
		g.set_process(false)
		g.cam.make_current()
		var dice := RandomNumberGenerator.new()
		dice.seed = 5
		var way := Vector2.ZERO
		var n := 0
		var cut := 0
		var resting := 0
		var still := 0
		var pet := 0
		for i in 1500:
			if i % 60 == 0 and dice.randf() < 0.8:
				way = Vector2.from_angle(dice.randf() * TAU)
			if i % 300 > 180:                        # and a rest, wherever that is
				way = Vector2.ZERO
			still = still + 1 if way == Vector2.ZERO else 0
			g.sim.boar.at = Vector3(0, 0, -60)
			g.pad.vec = way
			g._process(1.0 / 60.0)
			if i < 60:                               # it's still coming round
				continue
			n += 1
			var k: Skeleton3D = g.person.skeleton
			var off := false
			for b in k.get_bone_count():
				off = off or not _on_screen(g.cam, k.global_transform * k.get_bone_global_pose(b).origin, 0.08, see)
			cut += int(off)
			resting += int(off and still > 60)
			for at: Vector3 in g._bones():
				if not _on_screen(g.cam, at, 0.08, see):
					pet += 1
					break
		check(resting == 0 and cut < n / 25 and pet == 0, "%s: you're cut off in %d of %d frames, %d of them resting, and your pet in %d" % [see, cut, n, resting, pet])
		v.free()
	settings.values = set_
	MyPet.let_go()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MyPet.path))
	MyPet.path = had
	F.forest_path = "user://forest.json"
	F.tally_path = "user://brawl.cfg"


func _on_screen(cam: Camera3D, at: Vector3, wide: float, see: Vector2) -> bool:
	for o: Vector3 in [cam.global_basis.x, -cam.global_basis.x, cam.global_basis.y, -cam.global_basis.y]:
		if cam.is_position_behind(at + o * wide) or not Rect2(Vector2.ZERO, see).has_point(cam.unproject_position(at + o * wide)):
			return false
	return true


## The maker's screen: nothing off the side, everything big enough for a thumb, changes show at once, and backing out loses nothing.
func test_player_maker_screen() -> void:
	const W = preload("res://scripts/people/wardrobe.gd")
	var s := root.get_node("Settings")
	var was: Dictionary = s.values.duplicate(true)
	s.values["player"] = {}
	s.values["person"] = "ponytail"
	for size_: Array in [[Vector2i(960, 540), 1], [Vector2i(1170, 540), 1], [Vector2i(960, 540), 3]]:
		s.values["text_size"] = size_[1]
		var v := SubViewport.new()
		v.size = size_[0]
		root.add_child(v)
		var w: Node = load("res://scenes/who.tscn").instantiate()
		v.add_child(w)
		w.set_process(false)
		w.cam.make_current()
		w._make(W.start("bob"))
		for t: String in w.TABS:
			w.tab = t
			w._show()
			for i in 3:
				await process_frame
			var screen := Rect2(Vector2.ZERO, v.size)
			for b: Button in w._root.find_children("*", "Button", true, false):
				var at: Rect2 = b.get_global_rect()
				check(at.size.x >= 71.0 and at.size.y >= 71.0, "%s %s is %s" % [t, b.name, at.size])
				check(at.position.x >= 0 and at.end.x <= screen.end.x, "%s %s is on the screen: %s" % [t, b.name, at])
			for n: String in ["Me", "Random", "Turn", "Back", "Tab" + t]:
				var c: Control = w._root.find_child(n, true, false)
				check(screen.encloses(c.get_global_rect()), "%s is all on the screen: %s of %s" % [n, c.get_global_rect(), screen])
		for d: Dictionary in [{"from": "locs", "size": "heavy", "height": "tall", "hair": "afro"}, {"from": "bob", "size": "slim", "height": "short"}]:      # the biggest and the smallest, whole
			w._make(d)
			w.tab = "BODY"
			w._show()
			for k in 90:
				w._process(1.0 / 30.0)
			var who_: Node3D = w.people[w.picked]
			var box: AABB = who_.global_transform * _whole(who_)
			var on := Rect2(w.cam.unproject_position(box.position), Vector2.ZERO)
			for c in 8:
				on = on.expand(w.cam.unproject_position(box.get_endpoint(c)))
			check(on.position.y > 0.0 and on.end.y < v.size.y and on.position.x > 0.0 and on.end.x < v.size.x - w.PANEL_WIDE, "%s all in the picture, beside the panel: %s" % [d, on])
		w._make(W.start("bob"))
		w.change("hair", "bun")
		w.change("top_color", "plum")
		check(w.people[2].parts["hair"].get_meta("part") == "hair_bun" and w.design.top_color == "plum", "a change is on them at once")
		w._who()
		check(w.people[2].design == W.start("bob"), "WHO ARE YOU? shows the four as they are")
		for i in 2:
			await process_frame
		var title: Label = w._root.find_child("Title", true, false)
		var words: Rect2 = title.get_global_rect()
		check(words.position.x >= w._root.find_child("Own", true, false).get_global_rect().end.x and words.end.x <= w._root.find_child("Me", true, false).get_global_rect().position.x, "WHO ARE YOU? sits between the buttons at text size %d: %s" % [size_[1], words])
		w._root.find_child("Own", true, false).pressed.emit()
		check(w.design.hair == "bun" and w.design.top_color == "plum", "MAKE IT YOURS again: what you made is still there")
		v.free()
	s.values = was


func test_octopus_arms_stay_up() -> void: MadePets.octopus_arms_stay_up(check, self)
func test_pets_fit_a_phone() -> void: MadePets.pets_fit_a_phone(check)
func test_made_pets_stay_above_ground() -> void: MadePets.made_pets_stay_above_ground(check, self)
func test_colors_follow_the_lead() -> void: MadePets.colors_follow_the_lead(check)
func test_new_pet_screen() -> void: MadePets.new_pet_screen(check, self)
func test_new_pet_keeps_what_you_did() -> void: MadePets.new_pet_keeps_what_you_did(check, self)


func test_save_roundtrip() -> void:
	var save: Node = root.get_node("Save")
	save.path = "user://test_run.json"
	save.clear()
	check(not save.exists(), "no save at start")
	check(save.write({"level": 3, "score": 27, "lives": 1}), "write ok")
	var d: Dictionary = save.read()
	check(int(d.get("level")) == 3 and int(d.get("score")) == 27, "same values back")
	check(int(d.get("_version")) == save.VERSION, "version stamped")
	save.clear()
	check(not save.exists(), "cleared")
	save.path = "user://run.json"


func test_corrupt_save_is_ignored() -> void:
	var save: Node = root.get_node("Save")
	save.path = "user://test_bad.json"
	var f := FileAccess.open(save.path, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	check(save.read().is_empty(), "garbage save reads as empty, no crash")
	save.clear()
	save.path = "user://run.json"


func test_settings_defaults_and_persist() -> void:
	var s: Node = root.get_node("Settings")
	s.reset_for_tests()
	for k in ["music", "sfx", "vibration", "gamma", "text_size", "invert_y", "sensitivity",
			"low_graphics", "left_handed", "subtitles", "high_contrast", "colorblind"]:
		check(s.DEFAULTS.has(k), "setting exists: " + k)
	s.set_value("music", 0.25)
	s.values["music"] = 0.9
	s.load_settings()
	check(absf(float(s.get_value("music")) - 0.25) < 0.001, "music volume saved to disk")
	var bus := AudioServer.get_bus_index("Music")
	check(bus > 0, "Music bus exists at boot")
	check(AudioServer.get_bus_index("SFX") > 0, "SFX bus exists at boot")
	check(absf(AudioServer.get_bus_volume_db(bus) - linear_to_db(0.25)) < 0.1, "music slider moves the bus")
	s.reset_for_tests()
	s.save_settings()


func test_text_scale_steps() -> void:
	var s: Node = root.get_node("Settings")
	s.values["text_size"] = 3
	check(UI.font_size(20) > 20, "large text is larger")
	s.values["text_size"] = 1
	check(UI.font_size(20) == 20, "normal is unchanged")


func test_colorblind_swaps_key_colors() -> void:
	var s: Node = root.get_node("Settings")
	s.values["colorblind"] = false
	var a := UI.key("good")
	s.values["colorblind"] = true
	check(UI.key("good") != a, "colorblind palette differs")
	s.values["colorblind"] = false


func test_touch_targets() -> void:
	check(UI.MIN_TOUCH >= 62, "min touch >= 48dp (~62 base units)")
	var b := UI.button("X")
	check(b.custom_minimum_size.y >= UI.MIN_TOUCH, "buttons use the minimum")
	b.free()


func test_updater_compare() -> void:
	check(Updater.is_newer(5, 4), "newer build offered")
	check(not Updater.is_newer(4, 4), "same build not offered")
	check(not Updater.is_newer(9, 0), "editor build (0) never offered")


func test_config_paths() -> void:
	check(Config.apk_name().ends_with(".apk"), "apk name")
	check(Config.release_url().begins_with("https://github.com/") and Config.release_url().ends_with("/releases/download/dev/"), "release url")


func test_bug_report_text() -> void:
	var t := BugReport.report_text("it broke", self)
	check(t.begins_with("it broke"), "note first")
	check("build:" in t and "device:" in t, "build + device added")
	check(BugReport.issue_url(t).contains("/issues/new?"), "issue link")


# ---------------------------------------------------------------- house standards (GROK_STANDARDS.md)

## 11. Every game action works on keyboard AND gamepad, and remaps survive a restart.
func test_controls_keyboard_and_pad() -> void:
	var c: Node = root.get_node("Controls")
	for a in c.ACTIONS:
		var has_key := false
		var has_pad := false
		for e in InputMap.action_get_events(a):
			has_key = has_key or e is InputEventKey
			has_pad = has_pad or c.is_pad(e)
		check(has_key and has_pad, a + " has a key and a pad input")
	var k := InputEventKey.new()
	k.physical_keycode = KEY_G
	c.rebind("attack", k)
	var fresh: Node = load("res://scripts/controls.gd").new()
	fresh._load()
	check(fresh._custom.has("attack") and (fresh._custom.attack.key as InputEventKey).physical_keycode == KEY_G, "remap saved and loaded")
	fresh.free()
	c.reset()
	check(not InputMap.action_has_event("attack", k), "reset restores defaults")


## 9 + 12. Stats stay on the phone unless the player opts in AND an endpoint is set; a run that
## didn't close cleanly is spotted next launch.
func test_telemetry_offline_and_crash_flag() -> void:
	var t: Node = root.get_node("Telemetry")
	check(not t.allowed(), "nothing is sent by default")
	var before: int = t.events().size()
	t.event("unit_test", {"x": 1})
	check(t.events().size() == before + 1, "event kept locally")
	var f := FileAccess.open(t.RUN_FLAG, FileAccess.WRITE)
	f.store_string("Game v0.1.0")
	f = null
	var fresh: Node = load("res://scripts/telemetry.gd").new()
	root.add_child(fresh)
	check(fresh.crashed_last_run, "unclean exit detected")
	fresh.clean_exit()
	check(not FileAccess.file_exists(t.RUN_FLAG), "clean exit clears the flag")
	fresh.queue_free()
	var http := 0
	for n in root.find_children("*", "HTTPRequest", true, false):
		if t.is_ancestor_of(n):
			http += 1
	check(http == 0, "no network request without consent")


## 8. Portable assets: every model is glTF on the standard humanoid skeleton and listed in SOURCES.
func test_models_portable() -> void:
	var sources := FileAccess.get_file_as_string("res://assets/models/SOURCES.md")
	var d := DirAccess.open("res://assets/models")
	var count := 0
	for f in d.get_files():
		if f.ends_with(".import") or f.ends_with(".md"):
			continue
		count += 1
		check(f.ends_with(".glb") or f.ends_with(".gltf"), f + " is glTF")
		check(f in sources, f + " listed in SOURCES.md")
		var scene: Node = (load("res://assets/models/" + f) as PackedScene).instantiate()
		var sk := scene.find_children("*", "Skeleton3D", true, false)
		check(sk.size() == 1, f + " has one skeleton")
		if sk.size() == 1:
			for b in ["pelvis", "spine_01", "Head", "thigh_l", "calf_l", "foot_l", "upperarm_r", "hand_r"]:
				check((sk[0] as Skeleton3D).find_bone(b) >= 0, f + " has bone " + b)
			_check_model_scale(f, scene as Node3D, sk[0] as Skeleton3D)
		scene.free()
	check(count > 0, "models found")


## Normalised import: 1 unit = 1 m, root scale 1, feet on y = 0, same facing as the mannequin
## (glTF +Z forward; Character3D turns it). Catches 100x centimetre roots and floating feet.
func _check_model_scale(f: String, root: Node3D, sk: Skeleton3D) -> void:
	check(root.scale.is_equal_approx(Vector3.ONE), f + " root scale is 1")
	var xf := Transform3D.IDENTITY
	var n: Node = sk
	while n != null:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	var head := (xf * sk.get_bone_global_rest(sk.find_bone("Head"))).origin
	var foot := (xf * sk.get_bone_global_rest(sk.find_bone("foot_l"))).origin
	var toe_i := sk.find_bone("ball_l")
	var toe := (xf * sk.get_bone_global_rest(toe_i)).origin if toe_i >= 0 else foot
	check(head.y > 1.2 and head.y < 2.2, f + " is human height in metres (head at %.2f)" % head.y)
	check(minf(toe.y, foot.y) > -0.05 and minf(toe.y, foot.y) < 0.12, f + " feet on y = 0 (%.2f)" % minf(toe.y, foot.y))
	check(toe_i < 0 or toe.z > foot.z, f + " faces +Z like the mannequin")


## Texture imports are explicit: colour maps are sRGB and never normal maps; only *_n / *_normal
## files may be normal maps. (Godot's "detect" setting can flip a colour map to a normal map.)
func test_texture_imports_explicit() -> void:
	for path: String in _files("res://assets", [".png.import", ".jpg.import", ".jpeg.import", ".webp.import"]):
		var cfg := ConfigFile.new()
		if cfg.load(path) != OK:
			continue
		var base: String = path.get_file().get_basename().get_basename()
		var is_normal: bool = base.ends_with("_n") or base.ends_with("_normal")
		var nm: int = cfg.get_value("params", "compress/normal_map", 0)
		check(nm == (1 if is_normal else 2), "%s normal_map is %s (set it, don't detect)" % [path, "on" if is_normal else "off"])


func _files(dir: String, ends: Array) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		for e in ends:
			if f.ends_with(e):
				out.append(dir + "/" + f)
	for sub in d.get_directories():
		out.append_array(_files(dir + "/" + sub, ends))
	return out


## Phone textures: 3D textures import as ETC2/ASTC (the VRAM formats Android phones read directly).
func test_mobile_texture_compression() -> void:
	check(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc", false),
		"ETC2/ASTC texture compression is on for phones")


## Atlases: a sheet + json made by tools/pack_atlas.py hands back the right piece.
func test_atlas_regions() -> void:
	var Atlas = preload("res://scripts/atlas.gd")
	var t: AtlasTexture = Atlas.tex("res://tests/fixtures/atlas_demo", "coin")
	check(t != null and t.region == Rect2(26, 0, 16, 16), "coin region read from the json")
	if t != null:
		var c := t.atlas.get_image().get_pixel(26 + 8, 8)
		check(c.r > 0.85 and c.g > 0.7 and c.b < 0.3, "coin pixel is gold (%s)" % c)
	check(Atlas.names("res://tests/fixtures/atlas_demo").size() == 3, "three images in the sheet")
	check(Atlas.tex("res://tests/fixtures/atlas_demo", "coin") == t, "atlas pieces are cached")


## Quality tiers: LOW sets low graphics + a smaller 3D render, HIGH undoes it, the pick is saved.
func test_quality_tiers() -> void:
	var Q = preload("res://scripts/quality.gd")
	var st: Node = root.get_node_or_null("Settings")
	check(st != null, "Settings autoload present")
	if st == null:
		return
	Q.apply(self, 0)
	check(st.get_value("low_graphics") == true and st.get_value("tier") == 0 and is_equal_approx(root.scaling_3d_scale, 0.7), "LOW applies")
	Q.apply(self, 2)
	check(st.get_value("low_graphics") == false and st.get_value("tier") == 2 and is_equal_approx(root.scaling_3d_scale, 1.0), "HIGH applies")
	check(Q.NAMES.size() == 3 and Q.SCALE.size() == 3, "three tiers")


## The rulebook stays split: every standards/ file is listed in the GROK_STANDARDS.md index,
## every link in the index exists, and no topic file grows past 60 lines (load only what you need).
func test_standards_index() -> void:
	var index := FileAccess.get_file_as_string("res://GROK_STANDARDS.md")
	check(index.length() > 0, "GROK_STANDARDS.md index exists")
	var d := DirAccess.open("res://standards")
	check(d != null, "standards/ folder exists")
	if d == null:
		return
	var count := 0
	for f in d.get_files():
		if not f.ends_with(".md"):
			continue
		count += 1
		check(("standards/" + f) in index, f + " is listed in the index")
		var lines := FileAccess.get_file_as_string("res://standards/" + f).split("\n").size()
		check(lines <= 60, "%s is short (%d lines)" % [f, lines])
	check(count >= 10, "topic files present")
	for m in RegEx.create_from_string("\\((standards/[^)]+)\\)").search_all(index):
		check(FileAccess.file_exists("res://" + m.get_string(1)), m.get_string(1) + " exists")


## Your own music: GAME MUSIC off mutes only the Music bus; sound effects keep playing. On iPhone
## the game mixes with other apps' audio. (Android: Godot never grabs audio focus, so Spotify etc.
## keep playing; never add a plugin that does.)
func test_play_your_own_music() -> void:
	var s: Node = root.get_node("Settings")
	var music := AudioServer.get_bus_index("Music")
	var sfx := AudioServer.get_bus_index("SFX")
	s.set_value("game_music", false)
	check(AudioServer.is_bus_mute(music) and not AudioServer.is_bus_mute(sfx), "GAME MUSIC off mutes music only")
	s.set_value("game_music", true)
	check(not AudioServer.is_bus_mute(music), "GAME MUSIC on brings it back")
	check(ProjectSettings.get_setting("audio/general/ios/mix_with_others", false), "iPhone mixes with other apps' music")


## Battery saver: paused/menu/idle = 30 fps, background = 5 fps + low-processor, play = full speed.
func test_battery_saver_states() -> void:
	var b: Node = root.get_node("Battery")
	b.set_state("saver")
	check(Engine.max_fps == 30, "saver caps at 30 fps")
	b.set_state("background")
	check(Engine.max_fps == 5 and OS.low_processor_usage_mode, "background drops to 5 fps, low-processor mode")
	b.set_state("play")
	check(Engine.max_fps == 60 and not OS.low_processor_usage_mode, "play is full speed")


## 7. Coach hints are short (no text walls).
func test_coach_hints_short() -> void:
	var re := RegEx.create_from_string('Coach\\.teach\\([^,]+,\\s*"[^"]+",\\s*"([^"]+)"')
	for f in ["res://scripts/character_test.gd", "res://scripts/game.gd"]:
		if not FileAccess.file_exists(f):
			continue
		for m in re.search_all(FileAccess.get_file_as_string(f)):
			check(m.get_string(1).split(" ", false).size() <= 4, "hint '%s' is 4 words or fewer" % m.get_string(1))


func test_tune_saves_applies_and_reports() -> void:
	var Tune = preload("res://scripts/tune_panel.gd")
	var feel: Node = root.get_node("Feel")
	var dm: Node = root.get_node("DebugMenu")
	Tune.clear()
	check(feel.is_in_group("tunable") and "feel" in Tune.kinds(self), "Feel is tunable")
	check(dm.tune_defaults.get("feel.shake_scale") == 1.0, "code value remembered")
	Tune.save_value("feel", "shake_scale", 2.0)
	feel.shake_scale = 1.0
	Tune.apply(feel)
	check(is_equal_approx(feel.shake_scale, 2.0), "saved value applied")
	var lines: PackedStringArray = Tune.changed_lines(self, dm.tune_defaults)
	check("feel.shake_scale = 2.0 (code 1.0)" in lines, "changed value reported: %s" % [lines])
	check("labels=tuning" in Tune.share_url("x"), "share link files a tuning issue")
	Tune.clear()
	feel.shake_scale = 1.0
	check(Tune.saved("feel", "shake_scale") == null, "reset clears saved values")


# ---------------------------------------------------------------- Wildmade: monsters + the test fight

const Monster = preload("res://scripts/monster.gd")
const Duel = preload("res://scripts/duel.gd")


## A design is always complete and valid, whatever was saved or typed.
func test_monster_clean_repairs_anything() -> void:
	var d: Dictionary = Monster.clean({"body": "Nope", "ears": "Long", "chub": 7, "name": "  A very long name indeed  ", "junk": 1})
	check(d["body"] == Monster.PARTS["body"][0] and d["ears"] == "Long", "bad part falls back, good part kept")
	check(is_equal_approx(d["chub"], 1.0), "slider clamped to 0..1")
	check(d["name"].length() <= Monster.NAME_MAX and d["name"] == d["name"].strip_edges(), "name trimmed")
	check(not d.has("junk") and d.size() == Monster.PARTS.size() + Monster.SHAPE.size() + 1, "only known fields")
	check(Monster.clean("garbage") == Monster.fresh() and Monster.clean(null) == Monster.fresh(), "garbage -> the default monster")
	check(Monster.clean({"color": "Snow", "accent": "Snow"})["accent"] != "Snow", "markings never match the body colour")
	check(Monster.clean(d) == d, "cleaning twice changes nothing")


func test_monster_surprise_is_valid_and_varied() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var seen := {}
	for i in 60:
		var d: Dictionary = Monster.surprise(rng)
		check(Monster.clean(d) == d, "surprise %d is a valid design" % i)
		seen[JSON.stringify(d)] = true
	check(seen.size() >= 55, "surprises differ (%d of 60 unique)" % seen.size())


## A monster comes back from the save file (JSON) exactly as it went in, sliders included.
func test_monster_survives_the_save_file() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var lost := 0
	for i in 300:
		var d: Dictionary = Monster.surprise(rng)
		if Monster.clean(JSON.parse_string(JSON.stringify(d))) != d:
			lost += 1
	check(lost == 0, "%d of 300 monsters changed on a save round trip" % lost)


## Describe it: typed words become parts; unknown words are reported, not guessed.
func test_monster_from_text() -> void:
	var r: Dictionary = Monster.from_text("A fat blue cat with horns, no tail and white spots named Gus!")
	var d: Dictionary = r["design"]
	check(d["color"] == "Lake" and d["accent"] == "Snow", "first colour = body, second = markings")
	check(d["ears"] == "Pointy" and d["top"] == "Horns", "cat ears and horns together")
	check(d["tail"] == "None", "'no tail' beats the cat's tail")
	check(d["marks"] == "Spots" and is_equal_approx(d["chub"], 1.0) and d["name"] == "Gus", "spots, fat, named Gus")
	check(r["missed"].is_empty(), "nothing missed: %s" % [r["missed"]])
	r = Monster.from_text("grumpy zorp dragon")
	check(r["missed"] == ["zorp"] and r["design"]["mood"] == "Grumpy" and r["design"]["back"] == "Wings", "unknown word reported, the rest used")
	check(Monster.from_text("blue fox")["design"]["color"] == "Lake" and Monster.from_text("fox")["design"]["color"] == "Rust",
		"a typed colour beats the animal's usual colour")
	# Changing the current monster only touches what the words mention.
	var base: Dictionary = Monster.clean({"body": "Slink", "color": "Plum", "name": "Pip", "back": "Spikes"})
	var c: Dictionary = Monster.from_text("with wings", base)["design"]
	check(c["back"] == "Wings" and c["body"] == "Slink" and c["color"] == "Plum" and c["name"] == "Pip", "only the named part changed")
	check(Monster.from_text("zzz qqq")["heard"].is_empty(), "nonsense is not understood")
	for w in Monster.WORDS:
		for k in Monster.WORDS[w]:
			if k == "_color":
				check(Monster.COLORS.has(Monster.WORDS[w][k]), "word '%s' names a real colour" % w)
			elif k in Monster.SHAPE:
				check(typeof(Monster.WORDS[w][k]) == TYPE_FLOAT, "word '%s' sets slider %s with a number" % [w, k])
			else:
				check(Monster.PARTS.has(k) and Monster.WORDS[w][k] in Monster.PARTS[k], "word '%s' sets a real part (%s)" % [w, k])


## Animals get their own face: a wolf has a snout, a dragon a long one, a cat a flat face.
func test_monster_snouts() -> void:
	check(Monster.PARTS.has("snout") and Monster.PARTS["snout"][0] == "Flat", "snout is a part; flat is the default")
	if not Monster.PARTS.has("snout"):
		return
	check(Monster.from_text("black wolf")["design"]["snout"] == "Snout", "wolf has a snout")
	check(Monster.from_text("red dragon")["design"]["snout"] == "Long", "dragon has a long snout")
	check(Monster.from_text("fat bear")["design"]["snout"] == "Muzzle", "bear has a muzzle")
	var wolf: Dictionary = Monster.from_text("wolf")["design"]
	check(Monster.from_text("cat", wolf)["design"]["snout"] == "Flat", "changing a wolf into a cat flattens the face")
	check(Monster.from_text("cat with a long snout")["design"]["snout"] == "Long", "an asked-for snout beats the animal's")
	var old: Dictionary = Monster.fresh()
	old.erase("snout")
	check(Monster.clean(old)["snout"] == "Flat", "a save from before snouts loads with a flat face")


## The test fight's rules (carried over from the prototype's own check).
func test_duel_rules() -> void:
	var s := Duel.new("Splash")
	s.reset()
	check(not s.can("Move"), "no move on a wind-up turn")
	s.play("Attack")
	check(s.enemy_hp == s.max_hp - s.basic_damage and s.player_hp == s.max_hp and s.charging, "attack hits; the strike is next")
	s.play("Move")
	check(s.player_hp == s.max_hp and s.enemy_hp == s.max_hp - s.basic_damage - s.splash_damage, "Splash cancels the strike and chips")
	check(s.cooldown == s.cooldown_turns, "the move rests")
	s.play("Attack")
	check(not s.can("Move") and s.charging, "still resting on the next strike")
	s.play("Guard")
	check(s.player_hp == s.max_hp - s.strike_damage / 2, "Guard halves the strike")
	var c := Duel.new("Climb")
	c.reset()
	c.play("Attack")
	c.play("Move")
	check(c.player_hp == c.max_hp and c.attack_damage() == c.basic_damage + c.climb_bonus, "Climb dodges and powers the next attack")
	c.play("Attack")
	check(c.attack_damage() == c.basic_damage, "the bonus is spent")
	# Mashing Attack must lose; playing the strike turns must win. Otherwise Guard and the move are decoration.
	for move in ["Splash", "Climb"]:
		var mash := Duel.new(move)
		mash.reset()
		while not mash.over():
			mash.play("Attack")
		check(not mash.won(), "%s: attack-only loses" % move)
		var smart := Duel.new(move)
		smart.reset()
		while not smart.over():
			smart.play(("Move" if smart.can("Move") else "Guard") if smart.charging else "Attack")
		check(smart.won() and smart.player_hp >= smart.max_hp / 3, "%s: smart play wins with HP to spare (%d)" % [move, smart.player_hp])
	var g := Duel.new("Splash")
	g.god = true
	g.reset()
	g.play("Attack")
	g.play("Attack")
	check(g.player_hp == g.max_hp, "god mode takes no damage")


const Pet = preload("res://scripts/pet_3d.gd")
const FACES := [["the pet", "res://assets/pets/fso_owl"]]      # every pet that ships goes in here
const PET_TRIANGLES := 45778


## Middle of every vertex in one named surface (nth = which one, when two share a name).
func _middle(m: ArrayMesh, nm: String, nth: int) -> Vector3:
	var seen := 0
	for i in m.get_surface_count():
		if m.surface_get_name(i) == nm:
			if seen == nth:
				var v: PackedVector3Array = m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				var c := Vector3.ZERO
				for p in v:
					c += p
				return c / v.size()
			seen += 1
	return Vector3.INF


## Duff, Dec 22 2026: "They look a little lopsided". Both eyes sit level, the same way out from the middle.
func test_pet_eyes_level() -> void:
	for f in FACES:
		var p := Pet.new()
		p.folder = f[1]
		root.add_child(p)
		var a := _middle(p.body.mesh, "eye", 0)
		var b := _middle(p.body.mesh, "eye", 1)
		check(a.is_finite() and b.is_finite(), "%s has two eyes" % f[0])
		check(absf(a.y - b.y) < 0.002 and absf(a.z - b.z) < 0.002, "%s eyes level: %s %s" % [f[0], a, b])
		check(absf(a.x + b.x) < 0.002 and absf(a.x) > 0.02, "%s eyes the same way out: %s %s" % [f[0], a, b])
		p.free()


## No version may cost a phone more than the first pet did (Dec 22: 45,778 triangles, 32 bones, two 2048 sheets).
func test_pet_costs_no_more() -> void:
	for f in FACES + [["the boar", "res://assets/pets/boar"]]:
		var p := Pet.new()
		p.folder = f[1]
		root.add_child(p)
		var tris := 0
		for i in p.body.mesh.get_surface_count():
			tris += p.body.mesh.surface_get_array_index_len(i) / 3
		for w in p._wings:
			tris += (w.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
		check(tris <= PET_TRIANGLES, "%s has %d triangles, budget %d" % [f[0], tris, PET_TRIANGLES])
		check(p.skeleton.get_bone_count() <= 32, "%s has %d bones" % [f[0], p.skeleton.get_bone_count()])
		var sheets := _painted_sheets(p)
		var all := 0
		for at: String in sheets:
			all += sheets[at]
		check(all <= 2 * 2048 * 2048, "%s fits in two 2048 sheets' worth, ink and wings counted: %.1f million texels in %d sheets" % [f[0], all / 1e6, sheets.size()])
		p.free()


## Every sheet an animal puts on the graphics chip, colour, ink and wings, whichever part of it uses it: path -> texels.
func _painted_sheets(p: Node) -> Dictionary:
	var out := {}
	for n: Node in p.find_children("*", "MeshInstance3D", true, false):
		var mats: Array = [n.material_override]
		for i in n.mesh.get_surface_count():
			mats.append(n.get_active_material(i))
		for m: Variant in mats:
			if m is ShaderMaterial:
				for u: Dictionary in m.shader.get_shader_uniform_list():
					var t: Variant = m.get_shader_parameter(u.name)
					if t is Texture2D:
						out[t.resource_path] = t.get_width() * t.get_height()
			elif m is BaseMaterial3D and m.albedo_texture != null:
				out[m.albedo_texture.resource_path] = m.albedo_texture.get_width() * m.albedo_texture.get_height()
	return out


## The boar pays the same price as a pet: it's the other half of every fight.
func test_boar_costs_no_more() -> void:
	var p := Pet.new()
	p.folder = "res://assets/pets/boar"
	root.add_child(p)
	var tris := 0
	var names := []
	for i in p.body.mesh.get_surface_count():
		tris += p.body.mesh.surface_get_array_index_len(i) / 3
		names.append(p.body.mesh.surface_get_name(i))
	check(tris <= PET_TRIANGLES, "the boar has %d triangles, budget %d" % [tris, PET_TRIANGLES])
	check(p.skeleton.get_bone_count() == 32, "and %d bones" % p.skeleton.get_bone_count())
	check(names == ["body", "head", "claws", "tusks", "eye", "eye"], "and draws in %d parts: %s" % [names.size(), names])
	var all := 0
	var sheets := _painted_sheets(p)
	for at: String in sheets:
		all += sheets[at]
	check(all > 0 and all <= 2 * 2048 * 2048, "and fits in two 2048 sheets' worth, ink counted: %.1f million texels in %d sheets" % [all / 1e6, sheets.size()])
	p.free()


## All four pet buttons sit in one row on the narrowest wide screen: WINGS once ran off the edge (autoplay, Dec 23).
func test_pet_buttons_fit() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(960, 540)
	root.add_child(vp)
	var s: Node = load("res://scenes/pet_test.tscn").instantiate()
	vp.add_child(s)
	check(s._row.get_combined_minimum_size().x <= 960 - 40, "buttons need %d of 960" % s._row.get_combined_minimum_size().x)
	check(s._row.get_child_count() == 4, "four buttons")
	vp.free()


## Duff, Dec 23 2026: the owl needs wings, and parts are picked on their own. Every version has a pair that folds,
## opens, comes off and goes back on without touching the face or the coat.
func test_pet_wings_are_a_part() -> void:
	for f in FACES:
		var p := Pet.new()
		p.folder = f[1]
		root.add_child(p)
		check(p._wings.size() == 2, "%s has two wings" % f[0])
		check(p._wings.all(func(w): return (w.mesh as ArrayMesh).blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED), "%s wings open to the pose they were drawn in, not that pose on top of the folded one" % f[0])
		if p._wings.size() == 2:
			var a := _span(p._wings[0], 0.0, p)
			var b := _span(p._wings[0], 1.0, p)
			check(b > a + 0.15, "%s wing opens: %.2f to %.2f out" % [f[0], a, b])
			var l: AABB = p._wings[0].mesh.get_aabb()
			var r: AABB = p._wings[1].mesh.get_aabb()
			check(absf(l.get_center().x + r.get_center().x) < 0.02, "%s wings mirror each other" % f[0])
		p.wings_on = false
		check(p._wings.all(func(w): return not w.visible) and p.body.visible, "%s wings come off alone" % f[0])
		p.free()


## Duff, Dec 23 2026: keep sculpting. The folded wing looked stuck on, so its first feathers wear the coat they grow
## from: the points nearest the shoulder match the body's russet, not one owl tan for the whole wing.
func test_pet_wings_start_in_the_coat() -> void:
	for f in FACES:
		var p := Pet.new()
		p.folder = f[1]
		root.add_child(p)
		for w in p._wings:
			var c: Variant = (w.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			check(c != null and (c as PackedColorArray).size() > 0, "%s wing carries the coat's colours" % f[0])
			if c == null:
				continue
			var shades := {}
			for k in c:
				shades[Color(snappedf(k.r, 0.1), snappedf(k.g, 0.1), snappedf(k.b, 0.1))] = true
			check(shades.size() > 6, "%s wing runs from coat to owl in %d shades" % [f[0], shades.size()])
			check(w.material_override.get_shader_parameter("part") == true, "%s wing shows them" % f[0])
		p.free()


## Duff, Dec 23 2026: keep sculpting. Folded, a wing is deep over the shoulder and narrows to a point by the tail. The
## old one was a slab, one height from end to end, and every reader called it stuck on. (1.4 and not 1.8 since the new
## sculpt Duff put in the fight on Dec 24: its feathers fan out over the hip.)
func test_pet_folded_wing_has_a_shoulder() -> void:
	for f in FACES:
		var p := Pet.new()
		p.folder = f[1]
		root.add_child(p)
		for w in p._wings:
			var ends := [Vector2(9, -9), Vector2(9, -9)]
			var pts: PackedVector3Array = (w.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var z0 := INF
			var z1 := -INF
			for v in pts:
				z0 = minf(z0, v.z)
				z1 = maxf(z1, v.z)
			for v in pts:
				var u := (v.z - z0) / (z1 - z0)
				if u > 0.15 and u < 0.3 or u > 0.7 and u < 0.85:
					var e := 0 if u < 0.5 else 1
					ends[e] = Vector2(minf(ends[e].x, v.y), maxf(ends[e].y, v.y))
			var a: float = ends[0].y - ends[0].x
			var b: float = ends[1].y - ends[1].x
			check(maxf(a, b) > 1.4 * minf(a, b), "%s folded wing is %.2f deep at one end and %.2f at the other" % [f[0], a, b])
		p.free()


## The new tail is a snake's, 1.6 m long. In a crouch it once went through the ground, and the rattle hung on by a thread.
func test_pet_tail_stays_above_ground() -> void:
	const Beast = preload("res://scripts/beast.gd")
	var p: Node3D = Beast.make("pet", "")
	root.add_child(p)
	for m: String in Beast.MOVES:
		if m in ["down", "tossed", "bowled"]:              # on its side or in the air
			continue
		p.still()
		p.move = m
		var low := INF
		for ph in ["tell", "live"]:
			p.phase = ph
			for i in 40:
				p.drive(1.0 / 60.0, 0.0, 0.0)
				for j in 8:
					low = minf(low, (p.skeleton.global_transform * p.skeleton.get_bone_global_pose(p._ix["tail%d" % j])).origin.y)
		check(low > 0.02, "%s: the tail's lowest point is %.2f m up" % [m, low])
	p.free()


## The locked look steps down for weaker phones: FULL has the dots, MEDIUM keeps the outline, LOW is colour, lines and gold.
func test_pet_detail_steps_down() -> void:
	var p := Pet.new()
	p.folder = FACES[0][1]
	root.add_child(p)
	for level in 3:
		p.set_detail(level)
		var skin: ShaderMaterial = p.body.get_surface_override_material(0)
		check(skin.shader == p.Look.BODY and skin.get_shader_parameter("detail") == level, "%s tells the shader" % p.Look.DETAIL[level])
		check((skin.next_pass == null) == (level == 0), "%s %s an outline" % [p.Look.DETAIL[level], "has" if skin.next_pass else "has no"])
	p.free()


## LOW graphics starts on LOW detail, the best on FULL.
func test_pet_detail_follows_graphics() -> void:
	var s := root.get_node("Settings")
	var was: int = s.get_value("tier")
	for tier in 3:
		s.set_value("tier", tier)
		var p := Pet.new()
		p.folder = FACES[0][1]
		root.add_child(p)
		check(p.detail == tier, "graphics %d starts on %s" % [tier, p.Look.DETAIL[p.detail]])
		p.free()
	s.set_value("tier", was)


## Every animal carries what the look reads: its sheets, its ink, its eye. Marks ride on the skin, so each point knows its rest.
func test_pet_folders_carry_the_look() -> void:
	for folder: String in ["res://assets/pets/fso_owl", "res://assets/pets/boar"]:
		for f: String in ["color", "ink", "ink2"]:
			for n in 2:
				check(ResourceLoader.exists("%s/pet_%d_%s.png" % [folder, n, f]), "%s has pet_%d_%s" % [folder, n, f])
		var eye: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder + "/look.json"))
		check(eye is Dictionary and ["iris", "pw", "ph", "moth"].all(func(k): return eye.has(k)), "%s says what its eye looks like" % folder)
		var p := Pet.new()
		p.folder = folder
		root.add_child(p)
		for w: MeshInstance3D in [p.body] + p._wings:
			for i in w.mesh.get_surface_count():
				var a: Array = w.mesh.surface_get_arrays(i)
				check(a[Mesh.ARRAY_CUSTOM0].size() == a[Mesh.ARRAY_VERTEX].size() * 3, "%s %d remembers its rest" % [folder, i])
		p.free()


## How far out from the shoulder a wing reaches at this much open.
func _span(w: MeshInstance3D, open: float, p: Node) -> float:
	p.set_wing(open)
	var m := w.mesh as ArrayMesh
	var base: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var full: PackedVector3Array = m.surface_get_blend_shape_arrays(0)[1][Mesh.ARRAY_VERTEX]
	var far := 0.0
	for i in base.size():
		var v := base[i].lerp(full[i], w.get_blend_shape_value(1))
		far = maxf(far, Vector2(v.x, v.y).length())
	return far


## Duff, Dec 23 2026: another pass on the studio's blending guide. A front leg is not a post: the forearm is twice as
## deep at the elbow as just above the wrist. And one animal owns the coat's colours: no patches of the snake's green.
func test_pet_legs_have_joints() -> void:
	for f in FACES:
		var p := Pet.new()
		p.folder = f[1]
		root.add_child(p)
		for side in ["L", "R"]:
			var elbow: float = _leg_depth(p, "F" + side, 0.88)
			var wrist: float = _leg_depth(p, "F" + side, 0.22)
			check(wrist > 0.0 and elbow > wrist * 2.0, "%s front leg %s: %.3f m deep at the elbow, %.3f above the wrist" % [f[0], side, elbow, wrist])
		p.free()


## Front to back size of a leg at a height between the wrist (0) and the elbow (1), cut through the mesh's edges,
## so it doesn't depend on where the points happen to fall.
func _leg_depth(p: Node, leg: String, k: float) -> float:
	var ix: int = p._ix[leg + "1"]
	var y := lerpf((p._rest[leg + "2"] as Vector3).y, (p._rest[leg + "1"] as Vector3).y, k)
	var lo := 9.0
	var hi := -9.0
	var a: Array = p.body.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var tri: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var on := func(i: int) -> bool:
		for j in 4:
			if bones[i * 4 + j] == ix and w[i * 4 + j] > 0.15:
				return true
		return false
	for i in tri.size():
		var m := tri[i]
		var n := tri[i + 1 if i % 3 < 2 else i - 2]
		if (v[m].y - y) * (v[n].y - y) < 0.0 and on.call(m) and on.call(n):
			var z := lerpf(v[m].z, v[n].z, (y - v[m].y) / (v[n].y - v[m].y))
			lo = minf(lo, z)
			hi = maxf(hi, z)
	return maxf(0.0, hi - lo)


## Duff, Dec 24 2026: "1, all over". The fox leads, so its colours go all over the pet: no green tail. The scales still have to
## show, by their own dark and pale marks.
func test_pet_wears_the_leaders_colors() -> void:
	for f in FACES:
		var p := Pet.new()
		p.folder = f[1]
		root.add_child(p)
		var img := (load(str(f[1]) + "/pet_0_color.png") as Texture2D).get_image()
		img.decompress()
		var a: Array = p.body.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var hips: Vector3 = p._rest["hips"]
		var rust := 0
		var green := 0
		var light: Array[float] = []
		for i in v.size():
			var c := img.get_pixelv(Vector2i(uv[i] * Vector2(img.get_size() - Vector2i.ONE)))
			green += int(c.g > c.r * 1.03 and c.g > c.b * 1.15)
			if v[i].z > hips.z + 0.30:                      # the tail
				rust += int(c.r > c.g * 1.25 and c.g > c.b)
				light.append(c.ok_hsl_l)
		light.sort()
		var tail := light.size()
		check(tail > 200 and green < v.size() / 200, "%s has %d green points of %d" % [f[0], green, v.size()])
		check(rust > tail * 0.6, "%s tail is fox coloured: %d of %d points" % [f[0], rust, tail])
		check(light[int(tail * 0.9)] - light[int(tail * 0.1)] > 0.2, "%s tail keeps its dark and pale marks" % f[0])
		p.free()


## It gets where it is sent, and a planted foot stays where it was put.
func test_pet_walks_without_sliding() -> void:
	for f in FACES:
		_walks_without_sliding(f[1])


func _walks_without_sliding(folder: String) -> void:
	var p := Pet.new()
	p.folder = folder
	root.add_child(p)
	p.go_to(Vector3(0, 0, -3))
	var sk: Skeleton3D = p.skeleton
	var foot := sk.find_bone("FL3")
	var put: Variant = null
	var slip := 0.0
	var planted := 0
	for i in 400:
		p._process(0.02)
		var u := fposmod(p._phase + Pet.LEGS["FL"], 1.0)
		if p._pace > 0.99 and u > 0.04 and u < Pet.DUTY - 0.04:
			var at: Vector3 = p.global_transform * sk.get_bone_global_pose(foot).origin
			if put != null:
				slip = maxf(slip, absf(at.z - (put as Vector3).z))
				planted += 1
			else:
				put = at
		else:
			put = null
	check(planted > 20, "the foot was planted for a while (%d frames)" % planted)
	check(slip < 0.02, "a planted foot slid %.3f m" % slip)
	check(not p.walking() and p.global_position.distance_to(Vector3(0, 0, -3)) < 0.2, "arrived, at %s" % p.global_position)
	p.free()


## The project opens sideways on the studio's engine. A later copy from the starter must not undo this silently.
func test_opens_widescreen_on_4_8() -> void:
	var g := func(k: String): return ProjectSettings.get_setting(k)
	check(int(g.call("display/window/size/viewport_width")) == 1280 and int(g.call("display/window/size/viewport_height")) == 720, "base canvas 1280x720")
	check(int(g.call("display/window/handheld/orientation")) == DisplayServer.SCREEN_SENSOR_LANDSCAPE,
		"sensor landscape: sideways with auto-rotate off, both ways round")
	check(g.call("display/window/stretch/aspect") == "expand", "expand aspect")
	check(is_equal_approx(float(g.call("display/window/stretch/scale")), 1.3333), "the UI canvas's short side stays 540 (touch rule)")
	check("4.8" in PackedStringArray(g.call("application/config/features")), "project is on 4.8")
	var v := Engine.get_version_info()
	check(int(v.major) == 4 and int(v.minor) == 8, "running on 4.8, not %s" % v.string)


## Every screen in tests/wide_screens.gd fits a wide phone: each button is thumb-sized, on screen or whole after
## scrolling to it, and no two overlap. 16:9 is the tightest; 1170x540 is Duff's phone (19.5:9) and iPhone 11.
func test_wide_screens_fit() -> void:
	const Screens = preload("res://tests/wide_screens.gd")
	var s: Node = root.get_node("Settings")
	var save: Node = root.get_node("Save")
	save.path = "user://test_wide.json"
	var screens := Screens.all()
	MyPet.Maker.again = true                 # the screens are what's measured here, not the growing
	for m: Array in [[Vector2i(960, 540), 1, false], [Vector2i(960, 540), 3, true], [Vector2i(1170, 540), 1, true]]:
		s.values["text_size"] = m[1]
		s.values["left_handed"] = m[2]
		for name: String in screens:
			save.clear()
			_no_pet()
			preload("res://scripts/brawl.gd").forget_fight()
			var v := SubViewport.new()
			v.size = m[0]
			root.add_child(v)
			ConceptTest.Concept.force = name.begins_with("concept")
			screens[name].call(v)
			for i in 5:
				await process_frame
			await _check_fits(v, "%s at %dx%d, text %d%s" % [name, m[0].x, m[0].y, m[1], ", left-handed" if m[2] else ""])
			v.free()
	ConceptTest.Concept.force = false
	ConceptTest.Concept.ending = false
	MyPet.Maker.again = false
	save.clear()
	save.path = "user://run.json"
	_no_pet()
	preload("res://scripts/brawl.gd").forget_fight()
	s.reset_for_tests()
	root.get_node("Subs").clear()


func _check_fits(v: SubViewport, where: String) -> void:
	var screen := Rect2(Vector2.ZERO, v.size)
	var sheets := v.find_children("*", "Control", true, false).filter(func(c): return c.is_in_group("sheet"))
	var covers := v.find_children("*", "Control", true, false).filter(func(c): return c.is_in_group("cover"))
	var top: Node = sheets[-1] if sheets.size() > 0 else (covers[-1] if covers.size() > 0 else v)   # it covers what's under it
	var seen: Array = []
	for b: Button in top.find_children("*", "Button", true, false):
		if not b.is_visible_in_tree():
			continue
		check(b.size.y >= UI.MIN_TOUCH, "%s: %s is thumb-sized (%d tall)" % [where, b.text, b.size.y])
		# Reachable: scroll every list that holds it, inside out, then it's whole and on screen.
		var lists: Array = []
		var p := b.get_parent()
		while p != null and p != v:
			if p is ScrollContainer:
				lists.append(p)
			p = p.get_parent()
		for l: ScrollContainer in lists:
			l.ensure_control_visible(b)
			await process_frame                # a list inside a list: the inner one settles first
		var r := b.get_global_rect()
		check(screen.encloses(r), "%s: %s can be brought on screen %s" % [where, b.text, r])
		for l: ScrollContainer in lists:
			check(screen.encloses(l.get_global_rect()), "%s: the list holding %s is on screen %s" % [where, b.text, l.get_global_rect()])
			check(l.get_global_rect().grow(2).encloses(r), "%s: %s isn't cut off by its list %s, the list is %s, scrolled %d of %d" % [where, b.text, r, l.get_global_rect(), l.scroll_vertical, l.get_v_scroll_bar().max_value - l.get_v_scroll_bar().page])      # a list moves by whole units, and one is 1.8 pixels on an upright phone
		# Overlaps, measured where scrolling can't fool it: against the innermost list's own content.
		var home: Vector2 = (lists[0] as Control).get_child(0).global_position if lists.size() > 0 else Vector2.ZERO
		var at := Rect2(r.position - home, r.size)
		for o: Array in seen:
			if o[2] == (lists[0] if lists.size() > 0 else null):
				check(not at.grow(-1).intersects(o[1]), "%s: %s and %s don't overlap" % [where, b.text, o[0]])
		seen.append([b.text, at, lists[0] if lists.size() > 0 else null])
		if b.autowrap_mode != TextServer.AUTOWRAP_OFF:           # a word is never cut in two
			var box := b.get_theme_stylebox("normal")
			for w: String in b.text.replace("\n", " ").split(" ", false):
				var wide := b.get_theme_font("font").get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
				check(wide <= b.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT) + 0.5, "%s: %s is a whole word on its button (%d of %d)" % [where, w, wide, b.size.x])
	check(seen.size() > 0, where + " has buttons")
	for l: Label in top.find_children("*", "Label", true, false):    # words that can't be scrolled to are on screen, all of them
		var p := l.get_parent()
		while p != null and p != v and not p is ScrollContainer:
			p = p.get_parent()
		if l.is_visible_in_tree() and l.text != "" and not p is ScrollContainer and l.modulate.a > 0.0:
			check(screen.grow(1).encloses(l.get_global_rect()), "%s: the words '%s' are on screen %s" % [where, l.text.left(30), l.get_global_rect()])


## The speed test's numbers: average over the whole run, and the slowest twentieth on its own.
func test_speed_test_numbers() -> void:
	const Speed = preload("res://scripts/speed_test.gd")
	var t := PackedFloat32Array()
	for i in 95:
		t.append(0.01)
	for i in 5:
		t.append(0.05)
	var r := Speed.summary(t)
	check(r == [83, 20], "95 quick frames and 5 slow ones read as 83 FPS, slowest 20, got %s" % [r])
	check(Speed.summary(PackedFloat32Array()) == [0, 0], "no frames, no crash")


## Three amounts of detail really are three, on both animals, and the 60 cap is off while measuring.
func test_speed_test_levels() -> void:
	const Speed = preload("res://scripts/speed_test.gd")
	var s := Speed.new()
	root.add_child(s)
	var seen := []
	for i in 3:
		s.pick(i)
		check(s.pets[0].detail == s.pets[1].detail, "same detail on both")
		seen.append(s.pets[0].detail)
	check(seen == [0, 1, 2], "LOW, MEDIUM, FULL, got %s" % [seen])
	check(s.measure_fps, "asks for the uncapped frame rate")
	var before: Vector3 = s.pets[0].position
	for i in 30:
		s.pets[0]._process(0.03)
	check(s.pets[0].position == before and s.pets[0]._pace > 0.9, "walks on the spot")
	s._done()
	var card := s.find_children("*", "Control", true, false).filter(func(c): return c.is_in_group("sheet"))
	check(card.size() == 1 and (card[0].get_parent() as CanvasLayer).layer > 1, "the results card is drawn over the buttons")
	s.free()


# ---------------------------------------------------------------- the boar fight (scope doc, sections 2, 4 and 6)

const Brawl = preload("res://scripts/brawl_sim.gd")
const BrawlRules = preload("res://scripts/brawl_rules.gd")
const BrawlBot = preload("res://scripts/brawl_bot.gd")
const FightPad = preload("res://scripts/fight_pad.gd")
const TICK := 1.0 / 60.0


func _brawl() -> Node:
	var s := Brawl.new()
	root.add_child(s)
	s.rng.seed = 7
	s.reset()
	return s


## The boar standing still at the middle, looking at -z, and the pet `d` away at this angle from its nose.
func _pose_fight(s: Node, d: float, angle: float) -> void:
	s.reset()
	s._pause = 99.0
	s.boar.at = Vector3.ZERO
	s.boar.face = 0.0
	s.t.boar_turn = 0.0
	s.t.boar_speed = 0.0
	s.pet.at = Vector3(-sin(angle), 0, -cos(angle)) * d
	s.pet.face = angle + PI
	for i in 12:
		s.step(TICK)


func _first_hit(s: Node, secs: float = 1.6) -> Dictionary:
	for i in int(secs / TICK):
		s.step(TICK)
		for e: Dictionary in s.events:
			if e.kind == "hit":
				s.events.clear()
				return e
		s.events.clear()
	return {}


## "Break a part and its move stops, on either side."
func test_brawl_broken_part_stops_its_move() -> void:
	var s := _brawl()
	for side: Array in [[s.pet, BrawlRules.PET, "bite"], [s.boar, BrawlRules.BOAR, "shove"]]:
		for m: String in side[1]:
			s.reset()
			var f: BrawlRules.Fighter = side[0].f
			var part: String = side[1][m]
			check(f.ready(m), "%s can %s at the start" % [f.who, m])
			if part == "":
				check(m == side[2], "only the bite and the shove need no part, not %s" % m)
				continue
			check(f.take(1.0, part, 999.0) == part, "%s breaks once" % part)
			check(f.take(1.0, part, 999.0) == "", "%s can't break twice" % part)
			check(not f.ready(m) and not f.has_move(m), "%s has no %s with broken %s" % [f.who, m, part])
			for other: String in side[1]:
				check(other == m or f.has_move(other), "%s keeps %s" % [f.who, other])
			check(BrawlRules.said(f, part).contains(BrawlRules.MOVE_WORDS[m]), "the words name the move that stopped")
	# and in the fight itself: the tap does nothing, and says so
	s.reset()
	s.pet.f.take(0.0, "neck", 999.0)
	s.press("strike")
	for i in 20:
		s.step(TICK)
	check(s.pet.move != "strike" and s.events.any(func(e): return e.kind == "cant"), "a broken STRIKE doesn't start")
	s.free()


func test_brawl_boar_never_tries_a_broken_move() -> void:
	var s := _brawl()
	var seen := {}
	for d: float in [1.8, 2.3, 3.0, 4.0, 6.0]:
		for i in 40:
			seen[BrawlRules.boar_choice(s.boar.f, d, 1.0, i / 40.0)] = true
	for m: String in BrawlRules.BOAR:
		check(seen.has(m), "unhurt, it uses " + m)
	for m: String in ["hook", "charge", "fling"]:
		s.reset()
		s.boar.f.take(0.0, BrawlRules.BOAR[m], 999.0)
		for d: float in [1.8, 2.3, 3.0, 4.0, 6.0]:
			for i in 40:
				check(BrawlRules.boar_choice(s.boar.f, d, 1.0, i / 40.0) != m, "no %s once its part is broken" % m)
	s.free()


## Each move lands, on the part it's meant for, and the blow is where that part really is.
func test_brawl_moves_land_where_they_look() -> void:
	var s := _brawl()
	for want: Array in [["pounce", "legs"], ["strike", "tusks"], ["dive", "snout"], ["bite", "snout"]]:
		for angle: float in [0.0, 0.5]:
			_pose_fight(s, 2.3, angle)
			s.press(want[0])
			var e := _first_hit(s)
			check(e.get("part", "miss") == want[1], "%s from %.1f hits the %s, got %s" % [want[0], angle, want[1], e.get("part", "a miss")])
			if not e.is_empty():
				var near := INF
				for b: Array in s.boar.b.parts()[want[1]]:
					near = minf(near, s.boar.b.ball(b).distance_to(e.at))
				check(near < 0.30, "%s: the blow shows %.2f m from the %s" % [want[0], near, want[1]])
	for m: String in ["pounce", "strike", "dive", "bite"]:
		_pose_fight(s, 2.2, PI)
		s.press(m)
		check(_first_hit(s).get("part", "miss") == "", "%s from behind only reaches its body" % m)
	_pose_fight(s, 6.0, 0.0)
	s.press("bite")
	check(_first_hit(s).is_empty(), "a bite from six metres hits nothing")
	s.free()


## A shark has no paws and an owl's beak is high up, but every hand-shaped animal's blows land where a fox's would.
func test_every_shaped_pet_can_hit() -> void:
	const Recipe = MyPet.Recipe
	var had: String = MyPet.path
	MyPet.path = "user://test_can_hit.json"
	for k: String in Recipe.SHAPED:
		var r := Recipe.fresh([k, "fox" if k != "fox" else "owl"], k, k)
		Recipe.store(r, MyPet.path)
		MyPet.adopt(MyPet.recipe(), MyPet.MadePet.data(MyPet.Maker.build(r, 3.2)))
		var s := _brawl()
		check(s.pet.b.made != null, "the %s is the one fighting" % k)
		for want: Array in [["pounce", "legs"], ["strike", "tusks"], ["dive", "snout"], ["bite", ""]]:
			for angle: float in [0.0, 0.5, -0.9]:
				_pose_fight(s, 2.0, angle)
				s.press(want[0])
				var got: String = _first_hit(s).get("part", "miss")
				check(got == want[1] or want[1] == "" and got != "miss", "a %s's %s from %.1f: %s" % [k, want[0], angle, got])
		for far: Array in [["bite", 4.4], ["strike", 4.9], ["pounce", 6.2], ["dive", 7.4]]:       # and no further than the pets before them (4.0, 4.45, 5.7 and 6.9 m)
			_pose_fight(s, far[1], 0.0)
			s.press(far[0])
			check(_first_hit(s).is_empty(), "a %s's %s falls short from %.1f m" % [k, far[0], far[1]])
		s.free()
		MyPet.let_go()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MyPet.path))
	MyPet.path = had


## The boar always shows it first, long enough to do something about it, and a dodge really gets you out.
func test_brawl_boar_warns_and_dodge_works() -> void:
	var s := _brawl()
	for m: String in BrawlRules.BOAR:
		check(s.t.n("boar", m, "tell") >= 0.35, "%s shows for %.2f s" % [m, s.t.n("boar", m, "tell")])
		for dodge: bool in [false, true]:
			s.reset()
			s._pause = 99.0
			s.boar.at = Vector3(0, 0, -1.2)
			s.pet.at = Vector3(0, 0, 1.2)
			for i in 12:
				s.step(TICK)
			s.begin(s.boar, m)
			var warned := false
			var hit := false
			var stood: Vector3 = s.pet.at
			for i in 200:
				if dodge and s.boar.phase == "tell" and s.boar.left < 0.10:
					s.stick = Vector2(1, 0)
					s.press("dodge")
				s.step(TICK)
				for e: Dictionary in s.events:
					warned = warned or (e.kind == "tell" and e.who == "boar")
					if e.kind == "hit" and e.who == "boar" and not hit:
						hit = true
						check(m == "shove" or s.pet.at.distance_to(stood) < 0.25, "%s hurts when it touches you, not after pushing you %.2f m" % [m, s.pet.at.distance_to(stood)])
				s.events.clear()
			s.stick = Vector2.ZERO
			check(warned, m + " is announced")
			check(hit == not dodge, "%s %s when you %s" % [m, "hit" if hit else "missed", "dodge" if dodge else "stand there"])
	s.free()


## A charge runs you down, it never runs through you: whichever way you move, whichever side it takes you from, and with
## the edge of the ring at your back. Only its lowered head may be under yours.
func test_brawl_bodies_never_share_a_spot() -> void:
	var s := _brawl()
	for at: Vector3 in [Vector3.ZERO, Vector3(0, 0, 1) * (s.t.ground - 1.0), Vector3(1, 0, 1).normalized() * (s.t.ground - 0.6)]:
		for side: float in [0.0, 0.8, PI * 0.5, PI]:                                   # which way you face while it comes
			for push: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]:
				s.reset()
				s._pause = 99.0
				s.t.pet_turn = 0.0
				s.pet.at = at
				s.pet.face = side
				s.boar.at = at - Vector3(0, 0, 3.0)
				s.boar.face = PI
				s.stick = push
				s.begin(s.boar, "charge")
				var worst := 0.0
				var out := 0.0
				for i in 180:
					s.pet.f.hp = 100.0
					s.step(TICK)
					s.events.clear()
					out = maxf(out, maxf(s.pet.at.length(), s.boar.at.length()) - s.t.ground)
					if s.pet.air > 0.12 or s.freeze > 0.0:
						continue
					for bi in s.ROOM["boar"].size():
						for pi in s.ROOM["pet"].size():
							var b: Vector3 = s.boar.at + s.boar.fwd() * s.ROOM["boar"][bi][0] * s.t.boar_size
							var p: Vector3 = s.pet.at + s.pet.fwd() * s.ROOM["pet"][pi][0]
							var deep: float = s.ROOM["boar"][bi][1] * s.t.boar_size + s.ROOM["pet"][pi][1] - b.distance_to(p)
							worst = maxf(worst, deep - (s.t.charge_under if bi == 0 and pi == 0 else 0.0))
				check(worst < 0.03, "charged at %s facing %.1f moving %s: %.2f m into each other" % [at.snapped(Vector3.ONE * 0.1), side, push, worst])
				check(out < 0.001, "and nobody leaves the ring (%.3f m)" % out)
	s.stick = Vector2.ZERO
	s.free()


## An empty bar means down. The last sliver of health has to show, and none at all has to be none at all.
func test_brawl_bar_shows_the_last_of_it() -> void:
	var Brawl := load("res://scripts/brawl.gd")
	check(Brawl.bar_width(0.2 / 270.0, 420.0) >= 4.0, "0.2 of 270 shows, %.2f px" % Brawl.bar_width(0.2 / 270.0, 420.0))
	check(Brawl.bar_width(0.0, 420.0) == 0.0 and Brawl.bar_width(-1.0, 420.0) == 0.0, "none is none")
	check(Brawl.bar_width(0.5, 420.0) == 210.0 and Brawl.bar_width(1.0, 420.0) == 420.0 and Brawl.bar_width(3.0, 420.0) == 420.0, "half is half, all is all")


## An animal with wings uses them where you can see it: out in the dive, folded on the ground.
func test_brawl_wings_open_in_the_dive() -> void:
	var s := _brawl()
	s._pause = 99.0
	s.boar.at = Vector3(0, 0, -1.6)
	s.pet.at = Vector3(0, 0, 1.6)
	s.step(TICK)
	check(not s.pet.b._wings.is_empty() and s.pet.b.wing_open == 0.0, "folded while it stands")
	s.press("dive")
	var most := 0.0
	for i in 90:
		s.step(TICK)
		most = maxf(most, s.pet.b.wing_open)
	check(most > 0.95, "wide open in the dive, %.2f" % most)
	for i in 90:
		s.step(TICK)
	check(s.pet.b.wing_open == 0.0, "and folded again")
	s.free()


## Duff, Dec 24 2026: "more dramatic and realistic attacks". The body that's hit gives way, by more for a heavier blow, and then
## it's standing as it was. It used to flash white and not move.
func test_brawl_bodies_give_when_hit() -> void:
	var s := _brawl()
	var most := {}
	for m: String in ["bite", "strike", "pounce", "dive"]:
		s.reset()
		s._pause = 99.0
		_pose_fight(s, {"bite": 1.9, "strike": 2.4}.get(m, 3.0), 0.0)
		for i in 10:
			s.step(TICK)
		s.press(m)
		most[m] = 0.0
		var hit := false
		for i in 200:
			s.step(TICK)
			for e: Dictionary in s.events:
				hit = hit or e.kind == "hit"
			s.events.clear()
			for k: String in s.boar.b._jolt:
				most[m] = maxf(most[m], (s.boar.b._jolt[k] as Vector3).length())
		check(hit and most[m] > 0.15, "%s moves the boar's body, %.2f" % [m, most[m]])
		for k: String in s.boar.b._jolt:
			check((s.boar.b._jolt[k] as Vector3).length() < 0.03, "and after %s it stands as it did: %s %s" % [m, k, s.boar.b._jolt[k]])
	check(most["strike"] > most["bite"], "a strike shows more than a bite, %.2f and %.2f" % [most["strike"], most["bite"]])
	s.free()


## HOOK throws your pet and CHARGE bowls it over: off its feet, once round, out of reach of a second blow, and up again.
func test_brawl_knocked_off_its_feet() -> void:
	var s := _brawl()
	for m: String in ["hook", "charge"]:
		s.reset()
		s._pause = 99.0
		s.boar.at = Vector3(0, 0, -1.2)
		s.pet.at = Vector3(0, 0, 1.2)
		for i in 12:
			s.step(TICK)
		s.begin(s.boar, m)
		var hits := 0
		var high := 0.0
		var turned := 0.0
		var landed := false
		var stood := Vector3.ZERO
		for i in 330:
			s._pause = 99.0                        # one blow, and nothing after it
			s.step(TICK)
			for e: Dictionary in s.events:
				if e.kind == "hit" and e.who == "boar":
					hits += 1
					stood = s.pet.at
				landed = landed or e.kind == "land" and e.who == "pet"
			s.events.clear()
			high = maxf(high, s.pet.air)
			turned = maxf(turned, absf(s.pet.b.spin.z))
		check(hits == 1 and landed, "%s hits once and your pet lands, %d hits" % [m, hits])
		check(high > (0.8 if m == "hook" else 0.15) and turned > 6.0, "%s takes it off its feet: %.2f m up, turned %.1f" % [m, high, turned])
		check(s.pet.idle() and s.pet.b.spin == Vector3.ZERO and s.pet.air == 0.0, "%s: and it's back on its feet" % m)
		check(s.pet.at.distance_to(stood) > 1.2, "%s sends it %.1f m" % [m, s.pet.at.distance_to(stood)])
	s.free()


## A thrown pet can't be hit again until it's up, even by a boar standing right over it, whichever way it was thrown. Once it's up it can.
func test_brawl_no_second_blow_on_the_ground() -> void:
	var s := _brawl()
	for first: String in ["hook", "charge"]:
		for second: String in ["shove", "hook", "charge"]:
			for side: float in [1.0, -1.0]:
				var got := _blows_while_down(s, first, second, side, true)
				check(got[1] > 0.3 and got[0] == 1, "%s, then %s while it's down, from side %d: %d blows landed in %.1f s" % [first, second, side, got[0], got[1]])
				got = _blows_while_down(s, first, second, side, false)          # the very same blows with nothing keeping it safe
				check(got[0] > 1, "that %s did reach it: %d blows land when it isn't safe on the ground" % [second, got[0]])
	# On its feet again, it can be hit like before.
	_pose_fight(s, 2.4, 0.0)
	s.begin(s.boar, "hook")
	for i in 400:
		s._pause = 99.0
		s.step(TICK)
		if s.pet.idle() and s.boar.idle() and s.pet.f.hp < s.pet.f.max_hp:
			break
	s.events.clear()
	var hp: float = s.pet.f.hp
	s.boar.at = s.pet.at + Vector3(0, 0, 1.9)
	s.boar.face = 0.0
	s.boar.f.wait = {}
	s.begin(s.boar, "hook")
	for i in 90:
		s._pause = 99.0
		s.step(TICK)
	check(s.pet.f.hp < hp, "up again, it can be hit again: %.0f, then %.0f" % [hp, s.pet.f.hp])
	s.free()


func _forest() -> Node:
	var s: Node = load("res://scripts/forest_sim.gd").new()
	root.add_child(s)
	s.rng.seed = 4
	return s


## Put them somewhere with the boar minding its own business.
func _pose_forest(s: Node, pet_at: Vector3, boar_at: Vector3, boar_face: float) -> void:
	s.reset()
	s.pet.at = pet_at
	s.pet.face = atan2(-(boar_at - pet_at).x, -(boar_at - pet_at).z)
	s.boar.at = boar_at
	s.boar.face = boar_face
	s._eat = 99.0
	s.stick = Vector2.ZERO
	s.events.clear()


## Every place in the Forest can be walked to: nothing stands in the water, the grass, at home or in the boar's bed.
func test_forest_map_is_open() -> void:
	const Map = preload("res://scripts/forest_map.gd")
	check(Map.trees().size() > 40, "%d trees" % Map.trees().size())
	for t: Array in Map.trees():
		check(not Map.wet(t[0]) and not Map.in_grass(t[0]) and not Map.at_home(t[0]) and t[0].distance_to(Map.DEN) > 3.0, "a tree at %s is out of the way" % t[0])
	for g: Array in Map.GRASS:
		check(g[0].length() + g[1] < Map.EDGE and Map.in_grass(g[0]) and not Map.wet(g[0]), "the grass at %s can be reached" % g[0])
	var near := Map.GRASS.any(func(g): return g[0].distance_to(Map.DEN) < Map.RANGE + g[1])
	check(near, "there is grass to hide in where the boar walks")
	for t: Array in Map.trees():
		check(Map.push_out(t[0] + Vector3(0.01, 0, 0), 0.4).distance_to(t[0]) >= t[1] + 0.39, "you can't stand in a trunk")


## In the open, in front of it, it sees you. Behind it, creeping, or in the grass, it doesn't.
func test_forest_boar_notices_or_not() -> void:
	var s := _forest()
	for c: Array in [["in the open ahead of it", Vector3(1, 0, -5.5), PI, Vector2.ZERO, true], ["creeping up behind it", Vector3(1, 0, -5.5), 0.0, Vector2(0, -0.4), false],
			["running up behind it", Vector3(1, 0, -8.0), 0.0, Vector2(0, -1), true], ["still, in the tall grass ahead of it", Vector3(4.6, 0, -5.4), 0.0, Vector2.ZERO, false]]:
		_pose_forest(s, c[1], Vector3(1, 0, -11.5) if c[0] != "still, in the tall grass ahead of it" else Vector3(4.6, 0, -1.2 - 9.0), c[2])
		if c[0] == "still, in the tall grass ahead of it":
			s.boar.face = PI
		var seen := false
		for i in 150:
			s.stick = c[3]
			s.step(TICK)
			seen = seen or s.fighting()
			if c[0].begins_with("creeping") and s.pet.at.distance_to(s.boar.at) < 2.2:
				break
		check(seen == c[4], "%s: %s" % [c[0], "it notices" if seen else "it has no idea"])
	s.free()


## A first blow it never saw coming hurts more and leaves it reeling. Then it's a fight like any other.
func test_forest_ambush() -> void:
	var s := _forest()
	_pose_forest(s, Vector3(1, 0, -8.6), Vector3(1, 0, -11.0), 0.0)
	s.press("pounce")
	var said := []
	for i in 90:
		s.step(TICK)
		said.append_array(s.events.map(func(e): return e.kind))
		s.events.clear()
		if "hit" in said:
			break
	check("ambush" in said and s.fighting(), "it's an ambush, and now it knows: %s" % [said])
	check(s.boar.f.max_hp - s.boar.f.hp >= s.t.ambush_dmg + s.t.pet_pounce_dmg - 0.01 and s.boar.move == "stun", "it hurt: %.0f, and it reels" % (s.boar.f.max_hp - s.boar.f.hp))
	s.free()


## Get far enough away, or hide, for long enough, and it gives up. A charge that ends in a tree leaves it open.
func test_forest_boar_loses_you_and_trees_stop_it() -> void:
	var s := _forest()
	_pose_forest(s, Vector3(1, 0, 16), Vector3(1, 0, -11), 0.0)
	s.wake(false)
	for i in int((s.t.lose_secs + 1.0) / TICK):
		s.pet.at = Vector3(1, 0, 16)
		s.boar.at = Vector3(1, 0, -11)
		s.step(TICK)
	check(not s.fighting(), "too far for too long: it goes back to its breakfast")
	const Map = preload("res://scripts/forest_map.gd")
	var hit := false
	for t: Array in Map.trees().slice(0, 12):
		_pose_forest(s, t[0] + Vector3(0, 0, 2.6), t[0] + Vector3(0, 0, -3.2), PI)
		s.wake(false)
		s.begin(s.boar, "charge")
		s.boar.b.side = 1.0
		for i in 200:
			s.pet.at = t[0] + Vector3(0, 0, 2.6)
			s.step(TICK)
			if s.events.any(func(e): return e.kind == "crash"):
				hit = true
				check(s.boar.move == "stun", "it ran into a tree and it shows")
				break
			s.events.clear()
		if hit:
			break
	check(hit, "a charge can end in a tree")
	s.free()


## The stream holds a heavy animal back more than a light one.
func test_forest_water_is_heavy() -> void:
	var s := _forest()
	const Map = preload("res://scripts/forest_map.gd")
	_pose_forest(s, Vector3(1, 0, 14), Vector3(-6, 0, -12), 0.0)
	var dry: float = _run_for(s, Vector3(1, 0, 12))
	var wet: float = _run_for(s, Vector3(1, 0, Map.stream(1.0) + 1.3))
	check(wet < dry * 0.9 and wet > dry * 0.6, "your pet: %.2f m on grass, %.2f m in the water" % [dry, wet])
	check(s.t.wet_heavy < s.t.wet_light * 0.7, "the boar loses more")
	s.free()


func _run_for(s: Node, from: Vector3) -> float:
	s.pet.at = from
	s.pet.vel = Vector3(0, 0, -s.t.pet_speed * s.t.roam_run)
	s.stick = Vector2(0, -1)
	for i in 12:
		s.step(TICK)
	return from.distance_to(s.pet.at)


## Night comes, it goes to bed, morning comes. Sleeping at home makes your pet whole and a beaten boar's ground gets a new one.
func test_forest_days() -> void:
	var s := _forest()
	s.pet.at = s.Map.HOME
	s.hour = 20.4
	for i in int(20.0 / TICK):
		s.step(TICK)
	check(s.night() and s.boar_mood == "doze" and s.boar.at.distance_to(s.Map.DEN) < 1.6, "after dark it sleeps in its bed: %s, %.1f m away" % [s.boar_mood, s.boar.at.distance_to(s.Map.DEN)])
	s.pet.f.take(30.0, "legs", 99.0)
	s.pet.b.show_break("legs")
	check(s.can_sleep(), "you can sleep at home")
	s.sleep()
	check(s.day == 2 and s.hour == s.MORNING and s.pet.f.hp == s.pet.f.max_hp and s.pet.f.broken_parts().is_empty() and s.pet.b.raw == Vector3.ZERO, "day %d, %.0f in the morning, whole again" % [s.day, s.hour])
	s.boar.f.hp = 1.0
	_pose_near(s)
	s.press("bite")
	for i in 90:
		s.step(TICK)
	check(s.over == "won" and s.beaten == 1 and s.boar_mood == "gone", "beaten: %s, %s" % [s.over, s.boar_mood])
	s.walk_on()
	s.stick = Vector2(0, 1)
	var from: Vector3 = s.pet.at
	for i in 60:
		s.step(TICK)
	check(s.over == "" and s.pet.at.distance_to(from) > 1.5 and s.boar.f.hp <= 0.0, "you walk on and it stays down")
	s.hour = 5.4
	for i in int(6.0 / TICK):
		s.step(TICK)
	check(s.boar_mood == "graze" and s.boar.f.hp == s.boar.f.max_hp, "at dawn another one moves in")
	s.free()


func _pose_near(s: Node) -> void:
	s.boar.at = Vector3(1, 0, -10)
	s.boar.face = 0.0
	s.pet.at = Vector3(1, 0, -7.9)
	s.pet.face = 0.0
	s._eat = 99.0


## Closing the app keeps the day, where you are and what you've done. A beaten boar stays beaten.
func test_forest_save_comes_back() -> void:
	var s := _forest()
	s.pet.at = Vector3(6, 0, 12)
	s.day = 3
	s.hour = 15.5
	s.beaten = 2
	s.pet.f.take(21.0, "neck", 5.0)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var b := _forest()
	check(b.from_dict(kept) and b.day == 3 and is_equal_approx(b.hour, 15.5) and b.beaten == 2, "day, hour and boars come back")
	check(b.pet.at.distance_to(Vector3(6, 0, 12)) < 0.1 and is_equal_approx(b.pet.f.hp, s.pet.f.hp) and not b.fighting(), "you're where you were, as hurt as you were")
	s.boar.f.hp = 1.0
	_pose_near(s)
	s.press("bite")
	for i in 90:
		s.step(TICK)
	s.walk_on()
	kept = JSON.parse_string(JSON.stringify(s.to_dict()))
	check(b.from_dict(kept) and b.boar_mood == "gone" and b.over == "", "a beaten boar is still down after closing the app")
	for bad: Variant in [{}, {"pet": 3}, {"forest": {"day": "x"}}]:
		check(not b.from_dict(bad) and b.day == 1 and b.over == "", "a broken save starts a new Forest")
	s.free()
	b.free()


## The app killed the moment a fight ends: you still get the result, once. A loss is the morning after, not the fight again.
func test_forest_result_survives_a_kill() -> void:
	var F := load("res://scripts/forest.gd")
	F.forest_path = "user://test_forest_result.json"
	F.tally_path = "user://test_forest_result.cfg"
	for won: bool in [false, true]:
		for p: String in [F.forest_path, F.tally_path]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		var g: Node = load("res://scenes/forest.tscn").instantiate()
		root.add_child(g)
		g.set_process(false)
		g.sim.day = 4
		g.sim.hour = 14.0
		g.sim.pet.f.take(20.0, "neck", 5.0)
		_pose_near(g.sim)
		g.sim.wake(false)
		g.checkpoint()                                  # the last save before the end, as the clock would have it
		(g.sim.boar if won else g.sim.pet).f.hp = 0.0
		g.sim.over = "won" if won else "lost"
		g.sim.say("over", {"won": won})
		g.sim.step(TICK)
		for e: Dictionary in g.sim.events:
			g._react(e)
		g.sim.events.clear()
		check(g.sim.over == ("won" if won else "lost"), "the fight is over: %s" % g.sim.over)
		g.free()                                        # killed: no button, no goodbye
		g = load("res://scenes/forest.tscn").instantiate()
		root.add_child(g)
		g.set_process(false)
		var s: Node = g.sim
		if won:
			check(s.boar_mood == "gone" and s.beaten == 1 and s.day == 4 and s.over == "", "it's down and stays down: %s, %d beaten" % [s.boar_mood, s.beaten])
		else:
			check(s.day == 5 and s.hour == s.MORNING and s.pet.f.hp == s.pet.f.max_hp and s.boar.f.hp == s.boar.f.max_hp and s.pet.at.distance_to(s.Map.HOME) < 3.0 and not s.fighting(), "you wake up at home: day %d, %.0f hp, %.1f m from it" % [s.day, s.pet.f.hp, s.pet.at.distance_to(s.Map.HOME)])
		g.free()
		check(_tallied(F.tally_path) == [1, int(won)], "it's counted once: %s" % [_tallied(F.tally_path)])
		for i in 3:
			_open_forest().free()
		check(_tallied(F.tally_path) == [1, int(won)], "and still once, however often you come back: %s" % [_tallied(F.tally_path)])
		DirAccess.remove_absolute(ProjectSettings.globalize_path(F.forest_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F.tally_path))
	F.forest_path = "user://forest.json"
	F.tally_path = "user://brawl.cfg"


func _tallied(path: String) -> Array:
	var c := ConfigFile.new()
	c.load(path)
	return [int(c.get_value("fights", "all", 0)), int(c.get_value("fights", "won", 0))]


func _open_forest() -> Node:
	var g: Node = load("res://scenes/forest.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	return g


## The fight ends now, and the screen hears of it. What it puts off till the next frame hasn't happened yet.
func _end_forest_fight(g: Node, won: bool) -> void:
	_pose_near(g.sim)
	g.sim.wake(false)
	(g.sim.boar if won else g.sim.pet).f.hp = 0.0
	g.sim.over = "won" if won else "lost"
	g.sim.say("over", {"won": won})
	g.sim.step(TICK)
	for e: Dictionary in g.sim.events:
		g._react(e)
	g.sim.events.clear()


## Something in the way that a save can't clear: a folder with a file in it.
func _block(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	FileAccess.open(path + "/x", FileAccess.WRITE).close()


func _unblock(path: String) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path + "/x"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Killed after the result is saved and before the count is: the next visit counts it, once. Fights from the boar screen stay counted.
func test_forest_count_catches_up_after_a_kill() -> void:
	var F := load("res://scripts/forest.gd")
	F.forest_path = "user://test_forest_count.json"
	F.tally_path = "user://test_forest_count.cfg"
	for won: bool in [false, true]:
		for p: String in [F.forest_path, F.tally_path]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		F._tally(true)                                   # one boar fight, won, on the other screen
		var g := _open_forest()
		_block(F.tally_path + ".tmp")                    # the result gets through, the count doesn't
		_end_forest_fight(g, won)
		check(not g.save_failed and _tallied(F.tally_path) == [1, 1], "saved, not counted yet: %s" % [_tallied(F.tally_path)])
		g.free()
		_unblock(F.tally_path + ".tmp")
		for i in 3:
			_open_forest().free()
			check(_tallied(F.tally_path) == [2, 1 + int(won)], "visit %d: counted once: %s" % [i + 1, _tallied(F.tally_path)])
		F._tally(false)
		_open_forest().free()
		check(_tallied(F.tally_path) == [3, 1 + int(won)], "a boar fight after that adds up too: %s" % [_tallied(F.tally_path)])
		DirAccess.remove_absolute(ProjectSettings.globalize_path(F.forest_path))
		g = _open_forest()                               # the Forest is gone and starts anew: its next fight counts all the same
		_end_forest_fight(g, won)
		g.free()
		check(_tallied(F.tally_path) == [4, 1 + 2 * int(won)], "a new Forest keeps counting: %s" % [_tallied(F.tally_path)])
	for p: String in [F.forest_path, F.tally_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	F.forest_path = "user://forest.json"
	F.tally_path = "user://brawl.cfg"


## A result that couldn't be saved says so on its card, isn't counted, and is tried again: a few times, not forever.
func test_forest_result_save_is_retried() -> void:
	var F := load("res://scripts/forest.gd")
	F.forest_path = "user://test_forest_retry.json"
	F.tally_path = "user://test_forest_retry.cfg"
	for won: bool in [false, true]:
		for p: String in [F.forest_path, F.tally_path]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		var g := _open_forest()
		var stuck: String = F.forest_path + ".tmp"
		_block(stuck)
		_end_forest_fight(g, won)
		g._card(won, [0, 0])
		var line: Label = g._save_line
		check(g.save_failed and _tallied(F.tally_path) == [0, 0], "not saved, so not counted: %s" % [_tallied(F.tally_path)])
		check(line != null and "isn't saved" in line.text, "the card says it isn't saved: %s" % ("nothing" if line == null else line.text))
		var tries := 0
		for i in 40:
			g._saved_ms = -99999                          # three seconds and more have gone by
			g._process(0.01)
			tries += int(g._saved_ms != -99999)
		check(tries > 2 and tries < 20, "it keeps trying, and stops: %d tries" % tries)
		check(line != null and "can't be saved" in line.text, "then the card says that: %s" % ("nothing" if line == null else line.text))
		g.free()
		g = _open_forest()
		_end_forest_fight(g, won)
		g._card(won, [0, 0])
		_unblock(stuck)                                   # there's room again
		g._saved_ms = -99999
		g._process(0.01)
		check(not g.save_failed and _tallied(F.tally_path) == [1, int(won)], "the next try saves and counts it: %s" % [_tallied(F.tally_path)])
		check(g._save_line != null and g._save_line.text == "Saved.", "and the card says so")
		g.free()
		g = _open_forest()
		check(g.sim.boar_mood == "gone" if won else g.sim.day == 2, "the result is there when you come back")
		check(_tallied(F.tally_path) == [1, int(won)], "still counted once: %s" % [_tallied(F.tally_path)])
		g.free()
	for p: String in [F.forest_path, F.tally_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	F.forest_path = "user://forest.json"
	F.tally_path = "user://brawl.cfg"


## If the newer save can't be put aside, it isn't written over: the save fails instead. An older put-aside one is never written over either.
func test_newer_save_survives_a_failed_put_aside() -> void:
	var s: Node = load("res://scripts/save_game.gd").new()
	s.path = "user://test_newer_stuck.json"
	var newer := '{"_version":99,"valuable":"future"}'
	var aside: String = s.path + ".v99"
	var put := func(text: String):
		var f := FileAccess.open(s.path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	put.call(newer)
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(aside))
	check(not s.write({"a": 2}), "it says it couldn't save")
	check(FileAccess.get_file_as_string(s.path) == newer, "and the newer save is untouched: " + FileAccess.get_file_as_string(s.path))
	check(not FileAccess.file_exists(s.path + ".tmp"), "nothing left lying about")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(aside))
	check(s.write({"a": 2}) and s.read().get("a") == 2.0 and FileAccess.get_file_as_string(aside) == newer, "once it can be put aside, the game saves")
	var other := '{"_version":99,"valuable":"another"}'
	put.call(other)
	check(s.write({"a": 3}), "a second newer save goes aside too")
	check(FileAccess.get_file_as_string(aside) == newer and FileAccess.get_file_as_string(aside + ".2") == other, "beside the first, not over it")
	for p: String in [s.path, aside, aside + ".2"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	s.free()


## A save from a newer version of the game isn't lost when an older one saves over it.
func test_newer_save_is_put_aside() -> void:
	var s: Node = load("res://scripts/save_game.gd").new()
	s.path = "user://test_newer.json"
	var f := FileAccess.open(s.path, FileAccess.WRITE)
	f.store_string('{"_version": 99, "a": 1}')
	f.close()
	check(s.write({"a": 2}) and s.read().get("a") == 2.0, "the game still saves")
	var aside: String = s.path + ".v99"
	check(FileAccess.get_file_as_string(aside) == '{"_version": 99, "a": 1}', "and the newer save is still there")
	s.write({"a": 3})
	check(FileAccess.get_file_as_string(aside) == '{"_version": 99, "a": 1}', "however often it saves")
	for p: String in [s.path, aside]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	s.free()


## Coming down on top of the boar, your pet is eased off it. It doesn't jump away and back.
func test_landing_on_the_boar_is_smooth() -> void:
	var s := _brawl()
	for d: float in [1.6, 2.0, 2.4, 2.8]:
		for move: String in ["pounce", "dive"]:
			s.reset()
			s._pause = 99.0
			s.boar.at = Vector3.ZERO
			s.boar.face = 0.0
			s.pet.at = Vector3(0, 0, -d)
			s.pet.face = PI
			for i in 12:
				s.step(TICK)
			s.press(move)
			var most := 0.0
			for i in 96:
				var from: Vector3 = s.pet.at
				s.step(TICK)
				most = maxf(most, s.pet.at.distance_to(from))
			check(most < 0.25, "%s from %.1f m: the most it moves in a sixtieth of a second is %.2f m" % [move, d, most])
	s.free()


## A new Forest after a throw starts with the same picture as the first one.
func test_forest_restart_leaves_nothing_behind() -> void:
	var F := load("res://scripts/forest.gd")
	F.forest_path = "user://test_forest_restart.json"
	var g: Node = load("res://scenes/forest.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g._begin()
	var clean := [g.cam.global_transform, g.cam.fov, g.cam.v_offset]
	g._up = 1.2
	g._shoved = Vector3(0.4, 0, 0.2)
	g._tilt = -1.0
	g._dist = 9.0
	g._punch = 1.0
	g.sim.pet.b.flash = 1.0
	g._begin()
	check(g.cam.global_transform.is_equal_approx(clean[0]) and is_equal_approx(g.cam.fov, clean[1]) and is_equal_approx(g.cam.v_offset, clean[2]), "the camera is where it was the first time: %s, was %s" % [g.cam.global_transform.origin, clean[0].origin])
	check(g.sim.pet.b.flash == 0.0, "and the pet isn't still lit by the last blow")
	var st: Node = root.get_node("Settings")
	var was: int = st.get_value("tier")
	st.set_value("tier", 2)
	st.set_value("tier", 0)
	check(g.sim.pet.b.detail == 0 and g.sim.boar.b.detail == 0, "GRAPHICS reaches both animals in the Forest too")
	st.set_value("tier", 2)
	g._begin()
	check(g.sim.pet.b.detail == 2 and g.sim.boar.b.detail == 2, "and a new Forest starts at what was picked")
	st.set_value("tier", was)
	g.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F.forest_path))
	F.forest_path = "user://forest.json"


## Throws your pet and has the boar stand over it with a second blow. [blows that landed, seconds it was down]
func _blows_while_down(s: Node, first: String, second: String, side: float, keep_safe: bool) -> Array:
	_pose_fight(s, 2.4, 0.15 * side)
	s.boar.b.side = -side                                  # begin() swings the other way each time
	s.begin(s.boar, first)
	var hits := 0
	var down_for := 0.0
	for i in 400:
		s._pause = 99.0
		if s.pet.move in ["tossed", "bowled"]:
			down_for += TICK
			_stand_over(s, first, second)
			if not keep_safe:
				s.pet.safe = 0.0
		elif down_for > 0.0:
			break
		s.step(TICK)
		hits += s.events.filter(func(e): return e.kind == "hit" and e.who == "boar").size()
		s.events.clear()
		if hits > 1:
			break
	return [hits, down_for]


## The boar keeps right over it wherever it tumbles, and tries again as soon as it can.
func _stand_over(s: Node, first: String, second: String) -> void:
	if s.boar.idle() or s.boar.move == first and s.boar.landed:
		s.boar.f.wait = {}
		s.begin(s.boar, second)
		s.boar.left = 0.05
	s.boar.at = s.pet.at + Vector3(0, 0, 1.0)
	s.boar.face = 0.0


## The app closed in the middle of a throw: you come back standing, where you were, with the same health, and nothing left spinning.
func test_brawl_saved_in_mid_throw() -> void:
	var s := _brawl()
	_pose_fight(s, 2.4, 0.0)
	s.begin(s.boar, "hook")
	for i in 200:
		s._pause = 99.0
		s.step(TICK)
		if s.pet.move == "tossed" and s.pet.air > 0.4:
			break
	check(s.pet.move == "tossed" and s.pet.b.spin != Vector3.ZERO, "it's in the air")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var hp: float = s.pet.f.hp
	check(s.from_dict(kept), "the save opens")
	check(s.pet.idle() and s.pet.air == 0.0 and s.pet.safe == 0.0 and s.pet.b.spin == Vector3.ZERO and is_equal_approx(s.pet.f.hp, hp), "standing, not safe, not spinning, %.0f health" % s.pet.f.hp)
	s.free()


## A strike is all neck: the body stops short of the boar, further back than for a bite, and the teeth still arrive.
func test_brawl_strike_keeps_its_distance() -> void:
	var s := _brawl()
	for d: float in [2.0, 2.4, 2.8]:
		for angle: float in [0.0, 0.5, -0.5]:
			_pose_fight(s, d, angle)
			s.press("strike")
			var e := _first_hit(s)
			var gap: float = Vector2(s.pet.at.x - s.pet.mark.x, s.pet.at.z - s.pet.mark.z).length()
			check(e.get("part") == "tusks" and gap > s.pet.b.mouth_ahead(0.6) + s.t.pet_strike_back * 0.4, "from %.1f m at %.1f: hits %s with the body %.2f m from them" % [d, angle, e.get("part", "nothing"), gap])
	s.free()


## Vig, build 59: standing and walking it fitted, but in an upright POUNCE the tail left the screen. Every frame of every move, his own pet.
func test_long_pet_stays_on_screen_in_every_blow() -> void:
	const Quiz = preload("res://scripts/pets/pet_quiz.gd")
	const Recipe = preload("res://scripts/pets/pet_recipe.gd")
	var log_ := []
	for a: int in [3, 2, 1, 3, 3, 1, 3, 2, 3, 4]:
		log_.append([Quiz.next(log_), a - 1])
	var was: String = MyPet.path
	MyPet.path = "user://test_blows.json"
	Recipe.store(Recipe.give(Quiz.pet(log_), "ears", ""), MyPet.path)
	var F := load("res://scripts/brawl.gd")
	var saves := [F.save_path, F.tally_path]
	F.pretend()
	var s := root.get_node("Settings")
	for see: Vector2i in [Vector2i(1168, 540), Vector2i(960, 2078)]:
		for left: bool in [false, true]:
			s.values.left_handed = left
			var v := SubViewport.new()
			v.size = see
			root.add_child(v)
			var g: Node = load("res://scenes/brawl.tscn").instantiate()
			v.add_child(g)
			g.set_process(false)
			g.cam.make_current()
			for m: String in ["bite", "strike", "pounce", "dive"]:
				g.sim.reset()
				g.sim._pause = 99.0
				var off := 0
				for i in 140:
					if i == 60:
						g.sim.press(m)
					g.sim.step(1.0 / 60.0)
					g.sim.events.clear()
					g.sim.freeze = 0.0
					g._camera(1.0 - exp(-7.0 / 60.0), 1.0 / 60.0)
					var k: Skeleton3D = g.sim.pet.b.skeleton
					var out := false
					for b in k.get_bone_count():
						var bone := k.get_bone_name(b)
						if bone in ["hips", "mid", "chest", "neck1", "neck2", "head"] or bone.begins_with("tail"):
							var at := k.global_transform * k.get_bone_global_pose(b).origin
							if bone == "tail7":
								at += (at - k.global_transform * k.get_bone_global_pose(b - 1).origin) * 1.8
							out = out or not Rect2(Vector2.ZERO, see).has_point(g.cam.unproject_position(at))
					off += int(out and i >= 60)
				check(off == 0, "%s, %s, left hand %s: part of it off the screen in %d of 80 frames" % [see, m, left, off])
			v.free()
	s.values.left_handed = false
	F.save_path = saves[0]
	F.tally_path = saves[1]
	MyPet.let_go()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MyPet.path))
	MyPet.path = was


## Vig, Dec 30 2026, playing a snake with octopus arms: the tail ran off the screen and under the buttons, and upright the buttons were tiny.
## Every bone of a long pet is on the screen and clear of every button, wide or upright, walking or fighting, for either hand.
func test_long_pets_stay_in_the_picture() -> void:
	const Recipe = preload("res://scripts/pets/pet_recipe.gd")
	const Maker = preload("res://scripts/pets/pet_maker.gd")
	const MadePet = preload("res://scripts/pets/made_pet.gd")
	var F := load("res://scripts/forest.gd")
	F.pretend()
	var was: String = MyPet.path
	MyPet.path = "user://test_long.json"
	var s := root.get_node("Settings")
	var hand: bool = s.values.left_handed
	for who: String in ["snake", "giraffe", "fox"]:
		var r := Recipe.fresh([who, "octopus", "cat"] if who == "snake" else ["giraffe", "snake", "octopus"] if who == "giraffe" else ["fox", "owl"], who, who)
		if who != "fox":
			r.tail = "snake"
			r.arms = "octopus"
		r.name = "Long"
		Recipe.store(r, MyPet.path)
		MyPet.adopt(MyPet.recipe(), MadePet.data(Maker.build(r, 3.0)))
		for see: Vector2i in [Vector2i(960, 540), Vector2i(1168, 540), Vector2i(960, 2078)]:
			for left: bool in [false, true]:
				s.values.left_handed = left
				var v := SubViewport.new()
				v.size = see
				root.add_child(v)
				var g: Node = load("res://scenes/forest.tscn").instantiate()
				v.add_child(g)
				g.set_process(false)
				g.cam.make_current()
				g._begin()
				var tall: bool = see.y > see.x
				check(g.upright() == tall and is_equal_approx(g._hud_k, 1.9 if tall else 1.0), "%s: controls are drawn %.1f times as big" % [see, g._hud_k])
				if who == "fox" and not tall:
					check(g._room_for([g._end(false), g._end(true)], Vector3.ZERO, 0.4, 0.4, 40.0, 5.0) == [5.0, Vector3.ZERO], "a pet as short as the first fox is framed as it always was")
				for fight: bool in [false, true]:
					if fight:
						g.sim._pause = 99.0
						g.sim.boar.at = g.sim.pet.at + g.sim.pet.fwd() * 2.6
						g.sim.boar.face = g.sim.pet.face + PI
						g.sim.boar_mood = "fight"
					for i in 120:
						g._process(1.0 / 60.0)
					var k: Skeleton3D = g.sim.pet.b.skeleton
					var lost := 0
					var under := 0
					for i in k.get_bone_count():
						var at: Vector3 = k.global_transform * k.get_bone_global_pose(i).origin
						var q: Vector2 = g.cam.unproject_position(at)
						lost += int(g.cam.is_position_behind(at) or not Rect2(Vector2.ZERO, see).has_point(q))
						for m: String in g.pad.SPOTS:
							under += int(g.pad.spot(m).distance_to(q / g._hud_k) < g.pad.SPOTS[m][2])
					if who != "fox" or tall:
						check(lost == 0 and under == 0, "%s on %s, %s, left hand %s: %d bones off the screen, %d under a button" % [who, see, "fighting" if fight else "walking", left, lost, under])
				# a thumb lands on the button it sees
				var hit := []
				g.pad.pressed.connect(func(m: String): hit.append(m))
				for m: String in g.pad.SPOTS:
					var inv: Transform2D = g.pad.get_global_transform_with_canvas().affine_inverse()
					g.pad.finger(5, inv * (g.pad.spot(m) * g._hud_k), true)
					g.pad.finger(5, Vector2.ZERO, false)
				check(hit == g.pad.SPOTS.keys(), "%s: every button answers where it's drawn: %s" % [see, hit])
				var pause: Rect2 = g._pause_btn.get_global_rect()
				check(Rect2(Vector2.ZERO, see).encloses(pause), "%s: PAUSE is on the screen: %s" % [see, pause])
				v.free()
	s.values.left_handed = hand
	MyPet.let_go()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MyPet.path))
	MyPet.path = was
	F.forest_path = "user://forest.json"
	F.tally_path = "user://brawl.cfg"


## Vig, Dec 30 2026: the tail was cut off for a moment, and the head went behind the health, in some attacks. Every frame of every move, and of being
## thrown and bowled over, from three sides, on both screens: the whole pet is in the picture and below the boar's health, and so is the boar.
func test_a_leap_stays_in_the_picture() -> void:
	const Recipe = preload("res://scripts/pets/pet_recipe.gd")
	const Maker = preload("res://scripts/pets/pet_maker.gd")
	const MadePet = preload("res://scripts/pets/made_pet.gd")
	var F := load("res://scripts/forest.gd")
	F.pretend()
	var was: String = MyPet.path
	MyPet.path = "user://test_leap.json"
	var r := Recipe.fresh(["snake", "octopus", "cat"], "snake", "snake")
	r.name = "Leap"
	Recipe.store(r, MyPet.path)
	MyPet.adopt(MyPet.recipe(), MadePet.data(Maker.build(r, 3.0)))
	for see: Vector2i in [Vector2i(1168, 540), Vector2i(960, 2078)]:
		var v := SubViewport.new()
		v.size = see
		root.add_child(v)
		var g: Node = load("res://scenes/forest.tscn").instantiate()
		v.add_child(g)
		g.set_process(false)
		g.cam.make_current()
		for move: String in ["strike", "dive", "dodge", "tossed", "bowled"]:
			var off := 0
			var hidden := 0
			var boar := 0
			var far := 0.0
			for side in 3:
				g.sim.reset()
				g._begin()
				var pet: Variant = g.sim.pet
				pet.face = side * 2.1
				g.sim.boar.at = pet.at + pet.fwd() * 2.8
				g.sim.boar.face = pet.face + (PI if side % 2 else 1.9)
				g.sim.boar_mood = "fight"
				for i in 60:
					g.sim._pause = 99.0
					g._process(1.0 / 60.0)
				if move in ["tossed", "bowled"]:
					g.sim._knock(pet, move, -g.sim.boar.fwd().rotated(Vector3.UP, side * 0.9))
				else:
					g.press(move)
				var k: Skeleton3D = pet.b.skeleton
				var bars: Rect2 = g._boar_box()
				for i in 50:
					g.sim._pause = 99.0
					g._process(1.0 / 60.0)
					var out := 0.0
					var under := false
					for at: Vector3 in g._bones():             # and the end of the tail, past its last joint
						var q: Vector2 = g.cam.unproject_position(at)
						out = maxf(out, maxf(maxf(-q.x, q.x - see.x), maxf(-q.y, q.y - see.y)) if not g.cam.is_position_behind(at) else 999.0)
						under = under or bars.has_point(q / g._hud_k)
					off += int(out > 0.0)
					far = maxf(far, out)
					hidden += int(under)
					boar += int(not Rect2(Vector2.ZERO, see).has_point(g.cam.unproject_position(g.sim.boar.at + Vector3(0, 0.6, 0))))
			check(off == 0 and hidden == 0 and boar == 0, "%s, %s: of 150 frames the pet is cut off in %d (by %.0f at most) and behind the health in %d; the boar is out of sight in %d" % [see, move, off, far, hidden, boar])
		v.free()
	MyPet.let_go()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MyPet.path))
	MyPet.path = was
	F.forest_path = "user://forest.json"
	F.tally_path = "user://brawl.cfg"


## Your person walks where your pet goes, now and then right up to the camera. Every part of them, pen line too, knows what to keep out of the way of.
func test_your_person_never_blocks_the_view() -> void:
	var F := load("res://scripts/forest.gd")
	F.pretend()
	var v := SubViewport.new()
	v.size = Vector2i(960, 540)
	root.add_child(v)
	var g: Node = load("res://scenes/forest.tscn").instantiate()
	v.add_child(g)
	g.set_process(false)
	g._begin()
	for i in 10:
		g._process(1.0 / 60.0)
	var asked := 0
	for slot: String in g.person.parts:
		var m: ShaderMaterial = g.person.parts[slot].get_surface_override_material(0)
		while m != null:
			asked += 1
			var a: Variant = m.get_shader_parameter("see_a")
			check(a is Vector3 and a.distance_to(g.sim.pet.at + Vector3(0, 0.7, 0)) < 0.05 and float(m.get_shader_parameter("see_r")) > 0.0, "part %d of your person keeps your pet in sight: %s" % [asked, a])
			m = m.next_pass as ShaderMaterial
	check(asked >= 5, "face, hair and clothes: %d" % asked)
	v.free()
	F.forest_path = "user://forest.json"
	F.tally_path = "user://brawl.cfg"


## Vig, build 71: at home on a wide screen SLEEP TILL MORNING sat on the player's head, and a trunk on the pet's face. The button is clear of
## both of them, of the stick and of every move, for either hand and at every text size; and what's in the way of a face breaks up into dots.
func test_nothing_covers_a_face_at_home() -> void:
	var s := root.get_node("Settings")
	var was: Dictionary = s.values.duplicate(true)
	var F := load("res://scripts/forest.gd")
	F.pretend()
	for case: Array in [[Vector2i(1168, 540), false, 1], [Vector2i(1168, 540), true, 1], [Vector2i(960, 540), false, 3], [Vector2i(960, 2078), false, 1], [Vector2i(960, 2078), true, 3]]:
		s.values["left_handed"] = case[1]
		s.values["text_size"] = case[2]
		var v := SubViewport.new()
		v.size = case[0]
		root.add_child(v)
		var g: Node = load("res://scenes/forest.tscn").instantiate()
		v.add_child(g)
		g.set_process(false)
		g.cam.make_current()
		g._begin()
		for i in 60:
			g._process(1.0 / 60.0)
		for i in 2:
			await process_frame
		g._process(1.0 / 60.0)
		var b: Button = g._sleep_btn
		var on: Rect2 = b.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, b.size)
		check(b.visible and b.size.y >= 71.0 and Rect2(Vector2.ZERO, case[0]).encloses(on), "%s: the button is there, all of it: %s" % [case, on])
		var mine := Rect2(b.position, b.size)
		var k: Skeleton3D = g.person.skeleton
		var covered := 0
		for i in k.get_bone_count():
			covered += int(on.grow(8.0).has_point(g.cam.unproject_position(k.global_transform * k.get_bone_global_pose(i).origin)))
		for at: Vector3 in g._bones():
			covered += int(on.grow(8.0).has_point(g.cam.unproject_position(at)))
		check(covered == 0, "%s: it covers nobody: %d bones under it" % [case, covered])
		check(g.upright() or mine.end.y < g._boar_box().end.y + 8.0, "%s: and nobody's head goes up there: the camera keeps them under %.0f" % [case, g._boar_box().end.y + 8.0])
		for m: String in g.pad.SPOTS:
			var c: Vector2 = g.pad.spot(m)
			check(c.distance_to(c.clamp(mine.position, mine.end)) > g.pad.SPOTS[m][2] + 8.0, "%s: clear of %s" % [case, m])
		check(not mine.grow(8.0).intersects(Rect2(g._pause_btn.position, g._pause_btn.size)), "%s: clear of PAUSE" % [case])
		check(g.upright() or absf(mine.get_center().x - g.pad.size.x * 0.5) - mine.size.x * 0.5 > 48.0, "%s: clear of the clock: %s" % [case, mine])
		var stick: Vector2 = g.pad.home()
		check(stick.distance_to(stick.clamp(mine.position, mine.end)) > g.pad.RADIUS, "%s: clear of the stick" % [case])
		var pet: Skeleton3D = g.sim.pet.b.skeleton
		var face: Vector3 = pet.global_transform * pet.get_bone_global_pose(pet.find_bone("head")).origin
		for m: ShaderMaterial in g.place._wood:
			check(face.distance_to(m.get_shader_parameter("see_c")) < 0.3 and g.person.position.distance_to(m.get_shader_parameter("see_d")) < 1.5 and m.get_shader_parameter("see_n") == 4, "trunks and leaves make way for your pet's face and for you")
		v.free()
	F.forest_path = "user://forest.json"
	F.tally_path = "user://brawl.cfg"
	s.values = was


## Vig, Dec 30 2026, twice: upright, the boar was off the side of the screen for over a second, and by a tree the tail was off it and under the
## buttons. A pet steered at random through the trees, then pressed at random in a real fight: all of it (bones with the animal round them, and the
## end of its tail) is in the picture and clear of the buttons, and so is the boar from snout to rump.
func test_a_real_fight_stays_in_the_picture() -> void:
	const Recipe = preload("res://scripts/pets/pet_recipe.gd")
	const Maker = preload("res://scripts/pets/pet_maker.gd")
	const MadePet = preload("res://scripts/pets/made_pet.gd")
	var F := load("res://scripts/forest.gd")
	F.pretend()
	var was: String = MyPet.path
	MyPet.path = "user://test_real.json"
	var r := Recipe.fresh(["snake", "octopus", "cat"], "snake", "snake")
	r.name = "Real"
	Recipe.store(r, MyPet.path)
	MyPet.adopt(MyPet.recipe(), MadePet.data(Maker.build(r, 3.0)))
	for see: Vector2i in [Vector2i(1168, 540), Vector2i(960, 2078)]:
		var v := SubViewport.new()
		v.size = see
		root.add_child(v)
		var g: Node = load("res://scenes/forest.tscn").instantiate()
		v.add_child(g)
		g.set_process(false)
		g.cam.make_current()
		var screen := Rect2(Vector2.ZERO, see)
		var dice := RandomNumberGenerator.new()
		dice.seed = 7
		for fight: bool in [false, true]:
			g.sim.reset()
			g._begin()
			g.sim.rng.seed = 11
			g.sim.pet.face = 2.0
			var way := Vector2.ZERO
			var n := 0
			var cut := 0
			var under := 0
			var lost := 0
			var run := 0
			var longest := 0
			var away := 0
			var longest_away := 0
			for i in 960:
				if fight and i == 0:
					g.sim.boar.at = g.sim.pet.at + g.sim.pet.fwd() * 3.0
					g.sim.boar.face = g.sim.pet.face + PI
					g.sim.boar_mood = "fight"
				elif not fight:
					g.sim.boar.at = Vector3(0, 0, -60)
				g.sim.pet.f.hp = g.sim.pet.f.max_hp
				g.sim.boar.f.hp = g.sim.boar.f.max_hp
				if i % 40 == 0:
					way = Vector2.from_angle(dice.randf() * TAU) if dice.randf() < 0.75 else Vector2.ZERO
				if fight and i % 50 == 25:
					g.press(["bite", "strike", "pounce", "dive", "dodge"][dice.randi() % 5])
				g.pad.vec = way
				g._process(1.0 / 60.0)
				if fight and (not g.sim.fighting() or g.sim.over != ""):
					break
				if i < 60:                # it's still coming round
					continue
				n += 1
				var out := false
				var hid := false
				var side: Vector3 = g.cam.global_basis.x * 0.12
				for at: Vector3 in g._bones():
					out = out or not screen.has_point(g.cam.unproject_position(at + side)) or not screen.has_point(g.cam.unproject_position(at - side))
					var h: Vector2 = g.cam.unproject_position(at) / g._hud_k
					for m: String in g.pad.SPOTS:
						hid = hid or g.pad.spot(m).distance_to(h) < g.pad.SPOTS[m][2]
				cut += int(out)
				under += int(hid)
				run = run + 1 if out or hid else 0
				longest = maxi(longest, run)
				var gone := false
				for end: float in [0.95, -0.95]:
					gone = gone or not screen.has_point(g.cam.unproject_position(g.sim.boar.at + g.sim.boar.fwd() * end + Vector3(0, 0.6, 0)))
				lost += int(fight and gone)
				away = away + 1 if fight and gone else 0
				longest_away = maxi(longest_away, away)
			var doing := "%s, %s" % [see, "a real fight" if fight else "through the trees"]
			check(n > 600, "%s: long enough to tell: %d frames" % [doing, n])
			check(cut * 100 <= n and under * 50 <= n and lost * 50 <= n, "%s, %d frames: your pet is cut off in %d and under a button in %d; the boar is cut off in %d" % [doing, n, cut, under, lost])
			check(longest <= 5 and longest_away <= 20, "%s: never for long: your pet %d frames in a row at most, the boar %d" % [doing, longest, longest_away])
		v.free()
	MyPet.let_go()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MyPet.path))
	MyPet.path = was
	F.forest_path = "user://forest.json"
	F.tally_path = "user://brawl.cfg"


## A phone never draws even frames. What was left of one after whole steps of a sixtieth was a step of next to no time, a bite's speed came out of it in
## the thousands, and your pet was thrown up to 45 m across the Forest the moment it was free again.
func test_uneven_frames_never_fling_your_pet() -> void:
	var F := load("res://scripts/forest.gd")
	F.pretend()
	var g: Node = load("res://scenes/forest.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g._begin()
	g.sim.rng.seed = 11
	g.sim.boar.at = g.sim.pet.at + g.sim.pet.fwd() * 2.4
	g.sim.boar_mood = "fight"
	var most := 0.0
	var top := 0.0
	for i in 900:
		g.sim.pet.f.hp = g.sim.pet.f.max_hp
		g.sim.boar.f.hp = g.sim.boar.f.max_hp
		if i % 25 == 5:
			g.press("bite" if i % 50 == 5 else "strike")
		var from: Vector3 = g.sim.pet.at
		g._process([0.0171, 0.05, 0.0203, 0.0334, 0.016667][i % 5])
		most = maxf(most, g.sim.pet.at.distance_to(from))
		top = maxf(top, g.sim.pet.vel.length())
	check(most < 3.5 and top < 120.0, "the most it moves in one frame is %.1f m, the most speed it has %.0f m/s" % [most, top])
	g.free()
	F.forest_path = "user://forest.json"
	F.tally_path = "user://brawl.cfg"


## Vig, Dec 30 2026: the tent stood between the camera and the pet for two seconds. What's tall enough to hide an animal breaks up like a tree.
func test_nothing_tall_hides_your_pet() -> void:
	var F := load("res://scripts/forest.gd")
	F.pretend()
	var g: Node = load("res://scenes/forest.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g._begin()
	g._process(1.0 / 60.0)
	var solid := []
	for m: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		var mat := m.material_override as ShaderMaterial
		if mat == null or mat.shader.resource_path != "res://shaders/thing.gdshader" or not m.is_visible_in_tree():
			continue
		if (m.global_transform * m.get_aabb()).end.y > 0.9 and not float(mat.get_shader_parameter("see_r") if mat.get_shader_parameter("see_r") != null else 0.0) > 0.0:
			solid.append((m.global_transform * m.get_aabb()).size)
	check(solid.is_empty(), "nothing over 0.9 m stays solid in the way: %s" % [solid])
	g.free()
	F.forest_path = "user://forest.json"
	F.tally_path = "user://brawl.cfg"


## Vig's console, Dec 30 2026: turning the screen in the frame the Forest is left laid out a screen that was already gone.
func test_leaving_lets_go_of_the_screen() -> void:
	var F := load("res://scripts/forest.gd")
	F.pretend()
	var s := root.get_node("Settings")
	var v := SubViewport.new()
	v.size = Vector2i(960, 540)
	root.add_child(v)
	var g: Node = load("res://scenes/forest.tscn").instantiate()
	v.add_child(g)
	g.set_process(false)
	check(v.size_changed.is_connected(g._turned), "it lays itself out again when the screen turns")
	var before: Control = g._hud
	v.remove_child(g)
	check(not v.size_changed.is_connected(g._turned), "and stops listening once it's left")
	v.size = Vector2i(540, 960)
	s.changed.emit("text_size")
	check(g._hud == before, "nothing is laid out after that")
	g.free()
	v.free()
	F.forest_path = "user://forest.json"
	F.tally_path = "user://brawl.cfg"


## Vig's console, Dec 30 2026: "triangulation failed". The wait on a button is a slice of a circle, and a slice next to nothing, or a whole one, is
## no shape the engine can fill.
func test_every_wait_can_be_drawn() -> void:
	const P = preload("res://scripts/fight_pad.gd")
	var bad := []
	for m: String in P.SPOTS:
		for i in range(1, 2000):
			for wait: float in [i / 2000.0, i * 1e-7]:
				if wait >= P.WHOLE:
					continue             # drawn as a circle
				var pts := P.slice(Vector2(960 - P.SPOTS[m][0], 540 - P.SPOTS[m][1]), P.SPOTS[m][2], wait)
				if not pts.is_empty() and Geometry2D.triangulate_polygon(pts).is_empty():
					bad.append(wait)
	check(bad.is_empty(), "every wait makes a shape that can be filled: %d can't, such as %s" % [bad.size(), bad.slice(0, 3)])
	check(P.slice(Vector2.ZERO, 46.0, 0.5).size() == 26, "half a wait is half a circle")


## Codex, Dec 30 2026: upright, the note that the last fight isn't cleared yet lay over the boar's health. Whatever the note, the hand or the text
## size, it has a place of its own.
func test_clear_note_has_its_own_place() -> void:
	const N = preload("res://scripts/clear_note.gd")
	var F := load("res://scripts/forest.gd")
	F.pretend()
	F.forest_path = "user://test_note.json"
	var s := root.get_node("Settings")
	var was := [s.values.left_handed, s.values.text_size]
	for see: Vector2i in [Vector2i(960, 540), Vector2i(1168, 540), Vector2i(960, 2078), Vector2i(960, 1280)]:
		for left: bool in [false, true]:
			for size_: int in [1, 3]:
				s.values.left_handed = left
				s.values.text_size = size_
				var v := SubViewport.new()
				v.size = see
				root.add_child(v)
				var g: Node = load("res://scenes/forest.tscn").instantiate()
				v.add_child(g)
				g.set_process(false)
				var note: Label = g._hud.get_node("ClearNote")
				note.set_process(false)
				var w: float = see.x / g._hud_k
				var pw := minf(230.0, w * 0.22)
				var taken := {"the boar's health": g._boar_box().grow_individual(5, 26, 5, 6), "your pet's": Rect2(w - 20 - pw if left else 20.0, 14, pw, 46), "PAUSE": g._pause_btn.get_rect()}
				if see.y > see.x:
					taken["the big words"] = Rect2(0, g._banner.position.y, w, 90)
				for state: int in N.WORDS:
					if N.WORDS[state] == "":
						continue
					note.text = N.WORDS[state]
					await process_frame
					await process_frame
					var tall := note.get_line_count() * note.get_line_height()
					var at := Rect2(note.position, Vector2(note.size.x, tall))
					check(at.position.x >= 0.0 and at.end.x <= w and tall > 0, "%s: the note is on the screen: %s" % [see, at])
					for what: String in taken:
						check(not at.intersects(taken[what]), "%s, left hand %s, text size %d, \"%s\" at %s covers %s at %s" % [see, left, size_, note.text, at, what, taken[what]])
				v.free()
	s.values.left_handed = was[0]
	s.values.text_size = was[1]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F.forest_path))
	F.forest_path = "user://forest.json"
	F.save_path = "user://boar_fight.json"
	F.tally_path = "user://brawl.cfg"


## START OVER in the middle of a throw: the first picture of the new fight is the first picture of any fight.
func test_brawl_restart_leaves_nothing_behind() -> void:
	var G := load("res://scripts/brawl.gd")
	G.pretend()
	var g: Node = load("res://scenes/brawl.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g._begin()
	var clean := [g.cam.global_transform, g.cam.fov, g.cam.v_offset]
	for m: String in ["hook", "dive"]:
		g.sim._pause = 99.0
		if m == "hook":
			g.sim.boar.at = g.sim.pet.at + Vector3(0, 0, -2.2)
			g.sim.begin(g.sim.boar, m)
		else:
			g.press(m)
		for i in 60:
			g._process(1.0 / 60.0)
			if g.sim.pet.air > 0.5:
				break
		g.sim.pet.b.hit_flash()
		g._shoved = Vector3(0.2, 0, 0.1)
		check(g.sim.pet.air > 0.5, "%s: in the air when it starts over" % m)
		g._begin()
		var b: Node = g.sim.pet.b
		check(g.cam.global_transform.is_equal_approx(clean[0]) and is_equal_approx(g.cam.fov, clean[1]) and is_equal_approx(g.cam.v_offset, clean[2]), "%s: the camera starts where it always does" % m)
		check(b.flash == 0.0 and b.wing_open == 0.0 and b.spin == Vector3.ZERO and b.reach_k == 0.0 and g._shoved == Vector3.ZERO and g._up == 0.0, "%s: no flash, wings folded, nothing left of the throw" % m)
	g.free()
	G.save_path = "user://boar_fight.json"
	G.tally_path = "user://brawl.cfg"


## Filming a fight never touches the fight you have going, or your tally: byte for byte the same after. The files stand in for a
## player's, at paths only this test uses.
func test_brawl_tools_leave_your_fight_alone() -> void:
	var G := load("res://scripts/brawl.gd")
	var yours := {"user://test_yours.json": "{\"fight\": {\"mine\": 1}}", "user://test_yours.cfg": "[fights]\n\nall=41\nwon=7\n"}
	for p: String in yours:
		FileAccess.open(p, FileAccess.WRITE).store_string(yours[p])
	G.save_path = "user://test_yours.json"
	G.tally_path = "user://test_yours.cfg"
	G.pretend()
	check(not G.save_path in yours and not G.tally_path in yours, "it films to files of its own")
	var g: Node = load("res://scenes/brawl.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	check(not g.paused, "it opens on a new fight, not on yours")
	g._begin()
	g.checkpoint()
	G._tally(true)
	g._forget()
	g.free()
	for p: String in yours:
		check(FileAccess.get_file_as_string(p) == yours[p], "%s is as it was" % p)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	G.save_path = "user://boar_fight.json"
	G.tally_path = "user://brawl.cfg"
	for f in DirAccess.get_files_at("res://tools"):
		if f.ends_with(".gd"):
			var code := FileAccess.get_file_as_string("res://tools/" + f)
			var opens := code.find("brawl.tscn")
			check(opens < 0 or (code.find(".pretend()") > 0 and code.find(".pretend()") < opens and not "forget_fight" in code), "%s keeps to its own save" % f)


## The fight can be won by playing it, and not by mashing one button. Seeded, so it's the same every run.
func test_brawl_skill_wins_and_mashing_loses() -> void:
	var s := _brawl()
	var won := {"good": 0, "ok": 0, "masher": 0}
	var secs := 0.0
	for who: String in won:
		for i in 6:
			s.rng.seed = 100 + i
			s.reset()
			var r := BrawlBot.play(s, who, 100 + i)
			won[who] += 1 if r.won else 0
			if who == "good":
				secs += r.secs / 6.0
				check(r.broke.filter(func(b): return b.begins_with("boar")).size() >= 2, "a good fight breaks at least two parts, %s" % [r.broke])
	check(won.good == 6, "reading the tells wins, %d of 6" % won.good)
	check(won.masher <= 1, "mashing BITE loses, won %d of 6" % won.masher)
	check(secs > 20.0 and secs < 90.0, "a good fight takes %.0f s" % secs)
	s.free()


## Every number of the fight has a slider, and starts inside it.
func test_brawl_every_number_has_a_slider() -> void:
	const T = preload("res://scripts/brawl_tuning.gd")
	var t := T.new()
	for p in t.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			check(T.TUNE.has(p.name), "slider for " + p.name)
	for k: String in T.TUNE:
		var v: Variant = t.get(k)
		check(v != null and v >= T.TUNE[k][0] and v <= T.TUNE[k][1], "%s = %s sits on its slider" % [k, v])
	t.free()


## What the result card says: which part broke, and what that changed.
func test_brawl_story_names_part_and_move() -> void:
	var s := _brawl()
	s.boar.f.take(0.0, "tusks", 999.0)
	s.pet.f.take(0.0, "legs", 999.0)
	var story := BrawlRules.story(s.pet.f, s.boar.f)
	check(story == ["You broke its tusks, so no more HOOK.", "It broke your legs, so no more POUNCE."], "story %s" % [story])
	s.free()


## Two thumbs at once, thumb-sized buttons that don't overlap, on screen, both hands, two phone shapes.
func test_fight_pad() -> void:
	for wide: int in [960, 1170]:
		for left: bool in [false, true]:
			var v := SubViewport.new()
			v.size = Vector2i(wide, 540)
			root.add_child(v)
			var p := FightPad.new()
			p.left = left
			v.add_child(p)
			await process_frame
			var taps: Array[String] = []
			p.pressed.connect(func(m): taps.append(m))
			var spots: Array = FightPad.SPOTS.keys()
			for m: String in spots:
				var r: float = FightPad.SPOTS[m][2]
				check(r * 2.0 >= UI.MIN_TOUCH, "%s is thumb-sized" % m)
				check(Rect2(0, 0, wide, 540).grow(-r).has_point(p.spot(m)), "%s is on screen at %d" % [m, wide])
				check(p.spot(m).distance_to(p.home()) > r + FightPad.RADIUS + 60, "%s is clear of the stick" % m)
				for o: String in spots:
					check(o == m or p.spot(m).distance_to(p.spot(o)) >= r + FightPad.SPOTS[o][2] + 6, "%s and %s don't touch" % [m, o])
			p.finger(0, p.home(), true)
			p.drag(0, p.home() + Vector2(0, -FightPad.RADIUS))
			p.finger(1, p.spot("bite"), true)
			check(p.vec.is_equal_approx(Vector2(0, -1)) and taps == ["bite"], "moving and biting at once: %s %s" % [p.vec, taps])
			p.finger(1, p.spot("bite"), false)
			check(p.vec.length() > 0.9, "letting go of BITE keeps you moving")
			p.finger(0, p.home(), false)
			check(p.vec == Vector2.ZERO, "letting go of the stick stops you")
			v.free()


## A broken part shows on the body: tusks gone, a leg dragging, raw skin.
func test_brawl_breaks_show() -> void:
	var s := _brawl()
	var b: Node = s.boar.b
	var tusk := -1
	for i in b.body.mesh.get_surface_count():
		if b.body.mesh.surface_get_name(i) == "tusks":
			tusk = i
	check(tusk >= 0, "the boar has tusks of their own")
	b.show_break("tusks")
	check(not b.shows("tusks"), "broken tusks are gone")
	b.show_break("legs")
	check(b.limp.size() > 0 and b.raw.x == 1.0, "broken legs limp and look raw")
	s.reset()
	check(b.limp.is_empty() and b.raw == Vector3.ZERO and b.shows("tusks"), "a new fight starts whole")
	s.free()


## A phone that can't keep up loses detail, step by step, and one that can keeps all of it.
func test_brawl_detail_drops_when_slow() -> void:
	const G = preload("res://scripts/brawl.gd")
	check(G.plainer(2, 60) == 2 and G.plainer(2, 45) == 2, "fast enough: nothing changes")
	check(G.plainer(2, 30) == 1 and G.plainer(1, 30) == 0 and G.plainer(0, 5) == 0, "slow: one step down, and no further than LOW")
	var g: Node = load("res://scenes/brawl.tscn").instantiate()
	root.add_child(g)
	g.sim.pet.b.set_detail(2)
	var had: int = g.sim.pet.b.detail
	g._slow_t = 0.01
	g._slow_n = 3
	for i in 8:                                    # a handful of frames spread over seconds: about 5 FPS
		g._last_us = Time.get_ticks_usec() - 400000
		g._keep_up()
	check(g.sim.pet.b.detail < had and g.sim.boar.b.detail == g.sim.pet.b.detail, "both animals got plainer, from %d to %d" % [had, g.sim.pet.b.detail])
	g.free()


## Codex on #17: the detail can drop in the frozen moment of a hit, when nothing else touches the paint. The flash, the wounds and the
## missing tusks have to be on the new paint too.
func test_brawl_detail_drop_keeps_the_hit() -> void:
	var tier_was: int = root.get_node("Settings").get_value("tier")
	root.get_node("Settings").set_value("tier", 2)
	var g: Node = load("res://scenes/brawl.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g._begin()
	for b: Node in [g.sim.pet.b, g.sim.boar.b]:
		b.show_break("legs")
		b.hit_flash()
		b.drive(0.0, 0.0, 0.0)
	g.sim.boar.b.show_break("tusks")
	g.sim.freeze = 0.2
	g._slow_t = 0.01
	g._slow_n = 3
	for i in 8:
		if g.sim.pet.b.detail < 2:
			break
		g._last_us = Time.get_ticks_usec() - 400000
		g._keep_up()
	for b: Node in [g.sim.pet.b, g.sim.boar.b]:
		var paint: Array = [b.body.get_surface_override_material(0)] + b._wings.map(func(w): return w.material_override)
		check(b.detail == 1, "%s went from FULL to MEDIUM in the frozen moment" % b.kind)
		check(paint.all(func(m): return is_equal_approx(m.get_shader_parameter("flash"), b.flash) and b.flash > 0.9), "%s still flashes, wings too: %s" % [b.kind, paint.map(func(m): return m.get_shader_parameter("flash"))])
		check(paint[0].get_shader_parameter("raw") == b.raw and b.raw.x == 1.0, "%s still has its raw legs" % b.kind)
	check(not g.sim.boar.b.shows("tusks"), "and the tusks are still gone")
	g.free()
	root.get_node("Settings").set_value("tier", tier_was)


## Codex on #17: GRAPHICS changed from the pause card did nothing to the animals already there. Through the real card and the real button.
func test_brawl_graphics_setting_reaches_the_animals() -> void:
	var st: Node = root.get_node("Settings")
	var was := [st.get_value("tier"), st.get_value("low_graphics"), root.scaling_3d_scale]
	preload("res://scripts/quality.gd").apply(self, 2)
	var g: Node = load("res://scenes/brawl.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g._begin()
	var both := func() -> Array: return [g.sim.pet.b.detail, g.sim.boar.b.detail]
	var lined := func() -> bool: return g.sim.pet.b.body.get_surface_override_material(0).next_pass != null
	check(both.call() == [2, 2] and lined.call(), "HIGH: both on FULL")
	var press := func(text: String) -> void:
		for b: Button in g.find_children("*", "Button", true, false):
			if b.text.begins_with(text) and not b.is_queued_for_deletion():
				b.pressed.emit()
				return
		check(false, "there is a %s button" % text)
	g.pause()
	press.call("SETTINGS")
	press.call("GRAPHICS")
	check(int(st.get_value("tier")) == 0 and both.call() == [0, 0] and not lined.call(), "one tap, HIGH to LOW: both on LOW, no outline: %s" % [both.call()])
	press.call("GRAPHICS")
	press.call("GRAPHICS")
	check(both.call() == [2, 2], "round to HIGH again: both back on FULL")
	press.call("GRAPHICS")
	press.call("DONE")
	press.call("RESUME")
	check(both.call() == [0, 0] and not g.paused, "still LOW after RESUME")
	g.pause()
	press.call("START OVER")
	check(both.call() == [0, 0], "and after START OVER")
	# One reading of the frame rate, as the game takes it: 20 frames spread over `gap` ms each.
	var sample := func(gap: int) -> void:
		g._slow_t = 0.01
		g._slow_n = 0
		for i in 200:
			g._last_us = Time.get_ticks_usec() - gap * 1000
			g._keep_up()
			if g._slow_t <= 0.0:
				return
	# LOW picked, a fast stretch of fight, then HIGH: nothing fell behind, so HIGH is what you get (Codex on 4ce9d6e).
	sample.call(10)
	check(g.fps >= 45, "a fast reading: %d" % g.fps)
	st.set_value("tier", 2)
	check(both.call() == [2, 2], "LOW, then a fast stretch, then HIGH: both on FULL: %s" % [both.call()])
	# A phone that couldn't keep up doesn't get its detail back in the middle of a fight, only in the next one.
	sample.call(200)
	check(g.fps < 45 and both.call() == [1, 1], "a slow reading (%d) takes both down one step: %s" % [g.fps, both.call()])
	st.set_value("tier", 0)
	sample.call(10)
	st.set_value("tier", 2)
	check(both.call() == [1, 1], "stepped down by itself, then HIGH picked again: stays on MEDIUM in this fight: %s" % [both.call()])
	g._begin()
	check(both.call() == [2, 2], "the next fight starts at what was picked")
	g.free()
	st.set_value("tier", was[0])
	st.set_value("low_graphics", was[1])
	root.scaling_3d_scale = was[2]


## Aim the rising part name directly at the line that explains what the break stopped.
func test_brawl_tusks_clear_the_break_message() -> void:
	var g: Node = load("res://scenes/brawl.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var boar: Variant = g.sim.boar.f
	boar.take(0.0, "tusks", boar.part_max)
	g._broke({"who": "boar", "part": "tusks", "at": g.sim.boar.at, "words": g.Rules.said(boar, "tusks")})
	await process_frame
	var sub: Label = g._sub
	check(sub.text == "No more HOOK" and not boar.has_move("hook"), "the message matches the disabled move")
	var at: Vector3 = g.cam.project_position(sub.get_rect().get_center(), 4.0)
	g._float("TUSKS", at, Color.WHITE, 20)
	var part: Label = g._floats[0][0]
	g._words(0.0)
	var projected: Vector2 = g.cam.unproject_position(at) - part.size * 0.5
	var edge := sub.get_rect().end.y + sub.get_theme_constant("outline_size")
	check(part.visible and part.modulate.a == 1.0 and part.position.y - part.get_theme_constant("outline_size") >= edge,
		"TUSKS and its outline stay below No more HOOK")
	check(is_equal_approx(part.position.x, projected.x), "the part still follows the hit across the screen")
	# A dodge beside the text is unrelated. One directly over it must also clear the part.
	var side: Vector3 = g.cam.project_position(Vector2(80, sub.get_rect().get_center().y), 4.0)
	g._float("CLOSE!", side, Color.WHITE, 26)
	g._float("CLOSE!", at, Color.WHITE, 26)
	g._words(0.0)
	var other: Label = g._floats[1][0]
	var near: Label = g._floats[2][0]
	check(other.position.is_equal_approx(g.cam.unproject_position(side) - other.size * 0.5), "unrelated cues keep their position")
	check(near.position.y - near.get_theme_constant("outline_size") >= part.get_rect().end.y + part.get_theme_constant("outline_size"),
		"a simultaneous CLOSE! clears the part and the break explanation")
	g._banner_left = 0.0
	g._words(0.0)
	check(part.position.is_equal_approx(projected), "without the banner the part can rise freely")
	g.free()


## Pounce and dive also raise part names. A dive can interrupt a warning on the same hit.
func test_brawl_other_hits_clear_the_break_message() -> void:
	var g: Node = load("res://scenes/brawl.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var boar: Variant = g.sim.boar.f
	for part: String in ["legs", "snout"]:
		g._build_hud()
		boar.take(0.0, part, boar.part_max)
		g._broke({"who": "boar", "part": part, "at": g.sim.boar.at, "words": g.Rules.said(boar, part)})
		await process_frame
		var sub: Label = g._sub
		var move := "charge" if part == "legs" else "fling"
		check(sub.text == "No more " + g.Rules.MOVE_WORDS[move] and not boar.has_move(move), part + " stops " + move)
		var at: Vector3 = g.cam.project_position(sub.get_rect().get_center(), 4.0)
		g._float(g.Rules.WORDS[part], at, Color.WHITE, 20)
		if part == "snout":
			g._react({"kind": "stopped", "at": at - Vector3.UP * 0.6})
		g._words(0.0)
		var edge := sub.get_rect().end.y + sub.get_theme_constant("outline_size")
		check(g._floats.size() == (2 if part == "snout" else 1), part + " shows all hit cues")
		for f: Array in g._floats:
			var l: Label = f[0]
			var rect := l.get_rect().grow(l.get_theme_constant("outline_size"))
			check(l.visible and rect.position.y >= edge, l.text + " clears " + sub.text + " and the previous hit cue")
			edge = rect.end.y
		g._words(0.6)
		for f: Array in g._floats:
			check(is_equal_approx(f[0].modulate.a, 0.6), "the feedback fades on its original clock")
	g.free()


## Stagger the dodge below two colliding cues. A single pass can push one back onto the dodge.
func test_brawl_break_cues_fit_the_hud() -> void:
	var screen := root.size
	root.size = Vector2i(862, 484)
	await process_frame
	root.get_node("Subs").clear()
	var st := root.get_node("Settings")
	var was: int = st.values.text_size
	var g: Node = load("res://scenes/brawl.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var boar: Variant = g.sim.boar.f
	boar.take(0.0, "snout", boar.part_max)
	var event := {"who": "boar", "part": "snout", "at": g.sim.boar.at, "words": g.Rules.said(boar, "snout")}
	var names := ["CLOSE!", "SNOUT", "STOPPED IT"]
	for scale in [1, 3]:
		st.values.text_size = scale
		for order in [[0,1,2], [0,2,1], [1,0,2], [1,2,0], [2,0,1], [2,1,0], [1,0]]:
			g._build_hud()
			g._hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
			g._hud.size = Vector2(960, 540)
			g._broke(event)
			for i: int in order:
				var y := 504.0 if order.size() == 2 else (296.0 if i == 0 else 228.0)
				g._float(names[i], g.cam.project_position(Vector2(480, y), 4.0), Color.WHITE, 20 if i == 1 else 26)
			await process_frame
			g._words(0.0)
			var placed: Array[Rect2] = []
			var what := "%s at %s" % [order, st.text_scale()]
			var caption: Control = root.get_node("Subs")._bg
			if order.size() == 2:
				check(caption.visible and caption.get_rect().has_point(Vector2(480, 504)), "the bottom row contains the sound caption")
			for f: Array in g._floats:
				var l: Label = f[0]
				var box := l.get_rect().grow(l.get_theme_constant("outline_size"))
				check(l.visible and g._hud.get_rect().encloses(box), l.text + " stays in view " + what)
				check(not caption.visible or not box.intersects(caption.get_rect()), l.text + " clears the sound caption " + what)
				check(box.position.y >= g._sub.get_rect().end.y + g._sub.get_theme_constant("outline_size"), "clear subtitle " + what)
				for prior in placed:
					check(not box.intersects(prior), l.text + " clears every earlier cue " + what)
				placed.append(box)
	# Only the part can fit. Keep the persistent result and let the other cue return if space opens.
	g._build_hud()
	g._hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	g._hud.size = Vector2(960, 300)
	g._broke(event)
	var at: Vector3 = g.cam.project_position(Vector2(480, 210), 4.0)
	g._float("CLOSE!", at, Color.WHITE, 26)
	g._float("SNOUT", at, Color.WHITE, 20)
	g._words(0.0)
	var dodge: Label = g._floats[0][0]
	var part: Label = g._floats[1][0]
	check(not dodge.visible and part.visible and part.get_rect().end.y + part.get_theme_constant("outline_size") <= 300.0,
		"the part gets the only available row")
	check(not boar.has_move("fling") and g._sub.text == "No more MUD", "the break result stays")
	g._hud.size = Vector2(960, 540)
	g._words(0.6)
	check(dodge.visible and is_equal_approx(dodge.modulate.a, 0.6), "the returning cue kept fading")
	st.values.text_size = was
	g._build_hud()
	g._float("CLOSE!", at, Color.WHITE, 26)
	g._words(0.0)
	var fresh: Label = g._floats[0][0]
	check(g._sub.text.is_empty() and g._banner_left <= 0.0 and g._break_half_width == 0.0, "no stale break after HUD rebuild")
	check(fresh.position.is_equal_approx(g.cam.unproject_position(at) - fresh.size * 0.5), "empty HUD reserves no break space")
	g.free()
	root.get_node("Subs").clear()
	root.size = screen


## Vig's review, Dec 23: tusks that broke came back when the animal was redrawn, and could still be hit while hidden.
## Break them, land a blow, let the detail drop by itself: they stay gone, and nothing touches where they were.
func test_brawl_broken_tusks_stay_gone() -> void:
	var g: Node = load("res://scenes/brawl.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var s: Node = g.sim
	var b: Node = s.boar.b
	_pose_fight(s, 2.3, 0.0)
	check(_mouth_on_tusk(s) == "tusks", "teeth right on a whole tusk touch the tusk")
	_pose_fight(s, 2.3, 0.0)
	s.boar.f.parts["tusks"] = 1.0
	s.press("strike")
	check(_first_hit(s).get("part") == "tusks" and s.boar.f.broken("tusks") and not b.shows("tusks"), "a real strike breaks them off")
	g.sim.pet.b.set_detail(2)
	b.set_detail(2)
	var had: int = b.detail
	g._slow_t = 0.01
	g._slow_n = 3
	for i in 8:
		g._last_us = Time.get_ticks_usec() - 400000
		g._keep_up()
	check(b.detail < had, "the detail dropped")
	check(not b.shows("tusks") and b.raw == Vector3.ZERO, "and the tusks are still gone")
	check(_mouth_on_tusk(s) != "tusks", "teeth where a tusk used to be touch no tusk")
	s.boar.f.take(0.0, "snout", 999.0)
	b.show_break("snout")
	b.set_detail(1)
	check(b.raw.z == 1.0 and b._mats.all(func(m): return m.get_shader_parameter("raw") == b.raw), "a raw snout stays raw when drawn again")
	for m: String in ["strike", "bite", "dive"]:
		for angle: float in [0.0, 0.5]:
			s.boar.move = ""
			s.boar.at = Vector3.ZERO
			s.boar.face = 0.0
			s.pet.move = ""
			s.pet.f.wait = {}
			s.pet.at = Vector3(-sin(angle), 0, -cos(angle)) * 2.2
			s.pet.face = angle + PI
			s.press(m)
			check(_first_hit(s).get("part", "") != "tusks", "%s can't land on tusks that aren't there" % m)
	g.free()


## Put the pet's teeth exactly on one of the boar's tusk spots and ask what they touch.
func _mouth_on_tusk(s: Node) -> String:
	var p: Node = s.pet.b
	p.position += s.boar.b.ball(s.boar.b.parts()["tusks"][0]) - p.ball(p.WEAPONS["strike"][0])
	p.force_update_transform()
	return p.touches(s.boar.b, "strike", "tusks").get("part", "")


## Vig's review: a blow that took your last health and broke a part at the same time gave 1 health back.
func test_brawl_last_blow_is_the_last() -> void:
	var s := _brawl()
	for part: String in ["neck", "legs", "claws"]:
		s.reset()
		s.pet.f.hp = 3.0
		s.pet.f.parts[part] = 1.0
		s.boar.move = "hook"
		s._land(s.boar, {"part": part, "at": Vector3.ZERO})
		check(s.pet.f.hp == 0.0 and s.over == "lost", "broken %s on the last blow: %.0f health, %s" % [part, s.pet.f.hp, s.over])
	s.reset()
	s.pet.f.hp = 40.0
	s.pet.f.parts["neck"] = 1.0
	s.boar.move = "hook"
	s._land(s.boar, {"part": "neck", "at": Vector3.ZERO})
	check(is_equal_approx(s.pet.f.hp, 40.0 - s.t.boar_hook_dmg) and s.over == "", "a break that doesn't finish you costs only the blow")
	s.free()


## Vig's review: a call, then Android kills the app. The fight is on disk the moment the call comes in, and a cold
## start brings it back, wounds and all, standing still until you say go.
func test_brawl_survives_being_killed() -> void:
	const G = preload("res://scripts/brawl.gd")
	G.save_path = "user://test_boar.json"
	G.forget_fight()
	var scene: PackedScene = load("res://scenes/brawl.tscn")
	var g: Node = scene.instantiate()
	root.add_child(g)
	g.set_process(false)
	check(not g.paused and G.saved_fight().is_empty(), "a first fight starts by itself")
	for i in 60:
		g.sim.step(TICK)
	g.sim.boar.f.take(80.0, "tusks", 999.0)
	g.sim.pet.f.take(21.0, "neck", 7.0)
	g.sim.pet.f.take(0.0, "legs", 999.0)
	g.sim.pet.f.wait["dive"] = 2.0
	g.sim.pet.at = Vector3(1.5, 0, 2.0)
	var was: Dictionary = g.sim.to_dict()
	g.notification(NOTIFICATION_APPLICATION_PAUSED)      # no frame runs after this: the app is gone
	g.free()
	var h: Node = scene.instantiate()
	root.add_child(h)
	var now: Dictionary = h.sim.to_dict()
	for who: String in ["pet", "boar"]:
		check(is_equal_approx(now[who].hp, was[who].hp), "%s health %.0f, was %.0f" % [who, now[who].hp, was[who].hp])
		for p: String in was[who].parts:
			check(is_equal_approx(now[who].parts[p], was[who].parts[p]), "%s %s kept" % [who, p])
		check(Vector2(now[who].x - was[who].x, now[who].z - was[who].z).length() < 0.05, who + " stands where it stood")
	check(is_equal_approx(now.pet.wait.get("dive", 0.0), 2.0) and absf(now.time - was.time) < 0.01, "waits and the clock kept")
	check(not h.sim.boar.b.shows("tusks") and h.sim.pet.b.limp.size() > 0 and not h.sim.pet.f.has_move("pounce"), "the breaks still show and still count")
	check(h.paused, "it waits for you")
	h.resume()
	h.sim.boar.f.hp = 1.0
	h.sim.pet.move = "bite"
	h.sim._land(h.sim.pet, {"part": "", "at": Vector3.ZERO})
	for e: Dictionary in h.sim.events:
		if e.kind == "over":
			G.forget_fight()
	h.checkpoint()
	check(h.sim.over == "won" and G.saved_fight().is_empty(), "a finished fight isn't kept")
	h.free()
	for junk: Variant in [{"pet": 3}, {"pet": {"hp": "x", "parts": {}}, "boar": {}}, {"pet": {"hp": -5, "parts": {}}, "boar": {"hp": 1, "parts": {}}}]:
		var st: Node = load("res://scripts/save_game.gd").new()
		st.path = G.save_path
		st.write({"fight": junk})
		st.free()
		var j: Node = scene.instantiate()
		root.add_child(j)
		check(j.sim.pet.f.hp == j.sim.pet.f.max_hp and not j.paused, "a broken save starts a new fight")
		j.free()
	G.forget_fight()
	G.save_path = "user://boar_fight.json"


## A save that dies on the way must leave the last good one alone: a full disk, a write cut short, a swap that fails.
class DyingSave extends "res://scripts/save_game.gd":
	var die := ""
	var good_during_swap := false

	func _put(f: FileAccess, text: String) -> bool:
		if die == "full":                    # part of it fits, and the phone says so
			f.store_string(text.left(5))
			return false
		if die == "half":                    # the phone stops mid-write and says nothing about it
			f.store_string(text.left(text.length() / 2))
			return true
		return super(f, text)

	func _swap(from: String, to: String) -> Error:
		good_during_swap = int(read().get("n", 0)) == 1       # killed right here, the old save is still there
		return FAILED if die == "swap" else super(from, to)

	func _empty() -> bool:
		return false if die == "empty" else die == "lies" or super()


func test_save_never_loses_the_last_good_one() -> void:
	var s := DyingSave.new()
	s.path = "user://test_dying.json"
	s.clear()
	check(s.write({"n": 1}) and int(s.read().n) == 1, "a first save")
	for how: String in ["full", "half", "swap"]:
		s.die = how
		check(not s.write({"n": 2}), how + ": it says the save failed")
		check(int(s.read().get("n", 0)) == 1, how + ": the last good save is still there")
		check(not FileAccess.file_exists(s.path + ".tmp"), how + ": nothing half-written left behind")
	check(s.good_during_swap, "the old save stays until the new one takes its place")
	s.die = ""
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(s.path + ".tmp"))
	check(not s.write({"n": 2}) and int(s.read().get("n", 0)) == 1, "something in the way: it says so and keeps the last good save")
	check(s.write({"n": 3}) and int(s.read().n) == 3, "and the next save works again")
	s.clear()
	check(not s.exists(), "cleared")
	s.free()


## In a browser an ended save is emptied, never removed: the browser's own copy trips over a file that vanishes.
func test_browser_empties_an_ended_save() -> void:
	var s: Node = load("res://scripts/save_game.gd").new()
	s.path = "user://test_empties.json"
	s.empties = true
	check(s.write({"n": 1}) and s.exists() and JSON.parse_string(s.last_text).n == 1, "a save")
	s.clear()
	check(FileAccess.file_exists(s.path) and not s.exists() and s.read().is_empty(), "emptied: the file stays and counts as no save")
	check(FileAccess.get_file_as_string(s.path) == s.NOTHING, "and something was written: a browser doesn't copy a file that was only emptied")
	FileAccess.open(s.path, FileAccess.WRITE).close()
	check(not s.exists() and s.read().is_empty(), "a file emptied by an older version is no save either")
	check(s.write({"n": 2}) and int(s.read().n) == 2, "and it can be written again")
	s.empties = false
	check(s.clear() and not FileAccess.file_exists(s.path), "on a phone it is removed")
	check(s.clear(), "nothing to clear is fine")
	s.free()
	var d := DyingSave.new()
	d.path = "user://test_empties.json"
	d.empties = true
	d.write({"n": 1})
	for how: String in ["empty", "lies"]:
		d.die = how
		check(not d.clear() and int(d.read().get("n", 0)) == 1, how + ": it says so, and the save is neither removed nor lost")
	d.die = ""
	check(d.clear() and not d.exists(), "and the next try works")
	d.empties = false
	d.clear()
	d.free()


## The pause card says "Saved." only when the save would survive a kill. In a browser that takes a moment.
func test_brawl_says_saved_only_when_kept() -> void:
	const G = preload("res://scripts/brawl.gd")
	const K = preload("res://scripts/kept.gd")
	var k := K.new()
	k.ask("user://x", "", 0)
	check(k.state() == K.YES, "on a phone a written save is a kept one")
	for pair: Array in [[0, K.PENDING], [6.0, K.PENDING], [-6.0, K.PENDING], [null, K.PENDING], [7.0, K.YES], [-7.0, K.NO]]:
		check(K._read(pair[0], 7) == pair[1], "the browser says %s" % str(pair[0]))
	G.save_path = "user://test_boar_kept.json"
	G.forget_fight()
	var g: Node = load("res://scenes/brawl.tscn").instantiate()
	root.add_child(g)
	g.pause()
	check(g._save_line.text == "Saved.", "the card says " + g._save_line.text)
	g.save_failed = true
	g._process(0.1)
	check(g._save_line.text == G.CANT_SAVE, "and keeps up")
	g.resume()
	g.save_failed = false
	var asked: int = g.kept._id
	check(g._forget() and g.kept._id > asked, "the browser is asked again, whether the old fight is gone")
	asked = g.kept._id
	check(g._forget() and g.kept._id == asked, "already emptied: that question stands, nothing new to wait for")
	g._saved_ms = Time.get_ticks_msec() - 2000
	g._process(9.0)
	check(G.saved_fight().is_empty(), "two seconds by the clock are too soon, whatever a frame claims")
	g._saved_ms = Time.get_ticks_msec() - 3100
	g._process(0.01)                       # one frame is enough
	check(not G.saved_fight().is_empty(), "three seconds by the clock are enough, however slow the phone")
	var begun: int = g._begun
	g._begin()
	check(g._begun == begun + 1 and G.saved_fight().is_empty() and Time.get_ticks_msec() - g._saved_ms < 1000, "START OVER forgets the old fight and starts the clock again")
	g.sim.over = "won"
	g._card(false, [1, 0])
	check(g._save_line != null and g._save_line.text == "Saved.", "the end card says it too")
	g.free()
	G.forget_fight()
	G.save_path = "user://boar_fight.json"


## Stands in for the browser page. `stored` is what its storage holds: the time and the text of the last copy that landed.
class SlowPage extends RefCounted:
	var asked := {}                    # question -> [number, text wanted or null, since]
	var stored := {"at": 0, "text": "{}"}      # an ended save from before

	func ask(key: String, id: int, _path: String, want: Variant, since: int, _give_up: int) -> void:
		asked[key] = [id, want, since]

	func answer(key: String) -> Variant:
		var a: Array = asked.get(key, [0, null, 0])
		if tired:
			return -float(a[0])
		return float(a[0]) if stored.at >= a[2] and (a[1] == null or a[1] == stored.text) else 0.0

	func show(_name: String, _value: Variant) -> void:
		pass

	var tired := false                 # it gave up: the storage took longer than it waits
	var notes := {}                    # the page's small storage
	var full := false

	var touched := {}                  # every name anybody wrote to or cleared

	func hold(key: String, text: String) -> void:
		touched[key] = true
		if full and text != "":
			return
		if text == "":
			notes.erase(key)
		else:
			notes[key] = text

	func held(key: String) -> Variant:
		return notes.get(key, "")

	func lands(path: String) -> void:
		stored = {"at": roundi(Time.get_unix_time_from_system() * 1000.0), "text": FileAccess.get_file_as_string(path)}


## START OVER hides the pause card, so the fight itself has to say that the old one isn't gone yet. The title too, and the
## next fight after that: it's one wait, and neither autosaves nor changing screens can lose it or drag it out.
func test_brawl_says_until_the_old_fight_is_gone() -> void:
	const G = preload("res://scripts/brawl.gd")
	const K = preload("res://scripts/kept.gd")
	const N = preload("res://scripts/clear_note.gd")
	G.save_path = "user://test_boar_clear.json"
	G.forget_fight()
	K._clear_id = 0
	K._refused = false
	var web := SlowPage.new()
	K.page = web
	var scene: PackedScene = load("res://scenes/brawl.tscn")
	var g: Node = scene.instantiate()
	root.add_child(g)
	g.set_process(false)
	var note: Label = g._hud.get_node("ClearNote")
	check(note.text == "", "a first fight has nothing to clear")
	g.sim.step(TICK)
	g.checkpoint()
	OS.delay_msec(5)
	g.pause()
	g._begin()                             # START OVER. Storage still has the empty file of the clear before this one
	note._process(0.0)
	check(g._sheet == null and note.is_visible_in_tree() and note.text == N.WORDS[K.PENDING], "after START OVER the fight says: " + note.text)
	var wait: int = web.asked["clear"][0]
	check(g.kept.state() == K.PENDING, "an older empty file doesn't count as this one kept either")
	g.sim.step(TICK)
	for i in 3:
		g.checkpoint()                     # autosaves ask new questions, the old wait goes on
	check(web.asked["clear"][0] == wait and web.asked["save"][0] > wait, "autosaves leave the wait alone")
	K._clear_ms = Time.get_ticks_msec() - K.GIVE_UP_MS - 1
	note._process(0.0)
	check(note.text == N.WORDS[K.NO], "too long: " + note.text)
	g.free()                               # TITLE
	var t: Node = load("res://scenes/title.tscn").instantiate()
	root.add_child(t)
	var other: Label = t.find_child("ClearNote", true, false)
	check(other != null and other.text == N.WORDS[K.NO], "the title says it as well")
	t.free()
	var h: Node = scene.instantiate()      # BACK TO THE BOAR
	root.add_child(h)
	h.set_process(false)
	note = h._hud.get_node("ClearNote")
	check(note.text == N.WORDS[K.NO] and web.asked["clear"][0] == wait, "and so does the fight you come back to")
	check(h.paused and h._save_line.text == G.SAVE_WORDS[K.PENDING], "whose own save isn't called saved yet: " + h._save_line.text)
	web.lands(G.save_path)                 # one copy of the new fight lands, and then the storage falls behind again
	OS.delay_msec(5)
	h.sim.step(TICK)
	h.checkpoint()
	note._process(0.0)
	check(h.kept.state() == K.PENDING and note.text == "" and K.clear_state() == K.YES, "the new fight has taken its place: nothing left to clear, even with a newer save on its way")
	h.sim.over = "won"
	h.checkpoint()                         # the fight ends, and FIGHT AGAIN
	h._card(true, [1, 1])
	check(h._save_line.text == "Saving...", "the end card waits: " + h._save_line.text)
	K._clear_ms = Time.get_ticks_msec() - K.GIVE_UP_MS - 1
	h._tell_save()
	check(h._save_line.text == G.OVER_WORDS[K.NO], "it says this fight can come back, not that it can't be kept: " + h._save_line.text)
	web.lands(G.save_path)
	h._tell_save()
	check(h._save_line.text == "Saved.", "and a late answer still counts")
	OS.delay_msec(5)
	h.sim.over = ""
	h.sim.step(TICK)
	h.checkpoint()
	OS.delay_msec(5)
	h.sim.over = "won"
	h.checkpoint()
	h._begin()
	h.sim.step(TICK)
	h.checkpoint()
	note._process(0.0)
	check(note.text == N.WORDS[K.PENDING], "a finished fight has to go too")
	web.lands(G.save_path)
	note._process(0.0)
	check(note.text == "", "and is gone once the next one is kept")
	OS.delay_msec(5)
	K.clearing(G.save_path, K.now(), false)
	check(K.clear_state() == K.NO, "a save that couldn't be emptied is said at once")
	OS.delay_msec(5)
	h.checkpoint()
	check(K.clear_state() == K.PENDING, "until a newer save has taken its place")
	web.lands(G.save_path)
	check(K.clear_state() == K.YES, "and that one is kept")
	h.free()
	K.page = null
	G.forget_fight()
	G.save_path = "user://boar_fight.json"


## SLEEP TILL MORNING: DAY 2 isn't shown until the browser has it (Vig's play of PR 19). A phone has it at once, and a slow browser can't keep it dark.
func test_forest_morning_waits_for_the_save() -> void:
	const F = preload("res://scripts/forest.gd")
	const K = preload("res://scripts/kept.gd")
	F.forest_path = "user://test_forest_morning.json"
	F.tally_path = "user://test_forest_morning.cfg"
	for how: String in ["phone", "browser", "stuck browser"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(F.forest_path))
		var web := SlowPage.new()
		K.page = null if how == "phone" else web
		var g: Node = load("res://scenes/forest.tscn").instantiate()
		root.add_child(g)
		g.set_process(false)
		OS.delay_msec(5)
		g._banner.text = ""
		g._sleep()
		if how != "phone":
			g._wake()
			check(g._banner.text == "" and g._dark.modulate.a == 1.0, "%s: still dark while it's saving: '%s'" % [how, g._banner.text])
			if how == "browser":
				web.lands(F.forest_path)
			else:
				g._asleep_ms -= F.DARK_MOST_MS
			g._wake()
		check(g._banner.text == "DAY 2" and g._asleep_ms == 0, "%s: then it's morning: '%s'" % [how, g._banner.text])
		g.free()
	K.page = null
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F.forest_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F.tally_path))
	F.forest_path = "user://forest.json"
	F.tally_path = "user://brawl.cfg"


## The same in the fight: it tells you, it goes on, and a kill brings back the last good save.
func test_brawl_says_when_it_cannot_save() -> void:
	const G = preload("res://scripts/brawl.gd")
	G.save_path = "user://test_boar_full.json"
	G.forget_fight()
	var scene: PackedScene = load("res://scenes/brawl.tscn")
	var g: Node = scene.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.sim.step(TICK)
	g.sim.pet.f.hp = 40.0
	check(g.checkpoint() and not g.save_failed, "a good save")
	g.sim.pet.f.hp = 30.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(G.save_path + ".tmp/in_the_way"))      # nothing can be written there
	check(not g.checkpoint() and g.save_failed, "it knows the save failed")
	g.pause()
	var said := false
	for l: Node in g._sheet.find_children("*", "Label", true, false):
		said = said or l.text == G.CANT_SAVE
	check(said, "the pause card says so")
	g.free()
	for d: String in [".tmp/in_the_way", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(G.save_path + d))
	var h: Node = scene.instantiate()
	root.add_child(h)
	check(h.paused and is_equal_approx(h.sim.pet.f.hp, 40.0), "killed then: back to the last good save, at %.1f" % h.sim.pet.f.hp)
	check(not h.save_failed, "and it saves again")
	h.free()
	G.forget_fight()
	G.save_path = "user://boar_fight.json"


## An empty bar means down. Thirty small blows used to leave 0.00000000000001, and the boar fought on.
func test_brawl_no_health_left_is_none() -> void:
	const Rules = preload("res://scripts/brawl_rules.gd")
	var t: Node = load("res://scripts/brawl_tuning.gd").new()
	var f: Variant = Rules.boar(t)
	f.hp = 1.0
	for i in 10:
		f.take(0.1, "", 0.0)
	check(f.hp == 0.0, "1 less ten times 0.1 is nothing, not %s" % String.num_scientific(f.hp))
	f.hp = 0.6
	f.take(0.2, "", 0.0)
	check(is_equal_approx(f.hp, 0.4), "and a real bit of health stays")
	if t is Node: t.free()


## Hanging on by a thread stays a thread: a restart gives nobody health.
func test_brawl_low_health_comes_back_exact() -> void:
	const G = preload("res://scripts/brawl.gd")
	G.save_path = "user://test_boar_low.json"
	var scene: PackedScene = load("res://scenes/brawl.tscn")
	for hp: float in [0.99, 0.4, 0.01]:
		G.forget_fight()
		var g: Node = scene.instantiate()
		root.add_child(g)
		g.set_process(false)
		g.sim.step(TICK)
		g.sim.pet.f.hp = hp
		g.sim.boar.f.hp = hp * 0.5
		g.sim.pet.f.parts["legs"] = hp
		g.notification(NOTIFICATION_APPLICATION_PAUSED)
		g.free()
		var h: Node = scene.instantiate()
		root.add_child(h)
		check(is_equal_approx(h.sim.pet.f.hp, hp) and is_equal_approx(h.sim.boar.f.hp, hp * 0.5) and is_equal_approx(h.sim.pet.f.parts["legs"], hp),
			"%.2f comes back as %.3f, boar %.3f" % [hp, h.sim.pet.f.hp, h.sim.boar.f.hp])
		h.free()
	G.forget_fight()
	G.save_path = "user://boar_fight.json"


## A real finger on the glass does real damage: the touch goes in through the pad and comes out on the boar.
func test_brawl_touch_does_damage() -> void:
	const G = preload("res://scripts/brawl.gd")
	G.forget_fight()
	var g: Node = load("res://scenes/brawl.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for want: Array in [["strike", "tusks"], ["pounce", "legs"], ["dive", "snout"]]:
		_pose_fight(g.sim, 2.3, 0.0)
		g.sim.events.clear()
		var hp: float = g.sim.boar.f.hp
		var part: float = g.sim.boar.f.parts[want[1]]
		for down: bool in [true, false]:
			var e := InputEventScreenTouch.new()
			e.index = 4
			e.pressed = down
			e.position = g.pad.get_global_transform_with_canvas() * g.pad.spot(want[0])
			g.pad._input(e)
		g.set_process(false)
		for i in 80:
			g.sim.step(TICK)
		check(g.sim.boar.f.hp < hp and g.sim.boar.f.parts[want[1]] < part, "a tap on %s took %.0f health and %.0f off the %s" % [want[0], hp - g.sim.boar.f.hp, part - g.sim.boar.f.parts[want[1]], want[1]])
	g.free()
	G.forget_fight()


## Codex, Dec 23, 2026: the stick held through the last blow and let go over the result card. The card swallowed the
## lift, so the next fight started with the pet walking by itself, and no other finger could take the stick.
func test_brawl_stick_let_go_over_a_card() -> void:
	const G = preload("res://scripts/brawl.gd")
	G.forget_fight()
	var g: Node = load("res://scenes/brawl.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	var home: Vector2 = g.pad.home()
	var send := func(id: int, at: Vector2, what: String) -> void:
		var e: InputEvent = InputEventScreenDrag.new() if what == "drag" else InputEventScreenTouch.new()
		if what != "drag":
			e.pressed = what == "down"
		e.index = id
		e.position = g.pad.get_global_transform_with_canvas() * at
		g.pad._input(e)
	send.call(3, home, "down")
	send.call(3, home + Vector2(0, -80), "drag")
	check(g.pad.vec.length() > 0.8, "the stick is held before the last blow")
	g.sim.over = "won"
	g._card(true, [1, 1])
	check(g.pad.vec == Vector2.ZERO, "the result card lets go of the stick (%s)" % g.pad.vec)
	send.call(3, home + Vector2(0, -80), "up")
	g._begin()
	await process_frame
	await process_frame
	check(g.pad.vec == Vector2.ZERO, "nobody touches the glass, so the new fight starts still (%s)" % g.pad.vec)
	send.call(5, home, "down")
	send.call(5, home + Vector2(80, 0), "drag")
	check(g.pad.vec.x > 0.8, "another finger can take the stick in the new fight (%s)" % g.pad.vec)
	# any other sheet over a running fight (the dev menu) swallows the lift the same way
	var box: Node = UI.sheet(g._over_layer(), 640)
	send.call(5, home + Vector2(80, 0), "up")
	UI.close_sheet(box)
	await process_frame
	await process_frame
	check(g.pad.vec == Vector2.ZERO, "a stick let go over any sheet stops (%s)" % g.pad.vec)
	send.call(6, home, "down")
	send.call(6, home + Vector2(-80, 0), "drag")
	check(g.pad.vec.x < -0.8, "and the next finger can take it (%s)" % g.pad.vec)
	g.free()
	G.forget_fight()


## The same moves against a boar that's awake, walking and turning, at 120, 60 and 20 frames a second. STRIKE used to
## miss half of these: hits were tested before the bodies were pushed apart, not where they ended up on screen.
func test_brawl_moves_land_on_a_live_boar() -> void:
	var s := _brawl()
	for want: Array in [["strike", "tusks", [0.0, 0.6]], ["pounce", "legs", [0.0, 0.6, 1.2]], ["dive", "snout", [0.0, 0.6]]]:
		var bad_ones: Array[String] = []
		for dt: float in [1.0 / 120.0, 1.0 / 60.0, 1.0 / 20.0]:
			for angle: float in want[2]:
				for d: float in [2.0, 2.3, 2.6, 3.0]:
					s.reset()
					s._pause = 99.0
					s.boar.at = Vector3.ZERO
					s.boar.face = 0.0
					s.pet.at = Vector3(-sin(angle), 0, -cos(angle)) * d
					s.pet.face = angle + PI
					s.press(want[0])
					var part := "miss"
					for i in int(1.4 / dt):
						for sub in ceili(dt * 60.0 - 0.01):
							s.step(minf(dt, TICK))
						for e: Dictionary in s.events:
							if e.kind == "hit" and part == "miss":
								part = e.part
						s.events.clear()
					if part != want[1]:
						bad_ones.append("%s from %.1f m at %.1f, %.0f fps" % ["miss" if part == "miss" else "the " + part, d, angle, 1.0 / dt])
		check(bad_ones.size() <= 1, "%s lands on the %s: %s" % [want[0], want[1], bad_ones])
	s.free()


func test_scars_stay() -> void: Story.scars_stay(check, root)
func test_walk_home() -> void: Story.walk_home(check, root)
func test_scar_morning() -> void: Story.scar_morning(check, root)
func test_hand_scars() -> void: Story.hand_scars(check, root)


func test_forest_powers() -> void: Story.forest_powers(check, root)
func test_reclaim_forest() -> void: Story.reclaim_forest(check, root)
func test_forest_legacy_note() -> void: Story.legacy_note(check, root, SlowPage.new())
func test_late_forest_write() -> void: Story.late_forest_write(check, root, SlowPage.new())
func test_refused_forest_migration() -> void: Story.refused_forest_migration(check, root, SlowPage.new())
func test_refused_forest_reset() -> void: Story.refused_forest_reset(check, root, SlowPage.new())


func test_commit_before_count() -> void: Story.commit_before_count(check, root, SlowPage.new())
func test_reset_barrier() -> void: Story.reset_barrier(check, root, SlowPage.new())


func test_river_fight() -> void: Story.river_fight(check, root)
func test_river_progress() -> void: Story.river_progress(check, root, SlowPage.new())


func test_night_counter() -> void: Story.night_counter(check, root)
func test_night_progress() -> void: Story.night_progress(check, root, SlowPage.new())
func test_repeat_river_card() -> void: Story.repeat_river_card(check, root)

## Replay the opening instruction, meters and warning with the camera projecting a hit into each.
func test_brawl_cues_clear_live_hud() -> void:
	var screen := root.size
	var st := root.get_node("Settings")
	var was: int = st.values.text_size
	for view in [Vector2i(1280, 720), Vector2i(390, 844)]:
		root.size = view
		await process_frame
		for scale in [1, 3]:
			st.values.text_size = scale
			var g: Node = load("res://scenes/brawl.tscn").instantiate()
			root.add_child(g)
			g.set_process(false)
			g._say("WILD BOAR", "Red ground? DODGE.", 3.0)
			await process_frame
			check(g.upright() == (view.y > view.x), "exercise both orientations")
			var info := "%s text %d" % [view, scale]
			var sub: Label = g._sub
			var target := sub.get_rect().grow(sub.get_theme_constant("outline_size"))
			_check_hit_space(g, "SNOUT", target, info + " DODGE")
			g._say("", "", 0.0)
			_check_hit_space(g, "CLOSE!", g._boar_box().grow(5.0), info + " LEGS")
			_check_hit_space(g, "STOPPED IT", Rect2(g._hud.size.x - 140 if g.pad.left else 20, 4, 120, 58), info + " health")
			var tell: Label = g._tell
			tell.text = "SWOOP!"
			tell.show()
			tell.position = g._hud.size * 0.5 - tell.size * 0.5
			tell.pivot_offset = tell.size * 0.5
			tell.scale = Vector2.ONE * 1.12
			_check_hit_space(g, "WINGS", tell.get_transform() * Rect2(Vector2.ZERO, tell.size).grow(12), info + " warning")
			g.free()
	st.values.text_size = was
	root.size = screen
	await process_frame


func _check_hit_space(g: Node, word: String, obstacle: Rect2, info: String) -> void:
	var at: Vector3 = g.cam.project_position(obstacle.get_center() * g._hud_k, 4.0)
	g._float(word, at, Color.WHITE)
	g._words(0.0)
	var l: Label = g._floats[0][0]
	var box := l.get_rect().grow(l.get_theme_constant("outline_size"))
	check(l.visible and not box.intersects(obstacle), word + " clears " + info)
	g._words(0.81)
	check(not l.visible, "expired " + word + " disappears before the next draw")


## One last boar bite, KEEP GOING, then autoplay's night encounter, all before the next draw.
func test_forest_opponent_cues() -> void:
	var g := Story.scene(root, "opponent_cues")
	var s: Node = g.sim
	s.mine = true
	s.lost_to = "boar"
	s.hog.at = s.Map.DEN
	s.hog.face = PI
	s.pet.at = s.hog.at + Vector3(0, 0, 2.6)
	s.pet.face = 0.0
	g._settle()
	s.wake(false)
	s._show(s.hog, 0.0)
	s._show(s.pet, 0.0)
	s.hog.f.hp = 3.0
	for i in 90:
		s._pause = 9.0
		if s.pet.idle():
			g.press("bite")
		g._process(1.0 / 30)
		if s.over != "":
			break
	var old: Label
	print("Win ", s.over, " cues=", g._floats.map(func(f): return f[0].text))
	for f: Array in g._floats:
		if f[0].text == "SNOUT":
			old = f[0]
	check(s.over == "won" and old != null, "the boar win legitimately named the snout")
	g._walk_on()
	check(g._floats.is_empty(), "the last boar hit ends with the encounter")
	s.hour = 22.0
	s.pet.at = Vector3(0, 0, 8.2)
	s.pet.face = 0.0
	g._bot_stick = Vector2.ZERO
	g._settle()
	for i in 24:
		g._process(1.0 / 30)
	g.life.bat.position = Vector3(0, 3.1, 5.1)
	g.life.bat.show()
	g.press("dive")
	for i in 12:
		g._process(1.0 / 30)
	print("Bat ", s.boar.who, " ", s.boar.phase, " ", s.pet.move, " ", g._tell.text)
	check(s.boar == s.bat and g._tell.visible and g._tell.text == "SWOOP!", "bat gives its own warning")
	if is_instance_valid(old):
		print("SNOUT at swoop: visible=", old.visible, " queued=", old.is_queued_for_deletion(), " alpha=", old.modulate.a)
		check(not old.is_visible_in_tree(), "no remnant before the deletion queue runs")
	g._float("WINGS", s.bat.at, Color.WHITE)
	g._words(0.0)
	check(g._floats.back()[0].visible, "a fresh wing cue is still allowed")
	Story.done(g)


func test_morning_capture_in_hold() -> void:
	var g := Story.scene(root, "morning_capture")
	Story.lose(g.sim, g.sim.hog, "legs", -0.2)
	g._sleep()
	for i in 39:
		g._process(1.0 / 30)
	var runner: Node = load("res://scripts/autoplay.gd").new()
	print("Before draw: dark=", g._dark.modulate.a, " hold=", g._seeing())
	if runner.has_method("_scar_hold"):
		check(await runner._scar_hold(g), "wait for a fully visible scar before capturing")
	print("At capture: dark=", g._dark.modulate.a, " hold=", g._seeing())
	check(g._dark.modulate.a <= 0.001 and g._seeing() == 1.0 and not g._new_scar.is_empty(), "morning shot after fade, before pullback")
	runner.free()
	Story.done(g)


func test_arena_releases_fighters() -> void:
	for i in 3:
		var g: Node = load("res://scenes/brawl.tscn").instantiate()
		root.add_child(g)
		var pet: WeakRef = weakref(g.sim.pet)
		var foe: WeakRef = weakref(g.sim.boar)
		g.free()
		check(pet.get_ref() == null and foe.get_ref() == null, "both fighters released on arena close")
