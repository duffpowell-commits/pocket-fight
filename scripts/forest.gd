extends "res://scripts/brawl.gd"
## THE FOREST: walk where you like with your pet and your person. The boar lives here. Same thumbs and same fight as FIGHT THE BOAR;
## forest_sim.gd has the rules, forest_place.gd draws the place. It saves by itself, and you come back where you were.

const ForestSim = preload("res://scripts/forest_sim.gd")
const Place = preload("res://scripts/forest_place.gd")
const Person = preload("res://scripts/person.gd")
const Map = preload("res://scripts/forest_map.gd")
const Life = preload("res://scripts/forest_life.gd")
const Narrator = preload("res://scripts/narrator.gd")
const WalkHome = preload("res://scripts/walk_home.gd")

static var forest_path := "user://forest.json"      # its own file: a boar fight or the old monster maker never touch it

const RESULT_TRIES := 10         # how often a result that couldn't be saved is tried again, one try every SAVE_EVERY seconds
const DARK_MOST_MS := 2500      # shorter than SAVE_EVERY: a slow browser never keeps you in the dark
const RESULT_WAITS := "This result isn't saved yet. Trying again. Close the game now and the fight won't count."
const RESULT_STUCK := "This result can't be saved. Your phone may be full. Close the game now and the fight won't count."

var _tries := 0                  # tries since this result first failed to save
var _in_tally := -1              # how many of the Forest's fights the tally has, as far as we know
var place: Place
var person: Person
var _side := 1.0                         # which side of the pet they walk on
var life: Life
var narrator: Narrator
const SHOW := 3.4                        # seconds: the first time Old Moss sees you, the picture is his
var _show := 0.0                         # seconds of that left
var _his_side := INF                     # which way round him that picture is taken from
var _peek := 0.0                         # 1 = still in the grass by the treehouse: the picture leaves the middle to him
var _still := 0.0
var _bands: Control                      # black above and below while it lasts, and his name
var _room := 4.9                 # how far back the camera stands, trunks and all
var _fight_k := 0.0              # 0 walking about, 1 the fight's own camera
var _sleep_btn: Button
var _home: WalkHome              # you lost, and they're carrying your pet home
var _skip_btn: Button
const SEE_IT := 3.6                      # seconds: the morning after, the picture starts on the new scar and backs away
var _see := 0.0
var _new_scar := {}
var _dark: ColorRect
var _asleep_ms := 0                # since when the screen has been dark, 0 = awake
var _hour_drawn := -1.0
var _last_step := 0
var _migrating := false
var _epoch := ""                   # changes only at START OVER
var _revision := 0                 # accepted checkpoints within this browser game
var _text := ""                    # the save as it was last written


func _place(low: bool) -> void:
	place = Place.new()
	place.build(self, low)


func _new_sim() -> Node:
	return ForestSim.new()


func _open() -> void:
	person = Person.new()
	add_child(person)
	life = Life.new()
	life.bat = sim.bat.b
	life.otter = sim.otter.b
	add_child(life)
	place.see_past(life.get_node("Treehouse"))
	narrator = Narrator.new()
	add_child(narrator)
	_bands = Control.new()
	_bands.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bands.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bands.draw.connect(func() -> void:
		var k := _showing() * 0.11 * _bands.size.y
		_bands.draw_rect(Rect2(0, 0, _bands.size.x, k), Color.BLACK)
		_bands.draw_rect(Rect2(0, _bands.size.y - k, _bands.size.x, k), Color.BLACK)
		if k > 0.0:
			_his_name())
	narrator.add_child(_bands)
	narrator.move_child(_bands, 0)
	var d := _read()
	_epoch = d.get("epoch", "") if not d.is_empty() else journal().get("epoch", "")
	_revision = _number(d)
	_migrating = Kept.page != null and d.get("_version") == 1 and ForestSim.opens(d.get("forest"))
	_begin(d.get("forest") if d.get("forest") is Dictionary else {})


func _begin(from: Dictionary = {}) -> void:
	_close_sheet()
	if from.is_empty() or not sim.from_dict(from):
		sim.reset()
	if not sim.counts_known:            # carry on from what the tally already has of the Forest
		var c := ConfigFile.new()
		c.load(tally_path)
		sim.fights = int(c.get_value("forest", "all", 0))
		sim.wins = int(c.get_value("forest", "won", 0))
		sim.counts_known = true
	_in_tally = -1
	if sim.mine:
		place.yours(self, true)
	_clean()
	_dist = 4.9
	_measure()
	_fight_k = 0.0
	_yaw = sim.pet.face + 0.25
	_settle()
	place.at(sim.hour)
	_camera(1.0, 1.0)
	_banner.add_theme_color_override("font_color", UI.ink())
	_say("DAY %d" % sim.day, "", 2.0)
	get_node("/root/Audio").set_intensity(0.0)
	Kept.show("day", sim.day)
	checkpoint()


## Your person beside the pet, not on it.
func _settle() -> void:
	person.position = Map.push_out(sim.pet.at + Vector3(cos(sim.pet.face), 0, -sin(sim.pet.face)) * 1.3 * _side - sim.pet.fwd() * 0.9, 0.3)
	person.face = sim.pet.face
	person.speed = 0.0


# ---------------------------------------------------------------- the save: one file, written over as you go

func checkpoint() -> bool:
	_saved_ms = Time.get_ticks_msec()
	var state := {"forest": sim.to_dict()}
	if _epoch != "":
		state.epoch = _epoch
	if Kept.page != null:
		state.revision = _revision + 1
	var s := Store.new()
	s.path = forest_path
	s.version = Store.FOREST_VERSION
	var since := Kept.now()
	var ok := s.write(state, _commit)
	if ok:
		_migrating = false
		_text = s.last_text
		kept.ask(forest_path, s.last_text, since)
	s.free()
	_note(ok)
	if ok:
		_keep_count()
	return ok


## No file, tally, or acknowledgement for a refused snapshot. A stale scene cannot cross a reset.
func _commit(text: String) -> bool:
	var active := journal()
	if active.has("blocked") or active.get("pending") == true or active.get("epoch", "") != _epoch:
		return false
	if (Kept.page != null and _number(active) > _revision) or not Kept.hold(forest_path, text, Store.FOREST_VERSION):
		return false
	if Kept.page != null:
		_revision += 1
	return true


static func _number(record: Dictionary) -> int:
	var n: Variant = record.get("revision")
	return int(n) if n is float and is_finite(n) and n > 0 and n < 9e15 else 0


## The tally follows the save, never the other way round. The save says how many fights the Forest has had; the tally remembers how many
## of those it has, and takes on the difference in one write. Killed in between, the next visit does it. Done twice, it changes nothing.
func _keep_count() -> void:
	if _in_tally == sim.fights:
		return
	var c := ConfigFile.new()
	c.load(tally_path)
	var news := false
	var ours := {"all": sim.fights, "won": sim.wins}
	for k: String in ours:
		var more: int = ours[k] - int(c.get_value("forest", k, 0))
		news = news or more != 0
		c.set_value("fights", k, maxi(0, int(c.get_value("fights", k, 0)) + more))
		c.set_value("forest", k, ours[k])
	if not news or _put_tally(c):
		_in_tally = sim.fights


## Counted already, with the result.
func _count(_won: bool) -> Array:
	return [sim.fights, sim.wins]


## A fight just ended: keep how it ended, now. If the phone closes the app before you've read the card, it still happened, once.
func _forget() -> bool:
	_tries = 0
	return checkpoint()


func save_words() -> String:
	if _migrating and save_failed:
		return "Couldn't update this Forest. Free up browser storage to save your progress."
	if save_failed and sim.over != "":
		return RESULT_WAITS if _tries < RESULT_TRIES else RESULT_STUCK
	var at := kept.state()
	if at == Kept.NO and _text != "" and Kept.held(forest_path, Store.FOREST_VERSION) == _text:
		at = Kept.YES                    # the browser took too long over the file, but the small storage has all of it, so you do come back to this
	return CANT_SAVE if save_failed else SAVE_WORDS[at]


## One authoritative record per save version. On a phone the file itself is the journal.
static func journal() -> Dictionary:
	var record: Dictionary
	if Kept.page == null:
		var store := Store.new()
		store.path = forest_path
		record = store.read()
		store.free()
	else:
		var raw: Variant = Kept.page.held(Kept.note(forest_path, Store.FOREST_VERSION))
		if not raw is String:
			return {"blocked": true}
		var j := JSON.new()
		if raw == "" or j.parse(Kept.verified(raw)) != OK or not j.data is Dictionary:
			return {}
		record = j.data
	if record.get("_version") != Store.FOREST_VERSION:
		return {}
	if (record.has("epoch") and not record.epoch is String) or (record.get("pending") == true and (not record.has("epoch") or record.get("cleared") != true)):
		return {"blocked": true}
	return record


## Intent first, completion after the old files are durably empty. Both use the same key as an ordinary save.
static func forget_note(epoch := "", pending := false) -> bool:
	var cleared := {"cleared": true, "epoch": epoch, "pending": pending}
	if Kept.page == null:
		var store := Store.new()
		store.path = forest_path
		store.version = Store.FOREST_VERSION
		var ok := store.write(cleared)
		store.free()
		return ok
	cleared._version = Store.FOREST_VERSION
	cleared._saved_at = Time.get_unix_time_from_system()
	return Kept.hold(forest_path, JSON.stringify(cleared), Store.FOREST_VERSION)


## Is there a Forest to come back to? (The title asks.)
static func saved() -> bool:
	return _read().get("forest") is Dictionary


## The save. Or what the page held on to, if that's newer because the tab was closed before the browser had put the file away. When it's the file
## that can't be opened, the copy is better than nothing.
static func _read() -> Dictionary:
	var s := Store.new()
	s.path = forest_path
	s.version = Store.FOREST_VERSION
	var d := s.read()
	s.free()
	var version := Store.FOREST_VERSION
	var text := Kept.held(forest_path, version)
	# Only before the first v2 checkpoint. Never write the older tab's name.
	if text == "" and (d.is_empty() or d.get("_version") == 1):
		version = 1
		text = Kept.held(forest_path, version)
	var j := JSON.new()
	if j.parse(text) != OK or not j.data is Dictionary or j.data.get("_version") != version:
		return d
	if not j.data.get("_saved_at") is float or not is_finite(j.data["_saved_at"]):
		return d
	var at: float = j.data["_saved_at"]
	var file: Variant = d.get("_saved_at")
	var newer: bool = at > (file if file is float else 0.0)
	if version == Store.FOREST_VERSION and j.data.get("cleared") is bool and j.data.cleared:
		return {}
	if not ForestSim.opens(j.data.get("forest")):
		return d
	# Compare clocks only within a generation. An older tab may have flushed its file after our loss.
	if version == Store.FOREST_VERSION and (d.get("_version") == 1 or j.data.get("epoch", "") != d.get("epoch", "")):
		return j.data
	if version == Store.FOREST_VERSION and _number(j.data) != _number(d) and ForestSim.opens(d.get("forest")):
		return j.data if _number(j.data) > _number(d) else d
	return j.data if newer or not ForestSim.opens(d.get("forest")) else d


# ---------------------------------------------------------------- one frame

func _process(dt: float) -> void:
	if _home != null:                               # nothing else goes on while they walk
		_tell_save()
		if _home.step(minf(dt, 0.05)):
			_sleep()
		return
	if _show > 0.0 and not paused:                  # nobody moves while he has the picture
		_show = maxf(0.0, _show - minf(dt, 0.05)) if sim.boar_mood != "fight" else 0.0
		if _show == 0.0:
			person.visible = true
			sim.pet.b.visible = true
		pad.let_go()
		_bands.queue_redraw()
		_hud.modulate.a = 1.0 - _showing()
	super(dt)
	_wake()
	if paused:
		return
	if _see > 0.0 and _asleep_ms == 0:
		_see = maxf(0.0, _see - minf(dt, 0.05) * (1.0 if _steer() == Vector2.ZERO else 6.0))      # you're off already
	_hud.modulate.a = minf(1.0 - _showing(), 1.0 - _seeing())
	if sim.over != "" and save_failed and _tries < RESULT_TRIES and Time.get_ticks_msec() - _saved_ms > SAVE_EVERY * 1000.0:
		_tries += 1
		checkpoint()
		_tell_save()
	dt = minf(dt, 0.05)
	if absf(sim.hour - _hour_drawn) > 0.05:
		_hour_drawn = sim.hour
		place.at(sim.hour)
	var p: Variant = sim.pet
	if sim.fighting():                              # out of the way, eyes on it
		var off: Vector3 = (person.position - (p.at + sim.boar.at) * 0.5) * Vector3(1, 0, 1)
		var spot: Vector3 = (p.at + sim.boar.at) * 0.5 + (off.normalized() if off.length() > 0.1 else Vector3.RIGHT) * 5.2
		person.follow(spot, sim.boar.at, 0.4, 4.2, dt)
	else:
		var side := Vector3(cos(p.face), 0, -sin(p.face))
		var far: float = side.dot(cam.global_position - p.at) / maxf(cam.global_position.distance_to(p.at), 0.1)      # is that side of the pet the near one?
		if far * _side > 0.35:                          # the other one then: between your pet and the picture is where nobody sees them
			_side = -_side
		var spot: Vector3 = p.at - p.fwd() * 0.4 + side * 1.1 * _side + p.vel * 0.6
		if _peek > 0.0:                                 # out of the picture's way, behind the pet
			var line := _to_ladder()
			spot = spot.lerp(p.at - line * 0.5 + line.cross(Vector3.UP) * -1.25, _peek)
		person.follow(spot, p.at + p.fwd() * 4.0, 0.3, 6.4, dt)
	person.position = sim.moss_out(Map.push_out(person.position, 0.25), 0.25)
	_still = _still + dt if sim.watching() and sim.stick.length() < 0.05 else 0.0
	_peek = move_toward(_peek, 1.0 if _still > 0.6 else 0.0, dt * (0.8 if _still > 0.6 else 1.8 if not sim.fighting() and sim.over == "" else 6.0))      # a fight takes the picture back at once
	life.live(dt, p.at, cam.global_position, sim.night(), sim.hour, sim.holds_forest(), sim.otter_mood == "swim", sim.bat_mood == "fly")
	place.sparks(p.at, sim.night(), sim.holds_forest())
	life.set_ladder(sim.ladder, sim.lifting, sim.moss_size())
	sim.story.near = life.near(p.at)
	_narrate(dt)
	var chest := Vector3(0, 0.7 + p.air, 0)
	var foe: Vector3 = sim.boar.at + Vector3(0, 0.9, 0) if sim.fighting() else p.at + chest * 0.7 - p.fwd() * _behind * 0.7      # walking, the tail
	place.open_to(p.at + chest, foe, _face(), person.position + Vector3(0, 1.2, 0))
	person.open_to(p.at + chest, foe if sim.fighting() else p.at + chest)      # beside the tail is where they belong
	var foot := int(person._phase * 2.0)
	if foot != _last_step and person.speed > 0.4:
		_last_step = foot
		_sfx("step_water" if Map.wet(person.position) else "step_grass", 1.0, -20.0)
	_sleep_btn.visible = sim.can_sleep() and _sheet == null
	if _sleep_btn.visible:
		_sleep_here()


func press(move: String) -> void:
	if _show <= 0.0:
		super(move)


## Nobody steers while the picture is his, not by thumb, keys or controller. Whatever is still held counts again after.
func _steer() -> Vector2:
	return super() if _show <= 0.0 else Vector2.ZERO


## The fight's music plays while anybody is after you: the boar, Old Moss or both. One of them giving up doesn't end it for the other.
func _music() -> void:
	get_node("/root/Audio").set_intensity(1.0 if sim.over == "" and (sim.fighting() or sim.moss_mood == "guard") else 0.0)


## 0 the usual picture, 1 all his.
func _showing() -> float:
	return smoothstep(0.0, 0.45, SHOW - _show) * smoothstep(0.0, 0.6, _show) if _show > 0.0 else 0.0


## The narrator's strip sits between the thumbs, or above them on an upright screen. The end card has the screen to itself.
func _narrate(dt: float) -> void:
	narrator.step(dt)
	narrator.visible = _sheet == null
	var see := get_viewport().get_visible_rect().size
	var room := minf(see.x - 590.0, 640.0)
	var low := 14.0
	var at := (see.x - room) * 0.5
	if upright():
		room = see.x - 40.0
		at = 20.0
		low = 330.0 * _hud_k
	else:                                               # five buttons on one side, a stick on the other
		at = 262.0 + (see.x - 590.0 - room) * 0.5 if not pad.left else 328.0 + (see.x - 590.0 - room) * 0.5
	narrator.place(at, room, low, _hud_k)
	get_node("/root/Subs").lift(narrator.rect().size.y + 8.0 if narrator.showing() != "" and narrator.visible and not upright() else 0.0)


## SLEEP TILL MORNING covers nobody (Vig, Dec 30 2026: on a wide screen it sat on the player's head). There it's beside PAUSE, above where the
## camera lets anybody's head go. Upright there's room under the clock.
func _sleep_here() -> void:
	var wide := maxf(340.0, _sleep_btn.get_combined_minimum_size().x)
	var at := Vector2((pad.size.x - wide) * 0.5, 96.0)
	if not upright():
		_sleep_btn.add_theme_font_size_override("font_size", UI.fit_size(_sleep_btn.text, UI.font_size(23), Vector2(minf(340.0, pad.size.x * 0.5 - 222.0) - 44.0, 60.0)))      # big words may not push it over the clock
		wide = clampf(pad.size.x * 0.5 - 222.0, _sleep_btn.get_combined_minimum_size().x, 340.0)      # between the clock and PAUSE
		at = Vector2(162.0 if pad.left else pad.size.x - 162.0 - wide, _pause_btn.offset_top)
	_sleep_btn.position = at
	_sleep_btn.size = Vector2(wide, 72.0)


var _head_bone := -2


## Where your pet's face is, whatever it's doing.
func _face() -> Vector3:
	var k: Skeleton3D = sim.pet.b.skeleton
	if _head_bone == -2 or _head_bone >= k.get_bone_count():
		_head_bone = k.find_bone("head")
	if _head_bone < 0:
		return sim.pet.at + sim.pet.fwd() * _ahead * 0.7 + Vector3(0, 0.9, 0)
	return k.global_transform * k.get_bone_global_pose(_head_bone).origin + sim.pet.fwd() * 0.12


func _camera(k: float, dt: float) -> void:
	if place == null or person == null:
		return
	var had := [_yaw, _focus, _dist]
	super(k, dt)                                    # the fight's camera, worked out as if this were a fight
	var fight := [_yaw, _focus, _dist, cam.v_offset, cam.fov]
	_fight_k = move_toward(_fight_k, 1.0 if sim.fighting() and sim.over != "won" else 0.0, dt * 1.6)
	var m := _fight_k * _fight_k * (3.0 - 2.0 * _fight_k)
	# Walking about: behind the pet, low, swinging round slowly to where it's going.
	var p: Variant = sim.pet
	var off: float = wrapf(p.face - had[0], -PI, PI)
	var push: float = clampf(p.vel.length() / 3.0, 0.0, 1.0) * clampf((PI - absf(off)) * 1.4, 0.0, 1.0)
	var yaw: float = had[0] + clampf(off * 1.1, -1.5, 1.5) * push * dt
	var to: Vector3 = p.at + Vector3(0, 0.95 + 0.6 * p.air, 0) + p.fwd() * 0.8
	var room := _room_for([_end(false), _end(true)], to, yaw, 0.23, 50.0, 5.0)
	var focus: Vector3 = (had[1] as Vector3).lerp(to + room[1], k)
	var dist: float = lerpf(had[2], room[0], k * 0.5 if k < 1.0 else 1.0)
	_yaw = lerp_angle(yaw, fight[0], m)
	_focus = focus.lerp(fight[1], m)
	_dist = lerpf(dist, fight[2], m)
	var high := lerpf(0.23, cam_high - 0.13 * _big, m)
	cam.v_offset = lerpf(0.0, fight[3], m)
	cam.fov = lerpf(_lens(50.0), fight[4], m)
	var out := Vector3(sin(_yaw) * cos(high), sin(high), cos(_yaw) * cos(high))
	var stay := 1.0 if upright() or _behind > 1.4 else m           # a small picture or a long pet: no room to come in
	var free := _free(_focus, out, _dist, stay)
	_room = lerpf(_room, free, 1.0 - exp(-(14.0 if free < _room else 3.0) * dt)) if dt < 1.0 else free
	var hold := _hold(_focus + _shoved, _yaw, high, cam.fov, _room, absf(m * 2.0 - 1.0), "person" if m < 0.5 else "boar") if k < 1.0 else [0.0, Vector3.ZERO, 0.0]      # mid-leap too, and with a trunk behind the camera
	_focus += hold[1]
	if hold[0] > _room:
		_dist = maxf(_dist, hold[0])
		_room = hold[0]
	cam.global_position = _focus + out * (_room + hold[2]) + _shoved
	cam.global_position.y = maxf(cam.global_position.y, 0.35)
	if m < 0.999:
		cam.look_at(_focus, Vector3.UP)
	if _peek > 0.0:
		_past_the_grass(smoothstep(0.0, 1.0, _peek))
	if _show > 0.0:
		_his_picture(_showing())
	if _see > 0.0:
		_scar_picture(_seeing())


## 1 right up to it, 0 the usual picture.
func _seeing() -> float:
	return smoothstep(0.0, 1.0, _see / (SEE_IT * 0.5)) if _see > 0.0 else 0.0


func _scar_picture(k: float) -> void:
	var at: Vector3 = sim.pet.b.scar_point(_new_scar)
	if not at.is_finite():
		_see = 0.0
		return
	var out := Vector3(cos(sim.pet.face), 0, -sin(sim.pet.face)) * float(_new_scar.side)
	var from: Vector3 = at + (out + sim.pet.fwd() * 0.25).normalized() * (1.55 if not upright() else 2.0) + Vector3(0, 0.40, 0)
	cam.global_transform = cam.global_transform.interpolate_with(Transform3D(Basis(), from).looking_at(at, Vector3.UP), k)
	cam.v_offset *= 1.0 - k


func _to_ladder() -> Vector3:
	return ((sim.moss_spot(0.0, 1.9) - sim.pet.at) * Vector3(1, 0, 1)).normalized()


## Still in the tall grass by the treehouse: over your pet's shoulder, with the ladder in the clear middle between the thumbs. Your pet used to stand
## right in front of it. Nothing says why the picture moved. Push the stick and it's behind you again.
func _past_the_grass(k: float) -> void:
	var line := _to_ladder()
	var right := line.cross(Vector3.UP)
	var tall := upright()
	var from: Vector3 = sim.pet.at - line * (3.3 if not tall else 4.6) + right * (1.35 if not tall else 0.75) + Vector3(0, 1.75 if not tall else 2.3, 0)
	var to: Vector3 = sim.moss_spot(0.0, 1.9) + Vector3(0, 1.45 if not tall else 0.6, 0) + right * (0.35 if not tall else 0.0)
	cam.global_transform = cam.global_transform.interpolate_with(Transform3D(Basis(), from).looking_at(to, Vector3.UP), k)


## Low on the left, as big as the screen has room for.
func _his_name() -> void:
	var see := _bands.size
	var k := smoothstep(0.35, 0.7, SHOW - _show) * smoothstep(0.0, 0.5, _show)
	var big := UI.fit_size("OLD MOSS", int(104 * _hud_k), Vector2(see.x * (0.86 if upright() else 0.62), 400))
	var at := Vector2(see.x * 0.055 - 40.0 * (1.0 - smoothstep(0.35, 0.9, SHOW - _show)), see.y * 0.80)
	for w: Array in [["OLD MOSS", at, UI.DISPLAY, big, UI.ACCENT], ["Ruler of the Forest", at + Vector2(3, big * 0.36), UI.word_font(), int(UI.font_size(27) * _hud_k), UI.INK]]:
		_bands.draw_string_outline(w[2], w[1], w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[3], 14, Color(UI.PAPER_INK, k))
		_bands.draw_string(w[2], w[1], w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[3], Color(w[4], k))


## The first time he sees you: from low down on your side, looking up at all of him. Not through the tall grass, and not from behind a trunk.
func _his_picture(k: float) -> void:
	var to: Vector3 = sim.moss.at + Vector3(0, (1.42 if not upright() else 1.25) * sim.moss_size(), 0)      # room over him for the antlers, reared up
	var way: Vector3 = (sim.pet.at - sim.moss.at) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.1 else Vector3.BACK
	var far := 7.6 if not upright() else 9.0
	if _his_side == INF:
		_his_side = _best_side(way, far)
	var from: Vector3 = sim.moss.at + way.rotated(Vector3.UP, _his_side) * far + Vector3(0, 0.75, 0)
	if not upright():                                       # and his name goes on the left of him
		to -= (to - from).cross(Vector3.UP).normalized() * 1.1
	var his := Transform3D(Basis(), from).looking_at(to, Vector3.UP)
	person.visible = k < 0.3 or not _in_his_picture(person.position + Vector3(0, 1.0, 0), from)
	var p: Node3D = sim.pet.b
	p.visible = k < 0.3 or not (_in_his_picture(p.ball(["head", Vector3.ZERO, 0.0]), from) or _in_his_picture(p.ball(["hips", Vector3.ZERO, 0.0]), from) or _in_his_picture(p.ball(["tail4", Vector3.ZERO, 0.0]), from))
	cam.global_transform = cam.global_transform.interpolate_with(his, k)
	cam.v_offset *= 1.0 - k


## The side his picture is taken from: no trunk before him, the treehouse's own above all, your pet out of the way, and out of the tall grass.
func _best_side(way: Vector3, far: float) -> float:
	var him := Vector2(sim.moss.at.x, sim.moss.at.z)
	var trunks := Map.trees() + [[Map.TREE, Map.TREE_ROOM + 0.9]]          # and its boards
	var best := 0.0
	var most := -INF
	for i in range(-13, 14):
		var a := i * 0.16
		var from: Vector3 = sim.moss.at + way.rotated(Vector3.UP, a) * far
		var eye := Vector2(from.x, from.z)
		var room := 1.4
		for t: Array in trunks:
			var at := Vector2(t[0].x, t[0].z)
			room = minf(room, at.distance_to(Geometry2D.get_closest_point_to_segment(at, eye, him)) - t[1])
		var off := 1.6
		for bone: String in ["head", "hips", "tail4"]:
			var b: Vector3 = sim.pet.b.ball([bone, Vector3.ZERO, 0.0])
			off = minf(off, Vector2(b.x, b.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(b.x, b.z), eye, him)))
		var tall := 0
		var side: Vector3 = (sim.moss.at - from).normalized().cross(Vector3.UP)
		for q: Array in [[0.0, 0.0], [0.0, 1.0], [0.0, -1.0], [0.15, 0.8], [0.15, 0.0], [0.15, -0.8], [0.32, 0.6], [0.32, -0.6]]:
			tall += int(Map.in_grass(from.lerp(sim.moss.at, q[0]) + side * q[1]))
		var good := room * 3.0 + off - absf(a) * 0.8 - tall * 0.5
		if good > most:
			most = good
			best = a
	return best


## Between the camera and him, and nobody walks through his picture.
func _in_his_picture(p: Vector3, from: Vector3) -> bool:
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, from, sim.moss.at + Vector3(0, 1.0, 0))) < 1.3


## Your person from the hips to the head: walking, the picture is of the two of you.
func _others(who: String) -> PackedVector3Array:
	if who == "boar":
		return super(who)
	var tall: float = person.skeleton.scale.y * 1.6
	return PackedVector3Array([person.position + Vector3(0, 0.5, 0), person.position + Vector3(0, tall, 0)])


## Walking, a trunk behind the camera brings it in. In a fight it stays where both animals fit: what's in the way there breaks up into dots, and
## coming in lost the boar (Vig, Dec 30 2026: off an upright screen for over a second).
func _free(from: Vector3, out: Vector3, want: float, fighting: float) -> float:
	return lerpf(_clear(from, out, want), want, fighting)


## How far the camera can stand back before a trunk is in the way.
func _clear(from: Vector3, out: Vector3, want: float) -> float:
	var flat := Vector2(out.x, out.z)
	var way := flat.normalized()
	var best := want
	for t: Array in Map.trees():
		var d := Vector2(t[0].x - from.x, t[0].z - from.z)
		var along := d.dot(way)
		if along > 0.6 and along < want * flat.length() + 0.5 and absf(d.cross(way)) < t[1] * 1.15 + 0.45:
			best = minf(best, maxf(1.9, (along - t[1] - 0.25) / flat.length()))
	return best


# ---------------------------------------------------------------- the screen

func _build_hud() -> void:
	super()
	_sleep_btn = UI.button("SLEEP TILL MORNING", _sleep)
	_sleep_btn.add_theme_font_size_override("font_size", mini(UI.font_size(22), 26))
	_sleep_btn.visible = false
	_hud.add_child(_sleep_btn)


func _draw_bars() -> void:
	if sim.fighting() or sim.over != "":
		super()
		return
	var w := _bars.size.x
	var pw := minf(230.0, w * 0.22)
	if sim.pet.f.hp < sim.pet.f.max_hp:
		_bar(Rect2(w - 20 - pw if pad.left else 20.0, 36, pw, 18), sim.pet.f.hp / sim.pet.f.max_hp, UI.key("good"), "YOUR PET")
	if _peek < 1.0:
		_clock(Vector2(w * 0.5, 40 - 110.0 * smoothstep(0.0, 1.0, _peek)))      # up and away while there's something to see there
	if sim.hidden:
		_word(_bars, "HIDDEN", Vector2(w * 0.5, 104).lerp(Vector2(w - 100.0 if pad.left else 100.0, 104), smoothstep(0.0, 1.0, _peek)), 22, UI.key("good"), 200)
	# How sure the boar is, over its head: an eye that fills up.
	if sim.notice > 0.02 and sim.boar_mood != "gone":
		var at: Vector3 = sim.hog.at + Vector3(0, 1.75 * sim.t.boar_size, 0)
		if not cam.is_position_behind(at):
			var c := _bars.get_global_transform_with_canvas().affine_inverse() * cam.unproject_position(at)
			c = Vector2(clampf(c.x, 60.0, w - 60.0), clampf(c.y, 96.0, _bars.size.y - 60.0))
			_bars.draw_circle(c, 19, Color(0.05, 0.06, 0.09, 0.85))
			_bars.draw_arc(c, 16, -PI / 2, -PI / 2 + TAU * sim.notice, 32, UI.key("warn") if sim.notice < 0.7 else UI.key("bad"), 6.0, true)
			_word(_bars, "?" if sim.notice < 0.7 else "!", c + Vector2(0, 8), 22, Color.WHITE, 60)


## The day as an arc with the sun or the moon on it, and which day it is.
func _clock(c: Vector2) -> void:
	var h: float = sim.hour
	var dark: bool = sim.night()
	var k: float = fposmod(h - (sim.DUSK if dark else sim.DAWN), 24.0) / ((24.0 - sim.DUSK + sim.DAWN) if dark else (sim.DUSK - sim.DAWN))
	_bars.draw_arc(c + Vector2(0, 16), 34, PI, TAU, 32, Color(0.05, 0.06, 0.09, 0.85), 12.0, true)
	_bars.draw_arc(c + Vector2(0, 16), 34, PI, PI + PI * k, 32, Color("8fa6e8") if dark else UI.ACCENT, 6.0, true)
	var at := c + Vector2(0, 16) + Vector2.from_angle(PI + PI * k) * 34.0
	_bars.draw_circle(at, 9, Color("dfe6ff") if dark else Color("ffd873"))
	if dark:
		_bars.draw_circle(at + Vector2(4, -3), 7, Color(0.05, 0.06, 0.09, 0.95))
	_word(_bars, "DAY %d" % sim.day, c + Vector2(0, 22), 18, Color.WHITE, 120)


func _react(e: Dictionary) -> void:
	super(e)
	match e.kind:
		"night_fight":
			_say("BAT", "Dodge sideways. DIVE hits wings.", 1.5)
			narrator.drop()
			_music()
		"river_fight":
			_say("RIVER OTTER", "Dodge across its charge.", 1.5)
			narrator.drop()
			_music()
		"river_left", "night_left":
			_music()
			checkpoint()
		"noticed":
			_say("WILD BOAR", "It saw you.", 1.6)
			_enter_fight()
		"ambush":
			_say("AMBUSH", "It never saw you.", 1.8)
			_banner.add_theme_color_override("font_color", UI.key("good"))
			_enter_fight()
		"heard":
			_sfx("beast_grunt", 1.1, -6.0)
			_cue("[boar grunts]")
		"lost_you":
			_say("IT LOST YOU", "", 1.6)
			_music()
			checkpoint()
		"crash":
			_say("INTO A TREE", "Now's your chance.", 1.6)
			_sfx("beast_crack", 0.7)
			_sfx("beast_thud", 0.7, 2.0)
			add_trauma(0.8)
			_dust(e.at, 16, 1.2)
			get_node("/root/Feel").buzz(60)
		"new_boar":
			checkpoint()
		"narrator":
			narrator.say(e.line)
		"moss_push":                      # he stops talking in the middle of a sentence, and so does the music
			if sim.watching():
				narrator.stop()
				get_node("/root/Audio").duck(sim.t.moss_push + 7.0)
			if sim.pet.at.distance_to(e.at) < 14.0:
				_sfx("beast_grunt", 0.55, -12.0)
		"rung":
			if sim.pet.at.distance_to(e.at) < 14.0:
				_sfx("step_wood", 0.8, -8.0)
		"watched":
			checkpoint()
		"ruler":
			_meet_moss(e)
		"roar":
			_sfx("beast_roar", 0.50, 3.0)
			_sfx("beast_roar", 0.72, -4.0)
			_cue("[Old Moss roars]")
			get_node("/root/Feel").buzz(160)
			add_trauma(1.0)
			_dust(e.at, 18, 1.6)
		"moss_fight":
			if e.surprised:
				_say("OLD MOSS", "He never saw you.", 2.0)
				_banner.add_theme_color_override("font_color", UI.key("good"))
				_sfx("beast_roar", 0.50, 2.0)
			narrator.drop()
			_music()
		"mine":
			place.yours(self, false)
			checkpoint()
		"gives_way":
			_sfx("beast_grunt", 1.25, -8.0)
		"ruler_calm":
			_music()


## You walked in on him: the roar, his name and the music. The first time the picture is his as well.
func _meet_moss(e: Dictionary) -> void:
	narrator.stop()
	if not e.first:
		_say("OLD MOSS", "Ruler of the Forest", 2.4)
		_banner.add_theme_color_override("font_color", UI.ACCENT)
	_sfx("beast_grunt", 0.45)
	_music()
	if e.first:
		_say("", "", 0.0)
		_show = SHOW
		sim.stick = Vector2.ZERO
		sim._want = ""
		_his_side = INF
	checkpoint()


func _enter_fight() -> void:
	if _banner.text != "AMBUSH":
		_banner.add_theme_color_override("font_color", UI.ink())
	_sfx("beast_roar")
	narrator.drop()                    # not a word in a fight, not even the rest of one
	_music()
	add_trauma(0.35)


func _dress() -> void:
	super()
	if person != null and person.detail != sim.pet.b.detail:
		person.set_detail(sim.pet.b.detail)
	if life != null:
		life.set_detail(sim.pet.b.detail)
	if sim.hog.b.detail != sim.pet.b.detail:
		sim.hog.b.set_detail(sim.pet.b.detail)
	if sim.moss.b.detail != sim.pet.b.detail:
		sim.moss.b.set_detail(sim.pet.b.detail)


# ---------------------------------------------------------------- after a fight

func _card(won: bool, _n: Array) -> void:
	if _home != null:
		return
	pad.let_go()
	_close_sheet()
	_sheet = UI.sheet(_over_layer(), 660)
	var him: bool = sim.boar == sim.moss
	var title := ("THE FOREST IS YOURS" if won else "OLD MOSS WINS") if him else ("THE BOAR IS DOWN" if won else "THE BOAR WINS")
	if sim.boar == sim.bat:
		title = "THE BAT IS DOWN" if won else "THE BAT WINS"
	if sim.boar == sim.otter:
		title = "THE OTTER IS DOWN" if won else "THE OTTER WINS"
	_sheet.add_child(UI.label(title, 34, UI.key("good") if won else UI.key("bad")))
	for line in Rules.story(sim.pet.f, sim.boar.f):
		_sheet.add_child(UI.label(line, 22))
	var note := "It sleeps it off until morning."
	if won and him:
		note = "Old Moss yields. BITE hits harder from now on."
	elif won and sim.boar == sim.otter:
		note = ("You won the Forest back. " if sim.reclaimed else "") + ("STRIKE hits harder." if sim.first_power else "STRIKE is already stronger.")
	elif won and sim.boar == sim.bat:
		note = ("You won the Forest back. " if sim.reclaimed else "") + ("DIVE hits harder." if sim.first_power else "DIVE is already stronger.")
	elif won:
		note = "Another boar moves in at dawn."
		if sim.beaten == 1:
			note = "POUNCE hits harder from now on."
		if sim.reclaimed:
			note = "You won the Forest back. " + note
	elif sim.lost_to == "bat":
		note = "The bat holds the Forest. Beat it at night to win it back."
	elif sim.lost_to == "otter":
		note = "The otter holds the Forest. Beat it in the stream to win it back."
	elif sim.lost_to == "boar":
		note = "The boar holds the Forest. Beat it to win it back."
	_sheet.add_child(UI.label(note, 20, UI.DIM))
	_add_save_line()
	if won:
		get_node("/root/Audio").sfx("level")
		_sheet.add_child(UI.button("KEEP GOING", _walk_on, 88))
	else:
		_sheet.add_child(UI.button("CARRY IT HOME", _carry, 88))
	_sheet.add_child(UI.button("TITLE", leave))


func _walk_on() -> void:
	_close_sheet()
	_clear_floats()
	sim.walk_on()
	_music()
	checkpoint()


## They pick it up and carry it home. SKIP goes straight to the morning.
func _carry() -> void:
	if sim.over != "lost" or _home != null:
		return
	_close_sheet()
	pad.let_go()
	_black(1.0)
	_hud.visible = false
	narrator.visible = false
	narrator.stop()
	life.set_ladder(1.0, false, sim.moss_size())
	_skip_btn = UI.button("SKIP", _skip_home)
	_skip_btn.theme = UI.theme()
	_skip_btn.custom_minimum_size = Vector2(150, 72)
	_over_layer().add_child(_skip_btn)
	_skip_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	_home = WalkHome.new(self)


func _skip_home() -> void:
	if _home != null:
		_sleep()


func _carried() -> void:
	if _home == null:
		return
	_home.done()
	_home = null
	_skip_btn.queue_free()
	_skip_btn = null
	_hud.visible = true


func _black(much: float) -> void:
	if _dark == null:
		_dark = ColorRect.new()
		_dark.color = Color(0.03, 0.03, 0.06)
		_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
		_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_over_layer().add_child(_dark)
		_dark.get_parent().move_child(_dark, 0)
	_dark.modulate.a = much


## Home, dark, morning. After a lost fight the first thing you see is what it left.
func _sleep() -> void:
	_new_scar = sim.new_scar if sim.over == "lost" else {}
	_carried()
	_close_sheet()
	pad.let_go()
	_black(1.0)
	sim.sleep()
	_clean()
	_dist = 4.9
	_fight_k = 0.0
	_yaw = sim.pet.face + 0.25
	_see = 0.0
	if not _new_scar.is_empty() and sim.pet.b.scar_point(_new_scar).is_finite():
		_see = SEE_IT
		_yaw = sim.pet.face + 1.15 * _new_scar.side
		_side = -float(_new_scar.side)                   # and nobody in front of it
	_settle()
	place.at(sim.hour)
	_camera(1.0, 1.0)
	_banner.add_theme_color_override("font_color", UI.ink())
	_music()
	checkpoint()
	_asleep_ms = Time.get_ticks_msec()
	_wake()


## It stays dark until the night is kept, so a morning you have seen is one you come back to. A phone keeps it at once; a browser takes a moment.
func _wake() -> void:
	if _asleep_ms == 0 or (kept.state() == Kept.PENDING and not save_failed and Time.get_ticks_msec() - _asleep_ms < DARK_MOST_MS):
		return
	_asleep_ms = 0
	_say("DAY %d" % sim.day, "", 2.0)
	var tw := create_tween()
	tw.tween_property(_dark, "modulate:a", 0.0, 1.1)


func leave() -> void:
	if sim.over == "lost":                # you wake up at home either way
		sim.sleep()
	elif sim.over == "won":
		sim.walk_on()
	super()


func pause(title: String = "PAUSED") -> void:
	if paused or sim.over != "":
		return
	super(title)
	if _sheet == null:
		return
	if sim.lost_to == "boar":
		_sheet.add_child(UI.label("Beat the boar to win back the Forest.", 22, UI.key("warn")))
	if sim.lost_to == "otter":
		_sheet.add_child(UI.label("Beat the otter in the stream to win back the Forest.", 22, UI.key("warn")))
	if sim.lost_to == "bat":
		_sheet.add_child(UI.label("Beat the bat at night to win back the Forest.", 22, UI.key("warn")))
	if sim.beaten > 0 or sim.mine or sim.otter_won or sim.bat_won:
		var stronger := PackedStringArray()
		if sim.beaten > 0:
			stronger.append("POUNCE")
		if sim.mine:
			stronger.append("BITE")
		if sim.otter_won:
			stronger.append("STRIKE")
		if sim.bat_won:
			stronger.append("DIVE")
		_sheet.add_child(UI.label("Stronger moves  ·  " + " + ".join(stronger), 22))
	for b: Node in _sheet.find_children("*", "Button", true, false):
		if b.text == "START OVER":         # nothing here is over: your days are kept
			b.queue_free()


func bug_state() -> String:
	return "forest day %d %.1fh, boar %s, notice %.1f, " % [sim.day, sim.hour, sim.boar_mood, sim.notice] + super()
