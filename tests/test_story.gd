extends RefCounted
## Rule tests for the Forest's story: Old Moss's rounds, watching him or walking in on him, and what the narrator says. Run by run_tests.gd.

const Map = preload("res://scripts/forest_map.gd")
const Story = preload("res://scripts/forest_story.gd")
const Narrator = preload("res://scripts/narrator.gd")
const UI = preload("res://scripts/ui.gd")
const TICK := 1.0 / 30.0                    # a phone on a bad day, and half the work
const GRASS := Vector3(14.8, 0, -6.2)          # the tall grass by the treehouse


static func forest(on: Node) -> Node:
	var s: Node = load("res://scripts/forest_sim.gd").new()
	on.add_child(s)
	s.rng.seed = 4
	s.reset()
	s.hog.at = Vector3(-14, 0, -14)
	return s


## Let it run. Gives everything that happened, in order.
static func run(s: Node, secs: float, stick := Vector2.ZERO) -> Array:
	var out := []
	for i in int(secs / TICK):
		s.stick = stick
		s.boar_mood = "doze" if s.boar_mood != "gone" else "gone"          # the boar isn't in this
		s.notice = 0.0
		s.hog.at = Vector3(-14, 0, -14)
		s.step(TICK)
		out.append_array(s.events)
		s.events.clear()
	return out


static func lines(got: Array) -> Array:
	return got.filter(func(e: Dictionary) -> bool: return e.kind == "narrator").map(func(e: Dictionary) -> String: return e.line)


static func kinds(got: Array) -> Array:
	return got.map(func(e: Dictionary) -> String: return e.kind)


## Round the tree, push the ladder up, sit under it, and again. Nobody has to be there.
static func rounds(check: Callable, on: Node) -> void:
	var s := forest(on)
	s._moss_calm(0.02)
	var moods := []
	var low := 1.0
	var widest := 0.0
	var half := false
	for i in int(75.0 / TICK):
		run(s, TICK)
		if moods.is_empty() or moods[-1] != s.moss_mood:
			moods.append(s.moss_mood)
			if s.moss_mood == "sit":
				check.call(s.ladder == 1.0 and low < 0.05, "the ladder had come all the way down (%.2f) and is up again (%.2f)" % [low, s.ladder])
				run(s, 5.0)
				check.call(s.moss_mood == "sit" and s.moss.b.mood == "sit" and s.moss.at.distance_to(s.moss_spot(0.0, 2.6)) < 0.3, "and he sits under it, %.1f m from the tree" % s.moss.at.distance_to(Map.TREE))
				low = 1.0
		half = half or s.moss_mood == "push" and s.ladder > 0.3 and s.ladder < 0.7
		low = minf(low, s.ladder)
		widest = maxf(widest, absf(s.moss.at.distance_to(Map.TREE) - s.t.moss_round))
	check.call(moods.slice(0, 5) == ["round", "push", "sit", "round", "push"], "round, push, sit, round, push: %s" % [moods])
	check.call(half, "and it goes up bit by bit")
	check.call(widest < s.t.moss_round * 0.55, "he stays by his tree, %.2f m off his circle at most" % widest)
	check.call(s.moss_out(s.moss.at + Vector3(0.1, 0, 0), 0.3).distance_to(s.moss.at) > 0.8, "nobody walks through him")
	s.free()


## In the tall grass you can watch him do it. The narrator stops in the middle of a sentence and says nothing until you're home.
static func watched(check: Callable, on: Node) -> void:
	var s := forest(on)
	s.story.said = {"wake": 1, "hide": 1}
	s.pet.at = GRASS
	s._moss_calm(0.3)
	var got := run(s, 32.0)
	var at := kinds(got).find("watched")
	check.call(at >= 0 and s.moss_watched and s.moss_mood != "guard", "you saw it, and he never knew")
	check.call(lines(got) == [Story.SAYS["rounds"][0]], "the last thing he says has no end: %s" % [lines(got)])
	check.call(not Story.SAYS["rounds"][0].right(1) in [".", "?", "!"], "it really has no end")
	s.pet.at = Vector3(1.0, 0, 6.0)
	s.hour = 21.0                                  # the stream, the night: any other day he'd have something to say
	s.story.near = {"otter": 2.0, "bat": 2.0}
	check.call(lines(run(s, 20.0)).is_empty(), "not a word on the way back")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	s.free()
	s = forest(on)
	s.from_dict(kept)
	check.call(s.moss_watched and s.story.hush, "closing the app doesn't make him forget")
	check.call(lines(run(s, 5.0)).is_empty(), "still not a word")
	s.pet.at = Map.HOME
	check.call(lines(run(s, 2.0)) == ["No notes today."], "and then only that")
	s.free()
	# Walking off before he has sat down, or being out in the open, isn't watching.
	s = forest(on)
	s.pet.at = GRASS
	s._moss_calm(0.86)
	run(s, 3.0)
	s.pet.at = Vector3(0, 0, 10)
	run(s, 1.0)
	s.pet.at = GRASS
	run(s, 10.0)
	check.call(s.moss_mood == "sit" and not s.moss_watched and not s.story.hush, "missing a bit of it doesn't count: %s" % s.moss_mood)
	s.free()


## Walk straight in and you get the roar, once, and then the fight. Leave his tree for good and he lets it go, whole again.
static func walked_in(check: Callable, on: Node) -> void:
	var s := forest(on)
	s.story.said = {"wake": 1, "near": 1}
	s._moss_calm(0.02)
	s.moss_mood = "sit"
	s._moss_left = 60.0
	s.moss.at = s.moss_spot(0.0, 2.6)
	s.moss.face = atan2(-Map.LADDER_WAY.x, -Map.LADDER_WAY.z)
	s.pet.at = Map.TREE + Vector3(-9.0, 0, 8.0)
	var got := run(s, 6.0, Vector2(0.75, -0.66))
	check.call(kinds(got).count("ruler") == 1 and kinds(got).count("roar") == 1 and kinds(got).count("moss_fight") == 1 and s.moss_met, "he roars, once, and it's a fight: %s" % [kinds(got)])
	check.call(got.filter(func(e: Dictionary) -> bool: return e.kind == "ruler")[0].first, "and it's the first time")
	check.call(lines(got).is_empty() or lines(got) == [Story.SAYS["hide"][0]], "the narrator keeps out of it")
	check.call(s.boar == s.moss and s.pet.foe == s.moss and s.fighting(), "your blows go for him now")
	s.moss.f.lose(50.0)
	s.pet.at = Vector3(0, 0, 8.0)
	got = run(s, 16.0)
	check.call("ruler_calm" in kinds(got) and not s.fighting(), "you've gone, so he goes back to it")
	check.call(s.moss.f.hp == s.moss.f.max_hp, "and he's whole again")
	check.call(Story.SAYS["ran"][0] in lines(got), "and the narrator noticed: %s" % [lines(got)])
	s._moss_calm(0.5)
	s.pet.at = s.moss.at + s.moss.fwd() * 4.0
	s.story.said["ran"] = 1
	got = run(s, 2.0)
	check.call(got.filter(func(e: Dictionary) -> bool: return e.kind == "ruler").map(func(e: Dictionary) -> bool: return e.first) == [false], "the next time isn't the first")
	s.free()
	# Not through him, out of a fight.
	s = forest(on)
	s._moss_calm(0.2)
	var deep := 0.0
	for i in 150:
		s.moss_notice = 0.0
		s.pet.at = s.moss.at - s.moss.fwd() * 2.4 if i == 0 else s.pet.at
		var at_him: Vector3 = s.moss.at - s.pet.at
		run(s, TICK, Vector2(at_him.x, at_him.z).normalized() * 0.5)
		deep = maxf(deep, s.moss_out(s.pet.at, 0.25).distance_to(s.pet.at))
	check.call(deep < 0.08, "not through him: %.2f m" % deep)
	s.free()


static func fight(on: Node, seed_: int) -> Node:
	var s := forest(on)
	s.rng.seed = seed_
	s.pet.at = s.moss.at + s.moss.fwd() * 5.0
	s._moss_fight(false)
	return s


## His fight: each part you break stops its move, he never leaves his tree, his blows land, and a player who dodges can win it. Mashing doesn't.
static func moss_fight(check: Callable, on: Node) -> void:
	var Rules: GDScript = load("res://scripts/brawl_rules.gd")
	var Bot: GDScript = load("res://scripts/brawl_bot.gd")
	var s := fight(on, 1)
	for part: String in s.moss.f.parts:
		s.moss.f.parts[part] = 0.0
		var move: String = s.moss.f.move_of(part)
		for i in 60:
			check.call(Rules.moss_choice(s.moss.f, 1.5 + i * 0.05, 1.0, i / 60.0, "") != move, "no %s, no %s" % [part, move])
	check.call(Rules.moss_choice(s.moss.f, 2.0, 1.0, 0.5, "") == "shove", "with all three gone he can still shove")
	s.free()
	# Every part can be reached by the move that's meant for it, on him as he stands there.
	for m: String in Rules.GOES_FOR["moss"]:
		s = fight(on, 2)
		s.pet.at = s.moss.at + s.moss.fwd() * 2.6 + Vector3(0.3, 0, 0)
		s.pet.face = s._bearing(s.pet)
		var got := {}
		for i in 120:
			s._pause = 9.0
			if i == 5:
				s.press(m)
			s.step(TICK)
			for e: Dictionary in s.events:
				if e.kind == "hit" and e.who == "pet" and got.is_empty():
					got = e
			s.events.clear()
		check.call(got.get("part") == Rules.GOES_FOR["moss"][m], "%s hits his %s: %s" % [m, Rules.GOES_FOR["moss"][m], got.get("part", "nothing")])
		s.free()
	# And his moves reach a pet that doesn't get out of the way.
	for m: String in Rules.MOSS:
		s = fight(on, 3)
		s.pet.at = s.moss.at + s.moss.fwd() * (3.8 if m == "bellow" else 2.7)
		var hp: float = s.pet.f.hp
		s.moss.face = s._bearing(s.moss)
		s.begin(s.moss, m)
		var was := ""
		for i in 100:
			s._pause = 9.0
			s.step(TICK)
			was = s.pet.move if s.pet.move in ["tossed", "bowled", "hurt"] else was
		check.call(s.pet.f.hp < hp and was == {"gore": "tossed", "slam": "bowled"}.get(m, "hurt"), "his %s lands: %s" % [m, was])
		s.free()
	var won := {"good": 0, "masher": 0}
	var far := 0.0
	for how: String in won:
		for n in 4:
			s = fight(on, n + 1)
			var bot: RefCounted = Bot.new(how, n + 1)
			while s.over == "" and s.time < 150.0:
				bot.think(s, TICK)
				s.step(TICK)
				s.events.clear()
				far = maxf(far, s.moss.at.distance_to(Map.TREE))
			won[how] += int(s.over == "won")
			check.call(s.over != "", "it ends")
			s.free()
	check.call(won.good >= 3 and won.masher == 0, "of 4 fights, dodging wins %d and mashing %d" % [won.good, won.masher])
	check.call(far < 11.0, "he stays by his tree: %.1f m" % far)


## Beaten, he gives you the Forest: the narrator says one of two things, his antlers don't grow back, he goes on with his rounds, and it's all there tomorrow.
static func yours(check: Callable, on: Node) -> void:
	for saw: bool in [false, true]:
		var s := forest(on)
		s.story.said = {"wake": 1, "near": 1, "hide": 1, "stream": 1, "otter": 1}
		s.moss_watched = saw
		s.pet.at = s.moss.at + s.moss.fwd() * 2.4
		s._moss_fight(false)
		s.moss.f.hp = 1.0
		s.story.owed = "lost"                          # there was last night's fight to talk about. Not any more
		var got := []
		for i in 400:
			s._pause = 9.0
			s.press("bite")
			s.stick = Vector2(s.moss.at.x - s.pet.at.x, s.moss.at.z - s.pet.at.z).normalized() * 0.9
			s.step(TICK)
			got.append_array(s.events)
			s.events.clear()
			if s.over != "":
				break
		check.call(s.over == "won" and s.mine and s.wins == 1 and s.beaten == 0 and s.boar_mood != "gone", "that's one won, and not over a boar")
		check.call("mine" in kinds(got) and s.moss.b.shown_broken.has("antlers"), "his antlers come off")
		s.stick = Vector2.ZERO
		run(s, 1.0)
		s.walk_on()
		got = run(s, 8.0)
		check.call(lines(got) == Story.SAYS["ruled_watched" if saw else "ruled"], "%s: %s" % ["you had watched" if saw else "you hadn't", lines(got)])
		var moods := {}
		for i in 60:
			run(s, 1.0)
			moods[s.moss_mood] = true
		check.call(moods.has("push") and moods.has("sit") and not moods.has("guard"), "he goes back to his rounds: %s" % [moods.keys()])
		s.pet.at = s.moss.at + s.moss.fwd() * 3.0
		check.call(not "ruler" in kinds(run(s, 4.0)), "and leaves you be")
		s.pet.at = Vector3(1.0, 0, Map.stream(1.0))
		check.call(Story.SAYS["river"][0] in lines(run(s, 12.0)), "they say the river went quiet")
		var kept: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
		s.free()
		s = forest(on)
		s.from_dict(kept)
		check.call(s.mine and s.moss.b.shown_broken.has("antlers") and s.boar == s.hog and s.hog.f.hp == s.hog.f.max_hp, "still yours after closing the app")
		# The boar gets out of your way now, unless you start something.
		s.boar_mood = "graze"
		s.hour = 9.0
		s.hog.at = Vector3(0, 0, -10)
		s.hog.face = 0.0
		s.pet.at = Vector3(0, 0, -14)
		var gone := []
		for i in 400:
			s.step(TICK)
			gone.append_array(s.events)
			s.events.clear()
		check.call("gives_way" in kinds(gone) and not s.fighting() and s.hog.at.distance_to(s.pet.at) > 4.0, "the boar gives way: %s" % [kinds(gone)])
		s.free()
	# Closing the app in the middle of his fight costs neither of you anything: the boar's save is the boar's.
	var s := fight(on, 4)
	s.hog.f.lose(30.0)
	s.moss.f.lose(100.0)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	check.call(kept.boar.hp == s.hog.f.hp and not kept.has("moss") and s.boar == s.moss, "the boar's wounds are saved as the boar's")
	s.free()


## Creep up behind him and he doesn't know. Run up behind him and he does.
static func behind_him(check: Callable, on: Node) -> void:
	for loud: bool in [false, true]:
		var s := forest(on)
		s._moss_calm(0.2)
		var seen := false
		for i in 180:
			s.pet.at = s.moss.at - s.moss.fwd() * 3.2
			run(s, TICK, Vector2(0, -1.0 if loud else -0.3))
			seen = seen or s.moss_mood == "guard"
		check.call(seen == loud, "%s behind him: %s" % ["running" if loud else "creeping", "noticed" if seen else "not noticed"])
		s.free()


## Every line once, none in a fight, all of it kept in the save, and what must stay unsaid stays unsaid.
static func narrator_rules(check: Callable, on: Node) -> void:
	for what: String in Story.SAYS:
		for l: String in Story.SAYS[what]:
			check.call(l.split(" ").size() <= 20, "almost no words: %s" % l)
			for not_ever: String in ["lens", "camera cap", " cap", "mark", "height", "Pip", "Moss", "your pet", "—"]:
				check.call(not not_ever in l, "he'd never say \"%s\": %s" % [not_ever, l])
	var s := forest(on)
	check.call(lines(run(s, 9.0)) == Story.SAYS["wake"], "the first morning")
	check.call(lines(run(s, 30.0)).is_empty(), "once")
	s.pet.at = Vector3(1.0, 0, Map.stream(1.0))
	s.boar_mood = "fight"
	s.pet.f.hp = 9999.0
	var got := []
	for i in 300:
		s.boar.safe = 1.0
		s.pet.safe = 1.0
		s.boar_mood = "fight"
		s._lost = 0.0
		s.step(TICK)
		got.append_array(s.events)
		s.events.clear()
	check.call(lines(got).is_empty(), "not a word in a fight")
	s.boar_mood = "doze"
	s.pet.at = Vector3(1.0, 0, Map.stream(1.0))
	check.call(lines(run(s, 2.0)) == Story.SAYS["stream"], "the stream, after it")
	# Beaten, and the phone closes the app before the morning: he still has something to say about it, and only then.
	s.over = "lost"
	s.say("over", {"won": false})
	var kept: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	s.free()
	s = forest(on)
	s.from_dict(kept)
	check.call(s.story.said.get("wake") == 1 and s.story.said.get("stream") == 1, "what's been said is kept")
	check.call(lines(run(s, 6.0)) == [Story.SAYS["lost"][0]], "the morning after")
	s.sleep()
	check.call(lines(run(s, 20.0)) == Story.SAYS["slept"], "a night's sleep")
	s.say("over", {"won": false})
	s.sleep()
	check.call(lines(run(s, 20.0)) == [Story.SAYS["lost"][1]], "the second time he says something else")
	s.say("over", {"won": false})
	s.sleep()
	check.call(lines(run(s, 20.0)).is_empty(), "and after that nothing")
	# A save from before there was a story, or one with nonsense in it.
	kept["forest"].erase("story")
	kept["forest"].erase("moss_met")
	check.call(s.from_dict(kept) and s.story.said.is_empty() and not s.moss_met and s.day == kept.forest.day, "an older save opens, and he starts at the beginning")
	kept["forest"]["story"] = {"said": {"wake": "x", "won": 99, "nobody": 3}, "hush": 5, "owed": "zebra"}
	check.call(s.from_dict(kept) and s.story.said == {"won": 2} and not s.story.hush and s.story.owed == "", "nonsense is left out")
	s.free()


## His strip stays between the thumbs, or above them held upright, whole, with the biggest letters too, and no word moves while it's written.
static func strip_fits(check: Callable, on: Node) -> void:
	var F := load("res://scripts/forest.gd")
	F.pretend()
	F.forest_path = "user://test_story_strip.json"
	var settings: Node = on.get_node("/root/Settings")
	var size_was: Variant = settings.get_value("text_size")
	for see: Vector2i in [Vector2i(960, 540), Vector2i(1170, 540), Vector2i(960, 2078)]:
		var v := SubViewport.new()
		v.size = see
		on.add_child(v)
		var g: Node = load("res://scenes/forest.tscn").instantiate()
		v.add_child(g)
		g.set_process(false)
		for left: bool in [false, true]:
			for big: int in [0, settings.TEXT_SCALES.size() - 1]:
				settings.values["text_size"] = big
				settings.values["left_handed"] = left
				g._build_hud()
				for what: String in Story.SAYS:
					for l: String in Story.SAYS[what]:
						g.narrator.say(l)
						g._narrate(TICK)
						var r: Rect2 = g.narrator.rect()
						var clear: bool = Rect2(Vector2.ZERO, Vector2(see)).encloses(r) and r.size.y < 180.0 * g._hud_k
						for m: String in g.pad.SPOTS:
							var c: Vector2 = g.pad.spot(m) * g._hud_k
							var rad: float = g.pad.SPOTS[m][2] * g._hud_k
							clear = clear and c.distance_to(c.clamp(r.position, r.end)) >= rad
						if not clear:
							check.call(false, "%s%s, letters %d: %s is at %s" % [see, " left-handed" if left else "", big, what, r])
						check.call(" ".join(g.narrator._rows) == l, "every word is there")
		settings.values["text_size"] = size_was
		settings.values["left_handed"] = false
		done(v)
		F.forest_path = "user://test_story_strip.json"
	F.forest_path = "user://forest.json"
	on.get_node("/root/Subs").lift(0.0)


static func scene(on: Node, name: String) -> Node:
	var F := load("res://scripts/forest.gd")
	F.pretend()
	F.forest_path = "user://test_story_%s.json" % name
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F.forest_path))
	var g: Node = load("res://scenes/forest.tscn").instantiate()
	on.add_child(g)
	g.set_process(false)
	return g


## Gone, and its save with it: the tests after this one start from nothing too.
static func done(what: Node) -> void:
	what.free()
	var F := load("res://scripts/forest.gd")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F.forest_path))
	F.forest_path = "user://forest.json"
	F.tally_path = "user://brawl.cfg"


## Half a sentence is on the paper when the boar sees you, or you jump it: it's gone at once and stays gone for the whole fight (Codex, PR 22).
static func no_words_in_a_fight(check: Callable, on: Node) -> void:
	for how: String in ["noticed", "ambush"]:
		var g := scene(on, how)
		g.narrator.say(Story.SAYS["won"][0])
		for i in 30:
			g._process(TICK)
		var half: int = g.narrator.written()
		check.call(half > 3 and half < Story.SAYS["won"][0].length() and g.narrator._strip.visible, "he's in the middle of it")
		g.sim.wake(how == "ambush")
		g._process(TICK)
		var shown := 0
		for i in 240:
			g.sim.pet.safe = 1.0
			g.sim._lost = 0.0
			g._process(TICK)
			shown += int(g.narrator._strip.visible or g.narrator.showing() != "")
		check.call(g.sim.fighting() and shown == 0, "%s: not a letter of it in the fight, %d frames" % [how, shown])
		done(g)


## While the picture is Old Moss's nobody moves, whatever is held down: a thumb, a key, a button. After it, what's still held counts again.
static func his_picture_holds_you(check: Callable, on: Node) -> void:
	var g := scene(on, "held")
	for how: String in ["thumb", "keys", "bot"]:
		g.sim.moss_met = false
		g.sim._moss_calm(0.2)
		g.sim.pet.at = g.sim.moss.at + g.sim.moss.fwd() * 6.0
		g._process(TICK)
		g.sim.moss_notice = 1.0
		g.press("pounce")                                  # tapped the moment before
		g.sim.pet.f.wait["pounce"] = 0.05
		g._process(TICK)
		g._process(TICK)
		check.call(g._show > 0.0, "the picture is his")
		g._bot_stick = Vector2(0, 1) if how == "bot" else Vector2.INF
		if how == "keys":
			Input.action_press("move_down")
		var at: Vector3 = g.sim.pet.at
		var moved := 0.0
		var pushed := 0.0
		for i in int(3.2 / TICK):
			if how == "thumb":
				g.pad.vec = Vector2(0, 1)
			g.press("dive")
			g._process(TICK)
			if g._show > 0.0:
				moved = maxf(moved, g.sim.pet.at.distance_to(at))
				pushed = maxf(pushed, g.sim.stick.length())
		check.call(moved < 0.05 and pushed == 0.0 and g.sim.pet.idle(), "%s held: moved %.2f m" % [how, moved])
		for i in 90:
			if how == "thumb":
				g.pad.vec = Vector2(0, 1)
			g._process(TICK)
		check.call(g._show == 0.0 and g.sim.pet.at.distance_to(at) > 1.0, "%s: and then you can go, %.1f m" % [how, g.sim.pet.at.distance_to(at)])
		g.pad.vec = Vector2.ZERO
		Input.action_release("move_down")
	done(g)


## All of him is in his picture, antlers too, clear of the bands, and your person isn't walking through it. From all round the tree, both ways up
## (Vig, PR 22: the top of him was cut off for a moment and somebody walked past).
static func his_picture_is_of_him(check: Callable, on: Node) -> void:
	for see: Vector2i in [Vector2i(1170, 540), Vector2i(960, 2078)]:
		var v := SubViewport.new()
		v.size = see
		on.add_child(v)
		var g := scene(v, "whole")
		var s: Node = g.sim
		g.cam.make_current()
		var high := 1.0
		var wide := 0.0
		var past := 0
		var shown := 0
		var hid := 0
		var seen := 0
		for go in 5:
			s._new_moss()
			s._against(s.hog)
			s.moss_met = false
			s._moss_calm(go / 5.0)
			s.pet.at = s.moss.at.lerp(s.moss_spot(TAU * go / 5.0 + 0.3, 12.0), [0.45, 0.6, 0.8][go % 3])
			g.person.position = s.moss.at.lerp(s.pet.at, 0.6)
			s.moss_notice = 1.0
			for i in int(3.6 / TICK):
				g._process(TICK)
				if g._showing() < 0.95:
					continue
				seen += 1
				for x: float in [-0.61, 0.61]:
					var tip: Vector3 = s.moss.b.ball(["head", Vector3(x, 1.0, 0.17), 0.0])
					var on_it: Vector2 = g.cam.unproject_position(tip) / Vector2(see)
					high = minf(high, on_it.y)
					wide = maxf(wide, absf(on_it.x - 0.5))
				for q: Array in [[g.person.visible, g.person.position + Vector3(0, 1.0, 0)], [s.pet.b.visible, s.pet.b.ball(["head", Vector3.ZERO, 0.0])], [s.pet.b.visible, s.pet.b.ball(["hips", Vector3.ZERO, 0.0])]]:
					past += int(q[0] and (q[1] as Vector3).distance_to(Geometry3D.get_closest_point_to_segment(q[1], g.cam.global_position, s.moss.at + Vector3(0, 1.0, 0))) < 1.2)
				shown += int(s.pet.b.visible)
				for t: Array in Map.trees() + [[Map.TREE, Map.TREE_ROOM]]:
					for part: String in ["head", "hips"]:
						var b: Vector3 = s.moss.b.ball([part, Vector3.ZERO, 0.0])
						var at := Vector2(t[0].x, t[0].z)
						hid += int(at.distance_to(Geometry2D.get_closest_point_to_segment(at, Vector2(g.cam.global_position.x, g.cam.global_position.z), Vector2(b.x, b.z))) < t[1])
			check.call(g._show == 0.0 and g.person.visible and s.pet.b.visible, "and then they're there again")
		check.call(seen > 200 and high > 0.115 and wide < 0.5, "%s: his antlers are %.2f of the way down at the least, and %.2f to a side, %d frames" % [see, high, wide, seen])
		check.call(hid == 0, "%s: a trunk is in front of him %d times" % [see, hid])
		check.call(past == 0 and shown > seen / 2, "%s: somebody is in front of him in %d frames, and your pet is there in %d of %d" % [see, past, shown, seen])
		done(v)


## Halfway through a blow meant for one of them, the other one wants a fight: it waits until the blow is done. Nobody's throat is looked for on a
## boar (Codex, PR 23). Pressed and stepped as it happens, for every move and every moment of it.
static func one_at_a_time(check: Callable, on: Node) -> void:
	for how: String in ["boar notices", "boar notices from Moss", "Moss has roared", "Moss lets go"]:
		for m: String in ["strike", "dive", "pounce", "bite"]:
			var wrong := []
			var fights := 0
			var hits := {}
			for late in range(0, 14, 3):
				var s := forest(on)
				s.rng.seed = late + 1
				s._moss_calm(0.5)
				s.pet.at = s.moss.at + s.moss.fwd() * 2.6
				s.hog.at = s.pet.at + s.moss.fwd() * 3.2 + Vector3(0.4, 0, 0)
				match how:
					"boar notices":
						s.moss.at = s.pet.at + Vector3(0, 0, 30.0)
						s._against(s.hog)
					"boar notices from Moss":
						s._against(s.moss)
						s.moss_notice = -50.0
					"Moss has roared":
						s._against(s.hog)
						s.hog.at = s.pet.at + s.moss.fwd() * 2.3
						s.moss_mood = "guard"
						s.moss.move = "roar"
						s.moss.phase = "live"
						s.moss.left = late * TICK * 2.0 + 0.04
					"Moss lets go":
						s._moss_fight(false)
						s.t.moss_far = 0.0
						s._moss_left = late * TICK * 2.0 + 0.04
						s._pause = 99.0
				var gone := false
				s.pet.face = s._bearing(s.pet)
				s.press(m)
				for i in 60:
					if how.begins_with("boar notices"):
						s.notice = 1.0 if i >= late * 2 else 0.0
						s.hog.move = ""
					var was: Object = s.pet.foe
					var busy: bool = s.pet.move == m and s.pet.phase in ["tell", "live"]
					s.step(TICK)
					if busy and s.pet.move == m and s.pet.phase in ["tell", "live"] and s.pet.foe != was:
						wrong.append("%s changed hands at %d" % [m, i])
					if s.pet.aim != "" and s.pet.move == m and s.pet.phase in ["tell", "live"] and not s.pet.foe.f.parts.has(s.pet.aim):
						wrong.append("%s for a %s's %s" % [m, s.pet.foe.who, s.pet.aim])
					if s.boar_mood == "fight" and s.moss_mood == "fight":
						wrong.append("both at once")
					for e: Dictionary in s.events:
						if e.kind == "hit" and e.who == "pet":
							hits[e.part] = 1
						gone = gone or e.kind == "ruler_calm"
					s.events.clear()
				fights += int(gone if how == "Moss lets go" else s.fighting())
				s.free()
			check.call(wrong.is_empty() and fights == 5, "%s, %s: %d of 5 came to it. %s %s" % [how, m, fights, hits.keys(), wrong.slice(0, 3)])


## Won, and the app closed on the card: what he has to say about it is still said, once (Codex, PR 23).
static func last_word_is_kept(check: Callable, on: Node) -> void:
	for saw: bool in [false, true]:
		for lost_too: bool in [false, true]:
			var s := forest(on)
			s.story.said = {"wake": 1, "near": 1, "hide": 1, "stream": 1, "otter": 1}
			s.moss_watched = saw
			s.pet.at = s.moss.at + s.moss.fwd() * 2.4
			s._moss_fight(false)
			s.moss.f.hp = 1.0
			for i in 400:
				s._pause = 9.0
				s.press("bite")
				s.stick = Vector2(s.moss.at.x - s.pet.at.x, s.moss.at.z - s.pet.at.z).normalized() * 0.9
				s.step(TICK)
				if s.over != "":
					break
			var kept: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
			s.free()
			if lost_too:                                     # a save from before this was kept
				kept.forest.story.owed = ""
			var want: Array = Story.SAYS["ruled_watched" if saw else "ruled"]
			var heard := []
			for go in 3:
				s = forest(on)
				s.from_dict(kept)
				s.pet.at = Map.HOME + Vector3(2.0, 0, 0)
				heard.append_array(lines(run(s, 14.0)))
				kept = JSON.parse_string(JSON.stringify(s.to_dict()))
				s.free()
			check.call(heard.count(want[0]) == 1 and not Story.SAYS["ruled" if saw else "ruled_watched"][0] in heard, "%s, saved on the card: %s" % ["watched" if saw else "not watched", heard])


## He won't go further from his tree than the slider says: not with a blow, not when he's hit, not when the slider moves (Codex, PR 23).
static func on_his_leash(check: Callable, on: Node) -> void:
	for m: String in ["gore", "slam", "shove", "pushed", "slider"]:
		for leash: float in [4.0, 8.5, 14.0]:
			var s := fight(on, 5)
			s.t.moss_leash = leash
			s.t.moss_gore_reach = 3.0
			s.god = true
			var way := Vector3(-0.6, 0, 0.8)
			s.moss.at = Map.TREE + way * (leash - 0.05)
			s.moss.face = atan2(-way.x, -way.z)
			var far := 0.0
			var jump := 0.0
			for i in 240:
				s._pause = 99.0
				s._moss_left = 9.0                             # and he doesn't give up on you
				s.pet.at = s.moss.at + way * 2.9
				if m == "pushed" and i % 20 == 0:
					s.moss.push = way * 3.0
				elif m == "slider" and i == 30:
					s.t.moss_leash = maxf(4.0, leash - 3.0)
				elif s.moss.idle() and not m in ["pushed", "slider"]:
					s.moss.face = atan2(-way.x, -way.z)
					s.begin(s.moss, m)
				var was: Vector3 = s.moss.at
				s.step(TICK)
				jump = maxf(jump, was.distance_to(s.moss.at))
				far = maxf(far, Vector2(s.moss.at.x - Map.TREE.x, s.moss.at.z - Map.TREE.z).length())
			var ends := Vector2(s.moss.at.x - Map.TREE.x, s.moss.at.z - Map.TREE.z).length()
			check.call(far < leash + 0.01 and ends < s.t.moss_leash + 0.01 and jump < 0.5, "%s, leash %.1f: %.2f m at the most, ends at %.2f, %.2f m a step" % [m, leash, far, ends, jump])
			s.free()


## The same with a trunk on the end of it, from all round and for every length, and pulled in while he's out there. He's never in a trunk, never past the
## Forest's edge, and those two come before the leash if there's no room for all three (Codex, PR 23: a trunk pushed him 0.46 m past it).
static func leash_and_trunks(check: Callable, on: Node) -> void:
	var s := fight(on, 5)
	s.god = true
	s.t.moss_gore_reach = 3.0
	var held := 0
	var bad := []
	for leash: float in [4.0, 6.8, 8.5, 14.0]:
		for b in 16:
			var way := Vector3(1, 0, 0).rotated(Vector3.UP, TAU * b / 16.0)
			if b == 0:
				way = (Vector3(24.30406, 0, -6.848437) - Map.TREE).normalized()
			s.t.moss_leash = leash
			s.moss.at = Map.TREE + way * minf(leash - 0.02, 3.0)
			for i in 12:                                 # walked out there, as far as he gets
				s._was[s.moss] = s.moss.at
				s.moss.at = s._where_he_may(s.moss.at + way * (leash / 11.0))
			s.moss.move = ""
			s.moss.push = Vector3.ZERO
			for i in 40:
				if i == 0:
					s.moss.face = atan2(-way.x, -way.z)
					s.begin(s.moss, "gore")
					s.moss.left = 0.02
				if i == 20:
					s.moss.push = way * 3.0
				s._pause = 99.0
				s._moss_left = 9.0
				s.pet.at = s.moss.at + way.rotated(Vector3.UP, 0.4) * (1.2 if i % 9 == 0 else 3.0)       # and your pet leans on him now and then
				var was: Vector3 = s.moss.at
				s.step(TICK)
				var out := Vector2(s.moss.at.x - Map.TREE.x, s.moss.at.z - Map.TREE.z).length()
				var in_trunk: float = Map.push_out(s.moss.at, 0.42 * s.moss.b.size).distance_to(s.moss.at)
				held += int(out > leash - 0.05)
				if out > leash + 0.01 or in_trunk > 0.01 or s.moss.at.length() > s.t.forest_edge + 0.01 or was.distance_to(s.moss.at) > (1.5 if s.moss.move == "gore" else 0.62):          # a 3 m TOSS goes that far in a step by itself
					bad.append("leash %.1f, %d: %.2f out, %.2f in a trunk, moved %.2f" % [leash, b, out, in_trunk, was.distance_to(s.moss.at)])
	check.call(held > 400 and bad.is_empty(), "%d steps at the end of it, %d wrong: %s" % [held, bad.size(), bad.slice(0, 4)])
	bad.clear()
	for b in 8:                                          # and the slider goes from one end to the other with him out there
		s.t.moss_leash = 14.0
		s.moss.at = Map.TREE + Vector3(3, 0, 0).rotated(Vector3.UP, TAU * b / 8.0)
		for i in 30:
			s._was[s.moss] = s.moss.at
			s.moss.at = s._where_he_may(s.moss.at + (s.moss.at - Map.TREE).normalized() * 0.4)
		s.t.moss_leash = 4.0
		s.moss.move = ""
		for i in int(18.0 / TICK):
			s._pause = 99.0
			s._moss_left = 9.0
			s.pet.at = Map.TREE + (s.moss.at - Map.TREE).normalized().rotated(Vector3.UP, 0.8) * 3.4
			var was: Vector3 = s.moss.at
			s.step(TICK)
			if was.distance_to(s.moss.at) > 0.3 or Map.push_out(s.moss.at, 0.42 * s.moss.b.size).distance_to(s.moss.at) > 0.01:
				bad.append("%d: moved %.2f" % [b, was.distance_to(s.moss.at)])
		var out := Vector2(s.moss.at.x - Map.TREE.x, s.moss.at.z - Map.TREE.z).length()
		if out > 4.01:
			bad.append("%d: still %.2f out" % [b, out])
	check.call(bad.is_empty(), "pulled in, he comes in, a step at a time. %d wrong: %s" % [bad.size(), bad.slice(0, 4)])
	bad.clear()                                          # wherever all three can be had, all three it is. Looked for here on a grid of its own
	var tight := 0
	s._tick = TICK
	for edge: float in [15.0, 16.0, 17.0, 18.5, 21.0, 27.0]:
		for leash: float in [4.0, 5.2, 6.8, 9.0]:
			s.t.forest_edge = edge
			s.t.moss_leash = leash
			var good := []
			for x in range(-18, 19):
				for z in range(-18, 19):
					var q := Map.TREE + Vector3(x, 0, z) * 0.5 + Vector3(0.11, 0, 0.07)
					if q.distance_to(Map.TREE) <= leash and q.length() <= edge and Map.push_out(q, 0.42 * s.moss.b.size).distance_to(q) < 0.001:
						good.append(q)
			if edge == 17.0 and leash == 5.2:
				good.push_front(Vector3(13.51807, 0, -10.26688))                                  # Codex's
			tight += int(good.is_empty())
			for k in range(0, good.size(), maxi(1, good.size() / 9)):
				for way in 8:
					s._was[s.moss] = good[k]
					var p: Vector3 = s._where_he_may(good[k] + ((good[k] - Map.TREE).normalized() if way == 0 else Vector3(1, 0, 0).rotated(Vector3.UP, TAU * way / 8.0)) * (0.4 if way % 2 == 0 else 2.5))
					if p.distance_to(Map.TREE) > leash + 0.002 or p.length() > edge + 0.002 or Map.push_out(p, 0.42 * s.moss.b.size).distance_to(p) > 0.002:
						bad.append("edge %.1f, leash %.1f: %.3f out, %.3f from the middle" % [edge, leash, p.distance_to(Map.TREE), p.length()])
	check.call(tight > 0 and tight < 12 and bad.is_empty(), "the leash holds wherever it can (%d settings have no spot at all): %d wrong: %s" % [tight, bad.size(), bad.slice(0, 4)])
	bad.clear()                                          # the Forest's edge comes in past him: he's inside it the same step, and out of the trunks
	var spots := 0
	for b in 31:
		var turn := deg_to_rad(b * 12.0) if b > 0 else TAU * 291.0 / 360.0
		for leash: float in [4.0, 6.8, 14.0]:
			for edge: float in ([21.0, 17.0, 15.0] if b % 3 == 0 else [21.0]):
				s.t.forest_edge = 27.0
				s.t.moss_leash = leash
				s.moss.move = ""
				s.moss.push = Vector3.ZERO
				s.moss.at = Map.TREE + Vector3(leash, 0, 0).rotated(Vector3.UP, turn)
				s._was[s.moss] = s.moss.at
				if not s._he_may(s.moss.at, leash + 0.01):
					continue
				spots += 1
				s.t.forest_edge = edge
				s._measure()
				var room := maxf(leash, s._least)                      # checked against a grid above
				for i in 6:
					s._pause = 99.0
					s._moss_left = 9.0
					s.pet.at = Map.HOME * 0.5
					s.step(TICK)
					var in_trunk: float = Map.push_out(s.moss.at, 0.42 * s.moss.b.size).distance_to(s.moss.at)
					var out := Vector2(s.moss.at.x - Map.TREE.x, s.moss.at.z - Map.TREE.z).length()
					if s.moss.at.length() > edge + 0.002 or in_trunk > 0.002 or out > room + 0.002:
						bad.append("%d deg, leash %.1f, edge %.0f, step %d: %.3f from the middle, %.3f in a trunk, %.2f out" % [rad_to_deg(turn), leash, edge, i, s.moss.at.length(), in_trunk, out])
	check.call(spots > 40 and bad.is_empty(), "%d spots, and the edge comes in: %d wrong: %s" % [spots, bad.size(), bad.slice(0, 4)])
	s.free()


## The boar gets out of your way by night too, from its own bed, and doesn't come back to lie at your feet (Codex, PR 23).
static func out_of_your_way(check: Callable, on: Node) -> void:
	for hour: float in [9.0, 23.0]:
		for bed: bool in [true, false]:
			var s := forest(on)
			s.mine = true
			s.hour = hour
			s._calm()
			s.hog.at = Map.DEN if bed else Map.DEN + Vector3(5, 0, 3)
			s.hog.face = 0.0
			s.pet.at = s.hog.at + s.hog.fwd() * 1.2
			var gave := 0
			var near := 0
			for i in int(40.0 / TICK):
				s.hour = hour
				s.stick = Vector2(0.8 if i % 2 == 0 else -0.8, 0.0) if i < int(3.0 / TICK) else Vector2.ZERO       # on its feet, there on the spot
				s.step(TICK)
				gave += kinds(s.events).count("gives_way")
				s.events.clear()
				if i > int(8.0 / TICK):
					near += int(s.hog.at.distance_to(s.pet.at) < 2.5)
			check.call(gave >= 1 and gave < 4 and near == 0 and not s.fighting(), "at %d, %s: it gave way %d times, and lay at your feet for %d steps" % [int(hour), "in bed" if bed else "about", gave, near])
			s.press("strike")
			s.hog.at = s.pet.at + s.pet.fwd() * 2.2
			s._against(s.hog)
			for i in 60:
				s.step(TICK)
			check.call(s.boar_mood == "fight", "but start something, and it's a fight")
			s.free()


## The boar and Old Moss can both be after you. The fight's music goes on till the last of them has given up, whichever that is.
static func music_for_both(check: Callable, on: Node) -> void:
	var audio: Node = on.get_node("/root/Audio")
	for first: String in ["moss", "boar"]:
		var g := scene(on, "music")
		var s: Node = g.sim
		s.moss_met = true
		s.moss_notice = 1.0
		g._process(TICK)
		check.call(s.moss_mood == "guard" and audio.target_intensity == 1.0, "Old Moss has seen you")
		s.wake(false)
		g._process(TICK)
		check.call(s.fighting() and audio.target_intensity == 1.0, "and so has the boar")
		if first == "moss":
			s.moss.move = ""
			s._moss_left = 0.001
			s.pet.at = Vector3(0, 0, 12)
			g._process(TICK)
			check.call(s.moss_mood != "guard" and s.fighting() and audio.target_intensity == 1.0, "he gives up, the boar hasn't: the music goes on")
		s.pet.at = Map.TREE + Vector3(-5, 0, 0) if first == "boar" else Vector3(0, 0, 12)
		s.boar.at = Vector3(-20, 0, 0)
		s.boar.move = ""
		s._pause = 9.0
		s._lost = 99.0
		g._process(TICK)
		check.call(not s.fighting(), "the boar gives up")
		check.call(audio.target_intensity == (1.0 if first == "boar" else 0.0), "with Old Moss %s: %.0f" % ["still there" if first == "boar" else "gone too", audio.target_intensity])
		done(g)
	audio.set_intensity(0.0)


## One step of him and his ladder. The rest of the Forest, the camera and the screen stand still: that's three quarters of the work, and CI's time is short.
static func _up_a_step(g: Node) -> void:
	g.sim.step(TICK)
	g.sim.events.clear()
	g.life.set_ladder(g.sim.ladder, g.sim.lifting, g.sim.moss_size())


## Both his paws are on the rung he takes it by before the ladder moves at all, and until it tips over the edge, whatever the sliders say (Vig and Codex,
## PR 22: first the paw stopped short of it, then a quick push had it rising before he got there). If he sees you he drops it.
static func paws_on_the_ladder(check: Callable, on: Node) -> void:
	for q: Array in [["as it is", {}], ["quickest", {"moss_push": 1.5}], ["widest", {"moss_round": 5.0}], ["quickest and widest", {"moss_push": 1.5, "moss_round": 5.0}],
			["closest", {"moss_round": 2.2, "moss_push": 1.5}], ["smallest", {"moss_size": 1.0, "moss_push": 1.5}], ["biggest", {"moss_size": 2.6, "moss_push": 1.5}],
			["slower while he walks up", {"moss_push": 1.5}, "walks", {"moss_push": 8.0}], ["quicker while he walks up", {"moss_push": 8.0}, "walks", {"moss_push": 1.5}],
			["slower half way", {"moss_push": 1.5}, "half way", {"moss_push": 8.0}], ["quicker half way", {"moss_push": 8.0}, "half way", {"moss_push": 1.5}],
			["bigger while he walks up", {}, "walks", {"moss_size": 2.6}], ["bigger half way", {}, "half way", {"moss_size": 2.6}], ["smaller half way", {}, "half way", {"moss_size": 1.0}]]:
		var g := scene(on, "paws")
		var s: Node = g.sim
		var before := {}
		for k: String in q[1]:
			before[k] = s.t.get(k)
			s.t.set(k, q[1][k])
		s.pet.at = GRASS
		s._moss_calm(0.86)
		var far := 0.0
		var jump := 0.0
		var frames := 0
		var early := 0.0
		var was := []
		var size: float = s.t.moss_size
		var rung: Node3D = g.life._rungs[Map.ladder_takes(size)]
		var hung := INF
		for i in int(24.0 / TICK):
			_up_a_step(g)
			s.moss_notice = 0.0
			if s.moss_mood == "sit":
				break
			if s.moss_mood != "push":
				continue
			if q.size() > 2 and (q[2] == "walks" or s.ladder > 0.4):       # somebody has the TUNE panel open
				for k: String in q[3]:
					if not k in before:
						before[k] = s.t.get(k)
					s.t.set(k, q[3][k])
			if s.ladder > 0.0 and s._took <= 0.0:
				early += 1.0
			var now: Array = g.life._rungs.map(func(r: Node3D) -> Vector3: return r.global_position)
			var gap := 0.0
			for l: String in ["FL3", "FR3"]:
				var paw: Vector3 = s.moss.b.ball([l, Vector3.ZERO, 0.0])
				var at_ := rung.global_position
				gap = maxf(gap, paw.distance_to(Geometry3D.get_closest_point_to_segment(paw, at_ - Vector3(0.30, 0, 0), at_ + Vector3(0.30, 0, 0))))
			for r in now.size():
				var went: float = (now[r] as Vector3).distance_to(was[r]) if was.size() > 0 else 0.0
				jump = maxf(jump, went) if s.ladder < Map.OVER else jump
				if went > 0.001 and gap > 0.05 * size + 0.09 and s.ladder < Map.OVER:
					early += went
			if s.ladder > 0.0 and s.ladder < Map.OVER:
				frames += 1
				far = maxf(far, gap)
			was = now
		check.call(frames > 10 and far < 0.05 * size + 0.09 and early == 0.0, "%s: his paws are %.2f m from that rung at most, %d frames, and it never moves without them (%.2f)" % [q[0], far, frames, early])
		check.call(jump < 0.30, "%s: it goes up smoothly, %.2f m a frame at most" % [q[0], jump])
		check.call(s.moss_mood == "sit" and s.ladder == 1.0 and s.moss.b.hold.is_empty() and rung.global_position.y > Map.LADDER_TOP, "%s: it's over the edge and he has let go" % q[0])
		for k: String in before:
			s.t.set(k, before[k])
		if q[0] == "as it is":
			for q2: Array in [[0.05, 0.0], [0.4, 0.0], [0.8, 0.0], [0.86, 1.0], [0.9, 1.0], [0.97, 1.0]]:
				s.moss_notice = 0.0
				s._moss_calm(0.89)
				while not (s.moss_mood == "push" and s.ladder > q2[0]):
					_up_a_step(g)
				s.moss_notice = 1.0
				var snap := 0.0
				was = g.life._rungs.map(func(r: Node3D) -> Vector3: return r.global_position)
				for i in int(1.5 / TICK):
					_up_a_step(g)
					for r in was.size():
						snap = maxf(snap, (was[r] as Vector3).distance_to(g.life._rungs[r].global_position))
						was[r] = g.life._rungs[r].global_position
				check.call(s.moss_mood != "push" and s.ladder == q2[1] and not s.lifting and s.moss.b.hold.is_empty() and snap < 0.30,
					"he sees you with it %.2f of the way up and lets go: it ends at %.2f, %.2f m a frame at most" % [q2[0], s.ladder, snap])
				if q2[0] != 0.4 and q2[0] != 0.9:
					continue
				s.pet.at = Map.HOME                                   # you're gone: he goes on with his round, and the ladder never jumps
				var moods := []
				for i in int(60.0 / TICK):
					s.moss_notice = 0.0
					_up_a_step(g)
					if moods.is_empty() or moods[-1] != s.moss_mood:
						moods.append(s.moss_mood)
					for r in was.size():
						snap = maxf(snap, (was[r] as Vector3).distance_to(g.life._rungs[r].global_position))
						was[r] = g.life._rungs[r].global_position
					if s.moss_mood == "sit":
						break
				check.call(moods == (["guard", "fight", "back", "round", "push", "sit"] if q2[1] == 0.0 else ["guard", "fight", "back", "round", "sit"]) and s.ladder == 1.0 and snap < 0.45, "and then %s, with the ladder at %.2f, %.2f m a frame at most" % [moods, s.ladder, snap])
				s.pet.at = GRASS
			s._moss_calm(0.6)
			s._up = 7
			s.ladder = 1.0
			var least := 1.0
			for i in int(20.0 / TICK):
				s.moss_notice = 0.0
				_up_a_step(g)
				least = minf(least, s.ladder)
			check.call(s.moss_mood == "sit" and least == 1.0, "back in half way round with the ladder up, it stays up (%.2f)" % least)
			s._new_moss()
			s._moss_calm(0.89)
			while not (s.moss_mood == "push" and s.ladder > 0.4):
				_up_a_step(g)
			s._moss_fight(true)
			for i in int(0.6 / TICK):
				_up_a_step(g)
			check.call(s.moss_mood == "fight" and s.ladder == 0.0 and s.moss.b.hold.is_empty(), "you jump him at it: both paws are free and it's hanging (%.2f)" % s.ladder)
		done(g)


## Whatever happens to him and whenever, with the sliders going up and down too: the ladder only goes up on his paws or over the edge, it never jumps, once
## it's coming down it gets there, and he only ever sits down with it up (Codex, PR 22: seen with three rungs down, he sat under a ladder that hung).
static func ladder_whatever_happens(check: Callable, on: Node) -> void:
	for part: float in [6.0, 4.0, 1.0]:            # seen while it's that far down, and back in right by the ladder
		var g := scene(on, "part")
		var s: Node = g.sim
		s._moss_calm(0.34)
		s.pet.at = Map.HOME
		for i in int(30.0 / TICK):
			if s.ladder <= part / 7.0 + 0.001:
				break
			_up_a_step(g)
		check.call(absf(s.ladder - part / 7.0) < 0.01, "it comes down to %d rungs up (%.2f)" % [part, s.ladder])
		s._moss_at = TAU - s.PUSH_AT - 0.02
		s.moss.at = s.moss_spot(s._moss_at, s.t.moss_round)
		var moods := []
		for i in int(40.0 / TICK):
			_up_a_step(g)
			if moods.is_empty() or moods[-1] != s.moss_mood:
				moods.append(s.moss_mood)
			if s.moss_mood == "sit":
				break
		check.call(moods == ["round", "push", "sit"] and s.ladder == 1.0 and s.moss.b.hold.is_empty(), "seen with %d rungs up: %s, and it's up (%.2f)" % [part, moods, s.ladder])
		done(g)
	# He walks 0.8 m/s or more in these: slower than that a round takes minutes, and so does the ladder, on purpose.
	var rng := RandomNumberGenerator.new()
	var sits := 0
	for go in 2:
		var g := scene(on, "whatever")
		var s: Node = g.sim
		rng.seed = go + 1
		var before := {}
		for k: String in ["moss_push", "moss_size", "moss_round", "moss_walk"]:
			before[k] = s.t.get(k)
		var bad := []
		var sat := 0
		var fell := 0.0
		var next := 0.0
		var was: float = s.ladder
		var mood: String = s.moss_mood
		var at_ := []
		s._moss_calm(rng.randf())
		_up_a_step(g)
		for i in int(80.0 / TICK):
			next -= TICK
			if next <= 0.0:
				next = rng.randf_range(0.3, 9.0)
				match rng.randi() % 4:
					0: s.moss_notice = 1.0
					1: s.pet.at = Map.HOME if rng.randf() < 0.7 else GRASS
					2:
						var k: String = before.keys()[rng.randi() % before.size()]
						var span: Array = load("res://scripts/brawl_tuning.gd").TUNE[k]
						s.t.set(k, rng.randf_range(maxf(span[0], 0.8 if k == "moss_walk" else 0.0), span[1]))
			was = s.ladder
			mood = s.moss_mood
			var lifted: bool = s.lifting
			at_ = g.life._rungs.map(func(r: Node3D) -> Vector3: return r.global_position)
			s.pet.f.hp = s.pet.f.max_hp
			s.boar.at = Vector3(-14, 0, -14)
			_up_a_step(g)
			if s.ladder > was + 0.0001 and not (s.moss_mood in ["push", "sit"] and s._took > s.TAKES_SECS and lifted or lifted and was >= Map.OVER):
				bad.append("up by itself %.2f to %.2f, %s" % [was, s.ladder, s.moss_mood])
			if mood != "sit" and s.moss_mood == "sit":
				sat += 1
				if s.ladder < 1.0:
					bad.append("sat with it at %.2f" % s.ladder)
			fell = 0.0 if s.ladder == 0.0 or s.ladder == 1.0 or s.moss_mood == "push" else fell + TICK
			if fell > 30.0:
				bad.append("left hanging at %.2f" % s.ladder)
				fell = 0.0
			for r in at_.size():
				var went: float = (at_[r] as Vector3).distance_to(g.life._rungs[r].global_position)
				if went > 0.50:
					bad.append("a rung jumped %.2f m at %.2f, %s" % [went, was, s.moss_mood])
		for k: String in before:
			s.t.set(k, before[k])
		sits += sat
		check.call(bad.is_empty(), "go %d: he sat down %d times. %d things wrong: %s" % [go, sat, bad.size(), bad.slice(0, 4)])
		done(g)
	check.call(sits > 0, "he sat down %d times in all" % sits)


## The boar follows you into the tall grass by the treehouse, or finds you standing there: the picture is the fight's, not the ladder's, thumb off the
## stick or not (Codex, PR 22). Both ways up.
static func fight_in_his_grass(check: Callable, on: Node) -> void:
	for see: Vector2i in [Vector2i(1170, 540), Vector2i(960, 2078)]:
		for how: String in ["followed", "found"]:
			var v := SubViewport.new()
			v.size = see
			on.add_child(v)
			var g := scene(v, "grass")
			var s: Node = g.sim
			g.cam.make_current()
			s.pet.at = GRASS
			s.moss_notice = 0.0
			s._moss_calm(0.4)
			if how == "found":
				for i in 150:
					s.boar.at = Vector3(-14, 0, -14)
					g._process(TICK)
				check.call(g._peek == 1.0, "standing there the picture is the ladder's")
			s.boar.at = GRASS + Vector3(-2.2, 0, 1.6)
			s.wake(false)
			var peek := 0.0
			var off := 0
			var in_grass := false
			for i in 240:
				s.pet.safe = 1.0
				s._lost = 0.0
				s._pause = 9.0
				g._process(TICK)
				in_grass = in_grass or i < 60 and s.hidden and s.fighting() and not s.watching()
				if i >= 12:
					peek = maxf(peek, g._peek)
				if i >= 90:
					for p: Vector3 in [s.pet.at + Vector3(0, 0.5, 0), s.boar.at + Vector3(0, 0.7, 0)]:
						off += int(g.cam.is_position_behind(p) or not Rect2(Vector2.ZERO, see).has_point(g.cam.unproject_position(p)))
			check.call(in_grass and s.fighting(), "a fight, in the grass, standing still")
			check.call(peek == 0.0 and off == 0, "%s, %s: the ladder has %.2f of the picture, and one of them is out of it in %d frames" % [see, how, peek, off])
			done(v)


## Lose, by a blow on this part from this side.
static func lose(s: Node, by: RefCounted, part: String, side: float) -> void:
	s.boar = by
	by.foe = s.pet
	s.pet.f.hp = 0.5
	s.freeze = 0.0
	by.move = "shove"
	s._land(by, {"part": part, "at": s.pet.at + Vector3(cos(s.pet.face), 0, -sin(s.pet.face)) * side})
	s.freeze = 0.0
	s.step(TICK)


## Every lost fight leaves a scar where the last blow landed. They're there in the morning, after the app was closed, and when the Forest is yours.
static func scars_stay(check: Callable, on: Node) -> void:
	const Scars = preload("res://scripts/scars.gd")
	var s := forest(on)
	check.call(s.scars.is_empty() and s.pet.b.scars.is_empty(), "a new one has none")
	s.pet.face = 2.0
	s.boar_mood = "fight"
	lose(s, s.hog, "legs", -0.4)
	var one := [{"by": "boar", "at": "thigh", "side": -1}]
	check.call(s.over == "lost" and s.scars == one, "a tusk on its left thigh: %s" % [s.scars])
	for i in 5:
		s.step(TICK)
	check.call(s.scars.size() == 1, "one a fight")
	check.call(s.pet.b.scars.is_empty(), "still raw on the way home")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	s.sleep()
	check.call(s.pet.b.scars == one, "and in the morning you see it")
	for m: ShaderMaterial in s.pet.b._mats:
		check.call(m.get_shader_parameter("scars") == 1, "on its skin")
	s.pet.b.set_detail(0)
	check.call(s.pet.b._mats[0].get_shader_parameter("scars") == 1, "a slow phone draws it too")
	s.step(TICK)
	s._moss_fight(false)
	lose(s, s.moss, "neck", 0.4)
	check.call(s.scars.size() == 2 and s.scars[1] == {"by": "moss", "at": "face", "side": 1}, "Old Moss's is another kind, on its face: %s" % [s.scars])
	s.sleep()
	s.pet.f.hp = 5.0
	s.mine = true
	check.call(s.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))) and s.scars.size() == 2 and s.pet.b.scars == s.scars, "both are saved")
	check.call(s.from_dict(kept) and s.scars == one and s.pet.b.scars == one, "closed on the card: it had already happened, once")
	kept["forest"].erase("scars")
	check.call(s.from_dict(kept) and s.scars.is_empty(), "an older save has none")
	kept["forest"]["scars"] = [3, {"by": "zebra", "at": "face", "side": 1}, {"by": "boar", "at": "nose", "side": 1}, {"by": "boar", "at": "face", "side": 0.5}, one[0], one[0]]
	check.call(s.from_dict(kept) and s.scars == one, "nonsense is left out, and nothing is there twice: %s" % [s.scars])
	kept["forest"]["scars"] = "none"
	check.call(s.from_dict(kept) and s.scars.is_empty(), "not even a list")
	s.reset()
	check.call(s.scars.is_empty() and s.pet.b.scars.is_empty() and s.pet.b._mats.all(func(m: ShaderMaterial) -> bool: return not m.get_shader_parameter("scars")), "a new Forest starts without")
	var all := []
	for i in 14:
		all = Scars.add(all, "moss" if i % 2 else "boar", ["legs", "neck", "claws", ""][i % 4], 1)
	check.call(all.size() == Scars.MOST and Scars.clean(all) == all, "ten places, and then there's no room: %d" % all.size())
	var skin: ArrayMesh = s.pet.b.body.mesh
	for sc: Dictionary in all:                              # on the skin, on its own side, and the cut runs along it
		var at := Scars.seat(sc.at, sc.side, skin, s.pet.b._rest)
		check.call(at[0].x * sc.side > 0.01 and absf(at[1].dot(at[2])) < 0.01 and absf(at[1].length() - 1.0) < 0.01, "%s %d is on it: %s" % [sc.at, sc.side, at])
	const Recipe = preload("res://scripts/pets/pet_recipe.gd")
	const Made = preload("res://scripts/pets/made_pet.gd")
	var grown: Resource = Made.data(Made.Maker.build(Recipe.fresh(["wolf", "croc"], "wolf", "croc"), 1.55))
	var rest := {}
	for i in grown.bone_names.size():
		rest[grown.bone_names[i]] = grown.bone_pos[i]
	var a: Array = grown.mesh.surface_get_arrays(0)
	var small: PackedVector3Array = a[Mesh.ARRAY_VERTEX]              # made to fit after it had grown, like the tall ones are
	for i in small.size():
		small[i] *= 0.5
	a[Mesh.ARRAY_VERTEX] = small
	var fitted := ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Made.F4 << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Made.F4 << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Made.F4 << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (Made.F4 << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT))
	fitted.surface_set_name(0, "body")
	var half := {}
	for b: String in rest:
		half[b] = rest[b] * 0.5
	var was: Array = Scars.lay(all, grown.mesh, rest, Made.TURN)
	var now: Array = Scars.lay(all, fitted, half, Made.TURN)
	for i in all.size():
		check.call(absf(was[2][i].w - 1.0) < 0.01 and absf(now[2][i].w - 2.0) < 0.02, "%s: the skin knows it was twice as big: %.2f, %.2f" % [all[i].at, was[2][i].w, now[2][i].w])
		check.call(Vector3(was[0][i].x, was[0][i].y, was[0][i].z).distance_to(Vector3(now[0][i].x, now[0][i].y, now[0][i].z)) < 0.25, "%s: and the scar is still in its place" % all[i].at)
	s.free()


## They pick it up and carry it. Nothing is decided on the way, and from every moment of it the morning is the same.
static func walk_home(check: Callable, on: Node) -> void:
	const Home = preload("res://scripts/walk_home.gd")
	var g := scene(on, "walk_home")
	var s: Node = g.sim
	for skip: float in [INF, 0.0, 3.2, 6.0]:
		s.hour = 14.0
		var day: int = s.day
		s.pet.at = Vector3(1.0, 0, -9.0) if skip != 6.0 else Map.TREE + Vector3(-5.0, 0, 3.0)
		s.boar_mood = "fight"
		lose(s, s.hog, "claws", 0.3)
		g._process(TICK)
		var before := JSON.stringify(s.to_dict())
		var from: Vector3 = s.pet.at
		g._card(false, [1, 0])
		g._carry()
		var t := 0.0
		var high := 0.0
		var held := 0.0
		while g._home != null and t < 30.0 and t < skip:
			g._process(0.05)
			t += 0.05
			if g._home != null and g._home.t > Home.COME + Home.KNEEL + Home.STAY + Home.UP and not g._home.off:
				high = maxf(high, s.pet.b.air)
				held = maxf(held, s.pet.b.ball(["mid", Vector3.ZERO, 0.0]).distance_to(g.person.cradle()))
			if g._home != null and JSON.stringify(s.to_dict()) != before:
				check.call(false, "nothing is decided on the way home, %.1f s in" % t)
				break
		if skip == INF:
			check.call(absf(t - Home.whole()) < 0.2, "it's over by itself, after %.1f s" % t)
			check.call(high > 0.4 and held < 0.35, "your pet is up in their arms: %.2f m up, never more than %.2f m from them" % [high, held])
			check.call(g._yaw != s.pet.face + 0.25 and g._see > 0.0, "and in the morning the picture starts on the scar")
		else:
			check.call(g._home != null, "still on the way")
			var skip_button: Button = g._skip_btn
			skip_button.pressed.emit()
			skip_button.pressed.emit()      # a second event queued on the same frame cannot advance another day
		check.call(g._home == null and s.over == "" and s.day == day + 1 and Map.at_home(s.pet.at), "skipped at %s: morning at home" % skip)
		check.call(g.person.kneel == 0.0 and g.person.arms == 0.0 and s.pet.b.move == "" and s.pet.b.air == 0.0 and g._hud.visible and g._skip_btn == null, "and everybody on their own feet")
		check.call(from.distance_to(Map.HOME) > 8.0, "it was a way off")
		g._asleep_ms = 0
	done(g)


static func reopen(on: Node, g: Node) -> Node:
	g.free()
	g = load("res://scenes/forest.tscn").instantiate()
	on.add_child(g)
	g.set_process(false)
	return g


## Every place in there, all the way down.
static func places(d: Dictionary, way := []) -> Array:
	var out := []
	for k: String in d:
		out.append(way + [k])
		if d[k] is Dictionary:
			out.append_array(places(d[k], way + [k]))
	return out


## In a browser: he yields, the card still says it's saving, and the tab is closed. The file never got there. The win did, and what he has to say about it
## (Vig's play of PR 23). START OVER still means it.
static func win_outlives_the_tab(check: Callable, on: Node, web: RefCounted) -> void:
	const Kept = preload("res://scripts/kept.gd")
	var F := load("res://scripts/forest.gd")
	Kept.page = web
	var g := scene(on, "tab")
	var had := FileAccess.get_file_as_string(F.forest_path)              # all the browser ever got
	OS.delay_msec(5)
	g.sim._moss_fight(false)
	g.sim.moss.f.hp = 1.0
	g.sim._start(g.sim.pet, "bite", "live", 0.2)
	g.sim._land(g.sim.pet, {"part": "", "at": g.sim.moss.at})
	for i in 40:
		g._process(TICK)
	check.call(g.sim.mine and g.sim.wins == 1 and g.kept.state() == Kept.PENDING, "he's beaten, and it's still saving")
	web.tired = true                                                     # a slow browser: it's asked for too long, but the small storage has the win (Vig, PR 23)
	check.call(g.kept.state() == Kept.NO and g.save_words() == g.SAVE_WORDS[Kept.YES], "so nobody says it's lost: " + g.save_words())
	var mine: Dictionary = web.notes.duplicate()
	web.notes = {}
	check.call(g.save_words() == g.SAVE_WORDS[Kept.NO], "but with nothing held it says so: " + g.save_words())
	web.notes = {Kept.note(F.forest_path, F.Store.FOREST_VERSION): "0" + mine.values()[0]}
	check.call(g.save_words() == g.SAVE_WORDS[Kept.NO], "nor does a broken copy count: " + g.save_words())
	web.notes = mine
	web.tired = false
	var path: String = F.forest_path
	g.free()
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(had)
	f.close()
	F.forest_path = path
	g = load("res://scenes/forest.tscn").instantiate()
	on.add_child(g)
	g.set_process(false)
	check.call(g.sim.mine and g.sim.wins == 1 and g.sim.fights == 1 and g.sim.story.owed == "ruled", "you come back and the Forest is yours: %s, %d won, owed '%s'" % [g.sim.mine, g.sim.wins, g.sim.story.owed])
	check.call(F._read()["forest"]["forest"]["mine"] == true and FileAccess.get_file_as_string(path) != had, "and the file has caught up")
	var c := ConfigFile.new()
	for again in 2:
		g.free()
		g = load("res://scenes/forest.tscn").instantiate()
		on.add_child(g)
		g.set_process(false)
		c.load(F.tally_path)
		check.call(g.sim.mine and g.sim.wins == 1 and g.sim.fights == 1 and g.sim.story.owed == "ruled" and c.get_value("forest", "won", 0) == 1, "and again: still one win")
	var good := FileAccess.get_file_as_string(path)
	var newer: Dictionary = JSON.parse_string(good)
	var later := newer.duplicate(true)                                  # what a copy that got ahead of the file looks like
	later["_saved_at"] = newer["_saved_at"] + 60.0
	later["forest"]["pet"]["hp"] = 12.5
	Kept.hold(path, JSON.stringify(later), F.Store.FOREST_VERSION)
	check.call(F._read() == later, "a newer copy is used")
	var raw: String = web.held(Kept.note(path, F.Store.FOREST_VERSION))
	var broken := []
	for way: Array in places(later):                                    # any one thing in it gone or changed, down to the last number, under its old fingerprint
		for gone: bool in [true, false]:
			var d := later.duplicate(true)
			var at: Dictionary = d
			for k: String in way.slice(0, -1):
				at = at[k]
			if gone:
				at.erase(way[-1])
			else:
				at[way[-1]] = "x"
			broken.append([raw.get_slice("\n", 0) + "\n" + JSON.stringify(d), "%s %s" % ["/".join(way), "gone" if gone else "changed"]])
	for junk: String in ["", "{", "[1]", "{}", JSON.stringify(later), raw.left(-1), raw + " ", raw.substr(1), "{\"_version\": 2, \"_saved_at\": 99999999999}",
			"{\"_version\": 2, \"_saved_at\": 99999999999, \"forest\": {}}"]:
		broken.append([junk, "nonsense: " + junk.left(60)])
	check.call(broken.size() > 80, "every place was tried: %d" % broken.size())
	for b: Array in broken:
		web.hold(Kept.note(path, F.Store.FOREST_VERSION), b[0])
		check.call(F._read() == newer and FileAccess.get_file_as_string(path) == good, "never a broken one: " + b[1])
	for text: String in ["{\"_version\": 2, \"_saved_at\": 99999999999}", "{\"_version\": 2, \"_saved_at\": 99999999999, \"forest\": {}}"]:
		Kept.hold(path, text, F.Store.FOREST_VERSION)
		check.call(F._read() == newer, "nor one that opens nothing, fingerprint and all")
	web.hold(Kept.note(path, F.Store.FOREST_VERSION), broken[int(broken.size() * 0.5)][0])                    # open it like that: the good one is what you get, all of it
	g = reopen(on, g)
	check.call(JSON.parse_string(FileAccess.get_file_as_string(path))["forest"] == newer["forest"], "a broken copy opens the good file and nothing in it changes")
	later["_saved_at"] = newer["_saved_at"] - 60.0
	Kept.hold(path, JSON.stringify(later), F.Store.FOREST_VERSION)
	check.call(F._read()["forest"] == newer["forest"], "an older one is never used")
	# Another version of the game, in another tab: nothing this one does, now or half way through anything, touches what's held there, and it never reads it.
	later["_saved_at"] = newer["_saved_at"] + 60.0
	later["_version"] = 99.0
	Kept.hold(path, JSON.stringify(later), 99)
	var theirs := Kept.note(path, 99)
	var ours := Kept.note(path, F.Store.FOREST_VERSION)
	raw = web.held(theirs)
	check.call(ours != theirs and raw != "" and F._read()["forest"] == newer["forest"], "a newer game's copy isn't read")
	web.touched.clear()
	g = reopen(on, g)
	g.checkpoint()
	web.full = true
	g.checkpoint()                                                       # no room: the note stays as it was, and you play on
	web.full = false
	g.checkpoint()
	check.call(Kept.held(path, F.Store.FOREST_VERSION) == FileAccess.get_file_as_string(path), "ours is held")
	Kept.hold(path, "", F.Store.FOREST_VERSION)                                                # START OVER
	check.call(web.held(ours) == "" and web.held(theirs) == raw and web.touched.keys() == [ours], "saving and starting over write to one name only: %s" % [web.touched.keys()])
	g.checkpoint()
	var f2 := FileAccess.open(path, FileAccess.WRITE)
	f2.store_string("{cut sho")
	f2.close()
	check.call(F.saved() and F._read()["forest"]["forest"]["mine"] == true, "and when it's the file that's broken, the copy opens")
	newer = JSON.parse_string(Kept.held(path, F.Store.FOREST_VERSION))
	Kept.hold(path, JSON.stringify(newer), F.Store.FOREST_VERSION)
	var t: Node = load("res://scenes/title.tscn").instantiate()
	on.add_child(t)
	check.call(F.saved(), "the title knows about it")
	t.free()
	Kept.hold(path, "", F.Store.FOREST_VERSION)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	check.call(not F.saved(), "and not once it's gone")
	Kept.page = null
	done(g)


## The save already contains tomorrow. Closing in the middle must not add a second morning or tally.
static func scar_morning(check: Callable, on: Node) -> void:
	const Scars = preload("res://scripts/scars.gd")
	const F = preload("res://scripts/forest.gd")
	for capped in [false, true]:
		var g := scene(on, "scar_morning")
		var s: Node = g.sim
		if capped:
			for i in Scars.MOST:
				s.scars = Scars.add(s.scars, "boar", "legs", 1)
			s.pet.b.wear_scars(s.scars)
		var day: int = s.day
		var fights: int = s.fights
		var wins: int = s.wins
		s.hour = 14.0
		s.boar_mood = "fight"
		lose(s, s.hog, "legs", -0.4)
		check.call(g._forget(), "the loss is saved before carry")
		g._carry()
		for i in 118:
			g._process(0.05)
		check.call(g._home != null and g.checkpoint(), "app closes while carried")
		var saved: Dictionary = F._read().forest
		check.call(saved.forest.day == day + 1 and saved.forest.fights == fights + 1 and saved.pet.hp == s.pet.f.max_hp, "saved as a single healed morning")
		if capped:
			g._skip_btn.pressed.emit()
			check.call(g._see == 0.0 and g._new_scar.is_empty(), "a full skin gets no new close-up")
		g = reopen(on, g)
		s = g.sim
		check.call(s.day == day + 1 and s.hour == s.MORNING and Map.at_home(s.pet.at) and s.over == "", "one morning at home")
		check.call(s.scars.size() == (10 if capped else 1) and s.pet.b.scars == s.scars, "healed on restart")
		check.call(s.fights == fights + 1 and s.wins == wins, "no extra reward")
		g.checkpoint()
		var tally := ConfigFile.new()
		check.call(tally.load(F.tally_path) == OK and tally.get_value("forest", "all", -1) == fights + 1 and tally.get_value("forest", "won", -1) == wins, "one tally after restart")
		done(g)


## Both detail levels, with an actual v2 body instead of a legacy recipe silently falling back.
static func hand_scars(check: Callable, on: Node) -> void:
	const Own = preload("res://scripts/pets/my_pet.gd")
	const Made = preload("res://scripts/pets/made_pet.gd")
	const Scars = preload("res://scripts/scars.gd")
	var old := Own.path
	Own.let_go()
	Own.path = "user://scar_fixture.json"
	for lead: String in ["fox", "giraffe", "shark", "snake", "octopus", "owl"]:
		var guest := "owl" if lead == "fox" else "fox"
		var r := Own.Recipe.fresh([lead, guest], lead, lead)
		check.call(r.v == 2 and Own.Recipe.store(r, Own.path), "kept v2 " + lead)
		var g := scene(on, "scar_" + lead)
		var s: Node = g.sim
		var b: Node = s.pet.b
		check.call(b._by_hand, "hand-shaped " + lead)
		var body: Array = b.body.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = body[Mesh.ARRAY_VERTEX]
		var rest: PackedFloat32Array = body[Mesh.ARRAY_CUSTOM0]
		for tier in [0, 2]:
			b.set_detail(tier)
			s.hour = 14.0
			s.boar_mood = "fight"
			lose(s, s.hog, "legs", 0.5)
			g._carry()
			for tick in 110: g._process(0.05)
			var gap: float = b.ball(["mid", Vector3.ZERO, 0.0]).distance_to(g.person.cradle())
			check.call(b.detail == tier and b.move == "carried" and gap < 0.35, "in arms " + lead + " " + str(gap))
			g._skip_btn.pressed.emit()
			b.set_detail(tier)
			var which: Dictionary = s.scars.back()
			var sample := Scars.seat(which.at, which.side, b.body.mesh, b._rest)
			check.call(sample[0].is_finite() and sample[3].is_finite() and is_finite(sample[4]) and sample[4] > 0.0, "finite seat " + lead)
			var vertex := vertices.find(sample[0])
			check.call(vertex >= 0 and Vector3(rest[vertex*4], rest[vertex*4+1], rest[vertex*4+2]) == sample[3], "real CUSTOM0 sample " + lead)
			var target: Vector3 = b.scar_point(which)
			var aim: Vector3 = g.cam.global_position.direction_to(target)
			check.call(target.is_finite() and not sample[5].is_empty() and aim.dot(-g.cam.global_basis.z) > 0.999, "camera tracks the skinned cut " + lead)
			var skin := false
			for mat: ShaderMaterial in b._mats:
				if mat.shader == Made.HAND_PET:
					skin = true
					check.call(mat.shader.code.contains("scarred(c, cut") and mat.get_shader_parameter("scars") == s.scars.size(), "hand shader " + lead)
					var a: Vector4 = mat.get_shader_parameter("scar_at")[s.scars.size() - 1]
					check.call(Vector3(a.x, a.y, a.z).is_equal_approx(sample[3]), "same rest position " + lead)
				else:
					check.call(mat.get_shader_parameter("scars") == null, "no scar parameter on hard parts " + lead)
			check.call(skin and g._see > 0.0, "morning close-up " + lead)
			print("SCAR ", lead, " tier ", tier, " hold gap ", gap, " scale ", sample[4])
			g._asleep_ms = 0
			s.step(TICK)
		done(g)
		Own.let_go()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Own.path))
	Own.path = old


## Drive the real damage path and result bookkeeping with a known last bite.
static func finish_boar(s: Node) -> void:
	s.boar_mood = "fight"
	s.hog.f.hp = 1.0
	s._start(s.pet, "bite", "live", 0.2)
	s._land(s.pet, {"part": "", "at": s.hog.at})
	s.step(TICK)


static func forest_powers(check: Callable, on: Node) -> void:
	var s := forest(on)
	var old: Dictionary = s.to_dict()
	old.forest.erase("lost_to")
	for n in [0, 1, 40]:
		for moss in [false, true]:
			old.forest.beaten = n
			old.forest.mine = moss
			for move: String in ["bite", "pounce", "strike", "dive"]:
				check.call(s.from_dict(old), "an earlier Forest still opens")
				s.boar_mood = "fight"
				s._start(s.pet, move, "live", 0.2)
				var hp: float = s.hog.f.hp
				s._land(s.pet, {"part": "", "at": s.hog.at})
				var extra := (2.0 if n > 0 and move == "pounce" else 0.5 if moss and move == "bite" else 0.0)
				var wanted: float = s.t.n("pet", move, "dmg") + extra
				check.call(is_equal_approx(hp - s.hog.f.hp, wanted), "%s after %d boars, Moss %s should do %.2f" % [move, n, moss, wanted])
	s.reset()
	finish_boar(s)
	for i in 5:
		s.step(TICK)
	check.call(s.beaten == 1 and not s.mine and s.fights == 1 and s.wins == 1, "first boar grants a power once, never the Forest")
	s.sleep()
	s.step(TICK)
	s.boar_mood = "fight"
	lose(s, s.hog, "legs", 0.4)
	check.call(s.to_dict().forest.get("lost_to", "") == "" and s.beaten == 1, "no land to lose before Old Moss")
	s.free()


static func reclaim_forest(check: Callable, on: Node) -> void:
	var g := scene(on, "reclaim")
	var s: Node = g.sim
	s._moss_fight(false)
	s.moss.f.hp = 1.0
	s._start(s.pet, "bite", "live", 0.2)
	s._land(s.pet, {"part": "", "at": s.moss.at})
	s.step(TICK)
	check.call(s.mine and s.beaten == 0 and g.checkpoint(), "the ruler can yield before the first boar win")
	g = reopen(on, g)
	s = g.sim
	s.story.owed = ""
	s.story.said["ruled"] = 1
	var before: int = s.fights
	for i in 2:
		s.hour = 9.0
		s.boar_mood = "fight"
		lose(s, s.hog, "legs", 0.4)
		check.call(g._forget() and s.to_dict().forest.get("lost_to") == "boar", "the result already records the boar's claim")
		g._carry()
		g._process(0.1)
		g = reopen(on, g)
		s = g.sim
		check.call(s.mine and s.moss.b.shown_broken.has("antlers") and s._moss_senses() == 0.0, "Old Moss has yielded forever")
		check.call(s.fights == before + i + 1 and s.day == i + 2 and s.to_dict().forest.get("lost_to") == "boar", "one morning per loss, one Forest to reclaim")
		check.call(s.story.owed == "lost" and s.story.said.get("ruled") == 1, "the first victory is never retold")
		g.pause()
		var labels: Array = g._sheet.find_children("*", "Label", true, false).map(func(l): return l.text)
		check.call(labels.has("Beat the boar to win back the Forest.") and labels.has("Stronger moves  ·  BITE"), "a returning player still sees the goal and the permanent power")
		g.resume()
		s.hog.face = 0.0
		s.hog.at = Vector3(0, 0, -10)
		s.pet.at = Vector3(0, 0, -14)
		s.notice = 1.0
		s.step(TICK)
		check.call(s.boar_mood == "fight", "its new holder stands its ground")
	finish_boar(s)
	check.call(g.checkpoint(), "reclaimed on the result card")
	g = reopen(on, g)
	s = g.sim
	check.call(s.mine and s.to_dict().forest.get("lost_to") == "" and s.beaten == 1 and s.boar_mood == "gone", "even the very first boar victory can reclaim it")
	check.call(s.fights == before + 3 and s.story.said.get("ruled") == 1 and s.scars.size() == 2, "no duplicate wins, no scars lost")
	var kept: Dictionary = s.to_dict()
	kept.forest.gone = false
	for bad in ["moss", "bat", 42, true, {}, null]:
		kept.forest.lost_to = bad
		s.from_dict(kept)
		check.call(s.to_dict().forest.get("lost_to", "") == "", "a damaged claim cannot lock you out")
	done(g)


static func legacy_note(check: Callable, on: Node, web: RefCounted) -> void:
	const F = preload("res://scripts/forest.gd")
	const Kept = preload("res://scripts/kept.gd")
	var g := scene(on, "previous")
	var path: String = F.forest_path
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	g.free()
	d._version = 1
	d.forest.forest.erase("lost_to")
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(d))
	Kept.page = web
	d._saved_at += 10.0
	d.forest.forest.mine = true
	d.forest.forest.beaten = 3
	var old := JSON.stringify(d)
	Kept.hold(path, old, 1)
	web.touched.clear()
	g = load("res://scenes/forest.tscn").instantiate()
	on.add_child(g)
	g.set_process(false)
	check.call(g.sim.mine and g.sim.beaten == 3, "the last v1 browser win is kept ahead of a stale file")
	check.call(Kept.held(path, 1) == old and web.touched.keys() == [Kept.note(path, 2)], "v2 writes only its own name")
	check.call(F._read().get("_version") == 2, "a successful save migrates it once")
	OS.delay_msec(5)
	F.forget_note()
	check.call(not F.saved(), "START OVER beats a stale file awaiting browser sync")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	check.call(not F.saved() and Kept.held(path, 1) == old, "START OVER never revives or edits an old browser note")
	OS.delay_msec(5)
	g.sim.reset()
	check.call(g.checkpoint() and F.saved() and not F._read().forest.forest.mine, "a new Forest replaces the reset receipt")
	web.notes.erase(Kept.note(path, 2))
	check.call(not F._read().forest.forest.mine, "a v2 file never imports an old win again, even with no space for a note")
	Kept.page = null
	done(g)


## The older tab saved last. The new version's loss, territory and tally must survive reopening twice.
static func late_forest_write(check: Callable, on: Node, web: RefCounted) -> void:
	const F = preload("res://scripts/forest.gd")
	const K = preload("res://scripts/kept.gd")
	K.page = web
	var g := scene(on, "older_tab")
	var path: String = F.forest_path
	var late: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	late._version = 1
	late._saved_at += 3600.0
	late.forest.forest.erase("lost_to")
	late.forest.forest.mine = true
	late.forest.forest.beaten = 1
	g.sim.mine = true
	g.sim.story.said["ruled"] = 1    # the victory line was already told before this loss
	g.sim.beaten = 4
	g.sim.fights = 5
	g.sim.wins = 5
	g.sim.boar_mood = "fight"
	lose(g.sim, g.sim.hog, "legs", -0.4)
	check.call(g.checkpoint(), "v2 defeat saved")
	var v2: Dictionary = JSON.parse_string(K.held(path, 2))
	var old := JSON.stringify(late)
	K.hold(path, old, 1)
	web.touched.clear()
	for i in 2:
		FileAccess.open(path, FileAccess.WRITE).store_string(old)
		var latest: Dictionary = JSON.parse_string(K.held(path, 2))
		check.call(F._read() == latest and latest.forest.forest == v2.forest.forest, "later v1 disk cannot beat v2 note on read %d" % i)
		g = reopen(on, g)
		var state: Dictionary = g.sim.to_dict().forest
		check.call(state.get("lost_to") == "boar" and state.scars.size() == 1 and state.fights == 6 and state.wins == 5 and state.beaten == 4,
			"reopening repairs the old tab's file without replacing v2 results")
		check.call(JSON.parse_string(FileAccess.get_file_as_string(path))._version == 2 and K.held(path, 1) == old and web.touched.keys() == [K.note(path, 2)], "only v2 repaired")
	F.forget_note()
	FileAccess.open(path, FileAccess.WRITE).store_string(old)
	check.call(not F.saved(), "a later old file cannot override the verified reset either")
	g = reopen(on, g)
	check.call(not g.sim.mine and g.sim.beaten == 0 and g.sim.scars.is_empty() and g.sim.day == 1, "a new game inherits no powers, scars or land")
	K.page = null
	done(g)


static func refused_forest_migration(check: Callable, on: Node, web: RefCounted) -> void:
	const F = preload("res://scripts/forest.gd")
	const K = preload("res://scripts/kept.gd")
	var g := scene(on, "refused_migration")
	var path: String = F.forest_path
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	d._version = 1
	d.forest.forest.erase("lost_to")
	var old := JSON.stringify(d)
	FileAccess.open(path, FileAccess.WRITE).store_string(old)
	d._saved_at += 60.0
	d.forest.forest.beaten = 3
	K.page = web
	var last := JSON.stringify(d)
	K.hold(path, last, 1)
	web.full = true
	g = reopen(on, g)
	check.call(g.sim.beaten == 3 and g.save_failed and g.save_words().contains("browser storage") and not g.checkpoint(), "no v2 readback means migration is still pending")
	check.call(FileAccess.get_file_as_string(path) == old and K.held(path, 2) == "" and K.held(path, 1) == last, "failed migration preserves both v1 copies")
	web.full = false
	check.call(g.checkpoint() and not g.save_failed and K.held(path, 2) == FileAccess.get_file_as_string(path), "retry has a verified v2 snapshot")
	check.call(F._read().forest.forest.beaten == 3 and K.held(path, 1) == last, "retry recovered the last legacy win")
	K.page = null
	done(g)


## Drive the actual confirmation button. A refused reset must not clear even the first file or open the interview.
static func refused_forest_reset(check: Callable, on: Node, web: RefCounted) -> void:
	const F = preload("res://scripts/forest.gd")
	const K = preload("res://scripts/kept.gd")
	const Pet = preload("res://scripts/pets/my_pet.gd")
	const NewPet = preload("res://scripts/new_pet.gd")
	var fight_path: String = F.save_path
	var g := scene(on, "refused_reset")
	var path: String = F.forest_path
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	d._version = 1
	d.forest.forest.erase("lost_to")
	d.forest.forest.mine = true
	d.forest.forest.beaten = 2
	var old := JSON.stringify(d)
	FileAccess.open(path, FileAccess.WRITE).store_string(old)
	var previous := Pet.path
	Pet.path = "user://reset_pet.json"
	var t: Node = load("res://scenes/title.tscn").instantiate()
	on.add_child(t)
	check.call(Pet.Recipe.store(Pet.Recipe.fresh(["fox", "owl"], "fox", "fox"), Pet.path), "saved a pet")
	var files := [Pet.path, NewPet.DRAFT, F.save_path, path]
	for p: String in [NewPet.DRAFT, F.save_path]:
		FileAccess.open(p, FileAccess.WRITE).store_string('{"_version":1,"value":7}')
	var read_all := func() -> Array:
		return files.map(func(p): return FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else "")
	var before: Array = read_all.call()
	K.page = web
	K.hold(path, old, 1)
	web.touched.clear()
	web.full = true
	t._start_over()
	var yes: Button = t.find_children("*", "Button", true, false).filter(func(b): return b.text == "YES, START OVER")[0]
	yes.pressed.emit()
	check.call(before == read_all.call(), "reset refusal retained pet, draft, fight and Forest byte for byte")
	check.call(not on.get_node("/root/Loader").busy(), "no new animal can inherit that v1 Forest")
	check.call(t.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and l.text.contains("Couldn't start over")), "the player sees a storage refusal")
	check.call(web.touched.keys() == [K.note(path, 2)] and K.held(path, 1) == old and K.held(path, 2) == "", "legacy tab unchanged and no phantom marker")
	K.page = null
	t.free()
	for p: String in files:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	Pet.path = previous
	F.save_path = fight_path
	done(g)


## A disk acknowledgement is insufficient. The v1 tab may still flush to that same file.
static func commit_before_count(check: Callable, on: Node, web: RefCounted) -> void:
	const F = preload("res://scripts/forest.gd")
	const K = preload("res://scripts/kept.gd")
	K.page = web
	var g := scene(on, "commit")
	var path: String = F.forest_path
	var older: Dictionary = JSON.parse_string(K.held(path, 2))
	older._version = 1
	older._saved_at += 3600.0
	older.forest.forest.erase("lost_to")
	var late := JSON.stringify(older)
	K.hold(path, late, 1)
	g.sim.mine = true
	g.sim.beaten = 3
	g.sim.fights = 4
	g.sim.wins = 4
	check.call(g.checkpoint(), "N is committed")
	var n := K.held(path, 2)
	var tally := FileAccess.get_file_as_string(F.tally_path)
	g.sim.boar_mood = "fight"
	lose(g.sim, g.sim.hog, "legs", -1.0)
	web.full = true
	var ok: bool = g.checkpoint()
	web.lands(path)
	check.call(not ok and g.save_failed and g.save_words() != "Saved.", "N+1 refused even if the file lands")
	check.call(FileAccess.get_file_as_string(path) == n and K.held(path, 2) == n, "a refused update never replaces N")
	check.call(FileAccess.get_file_as_string(F.tally_path) == tally, "no tally before commit")
	FileAccess.open(path, FileAccess.WRITE).store_string(late)
	check.call(F._read() == JSON.parse_string(n), "late tab preserves the last acknowledged Forest")
	web.full = false
	check.call(g.checkpoint(), "same loss retried")
	var latest := K.held(path, 2)
	FileAccess.open(path, FileAccess.WRITE).store_string(late)
	g = reopen(on, g)
	check.call(latest != n and g.sim.lost_to == "boar" and g.sim.beaten == 3 and g.sim.scars.size() == 1 and g.sim.fights == 5, "late v1 cannot replace accepted N+1")
	var c := ConfigFile.new()
	c.load(F.tally_path)
	check.call(c.get_value("forest", "all", -1) == 5 and c.get_value("forest", "won", -1) == 4, "retry repaired the tally once")
	K.page = null
	done(g)


## Simulate a tab killed between file clears. Reopening must finish the reset before it can expose a pet.
static func reset_barrier(check: Callable, on: Node, web: RefCounted) -> void:
	const F = preload("res://scripts/forest.gd")
	const K = preload("res://scripts/kept.gd")
	const P = preload("res://scripts/pets/my_pet.gd")
	const N = preload("res://scripts/new_pet.gd")
	var previous: String = P.path
	var fight: String = F.save_path
	var g := scene(on, "barrier")
	P.path = "user://barrier-pet.json"
	var path: String = F.forest_path
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	old._version = 1
	old._saved_at += 3600.0
	old.forest.forest.mine = true
	old.forest.forest.beaten = 7
	var late := JSON.stringify(old)
	K.page = web
	K.hold(path, late, 1)
	var t: Node = load("res://scenes/title.tscn").instantiate()
	on.add_child(t)
	check.call(P.Recipe.store(P.Recipe.fresh(["fox", "owl"], "fox", "fox"), P.path), "old pet")
	var pet := FileAccess.get_file_as_string(P.path)
	# A blocked draft clear after commitment must not offer KEEP or the underlying title.
	var obstacle := ProjectSettings.globalize_path(N.DRAFT)
	if FileAccess.file_exists(N.DRAFT):
		DirAccess.remove_absolute(obstacle)
	check.call(DirAccess.make_dir_absolute(obstacle) == OK, "test directory in place of the draft")
	t._start_over()
	for b: Button in t.find_children("*", "Button", true, false):
		if b.text == "YES, START OVER":
			b.pressed.emit()
	var pending: Dictionary = JSON.parse_string(K.held(path, 2))
	check.call(pending.get("pending", false) and not on.get_node("/root/Loader").busy(), "reset intent held during refusal")
	var buttons := func(node: Node) -> Array:
		return node.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree()).map(func(b): return b.text)
	check.call(buttons.call(t) == ["RETRY RESET"], "no KEEP or play behind a partial clear")
	t.free()
	DirAccess.remove_absolute(obstacle)
	FileAccess.open(P.path, FileAccess.WRITE).store_string(pet)
	FileAccess.open(N.DRAFT, FileAccess.WRITE).store_string('{"old":"draft"}')
	FileAccess.open(path, FileAccess.WRITE).store_string(late)
	t = load("res://scenes/title.tscn").instantiate()
	on.add_child(t)
	check.call(buttons.call(t).is_empty() and not F.saved(), "cold recovery blocks the menu before warming old data")
	check.call(not g.checkpoint(), "a scene from before the reset cannot overwrite the intent")
	var waiting := []
	for key: String in web.asked:
		if key.begins_with("reset"):
			waiting.append(key)
	check.call(waiting.size() == 4, "all four files need fresh browser proof")
	if waiting.size() == 4:
		web.stored = {"at": 9999999999999, "text": "{}"}
		web.asked[waiting.back()][2] = 99999999999999
		t._process(TICK)
		check.call(not on.get_node("/root/Loader").busy() and JSON.parse_string(K.held(path, 2)).pending, "three acknowledgements cannot release the interview")
		web.asked[waiting.back()][2] = 0
		web.full = true
		t._process(TICK)
		check.call(buttons.call(t) == ["RETRY RESET"] and JSON.parse_string(K.held(path, 2)).pending, "refused final commit stays recoverable")
	t.free()
	K.page = null
	for file: String in [N.DRAFT, P.path, F.save_path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	P.let_go()
	P.path = previous
	F.save_path = fight
	done(g)


## The stream is optional. Pick a fight with a ready move, never by just wading or dodging.
static func _river(s: Node, gap := 1.9) -> void:
	var at := Vector3(-6, 0, Map.stream(-6))
	s.pet.at = at + Vector3.RIGHT * gap
	s.pet.face = PI * 0.5
	s.hog.at = Map.DEN
	s.stick = Vector2.ZERO
	s._show(s.pet, 0.0)
	s.press("pounce")
	s.step(TICK)


static func river_fight(check: Callable, on: Node) -> void:
	var s := forest(on)
	_river(s)
	check.call(s.boar.who == "otter" and s.fighting(), "a ready attack in the water challenges the otter")
	if s.boar.who != "otter":
		s.free()
		return
	for pair: Array in [["pounce", "legs", "charge"], ["strike", "neck", "strike"], ["dive", "snout", "splash"]]:
		s.reset()
		s.pet.at = Vector3(-4.1, 0, Map.stream(-6))
		s.pet.face = PI * 0.5
		s._show(s.pet, 0.0)
		s.press(pair[0])
		var hit := ""
		for i in 38:
			s.events.clear()
			s.step(TICK)
			for e: Dictionary in s.events:
				if e.kind == "hit" and e.who == "pet":
					hit = e.part
			check.call(Map.wet(s.boar.at), "river leash during %s" % pair[0])
		check.call(hit == pair[1], "%s makes real contact with %s, got %s" % [pair[0], pair[1], hit])
		var it: Variant = s.boar
		s.begin(it, pair[2])
		it.f.parts[pair[1]] = 1.0
		s._start(s.pet, pair[0], "live", 0.1)
		s._land(s.pet, {"part": pair[1], "at": it.at})
		check.call(it.move == "stun" and not it.f.has_move(pair[2]) and it.f.has_move("shove"), "break cancels %s and leaves shove" % pair[2])
		for i in 120:
			s.step(TICK)
			check.call(it.move != pair[2], "a stopped move stays stopped")
	s.reset()
	s.pet.at = Vector3(-5.0, 0, Map.stream(-6))
	s.step(TICK)
	check.call(not s.fighting(), "wading is safe")
	s.press("dodge")
	s.step(TICK)
	check.call(not s.fighting(), "dodging is safe")
	s.reset()
	s.pet.at = Vector3(-6, 0, Map.stream(-6) + Map.WET + 0.1)
	s.press("bite")
	s.step(TICK)
	check.call(s.boar == s.hog and not s.fighting(), "bank attacks don't drag it ashore")
	s.reset()
	s.boar_mood = "fight"
	_river(s)
	check.call(s.boar == s.hog, "no theft of a running fight")
	s.reset()
	_river(s)
	s.pet.at = Map.HOME
	for i in 150:
		s.step(TICK)
	check.call(not s.fighting() and s.boar == s.hog and s.wins == 0, "retreat releases the camera with no prize")
	s.free()


static func river_progress(check: Callable, on: Node, web: RefCounted) -> void:
	const F = preload("res://scripts/forest.gd")
	const K = preload("res://scripts/kept.gd")
	K.page = web
	var g := scene(on, "river")
	var s: Node = g.sim
	var old: Dictionary = s.to_dict()
	old.forest.erase("otter_won")
	old.forest.erase("otter_gone")
	check.call(s.from_dict(old), "pre-river progress opens")
	s.mine = true
	s.beaten = 3
	s.story.said["ruled"] = 1
	_river(s)
	check.call(s.boar.who == "otter", "a ruler can still choose a water fight")
	if s.boar.who != "otter":
		K.page = null
		done(g)
		return
	lose(s, s.boar, "legs", 0.5)
	check.call(g.checkpoint() and s.lost_to == "otter", "loss recorded before carry")
	g = reopen(on, g)
	s = g.sim
	check.call(s.day == 2 and not s.holds_forest() and s.mine and s.beaten == 3 and s.scars.size() == 1 and s.scars[0].by == "otter", "one dawn, one scar, prior powers")
	check.call(s.fights == 1 and s.wins == 0 and not s.otter_won, "a loss gives no power")
	for i in 2:
		_river(s)
		s.boar.f.hp = 1.0
		for frame in 35:
			s.step(TICK)
		check.call(s.over == "won" and s.reclaimed == (i == 0) and s.holds_forest() and s.otter_won, "one reclaim from the right opponent")
		check.call(s.fights == 2 + i and s.wins == i + 1 and s.beaten == 3 and s.story._wait.all(func(w): return w[0] != "won"), "no boar win or duplicate reward")
		web.full = true
		check.call(not g.checkpoint() and g.save_failed, "refused river checkpoint")
		web.full = false
		check.call(g.checkpoint(), "retry kept")
		g = reopen(on, g)
		s = g.sim
		check.call(s.otter_won and s.otter_mood == "gone" and s.holds_forest(), "win outlives the result screen")
		for pair: Array in [["bite", 0.5], ["pounce", 2.0], ["strike", 1.5], ["dive", 0.0]]:
			s.pet.move = pair[0]
			check.call(is_equal_approx(s._damage(s.pet), s.t.n("pet", pair[0], "dmg") + pair[1]), "exactly one permanent bonus on " + pair[0])
		s.sleep()
		check.call(s.otter_mood == "swim", "returns in the morning")
	K.page = null
	done(g)


## In the clearing. Only a ready attack under the flying bat starts the encounter.
static func _under_bat(g: Node, hour := 22.0, move := "bite") -> void:
	var s: Node = g.sim
	s.hour = hour
	s.pet.at = Vector3(0, 0, 8.2)
	s.pet.face = 0.0
	s.hog.at = Map.DEN
	g.life.bat.position = Vector3(0, 3.1, 5.1)
	g.life.bat.visible = true
	s._show(s.pet, 0.0)
	if move != "":
		s.press(move)
	s.step(TICK)


static func night_counter(check: Callable, on: Node) -> void:
	var g := scene(on, "night_counter")
	var s: Node = g.sim
	_under_bat(g, 12.0)
	check.call(not s.fighting(), "no daytime attack")
	s.reset()
	_under_bat(g, 22.0, "dodge")
	check.call(not s.fighting(), "passing safely")
	s.reset()
	s.boar_mood = "fight"
	_under_bat(g)
	check.call(s.boar == s.hog, "one opponent")
	s.reset()
	_under_bat(g)
	check.call(s.fighting() and s.boar.who == "bat", "night attack engages the existing flier")
	if s.boar.who != "bat":
		done(g)
		return
	check.call(s.bat.b == g.life.bat and s.bat.b._wings.size() == 2, "one existing bat")
	for dodge in [false, true]:
		s.reset()
		_under_bat(g)
		var hp: float = s.pet.f.hp
		var frames := 0
		var face := 0.0
		var dodged := false
		for i in 105:
			if s.bat.move == "swoop" and s.bat.phase == "tell":
				if frames == 0:
					face = s.bat.face
					g._telegraph()
					check.call(g._mark.visible and g._tell.visible and g._tell.text == "SWOOP!", "line and warning")
				frames += 1
				check.call(is_equal_approx(face, s.bat.face) and s.pet.f.hp == hp, "no steering or damage during warning")
				if dodge and not dodged and s.bat.left < 0.24:
					s.stick = Vector2.RIGHT
					s.press("dodge")
					dodged = true
			s.step(TICK)
			if s.bat.phase == "rest" and s.bat.move == "swoop":
				break
		check.call(frames >= 28 and s.bat.phase == "rest", "long wind-up then a low opening")
		check.call(is_equal_approx(hp - s.pet.f.hp, 0.0 if dodge else s.t.bat_swoop_dmg), "side dodge avoids one swoop, dodge=%s" % dodge)
		s.stick = Vector2.ZERO
	s.reset()
	_under_bat(g)
	s.hour = s.DAWN - 0.0001
	s.step(TICK)
	check.call(s.boar == s.hog and not s.fighting() and s.fights == 0 and not s.bat_won, "dawn cancels without reward or loss")
	done(g)


static func night_progress(check: Callable, on: Node, web: RefCounted) -> void:
	const K = preload("res://scripts/kept.gd")
	K.page = web
	var g := scene(on, "night_progress")
	var s: Node = g.sim
	var old: Dictionary = s.to_dict()
	old.forest.erase("bat_won")
	old.forest.erase("bat_gone")
	check.call(s.from_dict(old), "older game opens")
	s.mine = true
	s.story.said["ruled"] = 1
	s.otter_won = true
	s.beaten = 3
	_under_bat(g)
	check.call(s.boar.who == "bat", "a ruler can challenge the bat")
	if s.boar.who != "bat":
		K.page = null
		done(g)
		return
	lose(s, s.bat, "claws", -0.2)
	check.call(s.lost_to == "bat" and not s.bat_won and g.checkpoint(), "lost to bat")
	g = reopen(on, g)
	s = g.sim
	check.call(s.day == 2 and s.fights == 1 and s.scars.size() == 1 and s.scars[0].by == "bat" and s.lost_to == "bat", "one loss, one scar, legitimate claim")
	finish_boar(s)
	check.call(s.lost_to == "bat" and not s.holds_forest(), "wrong opponent cannot reclaim")
	s.walk_on()
	s.sleep()
	for i in 2:
		_under_bat(g, 22.0, "dive")
		s.bat.f.parts.wings = 1.0
		for j in 45:
			s.step(TICK)
		check.call(s.bat.f.broken("wings") and not s.bat.f.has_move("swoop") and s.bat.f.has_move("shove"), "DIVE hits the wing root and grounds the bat")
		for j in 120:
			s.step(TICK)
			check.call(s.bat.move != "swoop", "no more swoops")
		s.bat.f.hp = 1.0
		s._start(s.pet, "bite", "live", 0.2)
		s._land(s.pet, {"part": "", "at": s.bat.at})
		s.step(TICK)
		check.call(s.bat_won and s.holds_forest() and s.reclaimed == (i == 0) and s.fights == 3 + i, "only the first reclaim")
		web.full = true
		check.call(not g.checkpoint() and g.save_failed, "refusal remains visible")
		web.full = false
		check.call(g.checkpoint(), "reward committed on retry")
		g = reopen(on, g)
		s = g.sim
		check.call(s.bat_won and s.bat_mood == "gone" and s.otter_won and s.mine and s.beaten == 4 and s.wins == i + 2, "new and earlier victories retained")
		s.pet.move = "dive"
		check.call(is_equal_approx(s._damage(s.pet), s.t.pet_dive_dmg + 2.0), "one DIVE upgrade")
		s.sleep()
	K.page = null
	done(g)


static func repeat_river_card(check: Callable, on: Node) -> void:
	var g := scene(on, "repeat_river")
	var s: Node = g.sim
	for i in 2:
		_river(s)
		s.otter.f.hp = 1.0
		for frame in 35:
			s.step(TICK)
		g._card(true, [])
		var words: Array = g._sheet.find_children("*", "Label", true, false).map(func(l): return l.text)
		check.call(words.has("STRIKE hits harder.") == (i == 0) and s.otter_won, "only first victory advertises new power")
		g._walk_on()
		s.sleep()
	var player: WeakRef = weakref(s.pet)
	done(g)
	check.call(player.get_ref() == null, "the Forest releases its combatants")
