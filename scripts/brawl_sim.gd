extends Node3D
## The boar fight itself: two animals, their moves, and what happens when one lands. No screen, no sound, no
## touch: brawl.gd draws it and feeds it, the bot and the tests play it by calling step(dt) themselves.
##   sim.stick = Vector2 (camera already taken out: x east, y south)     sim.press("pounce")     sim.step(dt)
## Everything worth showing comes out of `events`, in order, and is cleared by whoever reads it.

const Beast = preload("res://scripts/beast.gd")
const Rules = preload("res://scripts/brawl_rules.gd")
const Tuning = preload("res://scripts/brawl_tuning.gd")
const FOLDERS := {"pet": "", "boar": "res://assets/pets/boar", "moss": "res://assets/pets/old_moss"}
## How much room each body takes: [ahead of its middle, radius], metres before size. Long animals, not balls.
const EASE := 0.06                # metres
const ROOM := {"pet": [[0.62, 0.17], [0.18, 0.24], [-0.25, 0.22]], "boar": [[0.93, 0.18], [0.45, 0.32], [0.0, 0.34], [-0.42, 0.28]],
	"bat": [[0.39, 0.15], [0.1, 0.18], [-0.23, 0.15]],
	"otter": [[0.72, 0.16], [0.25, 0.20], [-0.28, 0.18]],
	"moss": [[0.92, 0.15], [0.50, 0.28], [0.05, 0.31], [-0.45, 0.29]]}
## How far into its blow each move can start to hurt: the teeth have to arrive first.
const HURTS_FROM := {"swoop": 0.55, "splash": 0.3, "bite": 0.45, "strike": 0.5, "pounce": 0.90, "dive": 0.84, "hook": 0.0, "shove": 0.35, "charge": 0.05, "fling": 0.3, "gore": 0.0, "slam": 0.45, "bellow": 0.18}
## Not a move of its own: what a blow does to you.
const REELS := ["hurt", "tossed", "bowled", "stun", "down", "win"]
const PAWS_AHEAD := 0.60         # and its front paws, when it comes down on something


## One half of the fight: an animal, where it is and what it is doing.
class Half:
	var who := ""
	var f: Rules.Fighter
	var b: Beast
	var foe: Half
	var at := Vector3.ZERO
	var face := 0.0              # which way it looks, radians round y (0 = -z)
	var vel := Vector3.ZERO
	var move := ""               # "" = free; else a move, "dodge", or one of REELS
	var phase := "rest"
	var left := 0.0              # seconds left in this phase
	var full := 1.0
	var from := Vector3.ZERO     # where this move began
	var to := Vector3.ZERO       # where it's going
	var aim := ""                # the part it's meant for
	var landed := false          # this blow already hit something
	var safe := 0.0              # seconds nothing can touch it
	var air := 0.0
	var push := Vector3.ZERO     # knocked back
	var tip := 1.0               # which way it rolls when it's knocked over
	var high := 0.0              # how high a dive starts coming down from
	var rest_on := 0.0           # and how high its paws land: on a head, not on the grass
	var mark := Vector3.ZERO     # the spot in the world this blow is going for

	func fwd() -> Vector3:
		return Vector3(-sin(face), 0, -cos(face))

	func idle() -> bool:
		return move == ""


var t: Tuning
var pet: Half
var boar: Half                   # who you're up against. In the Forest that can be Old Moss (forest_sim.gd)
var stick := Vector2.ZERO
var events: Array[Dictionary] = []
var time := 0.0
var freeze := 0.0                # hit-stop: nobody moves for this long
var slow := 0.0                  # a close call: the boar runs at a third of its speed
var over := ""                   # "won" / "lost"
var god := false
var near_side := Vector3(1, 0, 0)  # toward whoever is watching: a pounce from the front lands on this side
var dodge_ready := 0.0
var rng := RandomNumberGenerator.new()
var _want := ""                  # the last tap, kept for `buffer` seconds
var _want_left := 0.0
var _pause := 1.2                # until the boar thinks again
var _under := 0.0                 # how far the boar's lowered head may get under yours, in metres
var _ai_side := 1.0


func _init() -> void:
	t = Tuning.new()


func _notification(what: int) -> void:
	# Both halves hold each other. Drop the back edge when the simulation is destroyed.
	if what == NOTIFICATION_PREDELETE and pet != null:
		pet.foe = null


func _ready() -> void:
	add_child(t)
	rng.randomize()
	pet = _side("pet")
	boar = _side("boar")
	pet.foe = boar
	boar.foe = pet
	reset()


func _side(who: String) -> Half:
	var s := Half.new()
	s.who = who
	s.b = Beast.make(who, FOLDERS[who])
	add_child(s.b)
	return s


func reset() -> void:
	pet.f = Rules.pet(t)
	boar.f = Rules.boar(t)
	_under = 0.0
	pet.at = Vector3(0, 0, 2.6)
	boar.at = Vector3(0, 0, -2.0)
	boar.face = PI
	pet.face = 0.0
	time = 0.0
	over = ""
	freeze = 0.0
	slow = 0.0
	dodge_ready = 0.0
	_want = ""
	_pause = 1.4
	for s: Half in [pet, boar]:
		s.move = ""
		s.phase = "rest"
		s.air = 0.0
		s.push = Vector3.ZERO
		s.vel = Vector3.ZERO
		s.safe = 0.0
		s.b.still()
		s.b.limp = {}
		s.b.shown_broken = {}
		s.b.raw = Vector3.ZERO
		s.b.set_detail(s.b.detail)
		_show(s, 0.0)
	events.clear()


## The fight as plain numbers, for the save file. A move in mid-air isn't kept: both sides start again standing.
func to_dict() -> Dictionary:
	var out := {"time": time}
	for s: Half in [pet, boar]:
		out[s.who] = {"hp": s.f.hp, "parts": s.f.parts.duplicate(), "wait": s.f.wait.duplicate(), "x": s.at.x, "z": s.at.z, "face": s.face}
	return out


## Would from_dict() take it?
static func opens(d: Variant) -> bool:
	if not d is Dictionary:
		return false
	for who: String in ["pet", "boar"]:
		var h: Variant = d.get(who)
		if not h is Dictionary or not h.get("parts") is Dictionary or not _num(h.get("hp")) or h["hp"] <= 0.0:
			return false
	return true


## Put a saved fight back. Returns false, and starts a new one, if the file makes no sense.
func from_dict(d: Dictionary) -> bool:
	reset()
	if not opens(d):
		return false
	for s: Half in [pet, boar]:
		var h: Dictionary = d[s.who]
		s.f.hp = minf(h["hp"], s.f.max_hp)                 # exactly what was left, even under 1
		for p: String in s.f.parts:
			var left: Variant = h["parts"].get(p)
			if _num(left):
				s.f.parts[p] = clampf(left, 0.0, s.f.part_max)
			if s.f.broken(p):
				s.b.show_break(p)
		if h.get("wait") is Dictionary:
			for m: String in s.f.moves:
				if _num(h["wait"].get(m)):
					s.f.wait[m] = clampf(h["wait"][m], 0.0, 10.0)
		if _num(h.get("x")) and _num(h.get("z")) and _num(h.get("face")):
			s.at = Vector3(h["x"], 0, h["z"]).limit_length(_edge())
			s.face = wrapf(h["face"], -PI, PI)
		_show(s, 0.0)
	time = maxf(0.0, d["time"]) if _num(d.get("time")) else 0.0
	events.clear()
	return true


static func _num(v: Variant) -> bool:
	return typeof(v) in [TYPE_FLOAT, TYPE_INT] and is_finite(v)


func say(kind: String, d: Dictionary = {}) -> void:
	d["kind"] = kind
	events.append(d)


# ---------------------------------------------------------------- the player

## A tap. If the pet is busy it waits a moment (`buffer`) and goes as soon as it can.
func target_name() -> String:
	return boar.who


func press(move: String) -> void:
	if over != "":
		return
	if move != "dodge" and not pet.f.has_move(move):
		say("cant", {"move": move})
		return
	_want = move
	_want_left = t.buffer


func can_dodge() -> bool:
	return dodge_ready <= 0.0 and (pet.idle() or (pet.phase == "rest") or (pet.phase == "tell" and pet.move != "dive"))


func _player(dt: float) -> void:
	_want_left -= dt
	if _want_left <= 0.0:
		_want = ""
	if _want == "dodge" and can_dodge() and not pet.move in REELS:
		_want = ""
		var way := Vector3(stick.x, 0, stick.y)
		way = way.normalized() if way.length() > 0.25 else -pet.fwd()
		pet.from = pet.at
		pet.to = pet.at + way * t.dodge_far
		pet.b.side = 1.0
		_start(pet, "dodge", "live", t.dodge_time)
		pet.safe = t.dodge_safe
		dodge_ready = t.dodge_time + t.dodge_wait
		if boar.phase == "tell" and boar.left < t.close_call and pet.at.distance_to(boar.at) < 3.0 \
				or boar.phase == "live" and boar.move != "" and not boar.landed and pet.at.distance_to(boar.at) < 2.6:
			slow = t.close_call_slow
			say("close_call", {"at": pet.at})
		else:
			say("dodge", {"at": pet.at})
	elif _want != "" and _want != "dodge" and pet.f.ready(_want) \
			and (pet.idle() or (pet.phase == "rest" and pet.move == "bite" and pet.left < pet.full * 0.6)):
		begin(pet, _want)
		_want = ""


# ---------------------------------------------------------------- moves

func _aim_for(s: Half, move: String) -> String:
	var order: Array = {"pounce": ["legs"], "strike": ["throat", "tusks", "snout"], "dive": ["antlers", "snout", "tusks"],
		"hook": ["neck"], "charge": ["legs"], "fling": ["claws"], "gore": ["neck"], "slam": ["legs"], "bellow": ["claws"], "shove": [""]}.get(move, [""])
	order = order.filter(func(p: String) -> bool: return p == "" or s.foe.f.parts.has(p))
	if s == pet and s.foe.fwd().dot(_flat(s.at - s.foe.at).normalized()) < -0.35:
		return ""                               # behind it there is only its back to hit
	if move == "bite":                          # teeth go for whatever is right there
		var best := ""
		var d := INF
		for p: String in s.foe.f.parts:
			if not s.foe.f.broken(p):
				var x := s.foe.b.part_at(p).distance_to(s.b.part_at("neck" if s.who == "pet" else "snout"))
				if x < d:
					d = x
					best = p
		return best
	for p: String in order:
		if not s.foe.f.broken(p):
			return p
	return ""


func begin(s: Half, move: String) -> void:
	var tell: float = t.n(s.who, move, "tell")
	if s != pet and move != "swoop" and angry():
		tell /= t.boar_angry_speed
	s.aim = _aim_for(s, move)
	s.landed = false
	s.from = s.at
	s.b.side = -s.b.side
	s.f.wait[move] = t.n(s.who, move, "wait")
	_start(s, move, "tell", tell)
	say("tell", {"who": s.who, "move": move, "secs": tell, "at": s.at, "face": s.face})


func _start(s: Half, move: String, phase: String, secs: float) -> void:
	s.move = move
	s.phase = phase
	s.left = maxf(secs, 0.001)
	s.full = s.left


func angry() -> bool:
	return boar.f.hp <= boar.f.max_hp * t.boar_angry_at


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


func _bearing(s: Half) -> float:
	var d := _flat(s.foe.at - s.at)
	return atan2(-d.x, -d.z)


func _turn(s: Half, toward: float, rate: float, dt: float) -> float:
	var a := wrapf(toward - s.face, -PI, PI)
	var step := clampf(a, -rate * dt, rate * dt)
	s.face = wrapf(s.face + step, -PI, PI)
	return clampf(a * 1.5, -1.0, 1.0)


## The blow starts: decide where the body is going to end up.
func _go_live(s: Half) -> void:
	var m := s.move
	_start(s, m, "live", t.n(s.who, m, "live"))
	s.from = s.at
	var reach: float = t.n(s.who, m, "reach")
	match m:
		"pounce":
			# In at its shoulder, from whichever side you're on: front feet on the leg, body clear of the tusks.
			var leg := _flat(s.foe.b.part_near(s.aim, s.at + Vector3(0, 0.4, 0))) if s.aim != "" else s.foe.at + s.foe.fwd() * 0.35
			var out := Vector3(cos(s.foe.face), 0, -sin(s.foe.face))
			var from := _flat(s.at - s.foe.at)
			var which := signf(out.dot(from)) if absf(out.dot(from)) > 0.5 else signf(out.dot(near_side) + 0.001)
			var behind := s.foe.fwd().dot(from.normalized()) < -0.45      # from the back it lands on the rump
			var spot := leg + out * which * 0.72 if not behind else s.foe.at - s.foe.fwd() * 0.95
			s.to = s.at + (spot - _flat(s.at)).limit_length(reach)
			s.mark = leg if not behind else s.foe.at
		"dive":
			s.high = s.air
			_dive_at(s, reach)
		"bite", "strike":
			s.mark = s.foe.b.part_near(s.aim, s.at + Vector3(0, 0.4, 0)) if s.aim != "" else s.foe.at + Vector3(0, 0.6, 0)
			var need := _flat(s.mark - s.at).length() - s.b.mouth_ahead(s.mark.y) - (t.pet_strike_back if m == "strike" else 0.0)      # a strike is all neck: the body stays back
			s.to = s.at + s.fwd() * clampf(need, -0.6, reach)
		"charge", "shove", "hook", "gore", "slam":
			s.to = s.at + s.fwd() * reach
		_:
			s.to = s.at
	say("live", {"who": s.who, "move": m, "at": s.at})


func _act(s: Half, dt: float) -> void:
	if s.idle():
		return
	s.left -= dt
	var k := clampf(1.0 - s.left / s.full, 0.0, 1.0)
	match s.phase:
		"tell":
			# It keeps you in its sights while it winds up, less and less as the blow gets closer.
			var rate: float = (t.pet_turn if s == pet else t.get(s.who + "_turn") * 1.5) * (1.0 - k * (0.4 if s == pet else 0.85))
			_turn(s, _bearing(s), rate, dt)
			if s.who == "boar" and s.move == "charge" and k < 0.75:            # it backs off to get a run at you
				s.at -= s.fwd() * t.boar_back_up * dt / s.full
			if s.move == "dive":
				s.air = t.pet_dive_high * _tall() * (1.0 - pow(1.0 - k, 2.2))
				s.safe = maxf(s.safe, 0.02 if k > 0.12 else 0.0)
				s.at = s.at.move_toward(_flat(s.foe.at) - s.fwd() * 0.7, dt * 3.2 * k)
			if s.left <= 0.0:
				_go_live(s)
		"live":
			var ease := k
			match s.move:
				"dodge":
					ease = 1.0 - pow(1.0 - k, 2.4)
				"pounce":
					s.air = t.pet_pounce_high * 4.0 * k * (1.0 - k)
					s.face = lerp_angle(s.face, atan2(-(s.mark - s.at).x, -(s.mark - s.at).z), k * 0.5)
				"dive":
					if k < 0.85:
						_dive_at(s, t.pet_dive_reach)              # it steers on the way down
					s.air = lerpf(s.high, s.rest_on, k * k)
					s.safe = 0.02 if k < 0.7 else 0.0
				"charge":
					ease = k * k * (1.6 - 0.6 * k)
				"slam":
					ease = k * k
				"bite", "strike", "hook", "shove", "gore":
					ease = 1.0 - pow(1.0 - k, 3.0)
					if s.aim != "" and s == pet:
						s.mark = s.foe.b.part_near(s.aim, s.at + Vector3(0, 0.4, 0))            # teeth follow the part, so a turning head can't slip them
			if s.move in ["tossed", "bowled"]:
				_tumble(s, k)
			if s.move in REELS:
				if s.left <= 0.0 and s.move in ["hurt", "tossed", "bowled", "stun"]:
					_free(s)
				return
			var was := s.at
			s.at = _flat(s.from.lerp(s.to, ease))
			s.vel = (s.at - was) / maxf(dt, 0.0001)
		"rest":
			s.air = 0.0
			if s.move in ["pounce", "dive"]:
				var hop := minf(1.0, k * 1.5)
				s.at = _flat(s.from.lerp(s.to, 1.0 - pow(1.0 - hop, 2.0)))
				s.air = 0.22 * 4.0 * hop * (1.0 - hop) + (s.rest_on * (1.0 - hop) if s.move == "dive" else 0.0)
			if s.left <= 0.0:
				_free(s)


## How high things are on the one you're up against, beside a boar.
func _tall() -> float:
	return 1.45 if boar.who == "moss" else 1.0


## Where a dive comes down: front paws on the part it's meant for, on top of it.
func _dive_at(s: Half, reach: float) -> void:
	s.mark = s.foe.b.part_at(s.aim) if s.aim != "" else s.foe.at + Vector3(0, 0.75 * s.foe.b.size, 0)
	s.to = _flat(s.from) + (_flat(s.mark - s.from) - s.fwd() * PAWS_AHEAD).limit_length(reach)        # its paws are ahead of it, whichever way it slides
	s.rest_on = clampf(s.mark.y - 0.05, 0.0, _tall())


## After both bodies are where they'll be drawn this frame: did a blow land, and is it over?
func _blow(s: Half) -> void:
	if s.idle() or s.phase != "live" or s.move in REELS:
		return
	if s.move != "dodge" and not s.landed:
		var k := clampf(1.0 - s.left / s.full, 0.0, 1.0)
		if k >= HURTS_FROM[s.move]:
			_try_hit(s, k)
	if s.phase != "live" or s.left > 0.0 or s.move in ["win", "down"]:
		return
	if s.move != "dive":
		s.air = 0.0
	if s.move == "dodge":
		_free(s)
		return
	if s.move in ["pounce", "dive"]:
		say("land", {"who": s.who, "move": s.move, "at": s.at})
	var rest: float = t.n(s.who, s.move, "rest")
	if s.move == "charge" and not s.landed:
		rest *= 1.35                          # it missed: a long skid, your turn
		say("skid", {"at": s.at})
	if s.move in ["pounce", "dive"]:                # and springs off again, clear of its head
		s.from = s.at
		s.to = s.at - s.fwd() * t.spring_off
	_start(s, s.move, "rest", rest)


## Thrown over a boar's head, or run down by it: once round, down again, and up on its feet.
func _tumble(s: Half, k: float) -> void:
	var up := minf(1.0, k / 0.78)                                  # the last bit is getting up
	s.at = _flat(s.from.lerp(s.to, 1.0 - pow(1.0 - up, 1.7)))
	var was := s.air
	s.air = (t.toss_high if s.move == "tossed" else t.bowl_high) * 4.0 * up * (1.0 - up)
	var round := TAU * (up * up * (3.0 - 2.0 * up))
	s.b.spin = Vector3(sin(up * PI) * 0.7, 0, round * s.tip) if s.move == "tossed" else Vector3(0, sin(up * PI) * 0.8 * s.tip, round * s.tip)
	if up >= 1.0 and was > 0.0:
		s.b.jolt(Vector3.ZERO, 0.7, "", true)
		say("land", {"who": s.who, "move": s.move, "at": s.at})


func _free(s: Half) -> void:
	s.b.spin = Vector3.ZERO
	s.move = ""
	s.phase = "rest"
	if s == boar:
		_pause = t.boar_pause * rng.randf_range(0.6, 1.3) / (t.boar_angry_speed if angry() else 1.0)


func _try_hit(s: Half, k: float) -> void:
	var foe := s.foe
	var got := {}
	if s.move in ["fling", "bellow", "slam", "splash"]:
		# Clods of dirt, a roar, or the ground under his feet: a fan in front of it, a good few steps long.
		var d := _flat(foe.at - s.at)
		if d.length() < t.n(s.who, s.move, "reach" if s.move != "slam" else "wide") and s.fwd().dot(d.normalized()) > {"splash": 0.86, "fling": 0.86, "bellow": 0.84, "slam": 0.10}[s.move] and foe.air < 0.9:
			got = {"part": s.aim, "at": foe.b.part_at("claws" if foe.who == "pet" else "")}
	else:
		got = s.b.touches(foe.b, s.move, s.aim)
	if got.is_empty() or (s == pet and got.part != s.aim and s.aim != "" and k < 0.96 and s.move != "charge"):
		return                                                # still on its way to where it was aimed
	if foe.safe > 0.0:
		return                                                # it went right past
	s.landed = true
	_land(s, got)


func _damage(s: Half) -> float:
	return t.n(s.who, s.move, "dmg")


func _land(s: Half, got: Dictionary) -> void:
	var foe := s.foe
	var dmg := _damage(s)
	var part_dmg: float = t.n(s.who, s.move, "part")
	if god and foe == pet:
		dmg = 0.0
		part_dmg = 0.0
	var was: float = foe.f.parts.get(got.part, 0.0)
	var broke := foe.f.take(dmg, got.part, part_dmg)
	foe.b.hit_flash()
	var from := _flat(foe.at - s.at).normalized()
	if s.move in ["hook", "gore"]:                                         # it swings across, from the side it wound up on
		from = (from + s.fwd().cross(Vector3.UP) * s.b.side * 0.8).normalized()
	elif s.move in ["bite", "strike"]:                           # teeth come from the side they reached past
		from = (from + _flat(foe.b.part_at("") - got.at).normalized() * 0.7).normalized()
	foe.b.jolt(from, {"bite": 0.38, "strike": 0.85, "pounce": 1.0, "dive": 1.15, "shove": 0.9, "hook": 1.2, "charge": 1.3, "fling": 0.6, "gore": 1.2, "slam": 1.3, "bellow": 0.8}.get(s.move, 0.5), got.part, s.move == "dive")
	if s.move == "bite":
		s.b.held = t.bite_hold
	elif s.move == "pounce":
		s.b.claw = 0.30
	if foe == boar and boar.idle():
		_pause -= t.boar_temper                              # keep biting and it answers sooner
	var way := _flat(foe.at - s.at).normalized()
	foe.push = way * t.shove_back * ({"charge": 2.6, "hook": 1.8, "shove": 1.5, "dive": 1.6, "pounce": 1.5, "strike": 1.1, "bellow": 3.4}.get(s.move, 0.4)) * (1.0 if foe == pet else 0.45)
	freeze = t.freeze_hit * (1.0 + dmg / 12.0)
	say("hit", {"who": s.who, "move": s.move, "part": got.part, "at": got.at, "dmg": dmg, "power": clampf(dmg / 14.0, 0.2, 1.0),
		"worked": was > 0.0})
	if broke != "":
		if foe == boar:
			foe.f.lose(t.break_dmg)
		freeze = t.freeze_break
		foe.b.show_break(broke)
		say("broke", {"who": foe.who, "part": broke, "at": got.at, "words": Rules.said(foe.f, broke)})
	if foe.f.hp <= 0.0:
		over = "won" if foe == boar else "lost"
		_start(foe, "down", "live", 99.0)
		_start(s, "win", "live", 99.0)
		foe.air = 0.0
		s.air = 0.0
		freeze = t.freeze_break * 1.5
		say("over", {"won": over == "won"})
	elif broke != "":
		foe.air = 0.0
		_start(foe, "stun", "live", t.break_stun * (1.0 if foe == boar else 0.35))
	elif foe == pet:
		if pet.move != "dive" or pet.phase == "rest":
			foe.air = 0.0
			if s.move in ["charge", "hook", "gore", "slam"]:
				_knock(foe, "bowled" if s.move in ["charge", "slam"] else "tossed", way)
			else:
				_start(foe, "hurt", "live", t.hurt_time)
	elif s.move in ["dive"] and foe.phase == "tell":                  # a dive on its head stops what it was about to do
		_start(foe, "hurt", "live", t.hurt_time * 2.0)
		say("stopped", {"at": got.at})


## Off its feet. Until it's up again nothing can touch it, so one blow never turns into two.
func _knock(s: Half, how: String, way: Vector3) -> void:
	var secs: float = t.toss_time if how == "tossed" else t.bowl_time
	_start(s, how, "live", secs)
	s.from = s.at
	s.to = s.at + way * t.knock_far
	s.push = Vector3.ZERO
	s.safe = secs
	var side: float = way.dot(s.fwd().cross(Vector3.UP))
	s.tip = -1.0 if side > 0.0 else 1.0


# ---------------------------------------------------------------- the boar thinks

func _think(dt: float) -> void:
	if not boar.idle():
		return
	var gap := _flat(pet.at - boar.at)
	var d := gap.length()
	var speed: float = t.boar_speed * (t.boar_angry_speed if angry() else 1.0) * (0.55 if boar.f.broken("legs") else 1.0)
	var turn := _turn(boar, _bearing(boar), t.boar_turn * (t.boar_angry_speed if angry() else 1.0), dt)
	var ahead := boar.fwd().dot(gap.normalized()) if d > 0.01 else 1.0
	_pause -= dt
	var walk := 0.0
	if d > 2.15:
		walk = speed * clampf(ahead, 0.2, 1.0)
	boar.vel = boar.fwd() * walk
	boar.at += boar.vel * dt
	boar.b.set_meta("turn", turn)
	if _pause <= 0.0:
		var m := Rules.boar_choice(boar.f, d, ahead, rng.randf())
		if m != "":
			begin(boar, m)


# ---------------------------------------------------------------- one step

func step(dt: float) -> void:
	if freeze > 0.0:
		freeze -= dt
		return
	time += dt if over == "" else 0.0
	var bdt := dt
	if slow > 0.0:
		slow -= dt
		bdt = dt * 0.35
	pet.f.tick(dt)
	boar.f.tick(bdt)
	dodge_ready = maxf(0.0, dodge_ready - dt)
	pet.safe = maxf(0.0, pet.safe - dt)
	if over == "":
		_player(dt)
		_walk(dt)
		_think(bdt)
	_act(pet, dt)
	_act(boar, bdt)
	for s: Half in [pet, boar]:
		s.at += s.push * dt * 5.0
		s.push = s.push.move_toward(Vector3.ZERO, dt * (3.0 + s.push.length() * 6.0))
	_footing()
	# A charge comes in low: its head goes under yours before the bodies stop each other, and backs out again after.
	_under = t.charge_under if boar.move == "charge" and boar.phase == "live" else move_toward(_under, 0.0, dt * t.charge_under_back)
	if _fence(boar) and boar.move == "charge" and boar.phase == "live":
		boar.left = 0.0
	var room := 0.85                                          # the boar is the heavy one: you give way...
	for i in 4:
		_apart(room)
		var pet_out := _fence(pet)
		var boar_out := _fence(boar)
		if not pet_out and not boar_out:
			break
		room = 1.0 if boar_out and not pet_out else 0.0       # ...unless the edge is behind you, then it does
	_show(pet, dt)
	_show(boar, bdt)
	_blow(pet)
	_blow(boar)


func _walk(dt: float) -> void:
	if not pet.idle():
		return
	var v := Vector3(stick.x, 0, stick.y).limit_length(1.0)
	var speed: float = t.pet_speed * (0.72 if pet.f.broken("legs") else 1.0)
	pet.vel = pet.vel.lerp(v * speed, 1.0 - exp(-14.0 * dt))
	pet.at += pet.vel * dt
	var turn := 0.0
	if v.length() > 0.15:
		turn = _turn(pet, atan2(-v.x, -v.z), t.pet_turn, dt)
	else:
		turn = _turn(pet, _bearing(pet), t.pet_turn * 0.6, dt)       # standing still, it keeps its eyes on the boar
	pet.b.set_meta("turn", turn)


## How far from the middle anyone can go.
func _edge() -> float:
	return t.ground


## What the ground does to a body that just moved: nothing here, water in the Forest (forest_sim.gd).
func _footing() -> void:
	pass


## Nobody leaves the ring. True if it had to be held back.
func _fence(s: Half) -> bool:
	var r := _flat(s.at)
	if r.length() <= _edge() + 0.0001:
		return false
	s.at = r.normalized() * _edge()
	return true


## How far into each other two of their circles are, in metres. A charging boar's lowered head may be under yours: head to head only.
func _into(bi: int, pi: int) -> Vector3:
	var x: Array = ROOM[boar.who][bi]
	var y: Array = ROOM["pet"][pi]
	var d := _flat(pet.at + pet.fwd() * y[0] - boar.at - boar.fwd() * x[0] * boar.b.size)
	var over_by: float = x[1] * boar.b.size + y[1] - (_under if bi == 0 and pi == 0 else 0.0) - d.length()
	return (d.normalized() if d.length() > 0.01 else boar.fwd()) * maxf(0.0, over_by)


var _easing := false             # still sliding off the boar it landed on


## Two bodies can't share a spot, unless one is in the air. `room` = how much of the way the pet moves.
## A pet that came down on top of the boar slides off it, EASE a step, and the hop back it's in the middle of goes along.
func _apart(room: float) -> void:
	var off: bool = pet.phase == "rest" and pet.move in ["pounce", "dive"]
	if pet.air > 0.12 and not off or over != "" or pet.phase == "live" and pet.move in ["pounce", "dive"]:
		return
	var was := pet.at
	for i in 3:
		for bi in ROOM[boar.who].size():
			for pi in ROOM["pet"].size():
				var out := _into(bi, pi)
				pet.at += out * room
				boar.at -= out * (1.0 - room)
	_easing = (off or _easing) and pet.at.distance_to(was) > EASE and boar.phase != "live"
	if not off and not _easing:
		return
	var by := (pet.at - was).limit_length(EASE)
	pet.at = was + by
	if off:
		pet.from += by
		pet.to += by


func _pose_now(s: Half) -> void:
	s.b.position = s.at
	s.b.rotation.y = s.face
	s.b.force_update_transform()


func _show(s: Half, dt: float) -> void:
	s.b.size = 1.0 if s == pet else t.get(s.who + "_size")
	s.b.move = s.move
	s.b.phase = s.phase
	s.b.air = s.air
	_pose_now(s)
	var look := s.foe.at + Vector3(0, 0.55, 0)
	s.b.reach_for = s.mark if s.move in ["bite", "strike"] else null
	s.b.look = look if s.idle() or s.phase == "tell" else null
	var speed := s.vel.length() if s.idle() or s.move in ["charge"] and s.phase == "live" else 0.0
	s.b.drive(dt, speed, s.b.get_meta("turn", 0.0) if s.idle() else 0.0)
	if s.idle() and s == pet and stick.length() < 0.05:
		s.vel = s.vel.lerp(Vector3.ZERO, 0.3)
