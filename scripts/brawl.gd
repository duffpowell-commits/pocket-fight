extends Node3D
## The boar fight you play: draws brawl_sim.gd, feeds it two thumbs, and gives every blow its weight (freeze,
## shake, sound, dirt, words). The rules live in brawl_rules.gd, the numbers in brawl_tuning.gd.
## Scope doc, section 6: this is the fight test. Duff should be able to say which part broke and what it changed.

const Concept = preload("res://scripts/concept.gd")
const UI = preload("res://scripts/ui.gd")
const Sim = preload("res://scripts/brawl_sim.gd")
const Rules = preload("res://scripts/brawl_rules.gd")
const Pad = preload("res://scripts/fight_pad.gd")
const Meadow = preload("res://scripts/meadow.gd")
const Look = preload("res://scripts/look.gd")
const SettingsSheet = preload("res://scripts/settings_sheet.gd")
const TELEGRAPH = preload("res://shaders/telegraph.gdshader")
const Store = preload("res://scripts/save_game.gd")
const Kept = preload("res://scripts/kept.gd")
const MyPet = preload("res://scripts/pets/my_pet.gd")
const ClearNote = preload("res://scripts/clear_note.gd")
const SAVE_EVERY := 3.0           # seconds of fighting between two saves, so even a sudden kill costs little
const CANT_SAVE := "This fight can't be saved right now. Your phone may be full."
const SAVE_WORDS := {Kept.PENDING: "Saving...", Kept.YES: "Saved.", Kept.NO: "Your browser isn't keeping this fight."}
## The end card is about a fight that has to go, not stay, so it says how the clearing goes. A late answer still counts.
const FALL := 0.7                  # seconds of falling you get to see before the card
const OVER_WORDS := {Kept.PENDING: "Saving...", Kept.YES: "Saved.", Kept.NO: "This fight isn't cleared yet. Close the game now and it can come back."}
static var tally_path := "user://brawl.cfg"                # how many fights, so "five more without being asked" can be counted
const TUNE := {"cam_high": [0.1, 1.2], "cam_near": [2.0, 9.0], "cam_gap": [0.0, 1.5], "cam_side": [0.0, 1.5], "cam_fov": [25.0, 70.0],
	"cam_turn": [0.0, 4.0], "shake": [0.0, 1.0], "mo_speed": [0.1, 1.0]}
const TELL_WORDS := {"swoop": "SWOOP!", "strike": "STRIKE!", "splash": "SPLASH!", "charge": "CHARGE!", "hook": "HOOK!", "fling": "MUD!", "shove": "SHOVE!", "gore": "TOSS!", "slam": "SLAM!", "bellow": "BELLOW!"}

static var save_path := "user://boar_fight.json"     # its own file: the monster maker's save is never touched

var cam_high := 0.40
var cam_near := 4.3
var cam_gap := 0.62
var cam_side := 0.85             # how far round from straight behind the pet, radians
var cam_fov := 40.0
var cam_turn := 1.5
var shake := 0.10
var mo_speed := 0.30             # how fast time runs in the slow moments: a break, a throw, the last blow

var sim: Sim
var pad: Pad
var cam: Camera3D
var paused := false
var _saved_ms := 0                  # the clock at the last try to save
var _begun := 0                     # fights started in this scene
var kept := Kept.new()
var _save_line: Label
var save_failed := false           # the last try to save didn't work
var no_finger_dev_menu := true   # three fingers down is normal in a fight (debug_menu.gd)
var seed_ := 0
var _yaw := 0.7
var _focus := Vector3.ZERO
var _dist := 6.0
var _big := 0.0                    # 1 = the one you're up against is as big as Old Moss
var _give := {"boar": 0.0, "person": 0.0}      # how much further back it stands to keep them in
var _tick := 0.0
var _body := PackedVector3Array()      # the pet, bone by bone, this frame
var _trauma := 0.0
var _up := 0.0                     # how high the pet is, as the camera has caught it
var _punch := 0.0                  # the camera leaning in on a heavy blow, 0..1
var _tilt := 1.0
var _shoved := Vector3.ZERO        # the camera knocked along with the body
var _fell := 0.0                   # how much of the fall there has been, in the fight's own time
var _mo := 0.0                     # seconds of slow time left
var _struck: Variant = null        # who took the last blow
var _t := 0.0
var _hud: Control
var _hud_k := 1.0                 # how much bigger the controls are drawn: 1 sideways, up to 1.9 on an upright screen
var _ahead := 0.9                 # how far the pet reaches in front of where it stands, and behind: some are all tail
var _behind := 0.9
var _bars: Control
var _banner: Label
var _sub: Label
var _banner_left := 0.0
var _break_half_width := 0.0
var _tell: Label
var _cue_target := ""
var _floats: Array = []          # [label, world point, seconds left]
var _mark: MeshInstance3D        # telegraph on the ground
var _pause_btn: Button
var _sheet: VBoxContainer
var _bits: Array = []            # bits of tusk in the air: [node, velocity, spin, seconds]
var _step_l := false
var _most := 2                     # the most detail this fight may still use: a slow phone lowers it, nothing raises it until the next fight
var _slow_t := -2.0              # seconds watched so far; below 0 = the first frames, which don't count
var _slow_n := 0
var _last_us := 0
var fps := 0                     # what this phone really managed, shown on the card
var _bot_stick := Vector2.INF    # the autoplay bot steers without fingers


func _ready() -> void:
	add_to_group("tunable")
	add_to_group("camera_rig")
	var low: bool = get_node("/root/Settings").get_value("low_graphics")
	_place(low)
	sim = _new_sim()
	add_child(sim)
	if seed_ != 0:
		sim.rng.seed = seed_
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 140.0
	add_child(cam)
	_mark = MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(20, 20)
	_mark.mesh = pl
	var mm := ShaderMaterial.new()
	mm.shader = TELEGRAPH
	_mark.material_override = mm
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.visible = false
	add_child(_mark)
	_build_hud()
	get_viewport().size_changed.connect(_turned)
	get_node("/root/Settings").changed.connect(func(k: String):
		if not is_inside_tree():
			return
		if k in ["text_size", "left_handed", "high_contrast", "colorblind"]:
			_build_hud()
		if k == "tier":
			_dress())
	var dm := get_node_or_null("/root/DebugMenu")
	if dm != null:
		dm.apply_tune(self)
	get_node("/root/Audio").music_layers("music_loop", "music_combat")
	_open()


## Where it happens, who is in it, and how it starts. The Forest (forest.gd) has its own of all three.
func _place(low: bool) -> void:
	Meadow.build(self, low)
	_ring()


func _new_sim() -> Node:
	return Sim.new()


func _open() -> void:
	var had := saved_fight()
	_begin(had)
	if not had.is_empty() and sim.time > 0.0:
		pause("STILL FIGHTING")        # you come back to it standing still, and go on when you're ready


## The fight that was going on when the app was closed or killed, or {}.
static func saved_fight() -> Dictionary:
	var s := Store.new()
	s.path = save_path
	var d := s.read()
	s.free()
	if str(d.get("whose", "")) != whose():             # you keep another pet now. Nothing has to be thrown away for that: its fight just isn't yours
		return {}
	return d.get("fight") if d.get("fight") is Dictionary else {}


## Whose fight it is: the mark of the pet you keep (pet_recipe.gd, store). "" for a pet kept before there were marks, or none, and a fight saved
## back then says nothing either, so those two still find each other, until another pet is kept.
static func whose() -> String:
	return MyPet.Recipe.mark_of(MyPet.path)


## For tools that film or photograph a fight: everything goes to files of their own, so the player's fight and tally stay as they are.
## Call it before the scene loads.
static func pretend() -> void:
	save_path = "user://pretend_fight.json"
	tally_path = "user://pretend_tally.cfg"
	for p: String in [save_path, tally_path]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


static func forget_fight() -> bool:
	var s := Store.new()
	s.path = save_path
	var ok := s.clear()
	s.free()
	return ok


## The same from inside a fight: it knows whether that worked, and the browser is asked until the old fight is really gone.
func _forget() -> bool:
	var old := not saved_fight().is_empty()        # already empty: whatever is being waited for stays the question
	var since := Kept.now()
	var ok := forget_fight()
	if old:
		kept.ask(save_path, Store.NOTHING, since)
		Kept.clearing(save_path, since, ok)
	_note(ok)
	return ok


func _note(ok: bool) -> void:
	if not ok and not save_failed:
		get_node("/root/Telemetry").event("save_failed", {"where": "boar_fight"})
	save_failed = not ok


## Save the fight as it stands. Nothing to save once it's over. False if it couldn't be saved: the last good save
## stays, the pause card says so, and the next try comes in three seconds.
func checkpoint() -> bool:
	_saved_ms = Time.get_ticks_msec()
	if sim.over != "":
		return _forget()
	var s := Store.new()
	s.path = save_path
	var since := Kept.now()
	var ok := s.write({"fight": sim.to_dict(), "whose": whose()})
	if ok:
		kept.ask(save_path, s.last_text, since)
		Kept.replaced()
	s.free()
	_note(ok)
	return ok


func _begin(from: Dictionary = {}) -> void:
	_close_sheet()
	if from.is_empty() or not sim.from_dict(from):
		sim.reset()
		_forget()
	_saved_ms = Time.get_ticks_msec()
	_begun += 1
	_clean()
	Kept.show("fights", _begun)
	_yaw = sim.pet.face + cam_side * (-1.0 if get_node("/root/Settings").get_value("left_handed") else 1.0)
	_dist = cam_near + sim.pet.at.distance_to(sim.boar.at) * cam_gap
	_measure()
	_camera(1.0, 0.0)
	var c := ConfigFile.new()
	c.load(tally_path)
	var new_here := int(c.get_value("fights", "all", 0)) < 2        # said twice, then never again
	_banner.add_theme_color_override("font_color", UI.ink())
	_say("WILD BOAR", "Red ground? DODGE." if new_here else "", 3.0 if new_here else 1.4)
	_sfx("beast_roar")
	get_node("/root/Audio").set_intensity(1.0)


## Nothing of the last fight's throws and blows is left in the camera or the air.
func _clean() -> void:
	_clear_floats()
	_mo = 0.0
	_give = {"boar": 0.0, "person": 0.0}
	_punch = 0.0
	_up = 0.0
	_shoved = Vector3.ZERO
	_tilt = 1.0
	_trauma = 0.0
	_struck = null
	for b in _bits:
		b[0].queue_free()
	_bits.clear()
	_last_us = 0
	_slow_t = -1.5
	_slow_n = 0
	_most = 2                                 # a new fight or a new day starts at the detail GRAPHICS asks for
	_dress()


## The edge of the ground: a ring of darker, taller tufts and stones, so you can see where it ends.
func _ring() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var rock := SphereMesh.new()
	rock.radial_segments = 7
	rock.rings = 4
	mm.mesh = rock
	mm.instance_count = 70
	for i in mm.instance_count:
		var a := TAU * i / mm.instance_count + rng.randf_range(-0.03, 0.03)
		var r := rng.randf_range(10.0, 11.2)
		var s := rng.randf_range(0.18, 0.62)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3(s * 1.3, s * 0.8, s)), Vector3(cos(a) * r, s * 0.12, sin(a) * r)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Look.thing(Color("6f6856"), 0.0060)
	add_child(mi)


# ---------------------------------------------------------------- the screen

func _build_hud() -> void:
	if _hud != null:
		_hud.get_parent().remove_child(_hud)
		_hud.queue_free()
	else:
		var layer := CanvasLayer.new()
		layer.name = "Screen"
		add_child(layer)
	_hud = Control.new()
	_hud.name = "Hud"
	_hud.theme = UI.theme()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_node("Screen").add_child(_hud)
	_fit_hud()
	var left: bool = get_node("/root/Settings").get_value("left_handed")
	pad = Pad.new()
	pad.left = left
	pad.sim = sim
	pad.pressed.connect(press)
	_hud.add_child(pad)
	_bars = Control.new()
	_bars.name = "Bars"
	_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	_hud.add_child(_bars)
	_banner = _line(38, 100 + (WORDS_LOWER if upright() else 0.0))
	_sub = _line(24, 148 + (WORDS_LOWER if upright() else 0.0))
	_say("", "", 0.0)       # The new HUD has no active break or reserved space.
	_tell = _line(30, 0)
	_tell.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_tell.size = Vector2(260, 40)
	_tell.add_theme_color_override("font_color", UI.key("warn"))
	var note := ClearNote.new()              # under your own bar, clear of the boar's
	note.anchor_left = 1.0 if left else 0.0
	note.anchor_right = note.anchor_left
	var w := get_viewport().get_visible_rect().size.x / _hud_k
	var wide := minf(330.0, (w - minf(420.0, w * 0.42)) * 0.5 - 28.0)
	note.offset_left = -16.0 - wide if left else 16.0
	note.offset_right = note.offset_left + wide
	if left:
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.offset_top = 64
	if upright():                            # no room beside the boar's health: a row of its own under it, all the way across
		note.anchor_left = 0.0
		note.anchor_right = 1.0
		note.offset_left = 20
		note.offset_right = -20
		note.offset_top = _boar_box().end.y + 10
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(note)
	_pause_btn = UI.button("PAUSE", func(): pause())
	_pause_btn.anchor_left = 0.0 if left else 1.0
	_pause_btn.anchor_right = _pause_btn.anchor_left
	_pause_btn.offset_left = 20 if left else -150
	_pause_btn.offset_right = _pause_btn.offset_left + 130
	_pause_btn.offset_top = 16
	_pause_btn.offset_bottom = 16 + UI.MIN_TOUCH
	_pause_btn.add_theme_font_size_override("font_size", mini(UI.font_size(22), 26))
	_hud.add_child(_pause_btn)
	_floats.clear()
	get_node("/root/Subs").between(310.0 if left else 250.0, 250.0 if left else 310.0, self)      # captions stay clear of both thumbs


## Held upright (a browser window can be), everything is measured against the narrow side and the controls would be the size of a fingernail:
## they're drawn bigger, and the boar's health goes on a row of its own.
const LOWER := 80.0                    # the boar's health
const WORDS_LOWER := 200.0             # the big words, under that and under the note about the last fight, three lines of it
func upright() -> bool:
	var s := get_viewport().get_visible_rect().size
	return s.y > s.x


func _fit_hud() -> void:
	var s := get_viewport().get_visible_rect().size
	_hud_k = clampf(s.y / maxf(s.x, 1.0), 1.0, 1.9)
	_hud.scale = Vector2.ONE * _hud_k
	_hud.anchor_right = 1.0 / _hud_k
	_hud.anchor_bottom = 1.0 / _hud_k
	if get_viewport() is Window:
		get_viewport().oversampling_override = get_viewport().get_screen_transform().get_scale().x * _hud_k if _hud_k > 1.0 else 0.0      # words drawn at the size they're shown, not blown up


func _exit_tree() -> void:
	if get_viewport().size_changed.is_connected(_turned):      # turning the phone as you leave would lay out a screen that's gone
		get_viewport().size_changed.disconnect(_turned)
	if get_viewport() is Window:
		get_viewport().oversampling_override = 0.0


func _turned() -> void:
	if _hud == null:
		return
	var s := get_viewport().get_visible_rect().size
	if not is_equal_approx(_hud_k, clampf(s.y / maxf(s.x, 1.0), 1.0, 1.9)):
		_build_hud()


## Where a place in the world is on the screen, in the controls' own measure.
func _on_hud(p: Vector3) -> Vector2:
	return cam.unproject_position(p) / _hud_k


func _line(size: int, top: float) -> Label:
	var l := UI.label("", size)
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = top
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_constant_override("outline_size", 12)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_hud.add_child(l)
	return l


## The boar's health and its three parts under it.
func _boar_box() -> Rect2:
	var w := get_viewport().get_visible_rect().size.x / _hud_k
	var bw := minf(420.0, w - 40.0 if upright() else w * 0.42)
	return Rect2((w - bw) * 0.5, 36.0 + (LOWER if upright() else 0.0), bw, 58)


func _draw_bars() -> void:
	var w := _bars.size.x
	var left: bool = pad.left
	# the boar: middle of the top edge, its three parts under it
	var box := _boar_box()
	var bw := box.size.x
	var x := box.position.x
	_bar(Rect2(x, box.position.y, bw, 18), sim.boar.f.hp / sim.boar.f.max_hp, UI.key("bad"), Rules.NAMES[sim.boar.who])
	var cw := (bw - 16.0) / 3.0
	var i := 0
	var moves := ["charge", "hook", "fling"] if sim.boar.who == "boar" else ["slam", "gore", "bellow"]
	if sim.boar.who == "otter":
		moves = ["charge", "strike", "splash"]
	elif sim.boar.who == "bat":
		moves = ["swoop"]
		cw = bw
	for m: String in moves:
		var part: String = sim.boar.f.moves[m]
		var r := Rect2(x + i * (cw + 8.0), box.position.y + 26, cw, 32)
		var k: float = sim.boar.f.parts[part] / sim.boar.f.part_max
		var gone: bool = sim.boar.f.broken(part)
		_bars.draw_rect(Rect2(r.position - Vector2(3, 3), r.size + Vector2(6, 8)), UI.PAPER_INK)
		_bars.draw_rect(r, UI.PANEL)
		if not gone:
			_bars.draw_rect(Rect2(r.position, Vector2(bar_width(k, r.size.x), r.size.y)), Color(UI.key("bad").darkened(0.35), 0.9))
		_bars.draw_rect(r, UI.key("bad") if gone else Color(UI.PAPER, 0.8), false, 1.5)
		_word(_bars, ("NO " + Rules.MOVE_WORDS[m]) if gone else Rules.WORDS[part], r.position + Vector2(cw * 0.5, 23), 19, Color(UI.INK, 0.6) if gone else UI.INK, cw)
		if gone:
			_bars.draw_line(r.position + Vector2(6, 15), r.position + Vector2(cw - 6, 15), Color(UI.key("bad"), 0.55), 3.0)
		i += 1
	# you: the top corner over the stick
	var pw := minf(230.0, w * 0.22)
	_bar(Rect2(w - 20 - pw if left else 20.0, 36, pw, 18), sim.pet.f.hp / sim.pet.f.max_hp, UI.key("good"), "YOUR PET")


func _bar(r: Rect2, k: float, c: Color, title: String) -> void:
	_bars.draw_rect(Rect2(r.position - Vector2(5, 4), r.size + Vector2(10, 11)), UI.PAPER_INK)      # inked, heavier underneath
	_bars.draw_rect(r.grow(1.5), UI.PAPER)
	_bars.draw_rect(r, UI.PANEL)
	_bars.draw_rect(Rect2(r.position, Vector2(bar_width(k, r.size.x), r.size.y)), c)
	_word(_bars, title, Vector2(r.get_center().x, r.position.y - 9), 22, UI.INK, r.size.x)


## An empty bar means down, and nothing else does: the last sliver of health still shows.
static func bar_width(k: float, full: float) -> float:
	return 0.0 if k <= 0.0 else clampf(full * k, minf(6.0, full), full)


func _word(on: Control, text: String, at: Vector2, base: int, c: Color, room: float) -> void:
	var font := UI.word_font()
	var s := UI.fit_size(text, mini(UI.font_size(base), base + 5), Vector2(room - 4.0, 40))
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	on.draw_string_outline(font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 6, Color(UI.PAPER_INK, 0.95))
	on.draw_string(font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)


func _say(big: String, small: String, secs: float) -> void:
	_banner.text = big
	_sub.text = small
	_banner_left = secs
	_break_half_width = 0.0


func _clear_floats() -> void:
	for f: Array in _floats:
		f[0].hide()
		f[0].queue_free()
	_floats.clear()
	_cue_target = ""


func _float(text: String, at: Vector3, c: Color, size: int = 22) -> void:
	var l := _line(size, 0)
	l.set_anchors_preset(Control.PRESET_TOP_LEFT)
	l.size = Vector2(300, 40)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text = text
	l.add_theme_color_override("font_color", c)
	_cue_target = sim.boar.who
	_floats.append([l, at, 0.8])


# ---------------------------------------------------------------- one frame

func press(move: String) -> void:
	if not paused:
		sim.press(move)


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_tell_save()
	if paused:
		pad.let_go()
		return
	_t += dt
	_keep_up()
	var slow_left := _mo
	_mo = maxf(0.0, _mo - dt)
	if slow_left > 0.0:        # the big moments run slow, and ease back in
		dt *= lerpf(1.0, mo_speed, minf(1.0, slow_left / 0.25))
	sim.stick = _steer().rotated(-_yaw)                  # "up" is away from you, whatever way the camera faces
	sim.near_side = Vector3(sin(_yaw), 0, cos(_yaw))
	sim.god = get_node("/root/DebugMenu").god_mode
	var steps := maxi(1, ceili(dt * 60.0 - 0.001))      # small even steps, so a slow frame can't jump past a blow. Even is the point: a sliver
	for i in steps:                               # of a step left over made a speed out of next to no time, and threw your pet across the Forest
		sim.step(dt / steps)
	_fell = 0.0 if sim.over == "" else _fell + (dt if sim.freeze <= 0.0 else 0.0)
	# Discard only the previous fight's cues, before reacting to hits on the new target.
	if not _floats.is_empty() and _cue_target != sim.boar.who:
		_clear_floats()
	for e in sim.events:
		_react(e)
	sim.events.clear()
	if sim.freeze > 0.0 and _struck != null:             # the frozen moment of a hit: the body that took it shudders
		var amp := 0.030 * minf(1.0, sim.freeze / 0.10)
		_struck.b.position = _struck.at + Vector3(sin(_t * 190.0), 0, cos(_t * 170.0)) * amp
	if sim.over == "" and Time.get_ticks_msec() - _saved_ms > SAVE_EVERY * 1000.0:      # by the clock: a slow phone saves as often as a fast one
		checkpoint()
	_steps(dt)
	_telegraph()
	_camera(1.0 - exp(-7.0 * dt), dt)
	_words(dt)
	_fly(dt)
	_bars.queue_redraw()


## Which way you're pushing: the thumb, or the keys and the left stick of a controller.
func _steer() -> Vector2:
	if _bot_stick != Vector2.INF:
		return _bot_stick
	return pad.vec if pad.vec != Vector2.ZERO else Input.get_vector("move_left", "move_right", "move_up", "move_down")


## Too slow for a fight? Draw less, one step at a time, until it keeps up. Never back up mid-fight.
func _keep_up() -> void:
	var now := Time.get_ticks_usec()
	var real := (now - _last_us) / 1000000.0 if _last_us > 0 else 0.0
	_last_us = now
	_slow_t += minf(real, 0.5)
	if _slow_t <= 0.0:
		return
	_slow_n += 1
	if _slow_t < 1.5:
		return
	fps = roundi(_slow_n / _slow_t)
	_slow_t = 0.0
	_slow_n = 0
	var n: int = sim.pet.b.detail
	var less := plainer(n, fps)
	if less != n:                          # only a phone that really fell behind lowers what this fight may use
		_most = less
		_dress()
		_slow_t = -0.7                     # new drawing has to load: those frames don't count
		_slow_t = -0.7


## Both animals as plain as GRAPHICS asks for, and never fancier than this fight has shown the phone can take.
func _dress() -> void:
	var want: int = mini(sim.pet.b.detail_for_tier(), _most)
	for b: Node in [sim.pet.b, sim.boar.b]:
		if b.detail != want:
			b.set_detail(want)


## How much detail to draw next, after seeing this frame rate with `n`: a phone that can't keep up loses the dots, then the outline.
static func plainer(n: int, at_fps: int) -> int:
	return n if at_fps >= 45 else maxi(0, n - 1)


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.is_echo():
		return
	for a: Array in [["attack", "bite"], ["dodge", "dodge"], ["jump", "pounce"], ["aim", "strike"], ["crouch", "dive"]]:
		if e.is_action(a[0]):
			press(a[1])


func add_trauma(a: float) -> void:
	_trauma = clampf(_trauma + a, 0.0, 1.0)


## How much more of the picture this one needs than a boar: Old Moss is twice as tall, antlers and all.
func _bigger() -> float:
	return 1.0 if sim.boar.who == "moss" else 0.0


## Both animals in the frame, seen from beside and a little behind the pet. It only ever drifts round.
func _camera(k: float, dt: float) -> void:
	_tick = dt
	var gap: Vector3 = sim.boar.at - sim.pet.at
	var d := gap.length()
	if d > 0.4:
		var line := atan2(-gap.x, -gap.z)                       # looking from the pet to the boar
		var a := wrapf(_yaw - line, -PI, PI)
		var side := cam_side * (1.0 - 0.7 * smoothstep(3.5, 7.0, d)) if upright() else cam_side      # upright, a boar far off is up the screen, not off its side
		var want := line + (side if a >= 0.0 else -side)
		var off := wrapf(want - _yaw, -PI, PI)
		var quick := 1.5 if upright() else 1.0        # less room at the sides, so it goes round sooner
		_yaw = wrapf(_yaw + clampf(off * 1.6, -cam_turn, cam_turn) * quick * dt, -PI, PI)
	_up = lerpf(_up, sim.pet.air, 1.0 - exp(-14.0 * dt))        # it looks up as fast as the pet climbs
	_big = lerpf(_big, _bigger(), 1.0 - exp(-3.0 * dt)) if k < 1.0 else _bigger()
	var high := cam_high - 0.13 * _big
	var near := cam_near + 1.9 * _big
	var mid: Vector3 = sim.pet.at.lerp(sim.boar.at, 0.48) + Vector3(0, 0.30 + 0.95 * _up + 0.55 * _big, 0)
	var head: Vector3 = sim.pet.at + sim.pet.fwd() * _ahead * 0.5 + Vector3(0, 0.6 + _up * (1.0 + _ahead), 0)          # in a dive it stands on its tail
	var room := _room_for([_end(false), _end(true), head, sim.boar.at + sim.boar.fwd() * 1.1 * sim.boar.b.size, sim.boar.at - sim.boar.fwd() * 1.1 * sim.boar.b.size],
		mid, _yaw, high, cam_fov, near + d * cam_gap)
	mid += room[1]
	_focus = _focus.lerp(mid, k)
	_focus.y = lerpf(_focus.y, mid.y, 1.0 - exp(-12.0 * dt))
	_dist = lerpf(_dist, maxf(room[0], near + d * cam_gap + sim.pet.air * 1.5), k * 0.7 if k < 1.0 else 1.0)
	cam.v_offset = -0.010 * _dist * maxf(0.0, 1.0 - _up)          # both animals sit above the thumbs
	_trauma = maxf(0.0, _trauma - dt * 2.2)
	var s := _trauma * _trauma * shake
	var jig := Vector3(sin(_t * 71.0), sin(_t * 83.0 + 1.0), sin(_t * 67.0 + 2.0)) * s * 1.6
	_punch = lerpf(_punch, 0.0, 1.0 - exp(-7.0 * dt))
	_shoved = _shoved.lerp(Vector3.ZERO, 1.0 - exp(-8.0 * dt))
	jig += _shoved
	cam.fov = _lens(cam_fov) * (1.0 - 0.16 * _punch)        # it leans in on a heavy blow
	var more := 0.0
	if k < 1.0:              # a cut goes straight to the place it settles in, and the body still stands as the last fight left it
		_body = _bones()
		var hold := _hold(_focus + jig, _yaw, high, cam.fov, _dist, 1.0, "boar")      # shaken and shoved as it is
		_focus += hold[1]
		_dist = hold[0]
		more = hold[2]
	cam.global_position = _focus + Vector3(sin(_yaw) * cos(high), sin(high), cos(_yaw) * cos(high)) * (_dist + more) + jig
	cam.look_at(_focus + jig * 0.4, Vector3.UP)
	cam.rotate_object_local(Vector3.BACK, _tilt * _punch * 0.05)


## How long this pet is, from the bones it stands on: nose to where it stands, and back to the tip of the tail.
func _measure() -> void:
	var b: Node3D = sim.pet.b
	var k: Skeleton3D = b.skeleton
	var to := b.global_transform.affine_inverse() * k.global_transform
	_ahead = 0.0
	_behind = 0.0
	for i in k.get_bone_count():
		var z := (to * k.get_bone_global_rest(i).origin).z
		_ahead = maxf(_ahead, -z + 0.15)
		_behind = maxf(_behind, z + 0.15)


func _end(tail: bool) -> Vector3:
	return sim.pet.at + sim.pet.fwd() * (-_behind if tail else _ahead) + Vector3(0, 0.3, 0)


## Where every bone of the pet is right now, in the middle of whatever it's doing.
func _bones() -> PackedVector3Array:
	var k: Skeleton3D = sim.pet.b.skeleton
	var out := PackedVector3Array()
	var tip := -1
	for i in k.get_bone_count():
		out.append(k.global_transform * k.get_bone_global_pose(i).origin)
		if k.get_bone_name(i).begins_with("tail"):
			tip = i
	if tip > 0:              # a tail goes on past its last joint: 0.26 to 0.36 m, tuft and all
		out.append(out[tip] + (out[tip] - out[k.get_bone_parent(tip)]).normalized() * 0.36)
	return out


## The camera eases after the pet, and a leap or a dodge is quicker than that (Vig, Dec 30 2026: a tail cut off for a moment in some attacks). It
## never falls further behind than this: the whole pet stays on the screen, under the health at the top. Does nothing while it fits, so standing and
## walking are framed as they were. Gives how far back your pet needs it,
## how far to slide what it looks at, and how much further back for the boar.
const FLESH := 0.14                    # how much animal there is round a bone
func _hold(focus: Vector3, yaw: float, high: float, fov: float, dist: float, foe: float, who: String) -> Array:
	var boar := _others(who)
	var see := get_viewport().get_visible_rect().size
	var tilt := upright()
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var out := Vector3(sin(yaw) * cos(high), sin(high), cos(yaw) * cos(high))
	var tall := tan(deg_to_rad(fov * 0.5))
	var thumbs := 0.95 if tilt else 1.0 - 2.0 * 275.0 / maxf(see.x, 1.0)      # where the buttons start
	var top := 1.0 - 2.0 * (_boar_box().end.y + 8.0) * _hud_k / maxf(see.y, 1.0)
	# which way, how much is seen, how much of each half your pet may use (the first is toward -), how much the boar may, how far off the middle is
	var sides := [[right, tall * see.x / maxf(see.y, 1.0), thumbs if pad.left else 0.95, 0.95 if pad.left else thumbs, 0.95, 0.95, 0.0],
		[out.cross(right), tall, 0.45 if tilt else 0.95, top, 0.90, top, cam.v_offset]]
	var need := dist
	var both := dist
	var ends := []
	for s: Array in sides:
		var pet := _ends(_body, focus, out, s, s[2], s[3])
		var it := _ends(boar, focus, out, s, s[4], s[5], 0.45)
		ends.append([pet, it])
		need = maxf(need, (pet[0] + pet[1]) / (s[1] * (s[2] + s[3])))
		both = maxf(both, maxf(maxf(pet[0] + it[1], it[0] + pet[1]) / (s[1] * minf(s[3] + s[4], s[5] + s[2])), (it[0] + it[1]) / (s[1] * (s[4] + s[5]))))
	need = minf(need, dist + 3.0)
	var more := (minf(both, maxf(need, 13.0 + 3.0 * _big if tilt else dist + 1.2 + 2.0 * _big)) - need)      # further back than that and a boar is a dot
	_give[who] = lerpf(_give[who], more, 1.0 - exp(-14.0 * _tick))        # a charge past your pet doesn't jerk the camera
	var keep := need                 # what to carry to the next frame: the boar's share isn't in it, or it would pile up
	need += _give[who] * foe
	var slide := Vector3.ZERO
	for n in 2:
		var s: Array = sides[n]
		var pet: Array = ends[n][0]
		var it: Array = ends[n][1]
		var from: float = pet[0] - need * s[1] * s[3]
		var to: float = need * s[1] * s[2] - pet[1]
		var a: float = it[0] - need * s[1] * s[5]
		var b: float = need * s[1] * s[4] - it[1]
		var best := clampf(0.0, minf(a, b), maxf(a, b)) * foe      # what your pet leaves over goes to the boar
		slide += (s[0] as Vector3) * (clampf(best, from, to) if from <= to else (from + to) * 0.5)
	return [keep, slide, need - keep]


func _others(_who: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	for way: float in [1.1, -1.1]:
		out.append(sim.boar.at + sim.boar.fwd() * way * sim.boar.b.size + Vector3(0, 0.6, 0))
	if sim.boar.who == "bat":
		out.append(sim.boar.b.ball(["head", Vector3(0, 0.5, 0), 0.0]))
	if sim.boar.who == "moss" and sim.over == "":                  # his face, and the root of his antlers
		var b: Node3D = sim.boar.b
		out.append(b.ball(["head", Vector3(0, 0.22, -0.1), 0.0]))
	return out


## How far these reach toward the + and the - edge, seen from no distance at all. Standing `far` back takes far * seen * free off each.
func _ends(points: PackedVector3Array, focus: Vector3, out: Vector3, s: Array, minus: float, plus: float, flesh := FLESH) -> Array:
	var hi := -INF
	var lo := -INF
	for p in points:
		var a: float = (p - focus).dot(s[0]) - s[6]
		var b: float = (p - focus).dot(out) * s[1]
		hi = maxf(hi, a + b * plus + flesh)
		lo = maxf(lo, -a + b * minus + flesh)
	return [hi, lo]


## An upright screen sees very little to the sides, so it gets a wider lens.
func _lens(f: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(f * 0.5)) * 1.9)) if upright() else f


## Both ends of the pet and of the boar stay on the screen, clear of the buttons (Vig, Dec 30 2026: a snake's tail ran off the edge and under
## STRIKE). Gives how far back the camera has to be, never less than `want`, and how far to slide what it looks at. A pet no longer than the first
## fox is framed as it always was.
func _room_for(points: Array, focus: Vector3, yaw: float, high: float, fov: float, want: float) -> Array:
	var see := get_viewport().get_visible_rect().size
	var much := 1.0 if upright() else smoothstep(1.4, 1.75, _behind)
	if much <= 0.0:
		return [want, Vector3.ZERO]
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var out := Vector3(sin(yaw) * cos(high), sin(high), cos(yaw) * cos(high))
	var up := out.cross(right)
	var tall := tan(deg_to_rad(_lens(fov) * 0.5))
	var wide := tall * see.x / maxf(see.y, 1.0)
	var thumbs := 0.80 if upright() else 1.0 - 2.0 * 285.0 / maxf(see.x, 1.0)       # where the buttons start, from the middle
	var left: bool = pad.left
	var edge := 0.80 if upright() else 0.92
	var across := [edge if not left else thumbs, thumbs if not left else edge]      # how much of each half is free: toward -, toward +
	var down := [0.40 if upright() else 0.86, 0.60 if upright() else 0.62]
	var need := want
	for axis: Array in [[right, wide, across], [up, tall, down]]:
		var t: float = axis[1]
		var lo: float = axis[2][0] * t
		var hi: float = axis[2][1] * t
		for p: Vector3 in points:
			for q: Vector3 in points:             # p against the far edge while q is against the near one
				need = maxf(need, ((p - q).dot(axis[0]) + hi * (p - focus).dot(out) + lo * (q - focus).dot(out)) / (hi + lo))
	need = minf(need, maxf(want, 12.0) if upright() else want + 1.2)      # further back, and a wide screen is in the leaves
	var slide := Vector3.ZERO
	for axis: Array in [[right, wide, across], [up, tall, down]]:
		var from := -INF
		var to := INF
		for p: Vector3 in points:
			var far: float = need - (p - focus).dot(out)
			from = maxf(from, (p - focus).dot(axis[0]) - axis[2][1] * axis[1] * far)
			to = minf(to, (p - focus).dot(axis[0]) + axis[2][0] * axis[1] * far)
		slide += (axis[0] as Vector3) * (clampf(0.0, from, to) if from <= to else (from + to) * 0.5)
	return [lerpf(want, need, much), slide * much]


func _telegraph() -> void:
	var b: Variant = sim.boar
	var on: bool = sim.over == "" and b.phase == "tell" and b.move in TELL_WORDS
	var m := _mark.material_override as ShaderMaterial
	_mark.visible = on or (b.phase == "live" and b.move == "charge" and sim.over == "")
	_tell.visible = on
	if not _mark.visible:
		return
	var size: float = b.b.size
	if on:
		_mark.position = b.at + Vector3(0, 0.03, 0)
		_mark.rotation.y = b.face
		var k: float = 1.0 - b.left / b.full
		var reach: float = sim.t.n(b.who, b.move, "reach" if b.move != "slam" else "wide")
		if b.move == "swoop":
			reach = b.at.distance_to(b.to) + 0.72
		m.set_shader_parameter("tint", UI.key("bad"))
		m.set_shader_parameter("full", k)
		m.set_shader_parameter("fan", b.move not in ["charge", "swoop"])
		m.set_shader_parameter("start", 0.55 * size)
		m.set_shader_parameter("len", reach + (1.0 * size if not b.move in ["fling", "bellow", "slam", "splash", "swoop"] else 0.0))
		m.set_shader_parameter("wide", {"swoop": 0.52, "strike": 0.46, "splash": 0.52, "charge": 0.62, "fling": 0.52, "hook": 0.75, "shove": 0.6, "gore": 0.80, "slam": 1.45, "bellow": 0.56}[b.move])
		var p: Vector3 = b.at + Vector3(0, 1.45 * size, 0)
		_tell.visible = not cam.is_position_behind(p)
		if _tell.visible:
			_tell.text = TELL_WORDS[b.move]
			_tell.position = _on_hud(p) - _tell.size * 0.5
			_tell.position.y = maxf(_tell.position.y, (104.0 if _banner_left <= 0.0 else 184.0) + (WORDS_LOWER if upright() else 0.0))       # never over the boar's health
			_tell.scale = Vector2.ONE * (1.0 + 0.12 * sin(k * 22.0))
			_tell.pivot_offset = _tell.size * 0.5
	else:
		m.set_shader_parameter("full", 1.0)


func _words(dt: float) -> void:
	_banner_left -= dt
	_banner.modulate.a = clampf(_banner_left * 3.0, 0.0, 1.0)
	_sub.modulate.a = _banner.modulate.a
	var cues: Array[Label] = []
	for f: Array in _floats.duplicate():
		f[2] -= dt
		f[1] += Vector3(0, dt * 0.7, 0)
		var l: Label = f[0]
		if f[2] <= 0.0:
			_floats.erase(f)
			l.hide()       # queue_free alone can leave a final frame of the old word
			l.queue_free()
			continue
		l.visible = not cam.is_position_behind(f[1])
		l.position = _on_hud(f[1]) - l.size * 0.5
		if l.visible:
			# Place the broken part first, even if CLOSE! arrived before the hit.
			if _banner_left > 0.0 and _break_half_width > 0.0 and _banner.text.begins_with(l.text + " "):
				cues.push_front(l)
			else:
				cues.append(l)
		l.modulate.a = clampf(f[2] * 3.0, 0.0, 1.0)
	if not cues.is_empty():
		_place_cues(cues)


## Keep normal projections when possible. If they split the free space, pack from the
## subtitle once. A cue that still cannot fit keeps fading and can return next frame.
func _place_cues(cues: Array[Label]) -> void:
	# Both health bars, meter frames and pause share the top strip, even before the first break.
	var top_strip := _boar_box().end.y + 7.0
	var reserved: Array[Rect2] = [Rect2(0, 0, _hud.size.x, top_strip), _pause_btn.get_rect().grow(4)]
	var below := top_strip
	if _banner_left > 0.0:
		for line: Label in [_banner, _sub]:
			if line.text.is_empty():
				continue
			var font := line.get_theme_font("font")
			var width := font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, line.get_theme_font_size("font_size")).x
			var box := line.get_rect()
			box.size.x = minf(width, box.size.x)
			box.position.x += (line.size.x - box.size.x) * 0.5
			box.size.y = maxf(box.size.y, line.get_line_height())
			box = box.grow(line.get_theme_constant("outline_size"))
			reserved.append(box)
			below = maxf(below, box.end.y + 2.0)
	# The pulsing warning scales around its center. Measure it in HUD space, including the ink.
	for line: Label in [_tell, _hud.get_node("ClearNote")]:
		if line.visible and not line.text.is_empty():
			reserved.append(line.get_transform() * Rect2(Vector2.ZERO, line.size).grow(line.get_theme_constant("outline_size")))
	# The sound caption is on a higher layer. A cue behind it is still unreadable.
	var subs := get_node("/root/Subs")
	if subs._bg.visible:
		var rect: Rect2 = subs._bg.get_rect()
		# Before the first container sort, the caption can wrap at one pixel.
		# Reserve its drawn height when the text fits on a single line.
		var line: Label = subs._label
		var margin: Vector2 = subs._bg.get_theme_stylebox("panel").get_minimum_size()
		var font := line.get_theme_font("font")
		if font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, line.get_theme_font_size("font_size")).x <= rect.size.x - margin.x:
			rect.position.y = rect.end.y - line.get_line_height() - margin.y
			rect.size.y = line.get_line_height() + margin.y
		reserved.append(Rect2(rect.position / _hud_k, rect.size / _hud_k))
	for compact in [false, true]:
		var placed := reserved.duplicate()
		for l in cues:
			var outline := l.get_theme_constant("outline_size")
			var width := l.get_minimum_size().x
			var box := Rect2(l.position.x + (l.size.x - width) * 0.5, l.position.y, width, l.size.y).grow(outline)
			if box.size.x > _hud.size.x:
				l.visible = false
				continue
			var x := clampf(box.position.x, 0.0, _hud.size.x - box.size.x)
			l.position.x += x - box.position.x
			box.position.x = x
			var across := absf(box.get_center().x - _hud.size.x * 0.5) < _break_half_width + box.size.x * 0.5
			var breaking := _banner_left > 0.0 and _break_half_width > 0.0
			var top := below if breaking and (across or Rules.WORDS.find_key(l.text) != null) else top_strip
			if compact:
				box.position.y = top
			box.position.y = _free_row(box, top, placed)
			l.visible = box.position.y >= 0.0
			if l.visible:
				placed.append(box)
				l.position.y = box.position.y + outline
		if placed.size() == cues.size() + reserved.size():
			return


## The closest free row is the projection or an obstacle edge. Check every proposed
## rectangle against all earlier ones, including those above the last collision.
func _free_row(box: Rect2, top: float, placed: Array[Rect2]) -> float:
	var last := _hud.size.y - box.size.y
	if last < top:
		return -1.0
	var preferred := box.position.y
	var rows: Array[float] = [clampf(preferred, top, last), top]
	for prior in placed:
		rows.append(prior.end.y + 2.0)
		rows.append(prior.position.y - box.size.y - 2.0)
	var best := -1.0
	for y in rows:
		if y < top or y > last or (best >= 0.0 and absf(y - preferred) >= absf(best - preferred)):
			continue
		box.position.y = y
		var free := true
		for prior in placed:
			if box.intersects(prior):
				free = false
				break
		if free:
			best = y
	return best


func _steps(_dt: float) -> void:
	var b: Variant = sim.boar
	var l: bool = b.b._phase < 0.5
	if l != _step_l and b.b._pace > 0.3 and sim.over == "":
		_step_l = l
		if b.who == "otter":
			_sfx("step_water", 1.25, -12.0)
			return
		_sfx("beast_thud", 1.5 if b.move != "charge" else 1.1, -16.0 if b.move != "charge" else -5.0)
		if b.move == "charge":
			_dust(b.at, 5, 0.8)
			add_trauma(0.10)


# ---------------------------------------------------------------- what a blow feels like

func _sfx(name: String, pitch: float = 1.0, db: float = 0.0) -> void:
	get_node("/root/Audio").sfx(name, pitch * randf_range(0.95, 1.06), db)


func _cue(text: String) -> void:
	get_node("/root/Subs").cue(text)


func _react(e: Dictionary) -> void:
	match e.kind:
		"tell":
			if e.who == "bat":
				_sfx("beast_whoosh", 0.8, -4.0)
			elif e.who == "otter":
				_sfx("step_water", 0.85, -5.0)
			elif e.who != "pet":
				_sfx({"charge": "beast_squeal", "hook": "beast_grunt", "fling": "beast_scrape", "shove": "beast_grunt", "gore": "beast_grunt", "slam": "beast_grunt", "bellow": "beast_scrape"}[e.move], {"shove": 1.25}.get(e.move, 1.0) * (0.55 if e.who == "moss" else 1.0))
				if e.move in ["charge", "fling"]:
					_dust(e.at, 8, 0.6)
			elif e.move == "strike":
				_sfx("beast_hiss", 1.0, -3.0)
			elif e.move == "dive":
				_sfx("beast_whoosh", 0.8, -6.0)
		"live":
			if e.who == "pet":
				_sfx("beast_whoosh", {"bite": 1.6, "strike": 1.3}.get(e.move, 1.0), -6.0)
				if e.move == "pounce":
					_sfx("beast_yip", 1.0, -6.0)
			elif e.move == "splash":
				_sfx("beast_whoosh", 1.1, -4.0)
				for i in 6:
					var at: Vector3 = e.at + sim.boar.fwd() * sim.t.otter_splash_reach * (i + 1) / 6.0
					_puff(at, 6, UI.PAPER, 0.06, 2.2, 0.24, 2.0, 180.0)
			elif e.move == "fling":
				_fling()
			elif e.move == "bellow":
				_bellow()
			else:
				_sfx("beast_whoosh", 0.75, -4.0)
		"dodge":
			_sfx("beast_whoosh", 1.2, -8.0)
			_dust(e.at, 5, 0.5)
		"close_call":
			_sfx("beast_close")
			_float("CLOSE!", e.at + Vector3(0, 1.1, 0), UI.key("info"), 26)
			_dust(e.at, 7, 0.6)
			get_node("/root/Feel").buzz(15)
		"hit":
			_hit(e)
		"broke":
			_broke(e)
			checkpoint()
		"stopped":
			_float("STOPPED IT", e.at + Vector3(0, 0.6, 0), UI.key("info"), 26)
		"land":
			_sfx("beast_thud", 1.2, -6.0)
			_dust(e.at, {"dive": 14, "tossed": 16, "bowled": 12}.get(e.move, 6), 0.9)
			add_trauma({"dive": 0.30, "tossed": 0.42, "bowled": 0.25}.get(e.move, 0.10))
			if e.move in ["tossed", "bowled"]:
				_sfx("beast_thud", 0.8, -2.0)
				get_node("/root/Feel").buzz(30)
		"skid":
			_sfx("beast_scrape")
			_dust(e.at, 14, 1.0)
		"cant":
			_sfx("bad", 1.0, -8.0)
		"over":
			_mo = 0.9
			_punch = 1.0
			_forget()
			_over.call_deferred(e.won)


func _hit(e: Dictionary) -> void:
	var on_pet: bool = e.who != "pet"
	_struck = sim.pet if on_pet else sim.boar
	var hitter: Variant = sim.boar if on_pet else sim.pet
	var way: Vector3 = (_struck.at - hitter.at).normalized()
	_punch = maxf(_punch, clampf(e.power * 1.1 - 0.15, 0.0, 1.0))
	_shoved = way * 0.22 * e.power * shake
	_tilt = -_tilt
	if e.power > 0.7 and sim.boar.who != "otter":
		_dust(_struck.at, 6 + int(8 * e.power), 0.9)
		_clods(_struck.at, way, 5 + int(6 * e.power))
	if on_pet and e.move in ["charge", "hook", "gore", "slam"]:
		_mo = 0.30
	var heavy: bool = e.power > 0.5
	_sfx({"bite": "beast_snap", "strike": "beast_snap"}.get(e.move, "beast_hit"), 1.0 if not heavy else 0.85)
	if heavy:
		_sfx("beast_thud", 0.95, -2.0)
	_sfx("beast_pet_hurt" if on_pet else "beast_boar_hurt", 1.0 if on_pet else lerpf(1.25, 0.9, e.power) * (0.6 if _struck.who == "moss" else 1.0), -5.0)
	add_trauma((0.30 + e.power * 0.45) if on_pet else (0.12 + e.power * 0.40))
	var feel := get_node("/root/Feel")
	feel.buzz(int((14 + 34 * e.power) * (1.4 if on_pet else 1.0)))
	_puff(e.at, 6 + int(7 * e.power), Color("fff1cf"), 0.05 + 0.05 * e.power, 4.5, 0.22, 2.0, 180.0)      # a quick white star
	_tufts(e.at, Color("4a382b") if not on_pet else Color("cfa577"), 5 + int(8 * e.power))
	if not on_pet and e.part != "" and e.worked:
		_float(Rules.WORDS[e.part], e.at + Vector3(0, 0.25, 0), Color.WHITE, 20)


func _broke(e: Dictionary) -> void:
	var words: PackedStringArray = str(e.words).split(": ")
	_say(words[0], "N" + words[1].trim_prefix("n"), 2.4)
	# Both labels span the HUD. Only their centered text needs the space.
	for line: Label in [_banner, _sub]:
		var font := line.get_theme_font("font")
		var width := font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, line.get_theme_font_size("font_size")).x
		_break_half_width = maxf(_break_half_width, width * 0.5 + line.get_theme_constant("outline_size"))
	_banner.add_theme_color_override("font_color", UI.key("good") if e.who != "pet" else UI.key("bad"))
	_sfx("beast_crack")
	_sfx({"boar": "beast_squeal", "moss": "beast_roar"}.get(e.who, "beast_pet_hurt"), 1.15 if e.who != "moss" else 0.6, -3.0)
	_cue("[crack]")
	add_trauma(0.9)
	_punch = 1.0
	_mo = 0.45
	get_node("/root/Feel").buzz(110)
	if e.part in ["tusks", "antlers"]:
		_tusk_bits(e.at, 2 if e.part == "tusks" else 7)


func _over(won: bool) -> void:
	get_node("/root/Audio").set_intensity(0.0)
	_sfx("beast_roar" if not won else "beast_boar_hurt", 0.8)
	var n := _count(won)
	await get_tree().create_timer(1.5).timeout
	var since := Time.get_ticks_msec()
	while is_inside_tree() and sim.over != "" and _fell < FALL and Time.get_ticks_msec() - since < 6000:      # on a slow phone the card came before anyone had fallen
		await get_tree().process_frame
	if not is_inside_tree() or sim.over == "":
		return
	_card(won, n)


## What happened, in words: the parts are the point (scope doc: "say which part broke and what that changed").
func _card(won: bool, n: Array) -> void:
	pad.let_go()                         # the next fight starts still, even if a thumb never left the glass
	_close_sheet()
	Kept.show("over", "won" if won else "lost")
	_sheet = UI.sheet(_over_layer(), 660)
	_sheet.add_child(UI.label("THE BOAR IS DOWN" if won else "THE BOAR WINS", 34, UI.key("good") if won else UI.key("bad").lightened(0.35)))
	for line in Rules.story(sim.pet.f, sim.boar.f):
		_sheet.add_child(UI.label(line, 22))
	var how := "%d second%s. Fight %d, won %d." % [roundi(sim.time), "" if roundi(sim.time) == 1 else "s", n[0], n[1]]
	_sheet.add_child(UI.label(how if Concept.on() else "%s %d FPS, %s detail." % [how, fps, Look.DETAIL[sim.pet.b.detail].to_lower()], 18, UI.DIM))
	_add_save_line()                     # until the browser has let the old fight go, a closed tab would bring it back
	if Concept.on():
		Concept.ending = true
		Concept.won = won
		_sheet.add_child(UI.main(UI.button("CARRY ON", leave, 88)))
		_sheet.add_child(UI.button("FIGHT AGAIN", func(): Concept.ending = false; _begin()))
	else:
		_sheet.add_child(UI.main(UI.button("FIGHT AGAIN", _begin, 88)))
		_sheet.add_child(UI.button("TITLE", leave))
	if won:
		get_node("/root/Audio").sfx("level")


func _over_layer() -> CanvasLayer:
	var l := get_node_or_null("Sheets") as CanvasLayer
	if l == null:
		l = CanvasLayer.new()
		l.name = "Sheets"
		l.layer = 5
		add_child(l)
	return l


func _close_sheet() -> void:
	UI.close_sheet(_sheet)
	_sheet = null
	_save_line = null
	Kept.show("save", "")


## This fight in the tally: how many now, and how many won.
func _count(won: bool) -> Array:
	return _tally(won)


## Written beside the old one first, then swapped in: a kill halfway never costs the whole count.
static func _put_tally(c: ConfigFile) -> bool:
	var tmp := tally_path + ".tmp"
	if c.save(tmp) != OK or FileAccess.get_file_as_string(tmp) != c.encode_to_text():
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(tally_path)) == OK


static func _tally(won: bool) -> Array:
	var c := ConfigFile.new()
	c.load(tally_path)
	var n := int(c.get_value("fights", "all", 0)) + 1
	var w := int(c.get_value("fights", "won", 0)) + (1 if won else 0)
	c.set_value("fights", "all", n)
	c.set_value("fights", "won", w)
	_put_tally(c)
	return [n, w]


# ---------------------------------------------------------------- dirt, fur, tusk

func _puff(at: Vector3, n: int, c: Color, size: float, speed: float, life: float, down: float, spread: float = 70.0, way: Vector3 = Vector3.UP) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = maxi(1, n)
	p.lifetime = life
	p.direction = way
	p.spread = spread
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -down, 0)
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	p.scale_amount_curve = fade
	var q := SphereMesh.new()
	q.radial_segments = 6
	q.rings = 3
	q.radius = size * 0.5
	q.height = size
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	q.material = m
	p.mesh = q
	add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(life + 0.4).timeout.connect(p.queue_free)


func _dust(at: Vector3, n: int, big: float) -> void:
	_puff(at + Vector3(0, 0.06, 0), n, Color("8c7a55"), 0.16 * big, 1.9 * big, 0.55, 1.0)


## Dirt torn up by feet and bodies, thrown the way the blow went.
func _clods(at: Vector3, way: Vector3, n: int) -> void:
	_puff(at + Vector3(0, 0.08, 0), n, Color("4b3a26"), 0.055, 3.4, 0.55, 9.0, 38.0, (way + Vector3(0, 0.9, 0)).normalized())


func _tufts(at: Vector3, c: Color, n: int) -> void:
	_puff(at, n, c, 0.055, 3.0, 0.5, 7.0, 90.0)


func _fling() -> void:
	_sfx("beast_dirt")
	var b: Variant = sim.boar
	var way: Vector3 = b.fwd() + Vector3(0, 0.42, 0)
	_puff(b.at + b.fwd() * 0.9 * b.b.size + Vector3(0, 0.15, 0), 34, Color("4b3a25"), 0.14, 8.0, 0.65, 9.0, 17.0, way.normalized())
	add_trauma(0.15)


## What's left of the leaves goes flying.
func _bellow() -> void:
	_sfx("beast_roar", 0.55, 2.0)
	_cue("[Old Moss bellows]")
	var b: Variant = sim.boar
	var way: Vector3 = b.fwd() + Vector3(0, 0.10, 0)
	_puff(b.at + b.fwd() * 1.1 * b.b.size + Vector3(0, 0.75 * b.b.size, 0), 46, Color("8fa04a"), 0.12, 11.0, 0.7, 1.5, 24.0, way.normalized())
	_dust(b.at + b.fwd() * 1.6 * b.b.size, 12, 1.2)
	add_trauma(0.55)
	get_node("/root/Feel").buzz(70)


func _tusk_bits(at: Vector3, n_: int = 2) -> void:
	for i in n_:
		var n := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.005
		c.bottom_radius = 0.035
		c.height = 0.22
		n.mesh = c
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("efe4c6")
		n.material_override = m
		add_child(n)
		n.global_position = at
		_bits.append([n, Vector3(randf_range(-2.0, 2.0), 4.2 + i % 3, randf_range(-2.0, 2.0)), Vector3(randf_range(-14, 14), randf_range(-9, 9), 8.0)])


## Broken tusks fall and stay where they land until the fight is over.
func _fly(dt: float) -> void:
	for b: Array in _bits:
		if b[1] == Vector3.ZERO:
			continue
		b[1] += Vector3(0, -12.0 * dt, 0)
		b[0].position += b[1] * dt
		b[0].rotation += b[2] * dt
		if b[0].position.y < 0.05:
			b[0].position.y = 0.05
			b[1] = Vector3.ZERO if b[1].y > -2.0 else Vector3(b[1].x * 0.5, -b[1].y * 0.35, b[1].z * 0.5)
			b[2] *= 0.4


# ---------------------------------------------------------------- pause, calls, back

func pause(title: String = "PAUSED") -> void:
	if paused or sim.over != "":
		return
	paused = true
	checkpoint()
	pad.let_go()
	_close_sheet()
	_sheet = UI.sheet(_over_layer(), 640)
	_sheet.add_child(UI.label(title, 30, UI.ACCENT))
	_add_save_line()
	_sheet.add_child(UI.button("RESUME", resume, 88))
	var g := UI.columns()
	g.add_child(UI.button("START OVER", func():
		paused = false
		_begin()))
	g.add_child(UI.button("SETTINGS", func(): SettingsSheet.open(_over_layer())))
	var dm := get_node("/root/DebugMenu")
	if dm.enabled:
		g.add_child(UI.button("TUNE THE FIGHT", func():
			resume()
			dm.open_tune()))
	g.add_child(UI.button("TITLE", leave))
	_sheet.add_child(g)


func _add_save_line() -> void:
	_save_line = UI.label("", 20)
	_sheet.add_child(_save_line)
	_tell_save()


func _tell_save() -> void:
	if _save_line == null or _save_line.text == save_words():
		return
	_save_line.text = save_words()
	Kept.show("save", _save_line.text)


## What the pause card says about the save. "Saved." only once it would survive the app or the tab being killed.
func save_words() -> String:
	if save_failed:
		return CANT_SAVE
	return OVER_WORDS[Kept.clear_state()] if sim.over != "" else SAVE_WORDS[kept.state()]


func resume() -> void:
	_close_sheet()
	_last_us = 0                       # the wait doesn't count as a slow frame
	_slow_t = -0.7
	paused = false


func leave() -> void:
	checkpoint()
	get_node("/root/Audio").set_intensity(0.0)
	get_tree().change_scene_to_file(Concept.SCENE if Concept.on() else "res://scenes/title.tscn")


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if sim != null and sim.is_node_ready():
				checkpoint()                    # right now, not next frame: Android may kill the app without another word
			pause.call_deferred()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_back.call_deferred()


func _back() -> void:
	var sheets := get_tree().get_nodes_in_group("sheet")
	if paused and (sheets.size() <= 1):
		resume()
	elif sheets.size() > 1:
		sheets[-1].queue_free()
	elif sim.over != "":
		leave()
	else:
		pause()


## Dev menu SKIP LEVEL: the next hit wins.
func debug_skip_level() -> void:
	sim.boar.f.hp = 1.0


func bug_state() -> String:
	return "%d fps, detail %d, " % [fps, sim.pet.b.detail] + ("CAN'T SAVE, " if save_failed else "") + "boar fight %.0f s, pet %d hp %s broken, foe %d hp %s broken, boar %s %s" % [sim.time, sim.pet.f.hp, sim.pet.f.broken_parts(),
		sim.boar.f.hp, sim.boar.f.broken_parts(), sim.boar.move, sim.boar.phase]
