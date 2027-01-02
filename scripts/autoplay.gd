extends Node
## Autoload "Autoplay": a bot that plays the whole flow with real taps and saves screenshots.
## Off unless the game is started with `-- --autoplay`. Run it (needs a screen, so xvfb):
##   tools/autoplay.sh            -> docs/renders/flow_*.png, prints one PASS line per check
## It ends with "AUTOPLAY PASS" or "AUTOPLAY FAIL <step>"; CI fails without the PASS or on any FAIL line.
## Uses its own settings/save folder (XDG_DATA_HOME in the script), never the player's.
##
## When the game grows, extend `_run()`: drive the real game the way a player would, and add a
## PASS line for each thing that must keep working.

var shots := ""
var clip := ""                          # --clip=DIR: save a gameplay clip's frames there
const CLIP_SECS := 12.0
const CLIP_FPS := 20.0
const CLIP_SEED := 3
var failed := false
var _start_ms := 0                      # when game code first runs (engine/driver start-up excluded)


func _ready() -> void:
	_start_ms = Time.get_ticks_msec()
	if not "--autoplay" in OS.get_cmdline_user_args():
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
		if a.begins_with("--clip="):
			clip = a.trim_prefix("--clip=")
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	get_tree().create_timer(400.0).timeout.connect(func(): _fail("timeout"))
	_run.call_deferred()


# ---------------------------------------------------------------- the run

func _run() -> void:
	await _wait_scene("Boot")
	# Disable the timer in this run so only the tap can dismiss the card.
	get_tree().current_scene.get_node("StudioSplash/DisplayTimer").stop()
	await _shot("studio_splash")
	await _click("Skip splash")
	_check(_find("Skip splash") == null, "STUDIO SPLASH PASS (Skip splash dismisses the publisher card)")
	await _wait_scene("Intro")
	var intro_ms := Time.get_ticks_msec()
	await _frames(10)
	await _shot("intro")
	var skip_ms := Time.get_ticks_msec()
	await _click("SKIP")
	await _wait_scene("Title")
	# Game start -> intro on screen, plus SKIP -> title. Driver start-up (10 s of ALSA/llvmpipe on a CI
	# box, not a phone) and the bot's own frames and screenshot don't count.
	var boot_ms := (intro_ms - _start_ms) + (Time.get_ticks_msec() - skip_ms)
	_check(boot_ms < 10000, "BOOT PASS (title ready %.1f s after game start)" % (boot_ms / 1000.0))
	# Quality tier: picked on first launch and saved; LOW really lowers; then HIGH for the checks below.
	var Q = preload("res://scripts/quality.gd")
	var st: Node = get_node("/root/Settings")
	var picked: int = st.get_value("tier")
	Q.apply(get_tree(), 0)
	var low_ok: bool = st.get_value("low_graphics") and is_equal_approx(get_tree().root.scaling_3d_scale, 0.7)
	Q.apply(get_tree(), 2)
	var high_ok: bool = not st.get_value("low_graphics") and is_equal_approx(get_tree().root.scaling_3d_scale, 1.0)
	_check(picked >= 0 and Q.last_ms > 0.0 and low_ok and high_ok,
		"TIER PASS (first launch picked %s, test frame %.1f ms; LOW and HIGH apply)" % [Q.NAMES[maxi(picked, 0)], Q.last_ms])
	await _frames(10)
	await _shot("title")
	await _click("MORE")
	await _frames(3)
	_check(_find("NEW MONSTER") != null and _find("CONTINUE") == null and _find("MEET YOUR ANIMAL") != null, "TITLE PASS (no save yet)")
	await _click("BACK")
	await _frames(3)
	await _click("SETTINGS")
	await _click("CREDITS")
	_check(_has_label("Published by 3 Eyed Fox Studios"), "PUBLISHER CREDITS PASS")
	await _click("DONE")
	await _click("DONE")
	await _pet_checks()
	await _speed_checks()
	await _brawl_checks()
	if clip != "":
		await _record_clip()
	await _new_pet_checks()
	await _forest_checks()
	await _click("MORE")
	await _click("NEW MONSTER")
	await _wait_scene("Game")
	var game := get_tree().current_scene
	var ld: Node = get_node("/root/Loader")
	_check(ld.loads >= 2 and not ld.busy(), "LOAD PASS (%d scenes loaded in the background, %d frames drawn meanwhile)" % [ld.loads, ld.frames_while_loading])

	# Creator: a new monster is hatched (never a blank) and saved before anything is tapped.
	const Monster = preload("res://scripts/monster.gd")
	var save: Node = get_node("/root/Save")
	await _frames(10)
	await _shot("creator")
	_check(save.exists() and Monster.clean(game.design) == game.design and game.design == Monster.clean(save.read().get("monster")),
		"HATCH PASS (new game hatched %s and saved it)" % game.design["name"])
	# Tap parts: a tab in the strip, then a choice.
	await _click("EARS")
	await _click("FLOPPY")
	await _click("COLOR")
	await _click("PLUM")
	await _click("BACK")
	await _click("WINGS")
	await _frames(5)
	_check(game.design["ears"] == "Floppy" and game.design["color"] == "Plum" and game.design["back"] == "Wings",
		"PARTS PASS (tapped floppy ears, plum, wings)")
	# Shape sliders.
	await _click("SHAPE")
	await _frames(3)
	var chub: HSlider = game.find_child("Slider_chub", true, false)
	chub.value = 1.0
	await _frames(3)
	await _shot("creator_shape")
	_check(is_equal_approx(game.design["chub"], 1.0), "SHAPE PASS (chub slider at 100%)")
	# Describe it: typed words become a draft; the words it got are shown.
	await _click("DESCRIBE")
	await _frames(5)
	await _shot("describe")
	(game.find_child("DescribeText", true, false) as LineEdit).text = "a skinny blue cat with horns and zorp, named Gus"
	await _click("MAKE A NEW ONE")
	await _frames(10)
	await _shot("described")
	var g: Dictionary = game.design
	_check(g["name"] == "Gus" and g["color"] == "Lake" and g["ears"] == "Pointy" and g["top"] == "Horns"
		and g["chub"] < 0.2 and g["back"] == "None" and "zorp" in game.last_missed and "Missed: zorp" in game.status.text,
		"DESCRIBE PASS (typed a skinny blue horned cat named Gus; told the player it missed 'zorp')")
	# Words it can't use change nothing and say so.
	await _click("DESCRIBE")
	await _frames(5)
	(game.find_child("DescribeText", true, false) as LineEdit).text = "zzz qqq"
	await _click("MAKE A NEW ONE")
	await _frames(5)
	_check(game.design == g and game.find_child("DescribeText", true, false) != null, "DESCRIBE MISS PASS (nonsense changed nothing, sheet stayed open)")
	await _click("CANCEL")
	await _frames(5)
	# Surprise rolls a new one; UNDO brings Gus back.
	await _click("SURPRISE")
	await _frames(10)
	await _shot("surprise")
	var rolled: bool = game.design != g
	await _click("UNDO")
	await _frames(5)
	_check(rolled and game.design == g, "UNDO PASS (surprise rolled a new monster, undo restored Gus)")
	# Rename.
	await _click("GUS")
	await _frames(5)
	(game.find_child("NameText", true, false) as LineEdit).text = "Gusto"
	await _click("SAVE NAME")
	await _frames(5)
	_check(game.design["name"] == "Gusto" and _find("GUSTO") != null, "RENAME PASS (Gus is now Gusto)")
	# CHANGE THIS ONE: words change only what they mention.
	await _click("DESCRIBE")
	await _frames(5)
	(game.find_child("DescribeText", true, false) as LineEdit).text = "purple with wings"
	await _click("CHANGE THIS ONE")
	await _frames(10)
	var c: Dictionary = game.design
	_check(c["color"] == "Plum" and c["back"] == "Wings" and c["name"] == "Gusto" and c["ears"] == "Pointy" and c["top"] == "Horns",
		"CHANGE PASS (added purple and wings; name, ears and horns untouched)")
	# A face part: the SNOUT tab.
	await _click("SNOUT")
	await _click("LONG")
	await _frames(5)
	await _shot("creator_snout")
	_check(game.design["snout"] == "Long", "SNOUT PASS (picked a long snout)")
	# The move is the one choice a fight reads: pick Climb from the MOVE tab.
	await _click("MOVE")
	await _click("CLIMB")
	await _frames(5)
	_check(game.design["move"] == "Climb", "MOVE PASS (picked Climb)")
	g = game.design.duplicate()
	var bat: Node = get_node("/root/Battery")
	var playing_full: bool = bat.state == "play" and Engine.max_fps == 60

	# Every change is saved the moment it is made.
	var saved: Dictionary = save.read()
	_check(Monster.clean(saved.get("monster")) == g, "AUTOSAVE PASS (Gusto saved without a save button)")

	# Phone interruption: the app loses focus -> pause + save.
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(10)
	_check(game.paused and _find("RESUME") != null, "INTERRUPT PASS (paused on focus loss)")
	var bg_low: bool = bat.state == "background" and Engine.max_fps == 5
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await _frames(3)
	_check(playing_full and bg_low and bat.state == "saver" and Engine.max_fps == 30,
		"BATTERY PASS (play 60 fps, background 5 fps, paused 30 fps)")
	bat.idle_secs = INF                         # the bot plays without input events: don't treat it as idle
	await _shot("pause")

	# Settings from the pause menu: bigger text, colorblind, left-handed.
	await _click("SETTINGS")
	await _frames(10)
	await _shot("settings")
	await _click("TEXT SIZE")
	await _frames(5)
	await _click("COLORBLIND")
	await _click("LEFT-HANDED")
	await _frames(10)
	await _shot("settings_changed")
	var s: Node = get_node("/root/Settings")
	_check(s.get_value("colorblind") and s.get_value("left_handed") and int(s.get_value("text_size")) == 2,
		"SETTINGS PASS (saved)")
	await _click("DONE")
	await _frames(5)

	# Quit to title, CONTINUE, back where we were.
	await _click("QUIT TO TITLE")
	await _wait_scene("Title")
	await _frames(10)
	await _click("MORE")
	await _frames(3)
	await _shot("title_continue")
	await _click("CONTINUE")
	await _wait_scene("Game")
	game = get_tree().current_scene
	_check(game.design == g, "RESUME PASS (CONTINUE brought %s back, part for part)" % game.design["name"])
	await _frames(10)
	await _shot("game_lefthanded")

	# Android back = pause, back again = resume.
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(5)
	_check(game.paused, "BACK PASS (back button pauses)")
	await _click("RESUME")
	await _frames(5)

	# A phone call while DESCRIBE is open must not leave the game stuck paused.
	await _click("DESCRIBE")
	await _frames(5)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(10)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	var was_paused: bool = game.paused
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(5)
	var unpaused: bool = not game.paused and game.find_child("DescribeText", true, false) != null
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(5)
	var closed: bool = game.find_child("DescribeText", true, false) == null
	await _click("SURPRISE")
	await _frames(5)
	var alive: bool = game.design != g
	await _click("UNDO")
	await _frames(5)
	_check(was_paused and unpaused and closed and alive and game.design == g,
		"UNSTUCK PASS (call during DESCRIBE: back un-pauses, back closes the sheet, buttons still work)")

	# Test fight, played well: Attack on the wind-up, the signature move (or Guard) on the strike.
	await _click("FIGHT")
	await _frames(15)
	await _shot("fight")
	var fight: Control = game.fight
	var turns := 0
	# A call mid-fight pauses it; back resumes; the fight carries on.
	await _click("ATTACK")
	await _frames(3)
	turns += 1
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(10)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	var hp_before: int = fight.duel.enemy_hp
	fight.play("Attack")
	var frozen: bool = game.paused and fight.duel.enemy_hp == hp_before
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(5)
	_check(frozen and not game.paused and is_instance_valid(game.fight),
		"FIGHT INTERRUPT PASS (call mid-fight pauses, turns are blocked, back resumes)")
	while not fight.duel.over() and turns < 60:
		if fight.duel.charging:
			await _click_node(fight.b_move if fight.duel.can("Move") else fight.b_guard)
		else:
			await _click("ATTACK")
		await _frames(3)
		turns += 1
	await _frames(10)
	await _shot("fight_won")
	_check(fight.bar_me.value == fight.duel.player_hp and fight.bar_them.value == fight.duel.enemy_hp
		and fight.bar_me.max_value == fight.duel.max_hp and fight.duel.player_hp < fight.duel.max_hp,
		"HP BAR PASS (bars match the numbers: %d and %d of %d)" % [fight.duel.player_hp, fight.duel.enemy_hp, fight.duel.max_hp])
	_check(fight.duel.won() and game.wins == 1 and int(save.read().get("wins", 0)) == 1 and _find("FIGHT ANOTHER") != null,
		"FIGHT PASS (won in %d turns with %d HP left; win saved)" % [turns, fight.duel.player_hp])
	# Played badly (Attack only) the strike wins: the fight is not a formality.
	await _click("FIGHT ANOTHER")
	await _frames(5)
	turns = 0
	while not fight.duel.over() and turns < 60:
		await _click("ATTACK")
		await _frames(3)
		turns += 1
	await _frames(10)
	await _shot("fight_fainted")
	_check(not fight.duel.won() and _find("TRY AGAIN") != null and game.wins == 1 and Monster.clean(save.read().get("monster")) == g,
		"FAINT PASS (attack-only lost in %d turns; monster and win count kept)" % turns)
	# A call on the result screen: back un-pauses (result stays), back again leaves for the creator.
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(10)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	var res_paused: bool = game.paused
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(10)
	var res_kept: bool = not game.paused and is_instance_valid(game.fight) and _find("TRY AGAIN") != null and _find("RESUME") == null
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(10)
	_check(res_paused and res_kept and not is_instance_valid(game.fight) and not game.paused,
		"FIGHT BACK PASS (call on the result screen: back un-pauses, back again returns to the creator)")
	# Back during a live fight pauses it; back again resumes it.
	await _click("FIGHT")
	await _frames(10)
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(10)
	var live_paused: bool = game.paused and _find("RESUME") != null
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(10)
	_check(live_paused and not game.paused and _find("RESUME") == null and is_instance_valid(game.fight) and not game.fight.duel.over(),
		"FIGHT PAUSE PASS (back mid-fight pauses, back again resumes, pause sheet gone)")
	game.fight.leave()
	await _frames(10)
	await _click("PAUSE")
	await _click("QUIT TO TITLE")
	await _wait_scene("Title")
	await _frames(5)
	await _click("MORE")
	await _frames(3)
	_check(_find("CONTINUE  (GUSTO)") != null, "FLOW PASS (back at title, CONTINUE shows Gusto)")
	# NEW MONSTER with a save asks first, so a mis-tap can't wipe a monster.
	await _click("NEW MONSTER")
	await _frames(5)
	_check(_find("YES, START OVER") != null and save.exists(), "KEEP PASS (NEW MONSTER asks before replacing Gusto)")
	await _click("KEEP GUSTO")
	await _frames(5)

	# Bug report sheet carries the build line.
	if _find("REPORT A BUG") == null:
		await _click("MORE")
	await _click("REPORT A BUG")
	await _frames(10)
	await _shot("bug_report")
	var txt: String = preload("res://scripts/bug_report.gd").report_text("test", get_tree())
	_check("build:" in txt and "device:" in txt, "BUGREPORT PASS")
	await _click("CLOSE")
	await _frames(3)
	if _find("NEW MONSTER") != null:
		await _click("BACK")
		await _frames(3)

	# Debug menu (dev builds): 5 taps on the version number.
	for i in 5:
		await _click_node(get_tree().current_scene.find_child("Version", true, false))
	await _frames(10)
	_check(_find("GOD MODE") != null, "DEBUG PASS (dev menu opens)")
	await _shot("debug_menu")

	# 3D character standard (docs/MOVEMENT_3D.md): full range of movement, every system proven.
	await _click("3D CHARACTER TEST")
	await _wait_scene("CharacterTest")
	await _frames(20)
	var coach_was: bool = get_tree().current_scene.has_node("UI/Root/Coach_move")
	await _movement_checks(get_tree().current_scene)
	await _standards_checks(get_tree().current_scene, coach_was)
	await _tune_checks(get_tree().current_scene)

	# Account for the final scene before the engine-wide exit report.
	var last: WeakRef = weakref(get_tree().current_scene)
	get_tree().current_scene.queue_free()
	await _frames(4)
	_check(last.get_ref() == null, "AUTOPLAY SCENE RELEASE PASS (CharacterTest)")
	get_node("/root/Audio").hush()
	await get_tree().create_timer(0.3).timeout       # let the mixer release the final loops
	if not failed:
		print("AUTOPLAY PASS")
	get_tree().quit(1 if failed else 0)


# ---------------------------------------------------------------- 3D movement checks

var _bones := {}


func _snap_bones(sk: Skeleton3D) -> void:
	var d := {}
	for b in ["foot_l", "foot_r", "pelvis", "Head"]:
		d[b] = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b)).origin
	d["head_fwd"] = (sk.global_transform.basis * sk.get_bone_global_pose(sk.find_bone("Head")).basis.z).normalized()
	_bones[sk.get_instance_id()] = d


## Bone positions as drawn (after animation, IK and ragdoll), not before the modifiers ran.
func _bone(c: Node, b: String) -> Variant:
	var sk: Skeleton3D = c.skeleton
	if not sk.skeleton_updated.is_connected(_snap_bones.bind(sk)):
		sk.skeleton_updated.connect(_snap_bones.bind(sk))
		await _frames(2)
	await _frames(1)
	return _bones[sk.get_instance_id()][b]


func _place(c: Node, p: Vector3, h: float) -> void:
	c.global_position = p
	c.velocity = Vector3.ZERO
	c.heading = h
	c.model.rotation.y = h
	var sc := get_tree().current_scene
	if sc.has_method("snap_camera") and c == sc.get("hero"):
		sc.snap_camera()                       # cut, don't pan, after a teleport


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ground_gap(c: Node, foot: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(foot + Vector3.UP, foot + Vector3.DOWN * 2.0, 2)
	var r: Dictionary = c.get_world_3d().direct_space_state.intersect_ray(q)
	return foot.y - float(r.position.y) if not r.is_empty() else 99.0


func _movement_checks(ct: Node) -> void:
	var hero: Node = ct.hero
	var dummy: Node = ct.dummy
	# 360 degrees of movement with real limb animation.
	var top_speed := 0.0
	var foot_travel := 0.0
	var last_foot: Vector3 = await _bone(hero, "foot_l")
	var ang := 0.0
	while ang < TAU * 1.15:
		ct.bot_stick = Vector2(cos(ang), sin(ang))
		await _frames(1)
		ang += 0.06
		top_speed = maxf(top_speed, hero.speed())
		var f: Vector3 = _bones[hero.skeleton.get_instance_id()]["foot_l"] - hero.global_position
		foot_travel += f.distance_to(last_foot)
		last_foot = f
		if absf(ang - PI) < 0.03:
			await _shot("char_run")
	ct.bot_stick = Vector2.ZERO
	_check(hero.turned > 5.6 and top_speed > 4.0,
		"MOVE360 PASS (turned %.1f rad, top speed %.1f m/s)" % [hero.turned, top_speed])
	_check(foot_travel > 2.0, "LIMBS PASS (left foot travelled %.1f m against the hips: real animation)" % foot_travel)
	# The drawn body follows the skeleton (a stale import can leave a T-pose mesh over a live rig).
	var bound := 0
	var skinned := 0
	for c in [ct.hero, ct.dummy]:
		for m in c.model.find_children("*", "MeshInstance3D", true, false):
			if (m as MeshInstance3D).skin != null:
				skinned += 1
				if m.get_node_or_null(m.skeleton) == c.skeleton:
					bound += 1
	_check(skinned > 0 and bound == skinned, "SKIN PASS (%d of %d body meshes follow their skeleton)" % [bound, skinned])
	# Feet planted on a slope and on stairs (foot IK): both ankles at ankle height over the ground.
	for spot in [["SLOPE", Vector3(5, 1.5, -3), PI], ["STAIRS", Vector3(-3.5, 1.2, 3), -PI / 2]]:
		_place(hero, spot[1], spot[2])
		await _physics(50)
		var gl := _ground_gap(hero, await _bone(hero, "foot_l"))
		var gr := _ground_gap(hero, _bones[hero.skeleton.get_instance_id()]["foot_r"])
		_check(absf(gl - gr) < 0.04 and gl < 0.16 and gr < 0.16,
			"FOOTIK %s PASS (feet %.2f / %.2f m over the ground)" % [spot[0], gl, gr])
		if spot[0] == "STAIRS":
			await _shot("char_stairs")
	# Jump: take-off, fall, land.
	_place(hero, Vector3(0, 0.05, 0), 0.0)
	await _physics(10)
	hero.jump()
	var peak := 0.0
	var phases := {}
	for i in 90:
		await _physics(1)
		peak = maxf(peak, hero.global_position.y)
		phases[hero.air_phase] = true
		if i == 20:
			await _shot("char_jump")
	_check(peak > 0.6 and phases.has("start") and phases.has("fall") and phases.has("land") and hero.mode == "ground",
		"JUMP PASS (peak %.2f m, start/fall/land)" % peak)
	# Crouch walk.
	ct.toggle_crouch()
	ct.bot_stick = Vector2(1, 0)
	await _physics(30)
	_check(hero.mode == "crouch" and hero.speed() < 2.0 and hero._cap.height < 1.3, "CROUCH PASS (speed %.1f)" % hero.speed())
	await _shot("char_crouch")
	ct.bot_stick = Vector2.ZERO
	ct.toggle_crouch()
	await _frames(2)          # the scene hands the stick over once a frame: on a slow one the old stick walked him on for up to 8 ticks
	# Aim: turn in place, strafe (chest on target, legs sideways), backpedal, head looks at it.
	_place(hero, Vector3(0, 0.05, 2), 0.0)
	await _physics(5)
	var turned0: float = hero.turned
	await _click("AIM")
	await _physics(60)
	var start_pos: Vector3 = hero.global_position
	var to_d: Vector3 = (dummy.global_position - hero.global_position).normalized()
	_check(hero.turned - turned0 > 1.0 and start_pos.distance_to(Vector3(0, 0, 2)) < 0.2, "TURN PASS (turned on the spot: %.2f rad, drifted %.2f m)" % [hero.turned - turned0, start_pos.distance_to(Vector3(0, 0, 2))])
	var head_fwd: Vector3 = await _bone(hero, "head_fwd")
	_check(Vector2(head_fwd.x, head_fwd.z).normalized().dot(Vector2(to_d.x, to_d.z)) > 0.85, "LOOKAT PASS (head on target)")
	ct.bot_stick = Vector2(1, 0)
	await _physics(25)
	_check(absf(hero.twist.yaw) > 0.5 and hero.speed() > 3.0, "STRAFE PASS (chest twisted %.0f deg)" % rad_to_deg(hero.twist.yaw))
	await _shot("char_strafe")
	_place(hero, Vector3(0, 0.05, 1), PI)
	ct.bot_stick = Vector2(0, 1)
	await _physics(25)
	_check(hero.backpedal and hero.speed() > 3.0, "BACKPEDAL PASS")
	ct.bot_stick = Vector2.ZERO
	await _click("AIM")
	# Punch combo: jab, cross, hook (a real tap, then the same function the button calls); the hook
	# knocks the dummy back (root motion).
	_place(hero, dummy.global_position + Vector3(0, 0.05, 1.0), PI)
	await _physics(5)
	await _click("PUNCH")
	await _physics(4)
	_check(hero.is_acting("punch") and dummy.is_acting("hit_chest"), "ACTION PASS (punch lands, dummy flinches)")
	await _shot("char_punch")
	await _physics(20)
	ct.punch()
	await _physics(25)
	var d0: Vector3 = dummy.global_position
	_place(hero, dummy.global_position + Vector3(0, 0.05, 1.0), PI)
	ct.punch()
	await _physics(60)
	_check(ct.combo == 3 and dummy.global_position.distance_to(d0) > 0.6, "KNOCKBACK PASS (combo hook threw the dummy %.1f m)" % dummy.global_position.distance_to(d0))
	await _click("DODGE")
	await _physics(4)
	_check(hero.is_acting("dodge"), "DODGE PASS")
	await _physics(60)
	# Climb a 1 m ledge, vault a 0.8 m wall, swim, climb out of the water.
	_place(hero, Vector3(0, 0.05, -6.4), PI)
	await _physics(10)
	await _click("JUMP")
	await _physics(12)
	await _shot("char_climb")
	await _physics(60)
	_check(hero.global_position.y > 0.9 and hero.mode == "ground", "CLIMB PASS (on the ledge at %.2f m)" % hero.global_position.y)
	_place(hero, Vector3(9.25, 0.05, 0.9), 0.0)
	await _physics(10)
	await _click("JUMP")
	await _physics(80)
	_check(hero.global_position.z > 2.0 and hero.global_position.y < 0.2, "VAULT PASS (over the wall)")
	_place(hero, Vector3(-6.5, 0.5, -7.5), 0.0)
	await _physics(90)
	_check(hero.mode == "swim", "SWIM PASS")
	await _shot("char_swim")
	_place(hero, Vector3(-6.5, -1.6, -5.8), 0.0)
	await _physics(5)
	await _click("JUMP")
	await _physics(90)
	_check(hero.mode == "ground" and hero.global_position.y > -0.1, "SWIMOUT PASS (climbed out of the pool)")
	# Ragdoll death: the body falls under physics, the pelvis ends near the floor.
	ct.reset_dummy()
	_place(hero, Vector3(2, 0.05, 0), 0.0)
	await _physics(10)
	dummy.die(Vector3(0, 3, -8))
	await _physics(150)
	var pel: Vector3 = await _bone(dummy, "pelvis")
	_check(dummy.is_ragdoll() and pel.y < 0.4, "RAGDOLL PASS (pelvis down to %.2f m)" % pel.y)
	await _shot("char_ragdoll")
	var inked := true
	for m in hero.model.find_children("*", "MeshInstance3D", true, false):
		for i in (m as MeshInstance3D).mesh.get_surface_count():
			var mat := (m as MeshInstance3D).get_surface_override_material(i) as ShaderMaterial
			inked = inked and mat != null and mat.next_pass != null
	_check(inked, "INK PASS (toon + outline on every surface)")


# ---------------------------------------------------------------- house standards (GROK_STANDARDS.md)

func _contrast(img: Image, cam: Camera3D, c: Node) -> float:
	var scale := Vector2(img.get_size()) / get_viewport().get_visible_rect().size
	var lum := func(p: Vector2) -> float:
		var tot := 0.0
		for dx in range(-3, 4, 3):
			for dy in range(-3, 4, 3):
				var q := Vector2i((p * scale) + Vector2(dx, dy))
				q = q.clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE)
				tot += img.get_pixelv(q).get_luminance()
		return tot / 9.0
	var chest: Vector2 = cam.unproject_position(c.global_position + Vector3(0, 1.15, 0))
	var feet: Vector2 = cam.unproject_position(c.global_position + Vector3(0, 0.05, 0))
	var hips: Vector2 = cam.unproject_position(c.global_position + Vector3(0, 0.95, 0))
	var hero_l: float = (lum.call(chest) + lum.call(hips)) / 2.0
	var floor_l := 0.0
	for o in [Vector2(-90, 0), Vector2(90, 0), Vector2(-90, 40), Vector2(90, 40)]:
		floor_l += lum.call(feet + o) / 4.0
	return (maxf(hero_l, floor_l) + 0.05) / (minf(hero_l, floor_l) + 0.05)


func _legend_key() -> void:
	# Input queues references. Mutating the press can turn both events into releases.
	for down in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_Z
		key.pressed = down
		Input.parse_input_event(key)


func _standards_checks(ct: Node, coach_was: bool) -> void:
	var hero: Node = ct.hero
	var dummy: Node = ct.dummy
	var feel: Node = get_node("/root/Feel")
	var audio: Node = get_node("/root/Audio")
	var controls: Node = get_node("/root/Controls")
	# 7. First 60 seconds: the move hint showed, and went away once the player moved.
	_check(coach_was and not ct.has_node("UI/Root/Coach_move") and preload("res://scripts/coach.gd").seen("move"),
		"COACH PASS (DRAG TO MOVE shown, learned by doing)")
	# 1 + 10. Game feel: the punches earlier fired every part.
	_check(feel.shakes >= 3 and feel.bursts >= 3 and feel.buzzes >= 3 and feel.sounds >= 3,
		"FEEL PASS (hit-stop, shake x%d, sparks x%d, sound, buzz x%d)" % [feel.shakes, feel.bursts, feel.buzzes])
	# 2. Camera: smooth, never through a wall, frames the target.
	ct.reset_dummy()
	_place(hero, Vector3(0, 0.05, 0), 0.0)
	await _physics(10)
	var last: Vector3 = ct.rig.cam.global_position
	var fastest := 0.0
	ct.bot_stick = Vector2(1, 0)
	for i in 50:
		await _frames(1)
		# Smooth = the camera glides: never faster than twice the hero's top speed (no jump cuts).
		fastest = maxf(fastest, ct.rig.cam.global_position.distance_to(last) / maxf(get_process_delta_time(), 0.001))
		last = ct.rig.cam.global_position
	ct.bot_stick = Vector2.ZERO
	_check(fastest < hero.max_speed * 2.0, "CAMERA SMOOTH PASS (camera top speed %.1f m/s)" % fastest)
	_place(hero, Vector3(-12, 0.05, 2.2), 0.0)
	await _physics(30)
	var cam: Camera3D = ct.rig.cam
	var see: Dictionary = get_tree().current_scene.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(cam.global_position, hero.global_position + Vector3(0, 1.2, 0), 1, [hero.get_rid()]))
	_check(ct.rig.blocked and see.is_empty(), "CAMERA WALL PASS (camera came in front of the wall)")
	await _shot("std_camera_wall")
	_place(hero, Vector3(0, 0.05, 4), PI)
	dummy.global_position = Vector3(0, 0, -5)
	ct.toggle_aim()
	await _physics(120)
	var vp := get_viewport().get_visible_rect()
	var both: bool = vp.has_point(cam.unproject_position(hero.global_position + Vector3(0, 1, 0))) \
		and vp.has_point(cam.unproject_position(dummy.global_position + Vector3(0, 1, 0))) \
		and not cam.is_position_behind(dummy.global_position)
	_check(both, "CAMERA FRAME PASS (hero and target both on screen)")
	await _shot("std_camera_frame")
	# 6. Music shifts to the combat layer when fighting.
	_check(audio.intensity > 0.9, "MUSIC PASS (combat layer at %d%%)" % int(audio.intensity * 100))
	ct.toggle_aim()
	ct.reset_dummy()
	# 6. Footsteps per surface: stone floor, wooden ramp, grass.
	hero.steps.clear()
	for spot in [[Vector3(-2, 0.05, -1), Vector2(1, 0)], [Vector3(5, 0.05, 0.5), Vector2(0, -1)], [Vector3(-2, 0.1, 8), Vector2(1, 0)]]:
		_place(hero, spot[0], 0.0)
		ct.bot_stick = spot[1] * 0.5
		await _physics(70)
	ct.bot_stick = Vector2.ZERO
	_check(hero.steps.has("stone") and hero.steps.has("wood") and hero.steps.has("grass"),
		"STEPS PASS (%s)" % str(hero.steps))
	# 6. Ducking: a heavy hit dips the music.
	feel.impact(hero.global_position, 0.8, ct)
	await _frames(8)
	_check(audio.duck_db < -4.0, "DUCK PASS (music dipped %.0f dB)" % audio.duck_db)
	# 4. Responsive: input buffer, coyote time, dodge cancels anything.
	_place(hero, Vector3(0, 0.05, 2), 0.0)
	await _physics(10)
	hero.jump()
	var buffered := false
	var takeoffs := 0
	var prev_vy := 0.0
	for i in 120:
		await _physics(1)
		if hero.velocity.y > 3.0 and prev_vy <= 3.0:
			takeoffs += 1
		prev_vy = hero.velocity.y
		if not buffered and hero.velocity.y < -2.0 and hero.global_position.y < 0.35:
			hero.jump()                         # pressed before landing: must still jump
			buffered = true
	_check(takeoffs >= 2, "BUFFER PASS (jump pressed in the air fired on landing)")
	_place(hero, Vector3(0, 1.05, -8.0), 0.0)
	await _physics(10)
	ct.bot_stick = Vector2(0, 1)
	var coyote_ok := false
	for i in 90:
		await _physics(1)
		if not hero.is_on_floor() and hero.velocity.y <= 0.0 and hero.global_position.y < 0.98:
			await _physics(2)
			hero.jump()
			await _physics(1)
			coyote_ok = hero.velocity.y > 3.0
			break
	ct.bot_stick = Vector2.ZERO
	_check(coyote_ok, "COYOTE PASS (jumped just after leaving the edge)")
	await _physics(60)
	hero.act("punch")
	await _physics(3)
	hero.act("dodge")
	await _physics(3)
	_check(hero.is_acting("dodge") and not hero.is_acting("punch"), "CANCEL PASS (punch cancelled into a dodge)")
	await _physics(110)
	# 11. Gamepad + remapping, through the real input system.
	_place(hero, Vector3(0, 0.05, 2), 0.0)
	ct.bot_stick = Vector2.INF                # hand control back to the real inputs
	await _physics(5)
	var m := InputEventJoypadMotion.new()
	m.axis = JOY_AXIS_LEFT_X
	m.axis_value = 1.0
	Input.parse_input_event(m)
	await _physics(30)
	var pad_speed: float = hero.velocity.x
	m.axis_value = 0.0
	Input.parse_input_event(m)
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_A
	b.pressed = true
	await _physics(20)
	Input.parse_input_event(b)
	await _frames(3)                           # parsed input is delivered on the next frame
	var pad_jump: bool = hero.mode == "air" or hero.velocity.y > 1.0
	b.pressed = false
	Input.parse_input_event(b)
	_check(pad_speed > 3.0 and pad_jump, "PAD PASS (stick moves %.1f m/s, A jumps)" % pad_speed)
	await _physics(80)
	var k := InputEventKey.new()
	k.physical_keycode = KEY_T
	controls.rebind("jump", k)
	var press := InputEventKey.new()
	press.physical_keycode = KEY_T
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(3)
	var remap_ok: bool = (hero.mode == "air" or hero.velocity.y > 1.0) and FileAccess.file_exists("user://controls.cfg")
	press.pressed = false
	Input.parse_input_event(press)
	controls.reset()
	_check(remap_ok,
		"REMAP PASS (jump moved to T, saved, reset)")
	await _physics(80)
	# Controls legend: hidden for touch players, shows on the first key/pad press, follows remaps,
	# and the Settings toggle hides it.
	var lg: PanelContainer = preload("res://scripts/controls_legend.gd").make(["jump", "pause"])
	lg.top = 420                              # below the scene's own legend
	ct.ui.add_child(lg)
	await _frames(2)
	var hidden_touch := not lg.visible
	_legend_key()
	await _frames(3)
	var shown := lg.visible
	await _frames(2)
	await _shot("legend")
	var kt := InputEventKey.new()
	kt.physical_keycode = KEY_T
	controls.rebind("jump", kt)
	lg.refresh()
	var follows: bool = "T" in lg._label.text.split("\n")[0]
	controls.reset()
	var settings: Node = get_node("/root/Settings")
	settings.set_value("show_legend", false)
	var off := not lg.visible
	settings.set_value("show_legend", true)
	_check(hidden_touch and shown and follows and off and ct.legend != null,
		"LEGEND PASS (hidden on touch, shows on key, follows remap, toggle hides)")
	lg.queue_free()
	# 5. The hero reads against the floor, in normal light and in the dark.
	_place(hero, Vector3(-2, 0.05, 0.5), 0.0)
	ct.ui.visible = false                   # a paper button beside the hero is brighter than the floor under it
	await _physics(20)
	await RenderingServer.frame_post_draw
	var c1: float = _contrast(get_viewport().get_texture().get_image(), cam, hero)
	ct.sun.light_energy = 0.08
	await _frames(3)
	await RenderingServer.frame_post_draw
	var c2: float = _contrast(get_viewport().get_texture().get_image(), cam, hero)
	ct.ui.visible = true
	await _shot("std_dark")
	ct.sun.light_energy = 1.2
	_check(c1 >= 2.0 and c2 >= 2.0, "READ PASS (hero vs floor contrast %.1f lit, %.1f dark)" % [c1, c2])
	# 3. Frame budget: draw calls, triangles, code time with 6 characters running.
	var r: Dictionary = await ct.perf_test(3.0, false)
	_check(r.budget_ok, "PERF PASS (%d draw calls, %dk tris, %.1f ms code; budget %s)" % [
		r.draw_calls, r.primitives / 1000.0, r.cpu_ms, str(ct.BUDGET)])
	# 9. Telemetry stays on the phone unless allowed.
	var tel: Node = get_node("/root/Telemetry")
	_check(not tel.allowed() and tel.events().size() > 0, "TELEMETRY PASS (%d events kept on the phone, nothing sent)" % tel.events().size())


# ---------------------------------------------------------------- the gameplay clip

## CLIP_SECS of the boar fight, played by the bot that reads its warnings: what somebody sees of Wildmade before they install it.
## The game's clock moves one video frame at a time, so the clip is smooth however slowly this machine draws. Each frame goes to
## `clip` as a JPG, with fps.txt beside them. tools/autoplay.sh turns them into gameplay.mp4 and CI puts that on the download page.
func _record_clip() -> void:
	DirAccess.make_dir_recursive_absolute(clip)
	var Fight = load("res://scripts/brawl.gd")
	var Bot = preload("res://scripts/brawl_bot.gd")
	var had := [Fight.save_path, Fight.tally_path]
	Fight.pretend()                              # its own save: the checks around this one keep theirs
	get_tree().change_scene_to_file("res://scenes/brawl.tscn")
	await _wait_scene("Brawl")
	var g := get_tree().current_scene
	g.set_process(false)
	g.sim.rng.seed = CLIP_SEED
	g._begin()
	for b: Node in [g.sim.pet.b, g.sim.boar.b]:
		b.set_detail(2)                          # the look as Duff locked it, dots and outlines included
	var full: float = g.sim.boar.f.hp
	var bot: RefCounted = Bot.new("good", CLIP_SEED)
	var moves := {}
	var frames := 0
	while frames < CLIP_SECS * CLIP_FPS and g.sim.over == "":
		bot.think(g.sim, 1.0 / CLIP_FPS)
		if g.sim._want != "":
			moves[g.sim._want] = true
		g._bot_stick = (g.sim.stick as Vector2).rotated(g._yaw)
		g._last_us = 0                           # a slow machine is no reason to draw less in the picture
		g._process(1.0 / CLIP_FPS)
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(img.get_width() / 2 * 2, img.get_height() / 2 * 2)   # even size for video
		img.save_jpg(clip.path_join("f%04d.jpg" % frames), 0.85)
		frames += 1
	var f := FileAccess.open(clip.path_join("fps.txt"), FileAccess.WRITE)
	f.store_string(str(CLIP_FPS))
	f.close()
	_check(frames >= CLIP_SECS * CLIP_FPS * 0.9 and moves.size() >= 3 and g.sim.boar.f.hp < full * 0.8,
		"CLIP PASS (%d frames of the boar fight, %d different moves, boar down to %.0f of %.0f, saved for the build video)" % [frames, moves.size(), g.sim.boar.f.hp, full])
	Fight.save_path = had[0]
	Fight.tally_path = had[1]
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	await _wait_scene("Title")
	await _frames(5)


# ---------------------------------------------------------------- helpers

## Live tuning (DEV MENU -> TUNE): a slider moves every live node of its kind, and the value sticks.
func _tune_checks(ct: Node) -> void:
	var dm: Node = get_node("/root/DebugMenu")
	var Tune = preload("res://scripts/tune_panel.gd")
	dm.open()
	await _frames(5)
	await _click("TUNE")
	await _frames(10)
	var panel: Node = dm.tune_panel
	var sl: HSlider = panel.find_child("character3d__max_speed", true, false) if panel != null else null
	var cam_sl: HSlider = panel.find_child("camera_rig__distance", true, false) if panel != null else null
	var feel_sl: HSlider = panel.find_child("feel__stop_scale", true, false) if panel != null else null
	var was: float = ct.hero.max_speed
	if sl != null:
		sl.value = was + 1.5
	await _frames(3)
	await _shot("tune_panel")
	var moved: bool = sl != null and absf(ct.hero.max_speed - (was + 1.5)) < 0.02
	var kept: bool = Tune.saved("character3d", "max_speed") != null
	var all_kinds: bool = cam_sl != null and feel_sl != null
	var shared: bool = "character3d.max_speed" in "\n".join(Tune.changed_lines(get_tree(), dm.tune_defaults))
	await _click("RESET TO CODE VALUES")
	await _frames(3)
	_check(moved and kept and shared and all_kinds and dm.tune_panel == null
		and is_equal_approx(ct.hero.max_speed, was) and Tune.saved("character3d", "max_speed") == null,
		"TUNE PASS (live sliders for hero, camera, feel; saved, shared, reset)")


## BLENDED PET (Dec 22, 2026): open it, tap the grass, see it walk there, look at its face, come back.
func _pet_checks() -> void:
	var Q = preload("res://scripts/quality.gd")
	Q.apply(get_tree(), 0)                       # a CI box draws in software: LOW keeps this step short
	await _click("MORE")
	await _click("BLENDED PET")
	await _wait_scene("PetTest")
	var s := get_tree().current_scene
	s._camera(1.0)
	await _shot("pet")
	var vp := get_viewport().get_visible_rect().size
	var at: Vector2 = Vector2(vp.x * 0.2, vp.y * 0.68)
	var w := get_viewport().get_final_transform() * at
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.pressed = down
		e.position = w
		Input.parse_input_event(e)
		await _frames(2)
	var went: bool = s.pet.walking()
	var from: Vector3 = s.pet.global_position
	for i in 60:
		s.pet._process(0.05)
	s._camera(1.0)
	await _shot("pet_walk")
	var moved := from.distance_to(s.pet.global_position)
	await _click("SEE FACE")
	s._camera(1.0)
	await _shot("pet_face")
	await _click("WINGS: FOLDED")
	for i in 12:
		s.pet._process(0.05)
	await _shot("pet_wings")
	var opened: bool = s.pet.wing_open > 0.99
	await _click("WINGS: OPEN")
	opened = opened and not s.pet._wings[0].visible
	var had: int = s.pet.detail
	await _click("DETAIL: " + s.pet.Look.DETAIL[had])
	await _shot("pet_detail")
	var turned: bool = s.pet.detail == (had + 1) % 3
	_check(went and opened and turned and moved > 0.5 and _find("SEE ALL") != null, "PET PASS (tap the grass and it walked %.1f m; face view opens, wings open and come off, detail changes)" % moved)
	await _click("BACK")
	await _wait_scene("Title")
	Q.apply(get_tree(), 2)


## SPEED TEST: all three amounts of detail get a number, and the card shows them.
func _speed_checks() -> void:
	await _click("MORE")
	await _click("SPEED TEST")
	await _wait_scene("SpeedTest")
	var s := get_tree().current_scene
	await _frames(3)
	await _shot("speed_test")
	var uncapped: bool = get_node("/root/Battery").state == "measure" and Engine.max_fps == 0
	s.run(0.2)
	var t := Time.get_ticks_msec()
	while s.running and Time.get_ticks_msec() - t < 60000:
		await _frames(1)
	await _frames(2)
	_check(uncapped and s.results.size() == 3 and _find("CLOSE") != null and s.results.map(func(r): return r[0]) == ["LOW", "MEDIUM", "FULL"] and s.results.all(func(r): return r[1] >= 1 and r[3] >= 2),
		"SPEED TEST PASS (uncapped; %s)" % [s.results])
	await _click("CLOSE")
	await _click("BACK")
	await _wait_scene("Title")


## A real finger: down, drag or up, at a canvas point.
func _finger(id: int, at: Vector2, what: String) -> void:
	var w := get_viewport().get_final_transform() * at
	var e: InputEvent
	if what == "drag":
		e = InputEventScreenDrag.new()
	else:
		e = InputEventScreenTouch.new()
		e.pressed = what == "down"
	e.index = id
	e.position = w
	Input.parse_input_event(e)


## THE FOREST: walk out of home, get wet, hide, jump the boar, lose to it, wake up at home, close the app and come back.
## A new game: the narrator's interview, the pet it leads to, a color, a name, and off into the Forest with it.
func _new_pet_checks() -> void:
	const MyPet = preload("res://scripts/pets/my_pet.gd")
	for p: String in ["user://forest.json", "user://new_pet.json", MyPet.path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	await _wait_scene("Title")
	await _frames(5)
	await _click("MEET YOUR ANIMAL")
	await _wait_scene("Who")
	await _frames(5)
	var who := get_tree().current_scene
	await _click_node(who.find_child("P1", true, false))
	await _frames(40)
	await _shot("who")
	await _click("MAKE IT YOURS")                                  # and then make them yours, a part at a time
	await _frames(40)
	var ui: Control = who._root                                  # the people have parts called hair and top, too
	await _click_node(ui.find_child("size", true, false).find_child("Less", true, false))
	await _click_node(ui.find_child("height", true, false).find_child("More", true, false))
	await _frames(20)
	await _shot("maker_body")
	await _click("FACE")
	await _click_node(ui.find_child("C_bronze", true, false))
	await _click("HAIR")
	await _click_node(ui.find_child("hair", true, false).find_child("More", true, false))
	await _click_node(ui.find_child("C_teal", true, false))
	await _frames(20)
	await _shot("maker_hair")
	await _click("EXTRAS")
	await _click_node(ui.find_child("glasses", true, false).find_child("Less", true, false))
	await _click("CLOTHES")
	await _click_node(ui.find_child("top", true, false).find_child("More", true, false))
	await _click_node(ui.find_child("C_plum", true, false))
	await _click("TURN")
	await _frames(40)
	await _shot("maker_clothes")
	await _click("THIS IS ME")
	await _wait_scene("NewPet")
	var you: Dictionary = preload("res://scripts/people/wardrobe.gd").mine()
	_check([you.from, you.size, you.height, you.skin, you.hair, you.hair_color, you.glasses, you.top, you.top_color] == ["locs", "heavy", "taller", "bronze", "bob", "teal", "square", "flannel", "plum"],
		"MAKER PASS (nine changes, and that's who walks with your pet)")
	var m := get_tree().current_scene
	await _shot("interview")
	var asked := 0
	while m.page == "ask" and asked < 20:
		await _click_node(m.find_child("A%d" % (asked % 3), true, false))
		asked += 1
	for i in 1200:
		if m.stage.full: break
		await _frames(1)
	await _frames(5)
	await _shot("interview_meet")
	_check(asked == m.Quiz.TOTAL and m.page == "meet" and m.stage.full and m.pet.names.size() >= 2, "INTERVIEW PASS (%d answers made a %s)" % [asked, " + ".join(m.pet.names)])
	await _click("FINAL CHECK")
	await _click_node(m.find_child("Colors", true, false))
	await _click_node(m.find_child("C_Teal", true, false))
	await _frames(3)
	await _shot("pet_colors")
	await _click_node(m.find_child("Done", true, false))
	(m.find_child("Name", true, false) as LineEdit).text = "Pip"
	m.pet.name = "Pip"
	await _click_node(m.find_child("Lock", true, false))
	await _click_node(m.find_child("Keep", true, false))
	await _frames(5)
	await _shot("pet_kept")
	var kept: Dictionary = MyPet.recipe()
	_check(kept.get("name") == "Pip" and kept.colors.get("all", [""])[0] == "Teal", "KEEP PET PASS (Pip, in teal, is on the phone)")
	await _click_node(m.find_child("Go", true, false))
	await _wait_scene("Forest")
	var g := get_tree().current_scene
	_check(g.sim.pet.b.made != null, "OWN PET PASS (Pip is the one in the Forest)")
	g.leave()
	await _wait_scene("Title")
	await _frames(5)
	await _shot("title_with_pet")


## Stand the pet with its head touching the far side of a trunk (Vig, build 72: a strip of bark stayed across it). Gives how much of the head the
## trees hide, in percent: head = what changes when the pet goes and there are no trees; hidden = what of that changes when they're back.
func _head_behind(g: Node, tree: int, face: float, along: float) -> float:
	var t: Array = g.sim.Map.trees()[tree]
	g.sim.pet.face = face
	var head: Vector3 = t[0] + Vector3(along, 0, -t[1] * 1.1 - 0.05)
	for i in 40:
		g._yaw = 0.0
		g.sim.pet.at = (head - g.sim.pet.fwd() * g._ahead * 0.75) * Vector3(1, 0, 1)
		g.sim.boar.at = Vector3(0, 0, -60)
		g._process(1.0 / 60.0)
	var trees: Array = g.find_children("*", "MultiMeshInstance3D", true, false).filter(func(m: Node) -> bool: return m.material_override in g.place._wood)
	var pics: Array[Image] = []
	g._hud.visible = false
	g.person.visible = false
	for look: Array in [[true, true], [false, true], [false, false]]:      # as it is; no trees; no pet either
		for m: Node3D in trees:
			m.visible = look[0]
		g.sim.pet.b.visible = look[1]
		await _frames(2)
		await RenderingServer.frame_post_draw
		pics.append(get_viewport().get_texture().get_image())
	for n: Node in trees + [g._hud, g.person, g.sim.pet.b]:
		n.visible = true
	var see: Vector2 = get_viewport().get_visible_rect().size
	var c := Vector2i(g.cam.unproject_position(g._face()) / see * Vector2(pics[0].get_size()))
	var r := int(0.30 / g.cam.global_position.distance_to(g._face()) * pics[0].get_height() / (2.0 * tan(deg_to_rad(g.cam.fov * 0.5))))
	var all := 0
	var hidden := 0
	for y in range(maxi(c.y - r, 0), mini(c.y + r, pics[0].get_height())):
		for x in range(maxi(c.x - r, 0), mini(c.x + r, pics[0].get_width())):
			var open := pics[1].get_pixel(x, y)
			var none := pics[2].get_pixel(x, y)
			if absf(open.r - none.r) + absf(open.g - none.g) + absf(open.b - none.b) > 0.10:
				var here := pics[0].get_pixel(x, y)
				all += 1
				hidden += int(absf(here.r - open.r) + absf(here.g - open.g) + absf(here.b - open.b) > 0.10)
	return 100.0 * hidden / all if all > 100 else 100.0


## Watch him from the tall grass, then walk out of it, straight up to him.
func _old_moss(g: Node, go: Callable) -> void:
	g.sim.pet.at = Vector3(14.9, 0, -6.0)
	g.sim.pet.face = -0.65
	g._yaw = -0.45
	g._settle()
	g.sim.story._quiet = 0.0
	g.sim.story.said["near"] = 1
	g.sim._moss_calm(0.76)
	go.call(Vector2.ZERO, 2.6)
	var began: String = g.narrator.showing()
	go.call(Vector2.ZERO, 3.2)
	await _shot("forest_watching")
	go.call(Vector2.ZERO, 8.0)
	await _shot("forest_watched")
	var mid: Vector2 = g._on_hud(g.sim.moss.at + Vector3(0, 1.4, 0)) / g._hud.size
	_check(mid.x > 0.35 and mid.x < 0.62 and mid.y > 0.2 and mid.y < 0.7 and g._on_hud(g.sim.pet.at + Vector3(0, 0.5, 0)).x / g._hud.size.x < mid.x, "WATCH PICTURE PASS (he's in the clear middle, %.0f%% across, and your pet is to the left of him)" % (mid.x * 100.0))
	_check(began == g.sim.story.SAYS["rounds"][0] and g.sim.moss_watched and g.sim.story.hush and g.sim.ladder == 1.0, "WATCH PASS (Old Moss pushed the ladder up and sat down under it, and the narrator stopped talking)")
	for i in 90:
		var to: Vector3 = g.sim.moss.at - g.sim.pet.at
		g._bot_stick = Vector2(to.x, to.z).normalized().rotated(g._yaw)
		g._process(1.0 / 30.0)
		if g.sim.moss_mood == "guard":
			break
	go.call(Vector2.ZERO, 1.6)
	await _shot("forest_old_moss")
	var his: bool = g.sim.moss_mood == "guard" and g._showing() > 0.9 and g.cam.global_position.distance_to(g.sim.moss.at) < 9.0
	go.call(Vector2.ZERO, 3.0)
	_check(his and g._showing() == 0.0 and g._hud.modulate.a == 1.0, "OLD MOSS PASS (you walked in on him: the roar, his name, and the picture back to you)")
	var his_fight: bool = g.sim.moss_mood == "fight" and g.sim.boar == g.sim.moss
	await _shot("forest_moss_fight")
	g.sim.pet.at = Vector3(1.0, 0, 9.0)                    # and run for it
	g._settle()
	g.sim.god = true
	go.call(Vector2.ZERO, 5.0)
	_check(his_fight and not g.sim.fighting() and g.sim.moss.f.hp == g.sim.moss.f.max_hp, "RUN PASS (you left his tree, and he let you go)")


## Beat him: one last blow in him, by the button. The card, the Forest in flower, and what the narrator has to say.
func _forest_is_yours(g: Node) -> void:
	var line: String = g.sim.story.SAYS["ruled_watched"][0]
	g.set_process(false)
	g.sim.hour = 9.0
	g.sim.moss_watched = true
	g.sim._moss_calm(0.2)
	g.sim.pet.f = g.Rules.pet(g.sim.t)
	g.sim.pet.at = g.sim.moss.at + g.sim.moss.fwd() * 2.6
	g.sim.pet.face = g.sim._moss_to(g.sim.pet.at) + PI
	g._settle()
	g.sim._moss_fight(false)
	g.sim.moss.f.hp = 2.0
	g._bot_stick = Vector2.ZERO
	for i in 200:
		g.sim._pause = 9.0
		g.press("bite")
		g._process(1.0 / 30.0)
		if g.sim.over != "":
			break
	var won: bool = g.sim.over == "won"
	var t := Time.get_ticks_msec()
	while _find("KEEP GOING") == null and Time.get_ticks_msec() - t < 90000:
		await _frames(1)
	await _shot("forest_yours_card")
	_check(won and _has_words("BITE hits harder"), "FOREST BITE PASS (Old Moss improves an existing move)")
	await _click("KEEP GOING")
	for i in 260:
		g._process(1.0 / 30.0)
		if g.narrator.written() == line.length():
			break
	await _shot("forest_yours")
	_check(won and g.sim.mine and g.place._flowers != null and g.sim.moss.b.shown_broken.has("antlers") and g.narrator.showing() == line, "YOURS PASS (Old Moss gave you the Forest. \"%s\")" % line)
	g.set_process(true)


## Short fixtures after his surrender. Give each side a last blow to land, then use the ordinary result buttons.
func _forest_reclaim(g: Node) -> void:
	g.set_process(false)
	var s: Node = g.sim
	var fights: int = s.fights
	var day: int = s.day
	s.rng.seed = 152
	for reclaim in [false, true]:
		s.hog.at = s.Map.DEN
		s.hog.face = PI
		s.pet.at = s.hog.at + Vector3(0, 0, 2.6)
		s.pet.face = 0.0
		g._settle()
		s.wake(false)
		if reclaim:
			s.hog.f.hp = 3.0                         # the powered bite finishes it in one
		else:
			s.pet.f.hp = 1.0
		var bites := 0
		for i in 900:
			if reclaim:
				s._pause = 9.0
				if s.pet.idle():
					bites += 1
					g.press("bite")
			g._process(1.0 / 30.0)
			if s.over != "":
				break
		var button := "KEEP GOING" if reclaim else "CARRY IT HOME"
		var start := Time.get_ticks_msec()
		while s.over != "" and _find(button) == null and Time.get_ticks_msec() - start < 15000:
			await _frames(1)
		if _find(button) == null:
			g.set_process(true)
			_fail("Forest rematch missed " + button)
			return
		if not reclaim:
			await _shot("forest_displaced")
			_check(s.lost_to == "boar" and not g.place._flowers.visible and _has_words("boar holds the Forest"), "FOREST LOST GROUND PASS (the boar took it)")
			await _click(button)
			await _click("SKIP")
			for i in 150:
				g._process(1.0 / 30.0)
			await _frames(3)
		else:
			await _shot("forest_reclaimed")
			_check(s.holds_forest() and s.mine and bites == 1 and s.beaten == 1 and s.fights == fights + 2 and s.day == day + 1 and g.place._flowers.visible and _has_words("won the Forest back") and _has_words("POUNCE hits harder"), "FOREST RECLAIM PASS (the boar lost, POUNCE improved and Old Moss still yields)")
			await _click(button)
	g.set_process(true)


## Check the night challenge after reclaiming, on the same save.
func _forest_bat(g: Node) -> void:
	g.set_process(false)
	var s: Node = g.sim
	s.hour = 22.0
	s.pet.at = Vector3(0, 0, 8.2)
	s.pet.face = 0.0
	g._bot_stick = Vector2.ZERO
	g._settle()
	for i in 24:
		g._process(1.0 / 30.0)
	g.life.bat.position = Vector3(0, 3.1, 5.1)
	g.life.bat.show()
	g.press("dive")
	for i in 12:
		g._process(1.0 / 30.0)
	await _shot("forest_swoop")
	_check(s.boar == s.bat and s.bat.b == g.life.bat and s.bat.move == "swoop" and s.bat.phase == "tell"
			and g._mark.visible and g._tell.visible and g._tell.text == "SWOOP!" and s.holds_forest(),
			"FOREST BAT PASS (the circling bat warns before its swoop and the Forest is still yours)")
	g.set_process(true)


## The bot advances the fight by hand, but the morning fade runs on SceneTree time.
## Hold the camera still until the save gate opens and the actual overlay has cleared.
func _scar_hold(g: Node) -> bool:
	var start := Time.get_ticks_msec()
	while g._asleep_ms != 0 or g._dark.modulate.a > 0.001:
		if Time.get_ticks_msec() - start > 8000:
			return false
		await g.get_tree().process_frame
		g._wake()
	return g._home == null and not g._new_scar.is_empty() and g._seeing() == 1.0


func _forest_checks() -> void:
	await _click("BACK TO THE FOREST")
	await _wait_scene("Forest")
	var g := get_tree().current_scene
	g.set_process(false)                       # the bot turns the clock itself: the same on a slow machine
	var go := func(stick: Vector2, secs: float):
		g._bot_stick = stick
		for i in int(secs * 30.0):
			g._process(1.0 / 30.0)
		g._bot_stick = Vector2.ZERO
	go.call(Vector2.ZERO, 0.4)
	await _shot("forest_home")
	var home: Vector3 = g.sim.pet.at
	_check(g._sleep_btn.visible, "FOREST HOME PASS (day %d, and you can sleep)" % g.sim.day)
	go.call(Vector2.ZERO, 5.6)
	await _shot("forest_narrator")
	_check(g.narrator.showing() == g.sim.story.SAYS["wake"][0] and g.narrator.written() == g.narrator.showing().length(), "NARRATOR PASS (\"%s\")" % g.narrator.showing())
	go.call(Vector2(0, -1), 3.0)
	await _shot("forest_walk")
	var walked: float = home.distance_to(g.sim.pet.at)
	var beside: float = g.person.position.distance_to(g.sim.pet.at)
	_check(walked > 8.0 and beside < 6.0 and not g._sleep_btn.visible, "FOREST WALK PASS (%.0f m from home, your person %.1f m away)" % [walked, beside])
	var most := 0.0
	for spot: Array in [[5, -PI / 2, -0.16], [5, -PI / 2, 0.0], [31, -PI / 2, -0.32], [31, -PI / 2, -0.16]]:
		most = maxf(most, await _head_behind(g, spot[0], spot[1], spot[2]))
	_check(most < 3.5, "FOREST TRUNK PASS (%.1f%% of your pet's head hidden at most, right behind a trunk)" % most)
	await _old_moss(g, go)
	g.sim.pet.at = Vector3(4.6, 0, -5.0)
	g.sim.pet.face = 0.55
	g._yaw = 0.55
	g._settle()
	g.sim.boar.at = Vector3(2.6, 0, -9.4)
	g.sim.boar.face = 2.6
	g.sim._eat = 99.0
	go.call(Vector2(0, -0.3), 0.5)
	await _shot("forest_hidden")
	var hid: bool = g.sim.hidden and not g.sim.fighting()
	g.sim.boar.at = g.sim.pet.at + g.sim.pet.fwd() * 2.6
	g.sim.boar.face = g.sim.pet.face
	g.press("pounce")
	for i in 40:
		g._process(1.0 / 30.0)
		if g.sim.fighting():
			break
	await _shot("forest_ambush")
	_check(hid and g.sim.fighting() and g.sim.boar.f.hp < g.sim.boar.f.max_hp - g.sim.t.ambush_dmg, "FOREST AMBUSH PASS (hidden in the grass, then %.0f off it in one blow)" % (g.sim.boar.f.max_hp - g.sim.boar.f.hp))
	g.sim.pet.f.hp = 1.0
	for i in 900:
		g._process(1.0 / 30.0)
		if g.sim.over != "":
			break
	var t := Time.get_ticks_msec()
	while _find("CARRY IT HOME") == null and Time.get_ticks_msec() - t < 90000:      # a slow machine's game clock lags far behind the real one
		await _frames(1)
	await _shot("forest_lost")
	var lost: bool = g.sim.over == "lost"
	var c := ConfigFile.new()
	c.load(g.tally_path)
	var told: String = g._save_line.text
	g.save_failed = true                         # as if the phone were full: the card says so, then the next try gets through
	g._saved_ms = Time.get_ticks_msec()
	g._tell_save()
	var waits: String = g._save_line.text
	await _shot("forest_result_waits")
	g._saved_ms = -99999
	g._process(1.0 / 30.0)
	_check(told == "Saved." and waits == g.RESULT_WAITS and g._save_line.text == "Saved." and not g.save_failed and c.get_value("forest", "all", 0) == 1,
		"FOREST RESULT PASS (saved and counted once, and the card says so when it isn't)")
	await _click("CARRY IT HOME")
	go.call(Vector2.ZERO, 5.6)
	await _shot("forest_carried")
	var up: float = g.sim.pet.b.air
	go.call(Vector2.ZERO, 5.0)
	_check(up > 0.4 and g._home == null and g.sim.scars.size() == 1 and g.sim.pet.b.scars == g.sim.scars, "CARRIED HOME PASS (%.1f m up in their arms, and a scar in the morning: %s)" % [up, g.sim.scars])
	go.call(Vector2.ZERO, 0.9)
	var visible := await _scar_hold(g)
	_check(visible, "FOREST SCAR PASS (morning fade finished during the close-up)")
	if visible:
		await _shot("forest_scar")
	_check(lost and g.sim.over == "" and g.sim.pet.f.hp == g.sim.pet.f.max_hp and g.sim.Map.at_home(g.sim.pet.at) and g.sim.day == 2, "FOREST LOSING PASS (you wake up at home, day %d)" % g.sim.day)
	g.sim.hour = 22.0
	go.call(Vector2(0, -1), 1.2)
	await _shot("forest_night")
	g.sim.boar_mood = "doze"
	var at: Vector3 = g.sim.pet.at
	g.set_process(true)
	await _click("PAUSE")
	await _frames(3)
	_check(_find("START OVER") == null, "FOREST PAUSE PASS (nothing in the pause card throws your days away)")
	await _click("TITLE")
	await _wait_scene("Title")
	await _click("BACK TO THE FOREST")
	await _wait_scene("Forest")
	g = get_tree().current_scene
	_check(g.sim.day == 2 and g.sim.night() and g.sim.pet.at.distance_to(at) < 3.0, "FOREST SAVE PASS (day %d, night, %.1f m from where you left it)" % [g.sim.day, g.sim.pet.at.distance_to(at)])
	await _forest_is_yours(g)
	await _forest_reclaim(g)
	await _forest_bat(g)
	await _click("PAUSE")
	await _click("TITLE")
	await _wait_scene("Title")


## FIGHT THE BOAR, start to finish: two fingers at once, a call in the middle, a whole fight, the card, again.
func _brawl_checks() -> void:
	const Bot = preload("res://scripts/brawl_bot.gd")
	const Rules = preload("res://scripts/brawl_rules.gd")
	var Q = preload("res://scripts/quality.gd")
	Q.apply(get_tree(), 0)
	await _click("FIGHT THE BOAR")
	await _wait_scene("Brawl")
	var g := get_tree().current_scene
	g.sim.rng.seed = 21
	await _frames(4)
	await _shot("boar_start")
	# left thumb drags the stick away from you, right thumb bites, at the same time
	var from: Vector3 = g.sim.pet.at
	var gap: float = from.distance_to(g.sim.boar.at)
	_finger(0, g.pad.home(), "down")
	_finger(0, g.pad.home() + Vector2(30, -80), "drag")
	await _frames(8)
	_finger(1, g.pad.spot("bite"), "down")
	await _frames(2)
	var both: bool = g.pad.vec.length() > 0.8 and (g.sim.pet.move == "bite" or g.sim.pet.f.hp > 0 and g.pad._lit.has("bite"))
	_finger(1, g.pad.spot("bite"), "up")
	await _frames(4)
	_finger(0, g.pad.home(), "up")
	await _frames(3)
	_check(both and g.sim.pet.at.distance_to(from) > 0.4 and g.pad.vec == Vector2.ZERO,
		"TWO THUMBS PASS (moved %.1f m and bit at the same time, stopped on letting go)" % g.sim.pet.at.distance_to(from))
	# a finger on STRIKE takes health off the boar and its tusks
	g.sim.reset()
	g.sim._pause = 99.0
	g.sim.boar.at = Vector3(0, 0, -1.2)
	g.sim.pet.at = Vector3(0, 0, 1.2)
	await _frames(2)
	var tusks: float = g.sim.boar.f.parts["tusks"]
	_finger(1, g.pad.spot("strike"), "down")
	await _frames(2)
	_finger(1, g.pad.spot("strike"), "up")
	for i in 40:
		if g.sim.boar.f.parts["tusks"] < tusks:
			break
		await _frames(1)
	_check(g.sim.boar.f.parts["tusks"] < tusks and g.sim.boar.f.hp < g.sim.boar.f.max_hp,
		"TOUCH HITS PASS (STRIKE by finger: tusks %d to %d, boar %d of %d)" % [tusks, g.sim.boar.f.parts["tusks"], g.sim.boar.f.hp, g.sim.boar.f.max_hp])
	# a wind-up on screen: words and ground marks
	g.sim.reset()
	g.sim.begin(g.sim.boar, "charge")
	for i in 60:
		if g.sim.boar.phase == "tell" and g.sim.boar.left < 0.35:
			break
		await _frames(1)
	await _shot("boar_charge")
	_check(g._mark.visible and g._tell.visible and g._tell.text == "CHARGE!", "WARNING PASS (CHARGE! over the boar, its path on the ground)")
	# a call mid-fight pauses it and nothing moves; back resumes
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(5)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	var t0: float = g.sim.time
	await _frames(5)
	var held: bool = g.paused and g.sim.time == t0 and _find("RESUME") != null
	await _shot("boar_pause")
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(5)
	_check(held and not g.paused and g.sim.time > t0, "BOAR PAUSE PASS (a call stops the fight, back carries on)")
	# a whole fight by the bot (stepped without drawing), then the last blow on screen
	g.sim.reset()
	var bot := Bot.new("good", 5)
	var broke: Array = []
	g.set_process(false)
	while g.sim.over == "" and g.sim.time < 200.0:
		bot.think(g.sim, 1.0 / 60.0)
		g.sim.step(1.0 / 60.0)
		for e: Dictionary in g.sim.events.duplicate():
			if e.kind == "broke":
				broke.append(e.part)
				if broke.size() == 1:
					g._react(e)
					g._camera(1.0, 0.0)
					g._words(0.0)
					await _shot("boar_broken")
			if e.kind == "over":
				g._react(e)
		g.sim.events.clear()
	var secs: float = g.sim.time
	g.set_process(true)
	# a thumb still on the stick when the card comes up, and lifted over the card
	_finger(0, g.pad.home(), "down")
	_finger(0, g.pad.home() + Vector2(30, -80), "drag")
	await _frames(2)
	var holding: bool = g.pad.vec.length() > 0.8 and _find("FIGHT AGAIN") == null
	await get_tree().create_timer(2.0).timeout
	var since := Time.get_ticks_msec()
	while _find("FIGHT AGAIN") == null and Time.get_ticks_msec() - since < 9000:      # the card waits until the loser has been seen to fall: long, at two pictures a second
		await get_tree().process_frame
	await _frames(3)
	_finger(0, g.pad.home() + Vector2(30, -80), "up")
	await _frames(2)
	await _shot("boar_card")
	var told := broke.filter(func(p): return Rules.BOAR.values().has(p)).all(func(p): return _has_words(Rules.WORDS[p].to_lower()))
	_check(g.sim.over == "won" and broke.size() >= 2 and told and _find("FIGHT AGAIN") != null,
		"BOAR FIGHT PASS (won in %.0f s, broke %s, and the card says so)" % [secs, broke])
	await _click("FIGHT AGAIN")
	await _frames(3)
	_check(g.sim.over == "" and g.sim.boar.f.hp == g.sim.boar.f.max_hp and g.sim.boar.f.broken_parts().is_empty() and _find("FIGHT AGAIN") == null,
		"AGAIN PASS (one tap and a whole new boar)")
	var still: bool = g.pad.vec == Vector2.ZERO and g.sim.stick == Vector2.ZERO
	_finger(2, g.pad.home(), "down")
	_finger(2, g.pad.home() + Vector2(80, 0), "drag")
	await _frames(3)
	var taken: bool = g.pad.vec.x > 0.8 and g.sim.stick != Vector2.ZERO
	_finger(2, g.pad.home() + Vector2(80, 0), "up")
	await _frames(3)
	_check(holding and still and taken and g.pad.vec == Vector2.ZERO,
		"LET GO PASS (stick held into the card and lifted there: the new fight starts still, and another finger can steer)")
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(3)
	# leave in the middle, hurt: the title offers the same boar back, and it's still hurt
	g.sim.boar.f.hp = 123.0
	await _click("TITLE")
	await _wait_scene("Title")
	await _click("BACK TO THE BOAR")
	await _wait_scene("Brawl")
	g = get_tree().current_scene
	await _frames(3)
	await _shot("boar_back")
	_check(g.paused and is_equal_approx(g.sim.boar.f.hp, 123.0) and _find("RESUME") != null, "BACK TO IT PASS (the same hurt boar, waiting)")
	await _click("START OVER")
	await _frames(2)
	var whole: bool = g.sim.boar.f.hp == g.sim.boar.f.max_hp and not g.paused
	g.forget_fight()
	g.sim.over = "lost"
	g.leave()
	await _wait_scene("Title")
	_check(whole and _find("FIGHT THE BOAR") != null, "START OVER PASS (a fresh boar, nothing left behind)")
	Q.apply(get_tree(), 2)


func _has_words(text: String) -> bool:
	return get_tree().root.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and l.text.contains(text))


func _check(ok: bool, line: String) -> void:
	if ok:
		print(line)
	else:
		failed = true
		print("FAIL: " + line)


func _fail(step: String) -> void:
	print("AUTOPLAY FAIL " + step)
	get_tree().quit(1)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait_scene(node_name: String) -> void:
	for i in 600:
		var s := get_tree().current_scene
		if s != null and s.name == node_name:
			await _frames(2)
			return
		await _frames(1)
	_fail("scene " + node_name)


func _shot(name: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join("flow_%s.png" % name))


## The visible, enabled button whose text starts with `prefix` (topmost sheet wins).
func _find(prefix: String) -> Button:
	var found: Button = null
	for b in get_tree().root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.text.begins_with(prefix) and not b.is_queued_for_deletion():
			found = b
	return found


func _click(prefix: String) -> void:
	var b := _find(prefix)
	if b == null:
		_fail("no button " + prefix)
		return
	await _click_node(b)


func _click_node(c: Control) -> void:
	if c == null:
		_fail("no node")
		return
	var sc := c.get_parent()
	while sc != null and not sc is ScrollContainer:
		sc = sc.get_parent()
	if sc != null:
		(sc as ScrollContainer).ensure_control_visible(c)
		await _frames(3)
	await _tap_at(c.get_global_rect().get_center())


## A real tap at a canvas point: converted to window pixels and sent through Input.
func _tap_at(p: Vector2) -> void:
	var w := get_viewport().get_final_transform() * p
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = w
		e.global_position = w
		Input.parse_input_event(e)
		await _frames(2)



func _has_label(text: String) -> bool:
	for label in get_tree().root.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text == text:
			return true
	return false
