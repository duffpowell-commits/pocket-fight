extends SceneTree
## Scripted evidence pass for tools/autoplay.sh. Seeded fixtures, never a player session.
## Every take runs all Forest ticks. Review movies sample each fifth tick at 6 Hz.
## Each movie uses a fresh temporary profile.
const F = preload("res://scripts/forest.gd")
const Pet = preload("res://scripts/pets/my_pet.gd")
const Quality = preload("res://scripts/quality.gd")
const Bot = preload("res://scripts/brawl_bot.gd")
const DT := 1.0 / 30.0
const PART := {"face": "neck", "shoulder": "claws"}
const SIZE := [Vector2i(1280, 720), Vector2i(390, 844)]

# Give the stock bot the usual read side. Route its decisions back through the touch pad.
class Hands extends Node:
	const Rules = preload("res://scripts/brawl_rules.gd")
	var pet: RefCounted
	var boar: RefCounted
	var stick := Vector2.ZERO
	var action := ""
	func press(move: String) -> void:
		action = move

var errors := 0
var game: Node
var hands := Hands.new()
var bot := Bot.new("good", 61)
var stick_down := false


func _initialize() -> void:
	root.add_child.call_deferred(hands)
	await process_frame
	var args := OS.get_cmdline_user_args()
	var profile := OS.get_environment("XDG_DATA_HOME")
	if args.size() != 5 or args[0] not in ["face", "shoulder", "otter", "bat"] or args[1] not in ["0", "2"] or args[2] not in ["wide", "portrait"] or args[3] not in ["trace", "frames", "review", "review-trace"]:
		_abort("expected case, tier, orientation, trace/frames and output folder")
		return
	var which := args[0]
	var tier := int(args[1])
	var size: Vector2i = SIZE[int(args[2] == "portrait")]
	var frames := args[3] in ["frames", "review"]
	var stride := 5 if args[3].begins_with("review") else 1
	if stride == 5 and args[2] == "wide":
		size = Vector2i(640, 360)
	var out := args[4]
	if frames and DisplayServer.get_name() == "headless":
		_abort("frames require a display")
		return
	if profile.is_empty() or not profile.is_absolute_path() or not OS.get_user_data_dir().begins_with(profile + "/") or not FileAccess.file_exists(profile.path_join(".forest-fixture")):
		_abort("use an isolated fixture profile")
		return
	if not out.is_absolute_path() or DirAccess.dir_exists_absolute(out) or DirAccess.make_dir_recursive_absolute(out) != OK:
		_abort("requires a new output folder")
		return
	var table := FileAccess.open(out.path_join("motion.csv"), FileAccess.WRITE)
	if table == null:
		_abort("trace unavailable")
		return
	table.store_line("tick,day,foe,move,phase,tell,pet,pet_hp,opponent_hp,broken,carrying,pet_air,black,hold,scars,lost_to,reclaimed,cues")
	root.size = size
	await process_frame
	seed(613)
	Quality.apply(self, tier)
	F.pretend()
	F.forest_path = "user://film_forest.json"
	Pet.path = "user://film_pet.json"
	if FileAccess.file_exists(F.forest_path) or not Pet.Recipe.store(Pet.Recipe.fresh(["fox", "owl"], "fox", "fox"), Pet.path):
		_abort("expected fresh v2 fixture")
		return
	if change_scene_to_file("res://scenes/forest.tscn") != OK:
		_abort("Forest unavailable")
		return
	await scene_changed
	game = current_scene
	game.set_process(false)
	await process_frame
	_setup(which, tier)
	_expect(game.upright() == (size.y > size.x) and game.sim.pet.b._by_hand, "orientation and hand-shaped fox/owl")
	print("SCRIPTED ", which, " tier=", tier, " size=", size, " frames=", frames, " positions/time seeded, ", "final hit injected" if PART.has(which) else "prior loss seeded, bot on touch controls")
	await _take(which, tier, size, out, frames, table, stride)
	table.close()
	game.queue_free()
	hands.queue_free()
	await process_frame
	root.get_node("Audio").hush()
	# Fixed FPS advances timers faster than the mixer. Let go on real time.
	var deadline := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < deadline:
		await process_frame
	print("FOREST FIXTURE ", "PASS" if errors == 0 else "FAIL", " ", which, " ", args[3])
	quit(int(errors > 0))


func _setup(which: String, tier: int) -> void:
	var s: Node = game.sim
	if not PART.has(which):
		var state: Dictionary = s.to_dict()
		state.forest.merge({"mine": true, "moss_met": true, "lost_to": which, "scars": [{"at": "thigh", "side": -1, "by": which}]}, true)
		game._begin(state)
		_expect(s.lost_to == which and not s.holds_forest(), "start with lost ground")
	game._most = tier
	game._dress()
	s.rng.seed = 61
	if PART.has(which):
		s.pet.at = Vector3(1, 0, -9)
		s.hog.at = s.pet.at + Vector3(0.6, 0, -2)
		s.wake(false)
		s.pet.face = 0.4
		game._yaw = 0.8
	elif which == "otter":
		s.pet.at = Vector3(-6, 0, s.Map.stream(-6)) + Vector3.RIGHT * 1.9
		s.pet.face = PI * 0.5
	else:
		s.hour = 22.0
		s.pet.at = Vector3(0, 0, 8.2)
		s.pet.face = 0.0
	game._settle()
	game.place.at(s.hour)
	game._camera(1.0, 1.0)


func _touch(index: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = down
	root.push_input(e, true)


func _drive(which: String, i: int) -> void:
	var s: Node = game.sim
	var pad: Control = game.pad
	hands.action = ""
	hands.stick = Vector2.ZERO
	if i == 24:
		if which == "bat":
			game.life.bat.position = Vector3(0, 3.1, 5.1)
			game.life.bat.show()
		hands.action = "dive" if which == "bat" else "pounce"
	elif s.boar.who == which and s.over == "" and i > 105:
		hands.pet = s.pet
		hands.boar = s.boar
		bot.think(hands, DT)
	var tf := pad.get_global_transform_with_canvas()
	if hands.stick != Vector2.ZERO:
		if not stick_down:
			_touch(0, tf * pad.home(), true)
			stick_down = true
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = tf * (pad.home() + hands.stick.rotated(game._yaw) * pad.RADIUS)
		root.push_input(e, true)
	elif stick_down:
		_touch(0, tf * pad.home(), false)
		stick_down = false
	if hands.action != "":
		var at: Vector2 = tf * pad.spot(hands.action)
		_expect(root.get_visible_rect().has_point(at), "move on screen")
		_touch(1, at, true)
		_touch(1, at, false)


func _click(text: String) -> bool:
	if game._sheet == null:
		return false
	for b: Button in game._sheet.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree() and not b.disabled:
			var at := b.get_global_rect().get_center()
			if not root.get_visible_rect().has_point(at):
				return false
			for down in [true, false]:
				var event := InputEventMouseButton.new()
				event.position = at
				event.global_position = at
				event.button_index = MOUSE_BUTTON_LEFT
				event.pressed = down
				root.push_input(event, true)
			return true
	return false


func _take(which: String, tier: int, size: Vector2i, out: String, frames: bool, table: FileAccess, stride: int) -> void:
	var s: Node = game.sim
	var carry := PART.has(which)
	var card := 0
	var tapped := -1
	var wake := -1
	var held := 0
	var lifted := 0.0
	var clear := 0
	var warning := "swoop" if which == "bat" else "strike"
	var told := -1
	var live := -1
	var dodged := false
	var counter := false
	var won := false
	var count := 0
	var samples := 0
	var limit := 1050 if stride == 1 else (600 if carry else 650)
	for i in limit:
		var sample := (i + 1) % stride == 0
		if carry and i == 30:
			s.pet.f.hp = 1
			s._start(s.hog, "shove", "live", 0.3)
			s._land(s.hog, {"part": PART[which], "at": s.pet.at + Vector3(0.3, 0.5, 0)})
		if not carry and tapped < 0:
			_drive(which, i)
		if game._sheet != null and tapped < 0:
			card += 1
			if card == 45:
				won = s.over == "won" and s.holds_forest() and s.reclaimed and s.first_power
				if _click("CARRY IT HOME" if carry else "KEEP GOING"):
					tapped = i
				else:
					_expect(false, "result button not tappable")
					break
		game._last_us = 0 # fixed tier, no speed inference
		game._process(DT)
		var dark: float = game._dark.modulate.a if is_instance_valid(game._dark) else 0.0
		var tell: String = game._tell.text if game._tell.visible else ""
		if game._home != null:
			held += 1
			lifted = maxf(lifted, s.pet.b.air)
		if s.day == 2:
			if wake < 0:
				wake = i
			if sample and game._seeing() == 1.0 and dark <= 0.001:
				clear += 1
		var words := PackedStringArray()
		for f: Array in game._floats:
			if f[0].visible:
				words.append(f[0].text)
		if s.boar.who == which:
			_expect(s.boar.b.detail == tier and (which != "bat" or not words.has("SNOUT")), "opponent detail and cues")
		if sample and s.boar.who == which:
			if s.boar.move == warning:
				if told < 0 and s.boar.phase == "tell" and game._mark.visible and tell == game.TELL_WORDS[warning]:
					told = i
				if live < 0 and s.boar.phase == "live":
					live = i
			dodged = dodged or (s.pet.move == "dodge" and words.has("CLOSE!"))
			counter = counter or s.boar.f.broken("wings" if which == "bat" else "legs")
		_expect(s.pet.b.detail == tier, "player detail")
		table.store_csv_line(PackedStringArray([i, s.day, s.boar.who, s.boar.move, s.boar.phase, tell, s.pet.move, s.pet.f.hp, s.boar.f.hp, str(s.boar.f.broken_parts()), int(game._home != null), s.pet.b.air, dark, game._seeing(), s.scars.size(), s.lost_to, s.reclaimed, " ".join(words)]))
		count += 1
		# The 30 Hz scene step and input stream stay continuous between displayed poses.
		if not sample:
			continue
		if frames:
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			if image == null or image.get_size() != size or image.save_jpg(out.path_join("%05d.jpg" % samples), 0.95) != OK:
				_expect(false, "missing or wrong-sized frame %d" % i)
				return
		samples += 1
		await process_frame
		if (wake >= 0 and i >= wake + 135) or (not carry and tapped >= 0 and i >= tapped + 30):
			break
	print("ticks=", count, " samples=", samples, " stride=", stride, " tap=", tapped, " carry=", held, " peak=", lifted, " wake=", wake, " clear=", clear, " scars=", s.scars, " tell=", told, " live=", live, " dodge=", dodged, " break=", counter, " reclaim=", won, " result=", s.over)
	_expect(count == samples * stride and samples > 0, "complete sampling")
	_expect((wake >= 0 and count > wake + 135) if carry else (tapped >= 0 and count > tapped + 30), "complete ending")
	_expect(tapped >= 0 and s.over == "" and not game.save_failed and s.fights == 1, "one result through the card")
	if carry:
		_expect(held >= 300 and lifted > 0.4 and wake > tapped and clear > 0 and game._seeing() == 0.0, "full walk through fully visible hold and pullback")
		_expect(s.day == 2 and s.Map.at_home(s.pet.at) and s.scars.size() == 1 and s.scars[0].at == which and s.pet.b.scars == s.scars, "correct morning scar")
	else:
		_expect(told >= 0 and live > told and dodged and counter, "tell, attack, dodge and part break")
		_expect(won and s.wins == 1 and (s.bat_won if which == "bat" else s.otter_won) and s.holds_forest(), "power and reclaimed ground")


func _expect(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		if errors < 5:
			print("FIXTURE FAIL ", message)


func _abort(message: String) -> void:
	print("FIXTURE FAIL ", message)
	quit(1)
