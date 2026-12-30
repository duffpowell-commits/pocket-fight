extends "res://scripts/brawl_sim.gd"
## The Forest: the same fight, but the boar lives here. It grazes, sleeps at night, notices you or doesn't, and loses you if you get
## away. Grass hides a creeping pet, the stream slows a heavy animal more than a light one, and a charge can end in a tree.
## Drawing nothing: forest.gd reads this, and the tests and the bot play it.
##
## boar_mood: "graze" wandering and eating, "doze", "look" (it heard something), "fight", "gone" (beaten; another comes at dawn).

const Map = preload("res://scripts/forest_map.gd")
const MORNING := 7.0
const DUSK := 20.5
const DAWN := 5.5
const BESIDE := Vector3(0.4, 0, -1.6)          # where it sleeps, from the middle of home

var hour := MORNING
var day := 1
var beaten := 0                  # boars beaten so far
var fights := 0                  # fights over, and how many of them won: saved with the result, so the two can't disagree
var wins := 0
var counts_known := false        # false: a new Forest, or a save from before it kept count. forest.gd fills them in.
var _counted := false            # the fight that's over is in `fights`
var boar_mood := "graze"
var notice := 0.0                # 0 has no idea, 1 it's sure
var hidden := false
var _goal := Vector3.ZERO
var _eat := 0.0                  # seconds left with its head in the grass
var _lost := 0.0
var _crashed := false
var _was := {}


func reset() -> void:
	super()
	pet.at = Map.HOME + BESIDE
	pet.face = 0.0
	hour = MORNING
	day = 1
	beaten = 0
	fights = 0
	wins = 0
	counts_known = false
	_new_boar()
	for s: Half in [pet, boar]:
		_show(s, 0.0)


## A whole boar in its own ground, thinking about breakfast.
func _new_boar() -> void:
	boar.f = Rules.boar(t)
	boar.at = Map.DEN + Vector3(1.0, 0, 1.0)
	boar.face = PI
	boar.move = ""
	boar.phase = "rest"
	boar.safe = 0.0
	boar.push = Vector3.ZERO
	boar.vel = Vector3.ZERO
	boar.b.still()
	boar.b.limp = {}
	boar.b.shown_broken = {}
	boar.b.raw = Vector3.ZERO
	boar.b.set_detail(boar.b.detail)
	over = ""
	_calm()


func fighting() -> bool:
	return boar_mood == "fight"


func night() -> bool:
	return hour >= DUSK or hour < DAWN


func _edge() -> float:
	return t.forest_edge


# ---------------------------------------------------------------- the day

func step(dt: float) -> void:
	if over == "":
		_counted = false
	_was = {pet: pet.at, boar: boar.at}
	_crashed = false
	if freeze <= 0.0 and over == "":
		_pass_time(dt)
	hidden = Map.in_grass(pet.at) and pet.idle() and stick.length() < t.creep_at
	pet.b.mood = "creep" if pet.idle() and not fighting() and (hidden or stick.length() > 0.05 and stick.length() < t.creep_at) else ""
	super(dt)
	if _crashed and over == "":
		boar.air = 0.0
		_start(boar, "stun", "live", t.crash_stun)
		say("crash", {"at": boar.at + boar.fwd() * 0.9 * t.boar_size})
	if over != "" and not _counted:
		_counted = true
		fights += 1
		wins += int(over == "won")
	if over == "won" and boar_mood != "gone":
		boar_mood = "gone"
		beaten += 1
		boar.safe = INF                                   # it's down: nothing more to hit


func _pass_time(dt: float) -> void:
	var before := hour
	hour += dt * 24.0 / (t.day_minutes * 60.0)
	if before < DAWN and hour >= DAWN:
		_dawn()
	if hour >= 24.0:
		hour -= 24.0
		day += 1


func _dawn() -> void:
	if boar_mood == "gone":
		_new_boar()
		say("new_boar")


## Home, and the night slept away: whole again, and if you beat the boar another one has moved in.
func sleep() -> void:
	if hour >= DAWN:
		day += 1
	hour = MORNING
	pet.f = Rules.pet(t)
	pet.at = Map.HOME + BESIDE
	pet.face = 0.0
	pet.vel = Vector3.ZERO
	pet.push = Vector3.ZERO
	pet.air = 0.0
	pet.safe = 0.0
	pet.move = ""
	pet.phase = "rest"
	pet.b.still()
	pet.b.limp = {}
	pet.b.shown_broken = {}
	pet.b.raw = Vector3.ZERO
	pet.b.set_detail(pet.b.detail)
	_want = ""
	freeze = 0.0
	slow = 0.0
	_new_boar()
	for s: Half in [pet, boar]:
		_show(s, 0.0)
	say("morning")


func can_sleep() -> bool:
	return over in ["", "won"] and not fighting() and Map.at_home(pet.at) and pet.idle()


## After you've won: the card is closed and you walk on, with the boar where it fell.
func walk_on() -> void:
	if over == "won":
		over = ""
		pet.move = ""
		pet.phase = "rest"


# ---------------------------------------------------------------- the boar

func _calm() -> void:
	boar_mood = "doze" if night() else "graze"
	notice = 0.0
	_lost = 0.0
	_eat = rng.randf_range(1.0, 3.0)
	_goal = _somewhere()


func _somewhere() -> Vector3:
	for i in 12:
		var a := rng.randf() * TAU
		var p := Map.DEN + Vector3(cos(a), 0, sin(a)) * rng.randf_range(2.0, Map.RANGE)
		if not Map.wet(p) and Map.push_out(p, 1.0).is_equal_approx(p) and p.length() < _edge() - 1.5:
			return p
	return Map.DEN


func wake(surprised: bool) -> void:
	if boar_mood in ["fight", "gone"]:
		return
	boar_mood = "fight"
	notice = 1.0
	_lost = 0.0
	time = 0.0
	_pause = 0.7
	say("ambush" if surprised else "noticed", {"at": boar.at})


## How sure it gets per second that something is there. 0 = it has no idea.
func _senses() -> float:
	var gap := _flat(pet.at - boar.at)
	var d := gap.length()
	if boar_mood == "doze":
		return 1.0 / t.notice_secs if d < t.see_asleep or (d < t.hear_near and stick.length() >= t.creep_at) else 0.0
	if hidden:
		return 1.0 / t.notice_secs if d < 1.1 else 0.0
	if d < t.hear_near and stick.length() >= t.creep_at:
		return 1.4 / t.notice_secs
	var far: float = t.see_far * (0.6 if night() else 1.0)
	if d < far and boar.fwd().dot(gap / maxf(d, 0.01)) > 0.25:
		return lerpf(1.0, 0.5, d / far) / t.notice_secs
	return 0.0


func _think(dt: float) -> void:
	if boar_mood == "gone":
		return
	if boar_mood == "fight":
		super(dt)
		var far: bool = _flat(pet.at - boar.at).length() > t.lose_far or (hidden and _flat(pet.at - boar.at).length() > 3.5)
		_lost = _lost + dt if far else maxf(0.0, _lost - dt * 2.0)
		if _lost > t.lose_secs and boar.idle():
			_calm()
			say("lost_you", {"at": boar.at})
		boar.b.mood = ""
		return
	if not boar.idle():
		return
	var sure := _senses()
	notice = clampf(notice + (sure if sure > 0.0 else -0.35) * dt, 0.0, 1.0)
	if notice >= 1.0:
		wake(false)
		return
	if notice > 0.30 and sure > 0.0:
		if boar_mood != "look":
			boar_mood = "look"
			say("heard", {"at": boar.at})
	elif boar_mood == "look" and notice < 0.12:
		boar_mood = "doze" if night() else "graze"
	elif boar_mood == "graze" and night() or boar_mood == "doze" and not night():
		_calm()
	boar.vel = Vector3.ZERO
	var turn := 0.0
	match boar_mood:
		"look":
			boar.b.mood = "alert"
			turn = _turn(boar, _bearing(boar), t.boar_turn * 0.6, dt)
		"doze":
			if _flat(Map.DEN - boar.at).length() > 1.2:                    # to bed first
				turn = _stroll(Map.DEN, dt)
			else:
				boar.b.mood = "doze"
		_:
			_eat -= dt
			if _eat > 0.0:
				boar.b.mood = "graze"
			elif _flat(_goal - boar.at).length() < 0.8:
				_eat = rng.randf_range(3.0, 7.0)
				_goal = _somewhere()
			else:
				turn = _stroll(_goal, dt)
	boar.b.set_meta("turn", turn)


func _stroll(to: Vector3, dt: float) -> float:
	boar.b.mood = ""
	var d := _flat(to - boar.at)
	var turn := _turn(boar, atan2(-d.x, -d.z), t.boar_turn * 0.7, dt)
	boar.vel = boar.fwd() * t.boar_stroll * clampf(boar.fwd().dot(d.normalized()), 0.15, 1.0)
	boar.at += boar.vel * dt
	return turn


# ---------------------------------------------------------------- the ground, and the first blow

func _walk(dt: float) -> void:
	var was: float = t.pet_speed
	if not fighting():
		t.pet_speed = was * t.roam_run
	super(dt)
	t.pet_speed = was


## Standing still out here, your pet looks where it likes; it only stares at the boar in a fight.
func _bearing(s: Half) -> float:
	if s == pet and not fighting() and pet.idle():
		return pet.face
	return super(s)


func _footing() -> void:
	for s: Half in [pet, boar]:
		if s.air < 0.1 and Map.wet(s.at) and _was.has(s):
			s.at = (_was[s] as Vector3).lerp(s.at, t.wet_heavy if s == boar else t.wet_light)


func _fence(s: Half) -> bool:
	var held := super(s)
	var p := Map.push_out(s.at, 0.34 if s == pet else 0.42 * t.boar_size)
	if not p.is_equal_approx(s.at):
		if s == boar and boar.move == "charge" and boar.phase == "live" and not boar.landed and boar.fwd().dot((s.at - p).normalized()) > 0.45:
			_crashed = true
		s.at = p
		held = true
	return held


func _apart(room: float) -> void:
	if boar_mood != "gone":
		super(room)


func _land(s: Half, got: Dictionary) -> void:
	var unseen := s == pet and not boar_mood in ["fight", "gone"]
	if unseen:
		wake(true)
		boar.f.lose(minf(t.ambush_dmg, boar.f.hp - 1.0))
	super(s, got)
	if unseen and over == "" and boar.move != "stun":
		_start(boar, "stun", "live", t.ambush_stun)


# ---------------------------------------------------------------- the save

## What you come back to. Once a fight is lost that's the morning after, from the very moment it's lost.
func to_dict() -> Dictionary:
	if over == "lost":
		var fresh := Rules.pet(t)
		var other := Rules.boar(t)
		var bed := Map.HOME + BESIDE
		var den := Map.DEN + Vector3(1.0, 0, 1.0)
		return {"time": time, "pet": {"hp": fresh.hp, "parts": fresh.parts, "wait": fresh.wait, "x": bed.x, "z": bed.z, "face": 0.0},
			"boar": {"hp": other.hp, "parts": other.parts, "wait": other.wait, "x": den.x, "z": den.z, "face": PI},
			"forest": {"hour": MORNING, "day": day + int(hour >= DAWN), "beaten": beaten, "gone": false, "fights": fights, "wins": wins}}
	var whole := boar.f
	if boar_mood == "gone":                    # a beaten boar isn't kept, only that it was beaten
		boar.f = Rules.boar(t)
	var out := super()
	boar.f = whole
	out["forest"] = {"hour": hour, "day": day, "beaten": beaten, "gone": boar_mood == "gone", "fights": fights, "wins": wins}
	return out


## You come back where you were, and the boar has lost track of you.
func from_dict(d: Dictionary) -> bool:
	if not super(d):
		return false
	var f: Variant = d.get("forest")
	if f is Dictionary:
		hour = clampf(f["hour"], 0.0, 23.99) if _num(f.get("hour")) else MORNING
		day = maxi(1, int(f["day"])) if _num(f.get("day")) else 1
		beaten = maxi(0, int(f["beaten"])) if _num(f.get("beaten")) else 0
		counts_known = _num(f.get("fights")) and _num(f.get("wins"))
		if counts_known:
			fights = maxi(0, int(f["fights"]))
			wins = clampi(int(f["wins"]), 0, fights)
	_calm()
	if f is Dictionary and f.get("gone") == true:
		boar_mood = "gone"
		boar.safe = INF
		boar.f.hp = 0.0
		_start(boar, "down", "live", INF)
		for i in 40:
			_show(boar, 1.0 / 30.0)
	return true
