extends "res://scripts/brawl_sim.gd"
## The Forest: the same fight, but the boar lives here. It grazes, sleeps at night, notices you or doesn't, and loses you if you get
## away. Grass hides a creeping pet, the stream slows a heavy animal more than a light one, and a charge can end in a tree.
## Drawing nothing: forest.gd reads this, and the tests and the bot play it.
##
## Old Moss lives here too, in the far corner. He walks round a rotted treehouse, pushes its rope ladder back up and sits down under it, over and
## over (scope doc, section 5). Nothing says you could watch. Seen, he roars and stands between you and the tree. Nobody fights him yet.
##
## moss_mood: "round" walking, "push" the ladder, "sit", "guard" (he's seen you).
## boar_mood: "graze" wandering and eating, "doze", "look" (it heard something), "fight", "gone" (beaten; another comes at dawn).

const Map = preload("res://scripts/forest_map.gd")
const Story = preload("res://scripts/forest_story.gd")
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
var story := Story.new()         # what the narrator has to say about it all
var moss: Half
var moss_mood := "round"
var moss_notice := 0.0
var moss_met := false            # you've walked in on him before
var moss_watched := false        # you've seen him make his rounds, and he never knew
var _up := 7                     # rungs still up, once it's on its way down
var _next_rung := 0.0            # seconds to the next one
var lifting := false             # it's on his paws, all the way up from the ground
var _took := 0.0                 # seconds he's been standing at it with his paws out
var _pushed := 0.0               # and how much of the push he has done since, 0..1
var _size := 1.75                # how big he was when he started: he doesn't grow or shrink with a rung in his paws
var ladder := 1.0                # 1 = up on the boards, 0 = hanging down to the ground
var _moss_at := 0.0              # where on his round he is, radians from the ladder
var _moss_left := 0.0            # seconds left of what he's doing
var _saw_push := false
const BESIDE_IT := 1.85           # radians: he's side on to the tall grass, a little behind the ladder, so nothing of him covers it
const TAKES_SECS := 0.50          # to get his paws on it
const ARMS := 0.50                # and how far from it he stands, for his size: near enough for both paws
const PUSH_AT := 0.62             # radians: he stops this far short of the ladder and pushes from beside it, so whoever is in the grass sees it go up
const MOSS_BODY := [[0.80, 0.42], [0.10, 0.50], [-0.55, 0.46]]      # how much room he takes, like ROOM


func _ready() -> void:
	moss = Half.new()
	moss.who = "moss"
	moss.b = Beast.make("moss", "res://assets/pets/old_moss")
	add_child(moss.b)
	super()


func reset() -> void:
	super()
	story = Story.new()
	moss_met = false
	moss_watched = false
	_moss_calm(0.35)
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
	_moss(dt)
	if freeze <= 0.0:
		var line: String = story.step(self, dt)
		if line != "":
			say("narrator", {"line": line})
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


# ---------------------------------------------------------------- Old Moss

func say(kind: String, d: Dictionary = {}) -> void:
	super(kind, d)
	story.hear(kind, self)


## A spot on his round: 0 is in front of the ladder, and he goes round with the sun.
func moss_spot(a: float, r: float) -> Vector3:
	return Map.TREE + (Map.LADDER_WAY as Vector3).rotated(Vector3.UP, a) * r


## You in the tall grass, close enough to see him, and he has no idea. Not while the boar is on you.
func watching() -> bool:
	return hidden and moss_mood != "guard" and over == "" and not fighting() and _flat(pet.at - Map.TREE).length() < t.moss_watch


## Nearly back at the ladder: time for the narrator to start a sentence, not to end it.
func moss_soon() -> bool:
	var secs: float = (TAU - PUSH_AT - _moss_at) * t.moss_round / t.moss_walk
	return moss_mood == "round" and secs > 1.2 and secs < 3.0


## Back to what he does, this far round (0..1).
func _moss_calm(from: float) -> void:
	moss_mood = "round"
	moss_notice = 0.0
	_moss_at = TAU * from
	_moss_left = 0.0
	_saw_push = false
	lifting = false
	_up = ceili(7.0 * (1.0 - smoothstep(0.35, 0.85, from)))
	_next_rung = 0.0
	ladder = _up / 7.0
	moss.at = moss_spot(_moss_at, t.moss_round)
	moss.vel = Vector3.ZERO
	moss.move = ""
	moss.phase = "rest"
	var ahead := moss_spot(_moss_at + 0.1, t.moss_round) - moss.at
	moss.face = atan2(-ahead.x, -ahead.z)
	moss.b.still()


## How sure he gets per second. He looks where he's going, so there's room behind him for something small and quiet.
func _moss_senses() -> float:
	var gap := _flat(pet.at - moss.at)
	var d := gap.length()
	if hidden:
		return 1.0 / t.moss_notice_secs if d < 1.7 else 0.0
	if d < t.moss_hear and stick.length() >= t.creep_at:
		return 1.5 / t.moss_notice_secs
	if d < t.moss_see * (0.7 if night() else 1.0) and moss.fwd().dot(gap / maxf(d, 0.01)) > 0.15:
		return 1.0 / t.moss_notice_secs
	return 0.0


func _moss(dt: float) -> void:
	if freeze > 0.0:
		return
	var turn := 0.0
	var was := moss.at
	moss_notice = clampf(moss_notice + (_moss_senses() if moss_mood != "guard" and not fighting() and over == "" else -0.4) * dt, 0.0, 1.0)
	if moss_mood != "guard" and moss_notice >= 1.0:
		moss_mood = "guard"
		_moss_left = t.moss_lose_secs
		_start(moss, "roar", "tell", t.moss_roar * 0.3)
		say("ruler", {"at": moss.at, "first": not moss_met})
		moss_met = true
	_ladder_falls(dt)
	match moss_mood:
		"round":
			_moss_at += t.moss_walk / t.moss_round * dt
			if _moss_at >= TAU - PUSH_AT and ladder == 1.0:           # it's still up: nothing to push this time round
				moss_mood = "sit"
				_moss_left = t.moss_sit
				_saw_push = false
			elif _moss_at >= TAU - PUSH_AT and ladder > 0.0:          # it's still coming down: he waits for it
				turn = _turn(moss, _moss_to(moss_spot(0.0, Map.LADDER_OUT)), 1.6, dt)
			elif _moss_at >= TAU - PUSH_AT:
				moss_mood = "push"
				lifting = true
				_took = 0.0
				_pushed = 0.0
				_size = t.moss_size
				_saw_push = watching()
				say("moss_push", {"at": moss.at})
			else:
				var ahead := moss_spot(_moss_at + 0.25, t.moss_round) - moss.at
				turn = _turn(moss, atan2(-ahead.x, -ahead.z), 1.6, dt)
				moss.at = moss_spot(_moss_at, t.moss_round)
				if ladder == 1.0 and _moss_at > TAU * 0.35 and _moss_at < TAU * 0.42:       # behind his back it starts to come down
					_drop_a_rung()
		"push":
			_saw_push = _saw_push and watching()
			var foot := moss_spot(0.0, Map.LADDER_OUT)
			turn = _turn(moss, _moss_to(foot), 2.6, dt)
			moss.at = moss.at.move_toward(_at_ladder(), dt * 1.1)
			if moss.at.distance_to(_at_ladder()) < 0.001:         # he's there: both paws on the rung first, and only then does it move
				_took += dt
			if _took > TAKES_SECS:                                # counted up, so a slider moved half way changes how fast it goes and never where it is
				_pushed += dt / t.moss_push
			var up := smoothstep(0.0, 0.75, _pushed)
			if floorf(up * 7.0) > floorf(ladder * 7.0):                       # one heave a rung
				moss.b._jolt_v["body"] += Vector3(0, 0.55, -0.35)
				say("rung", {"at": moss.at})
			ladder = maxf(ladder, up)
			if _pushed >= 1.0:
				ladder = 1.0
				_up = 7
				lifting = false
				moss_mood = "sit"
				_moss_left = t.moss_sit
		"sit":
			var under := moss_spot(0.0, t.moss_round * 0.78)
			var there := moss.at.distance_to(under) < 0.05
			_moss_left -= dt
			turn = _turn(moss, _moss_to(Map.TREE) + PI if there else _moss_to(under), 1.5 if there else 2.4, dt)          # a few steps, then his back to the trunk
			moss.at = moss.at.move_toward(under, dt * t.moss_walk * 0.8)
			if _saw_push and not moss_watched and _moss_left < t.moss_sit - 5.0 and watching():
				moss_watched = true
				say("watched")
			if _moss_left <= 0.0:
				moss_mood = "round"
				_moss_at = 0.0
		"guard":
			_moss_guard(dt)
			turn = _turn(moss, _moss_to(pet.at), 2.2, dt)
	moss.vel = (moss.at - was) / maxf(dt, 0.0001)
	if moss.move != "":
		moss.left -= dt
		if moss.move == "roar" and moss.phase == "live":                       # all of him shakes with it
			moss.b._jolt_v["neck"] += Vector3(sin(time * 61.0) * 2.0, cos(time * 53.0) * 2.4, 0) * dt * 60.0 * 0.5
		if moss.left <= 0.0:
			if moss.phase == "tell":
				_start(moss, "roar", "live", t.moss_roar * 0.7)
				say("roar", {"at": moss.at})
			else:
				moss.move = ""
				moss.phase = "rest"
	_show_moss(dt, turn)


func _moss_to(p: Vector3) -> float:
	var d := _flat(p - moss.at)
	return atan2(-d.x, -d.z)


## Between you and the tree, wherever you go. You've been gone a while? Then he picks up where he left off.
func _moss_guard(dt: float) -> void:
	var gap := _flat(pet.at - Map.TREE)
	if moss.move == "":
		var to := (Map.LADDER_WAY as Vector3).signed_angle_to(gap, Vector3.UP)
		var here := (Map.LADDER_WAY as Vector3).signed_angle_to(_flat(moss.at - Map.TREE), Vector3.UP)
		var off := wrapf(to - here, -PI, PI)
		if absf(off) > 0.12:
			here += clampf(off * 2.0, -1.0, 1.0) * t.moss_walk * 1.7 / t.moss_round * dt
		moss.at = moss.at.move_toward(moss_spot(here, t.moss_round), dt * t.moss_walk * 1.7)
	_moss_left = _moss_left - dt if gap.length() > t.moss_far else t.moss_lose_secs
	if _moss_left <= 0.0:
		var a := (Map.LADDER_WAY as Vector3).signed_angle_to(_flat(moss.at - Map.TREE), Vector3.UP)
		moss_mood = "round"
		moss_notice = 0.0
		_moss_at = clampf(fposmod(a, TAU), 0.05, TAU - 0.4)
		say("ruler_calm")


func _show_moss(dt: float, turn: float) -> void:
	moss.b.size = moss_size()
	_pose_now(moss)
	if _flat(pet.at - moss.at).length() > 32.0:            # nobody can see him: he goes round without moving a leg
		return
	moss.b.move = moss.move
	moss.b.phase = moss.phase
	moss.b.mood = "" if moss.move != "" else "rise" if moss_mood == "push" and moss.at.distance_to(_at_ladder()) < 0.6 else "" if moss_mood != "sit" or moss.vel.length() > 0.1 else "rest" if night() else "sit"
	var push := lifting and moss_mood == "push"
	moss.b.heave = (Map.ladder_grip(minf(ladder, Map.OVER), moss_size()) / moss_size() - 0.57) / 0.755 if push else 0.0      # as upright as that rung is high, for his size
	moss.b.hold = _moss_paws() if push and _took > 0.0 and ladder < 0.95 else {}      # and he lets go as it tips over the edge
	moss.b.look = pet.at + Vector3(0, 0.5, 0) if moss_mood == "guard" else null
	moss.b.drive(dt, moss.vel.length() if moss_mood in ["round", "push", "guard", "sit"] else 0.0, turn)


## The ladder is all the way up, all the way down, on his paws, or on its way down, and on its way down it always gets there, whatever he's doing.
func _ladder_falls(dt: float) -> void:
	if lifting:
		if moss_mood != "push":                            # he let go of it: it drops, or if it was tipping over the edge already, over it goes
			ladder = move_toward(ladder, 1.0 if ladder >= Map.OVER else 0.0, dt * (0.6 if ladder >= Map.OVER else 3.0))
			lifting = ladder > 0.0 and ladder < 1.0
			_up = 7 if ladder == 1.0 else 0
		return
	_next_rung -= dt
	ladder = move_toward(ladder, _up / 7.0, dt * 0.41)
	if _up > 0 and _up < 7 and _next_rung <= 0.0 and ladder == _up / 7.0:
		_drop_a_rung()


## A rung at a time, over half a round. Quicker if he's standing there waiting for it.
func _drop_a_rung() -> void:
	_up -= 1
	_next_rung = 0.0 if _moss_at >= TAU - PUSH_AT else TAU * 0.5 * t.moss_round / t.moss_walk / 7.0
	say("rung", {"at": moss_spot(0.0, 1.3)})


## A new size on the slider waits until he has let go of the ladder.
func moss_size() -> float:
	return _size if lifting else t.moss_size


## Where he stands to push it up.
func _at_ladder() -> Vector3:
	return moss_spot(0.0, Map.LADDER_OUT) + (Map.LADDER_WAY as Vector3).normalized().rotated(Vector3.UP, -BESIDE_IT) * ARMS * moss_size()


## Where his paws go at the ladder: under the rung he takes it by, and up with it.
func _moss_paws() -> Dictionary:
	var at_ := moss_spot(0.0, Map.LADDER_OUT) + Vector3(0, Map.ladder_grip(ladder, moss_size()) - 0.05 * moss_size(), 0)
	return {"FL": at_ + Vector3(0.14, 0, -0.02), "FR": at_ + Vector3(-0.22, 0, -0.02)}


## Nobody walks through him.
func moss_out(p: Vector3, wide: float) -> Vector3:
	for c: Array in MOSS_BODY:
		var d := _flat(p - moss.at - moss.fwd() * c[0] * moss_size())
		var need: float = c[1] * moss_size() + wide
		if d.length() < need:
			p += (d.normalized() if d.length() > 0.01 else moss.fwd()) * (need - d.length())
	return p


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
	var by_him := moss_out(p, 0.30)
	if by_him != p:
		s.at = by_him
		return true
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
			"forest": {"hour": MORNING, "day": day + int(hour >= DAWN), "beaten": beaten, "gone": false, "fights": fights, "wins": wins,
				"story": story.to_dict(), "moss_met": moss_met, "moss_watched": moss_watched}}
	var whole := boar.f
	if boar_mood == "gone":                    # a beaten boar isn't kept, only that it was beaten
		boar.f = Rules.boar(t)
	var out := super()
	boar.f = whole
	out["forest"] = {"hour": hour, "day": day, "beaten": beaten, "gone": boar_mood == "gone", "fights": fights, "wins": wins,
		"story": story.to_dict(), "moss_met": moss_met, "moss_watched": moss_watched}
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
		story.from_dict(f.get("story"))
		moss_met = f.get("moss_met") is bool and f["moss_met"]
		moss_watched = f.get("moss_watched") is bool and f["moss_watched"]
	_calm()
	if f is Dictionary and f.get("gone") == true:
		boar_mood = "gone"
		boar.safe = INF
		boar.f.hp = 0.0
		_start(boar, "down", "live", INF)
		for i in 40:
			_show(boar, 1.0 / 30.0)
	return true
