extends "res://scripts/brawl_sim.gd"
## The Forest: the same fight, but the boar lives here. It grazes, sleeps at night, notices you or doesn't, and loses you if you get
## away. Grass hides a creeping pet, the stream slows a heavy animal more than a light one, and a charge can end in a tree.
## Drawing nothing: forest.gd reads this, and the tests and the bot play it.
##
## Old Moss lives here too, in the far corner. He walks round a rotted treehouse, pushes its rope ladder back up and sits down under it, over and
## over (scope doc, section 5). Nothing says you could watch. Seen, he roars, and then it's a fight: same rules as the boar's, his own moves. Beaten, he
## gives you the Forest (`mine`) and goes back to his rounds, without his antlers and a little slower.
##
## `boar` is whoever you're up against, `hog` is the boar and `moss` is Old Moss. Out of a fight that's the boar, unless you're right by Old Moss.
## moss_mood: "round" walking, "push" the ladder, "sit", "guard" (he's seen you, and roars), "fight", "down" (beaten, for a moment).
## boar_mood: "graze" wandering and eating, "doze", "look" (it heard something), "fight", "gone" (beaten; another comes at dawn).

const Map = preload("res://scripts/forest_map.gd")
const Story = preload("res://scripts/forest_story.gd")
const Scars = preload("res://scripts/scars.gd")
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
var _tick := 0.0                 # how long this step is
var story := Story.new()         # what the narrator has to say about it all
var bat: Half
var bat_mood := "fly"            # fly, fight, or gone for the rest of the night
var bat_won := false
var first_power := false         # for this victory card only
var otter: Half
var otter_mood := "swim"         # swim, fight, or gone until dawn
var otter_won := false
var _ashore := 0.0
var _river_move := ""
var hog: Half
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
var scars := []                  # one for every fight lost, where the last blow landed. They stay
var new_scar := {}               # only this loss, never restored or replayed
var _took_it := {}               # that blow: who, which part, which side
var mine := false                # Old Moss yielded permanently, even if somebody else takes the Forest
var lost_to := ""                # only one holder, until you defeat that same animal
var reclaimed := false           # result card only
var _last_move := ""
var _shy := 0.0                  # seconds the boar is still busy getting out of your way
const BESIDE_IT := 1.85           # radians: he's side on to the tall grass, a little behind the ladder, so nothing of him covers it
const TAKES_SECS := 0.50          # to get his paws on it
const ARMS := 0.50                # and how far from it he stands, for his size: near enough for both paws
const PUSH_AT := 0.62             # radians: he stops this far short of the ladder and pushes from beside it, so whoever is in the grass sees it go up
const MOSS_BODY := [[0.80, 0.42], [0.10, 0.50], [-0.55, 0.46]]      # how much room he takes, like ROOM


func _notification(what: int) -> void:
	# Both halves hold each other. Drop the back edge when this Forest is destroyed.
	if what == NOTIFICATION_PREDELETE and pet != null:
		pet.foe = null


func _ready() -> void:
	bat = Half.new()
	bat.who = "bat"
	bat.b = Beast.make("bat", "res://assets/pets/bat")
	bat.b.mark = 1.2
	add_child(bat.b)
	otter = Half.new()
	otter.who = "otter"
	otter.b = Beast.make("otter", "res://assets/pets/otter")
	otter.b.mark = 1.2
	add_child(otter.b)
	moss = Half.new()
	moss.who = "moss"
	moss.b = Beast.make("moss", "res://assets/pets/old_moss")
	add_child(moss.b)
	super()


func reset() -> void:
	if hog == null:
		hog = boar
	_against(hog)
	super()
	story = Story.new()
	moss_met = false
	moss_watched = false
	mine = false
	lost_to = ""
	reclaimed = false
	_counted = false
	scars = []
	new_scar = {}
	_took_it = {}
	pet.b.wear_scars(scars)
	first_power = false
	bat_won = false
	bat.foe = pet
	_new_bat()
	otter_won = false
	otter.foe = pet
	_new_otter()
	moss.foe = pet
	_new_moss()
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
	for s: Half in [pet, hog]:
		_show(s, 0.0)


## Who your blows go for from here on.
func _against(it: Half) -> void:
	boar = it
	pet.foe = it


## A blow that's on its way is meant for the one it was aimed at, down to the tusk or the throat. Somebody else who wants a fight waits the moment it takes.
func _can_face(it: Half) -> bool:
	return pet.foe == it or pet.idle() or pet.phase == "rest" or pet.move == "dodge" or pet.move in REELS


## A whole boar in its own ground, thinking about breakfast.
func _new_boar() -> void:
	hog.f = Rules.boar(t)
	hog.at = Map.DEN + Vector3(1.0, 0, 1.0)
	hog.face = PI
	hog.move = ""
	hog.phase = "rest"
	hog.safe = 0.0
	hog.push = Vector3.ZERO
	hog.vel = Vector3.ZERO
	hog.b.still()
	hog.b.limp = {}
	hog.b.shown_broken = {}
	hog.b.raw = Vector3.ZERO
	hog.b.set_detail(hog.b.detail)
	over = ""
	_calm()


func fighting() -> bool:
	return boar_mood == "fight" or moss_mood == "fight" or otter_mood == "fight" or bat_mood == "fight"


func night() -> bool:
	return hour >= DUSK or hour < DAWN


func _edge() -> float:
	return t.forest_edge


# ---------------------------------------------------------------- the day

func step(dt: float) -> void:
	if over == "":
		first_power = false
		_counted = false
		reclaimed = false
	if not fighting() and over == "" and pet.idle():
		_against(moss if not mine and moss.at.distance_to(pet.at) < minf(9.0, hog.at.distance_to(pet.at)) else hog)
	_was = {pet: pet.at, hog: hog.at, moss: moss.at}
	_tick = dt
	_crashed = false
	if freeze <= 0.0 and over == "":
		_pass_time(dt)
	hidden = Map.in_grass(pet.at) and pet.idle() and stick.length() < t.creep_at
	pet.b.mood = "creep" if pet.idle() and not fighting() and (hidden or stick.length() > 0.05 and stick.length() < t.creep_at) else ""
	super(dt)
	if boar != hog and freeze <= 0.0:                      # the boar goes about its day while you're busy with somebody else
		if moss_mood != "fight" and boar not in [otter, bat]:
			_think(dt)
		_show(hog, dt)
	_moss(dt)
	if freeze <= 0.0:
		var line: String = story.step(self, dt)
		if line != "":
			say("narrator", {"line": line})
	if _crashed and over == "":
		hog.air = 0.0
		_start(hog, "stun", "live", t.crash_stun)
		say("crash", {"at": hog.at + hog.fwd() * 0.9 * t.boar_size})
	if over != "" and not _counted:
		_counted = true
		fights += 1
		wins += int(over == "won")
		if over == "lost":                                 # you see it in the morning, once it has healed (sleep())
			if holds_forest() and boar in [hog, otter, bat]:
				lost_to = boar.who
			var before := scars.size()
			scars = Scars.add(scars, _took_it.get("by", boar.who), _took_it.get("part", ""), _took_it.get("side", 1))
			new_scar = scars.back() if scars.size() > before else {}
	if over == "won" and boar == moss and moss_mood == "fight":
		_moss_yields()
	elif over == "won" and boar == bat and bat_mood == "fight":
		first_power = not bat_won
		bat_mood = "gone"
		bat_won = true
		bat.safe = INF
		if lost_to == "bat":
			lost_to = ""
			reclaimed = true
	elif over == "won" and boar == otter and otter_mood == "fight":
		otter_mood = "gone"
		first_power = not otter_won
		otter_won = true
		otter.safe = INF
		if lost_to == "otter":
			lost_to = ""
			reclaimed = true
	elif over == "won" and boar == hog and boar_mood != "gone":
		boar_mood = "gone"
		beaten += 1
		if lost_to == "boar":
			lost_to = ""
			reclaimed = true
		hog.safe = INF                                    # it's down: nothing more to hit


func _pass_time(dt: float) -> void:
	var before := hour
	hour += dt * 24.0 / (t.day_minutes * 60.0)
	if before < DAWN and hour >= DAWN:
		_dawn()
	if hour >= 24.0:
		hour -= 24.0
		day += 1


func _dawn() -> void:
	if bat_mood == "fight":
		# A buffered or airborne attack must never transfer to the sleeping boar.
		_want = ""
		pet.move = ""
		pet.phase = "rest"
		pet.air = 0.0
		pet.b.still()
		_against(hog)
		say("night_left")
	if bat_mood != "fly":
		_new_bat()
	if otter_mood == "gone":
		_new_otter()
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
	new_scar = {}
	_took_it = {}
	pet.b.scars = scars
	pet.b.set_detail(pet.b.detail)
	_want = ""
	freeze = 0.0
	slow = 0.0
	_against(hog)
	_new_boar()
	_new_bat()
	_new_otter()
	if moss_mood in ["fight", "guard"]:
		_new_moss()
		_moss_calm(0.35)
	for s: Half in [pet, hog]:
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
		if boar in [otter, bat]:
			boar.b.hide()
			_against(hog)
		if moss_mood == "down":
			_moss_left = 2.5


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
	_against(hog)
	notice = 1.0
	_lost = 0.0
	time = 0.0
	_pause = 0.7
	say("ambush" if surprised else "noticed", {"at": hog.at})


## How sure it gets per second that something is there. 0 = it has no idea.
func _senses() -> float:
	var gap := _flat(pet.at - hog.at)
	var d := gap.length()
	if boar_mood == "doze":
		return 1.0 / t.notice_secs if d < t.see_asleep or (d < t.hear_near and stick.length() >= t.creep_at) else 0.0
	if hidden:
		return 1.0 / t.notice_secs if d < 1.1 else 0.0
	if d < t.hear_near and stick.length() >= t.creep_at:
		return 1.4 / t.notice_secs
	var far: float = t.see_far * (0.6 if night() else 1.0)
	if d < far and hog.fwd().dot(gap / maxf(d, 0.01)) > 0.25:
		return lerpf(1.0, 0.5, d / far) / t.notice_secs
	return 0.0


func _think(dt: float) -> void:
	if boar == bat:
		_bat_think(dt)
		return
	if boar == otter:
		_river_think(dt)
		return
	if moss_mood == "fight":
		_moss_think(dt)
		return
	if boar_mood == "gone":
		return
	if boar_mood == "fight":
		super(dt)
		var far: bool = _flat(pet.at - hog.at).length() > t.lose_far or (hidden and _flat(pet.at - hog.at).length() > 3.5)
		_lost = _lost + dt if far else maxf(0.0, _lost - dt * 2.0)
		if _lost > t.lose_secs and hog.idle():
			_calm()
			say("lost_you", {"at": hog.at})
		hog.b.mood = ""
		return
	if not hog.idle():
		return
	_shy = maxf(0.0, _shy - dt)
	var sure := _senses() if _shy <= 0.0 else 0.0
	notice = clampf(notice + (sure if sure > 0.0 else -0.35) * dt, 0.0, 1.0)
	if notice >= 1.0 and holds_forest():                  # the Forest is yours. It gets out of your way, unless you start something
		var away := _flat(hog.at - pet.at).normalized()
		notice = 0.0
		boar_mood = "graze"                     # at night too: up, and off somewhere else
		_eat = 0.0
		_goal = Map.push_out((hog.at + away * 6.0).limit_length(_edge() - 2.0), 1.0)
		_shy = 4.0
		say("gives_way", {"at": hog.at})
		return
	if notice >= 1.0 and _can_face(hog):
		wake(false)
		return
	if notice > 0.30 and sure > 0.0:
		if boar_mood != "look":
			boar_mood = "look"
			say("heard", {"at": hog.at})
	elif boar_mood == "look" and notice < 0.12:
		boar_mood = "doze" if night() else "graze"
	elif _shy <= 0.0 and (boar_mood == "graze" and night() or boar_mood == "doze" and not night()):
		_calm()
	hog.vel = Vector3.ZERO
	var turn := 0.0
	match boar_mood:
		"look":
			hog.b.mood = "alert"
			turn = _turn(hog, _bearing(hog), t.boar_turn * 0.6, dt)
		"doze":
			var taken := holds_forest() and _flat(Map.DEN - pet.at).length() < 9.0        # you're by its bed: it sleeps where it is
			if _flat(Map.DEN - hog.at).length() > 1.2 and not taken:      # to bed first
				turn = _stroll(Map.DEN, dt)
			else:
				hog.b.mood = "doze"
		_:
			_eat -= dt
			if _eat > 0.0:
				hog.b.mood = "graze"
			elif _flat(_goal - hog.at).length() < 0.8:
				_eat = rng.randf_range(3.0, 7.0)
				_goal = _somewhere()
			else:
				turn = _stroll(_goal, dt)
	hog.b.set_meta("turn", turn)


func _stroll(to: Vector3, dt: float) -> float:
	hog.b.mood = ""
	var d := _flat(to - hog.at)
	var turn := _turn(hog, atan2(-d.x, -d.z), t.boar_turn * 0.7, dt)
	hog.vel = hog.fwd() * t.boar_stroll * (2.4 if _shy > 0.0 else 1.0) * clampf(hog.fwd().dot(d.normalized()), 0.15, 1.0)
	hog.at += hog.vel * dt
	return turn


# ---------------------------------------------------------------- the night flier

func _new_bat() -> void:
	bat_mood = "fly"
	bat.f = Rules.bat(t)
	bat.move = ""
	bat.phase = "rest"
	bat.vel = Vector3.ZERO
	bat.push = Vector3.ZERO
	bat.air = 0.0
	bat.safe = 0.0
	bat.b.size = t.bat_size
	var wounded := bat.b.raw != Vector3.ZERO or bat.b.flash > 0.0
	bat.b.still()
	bat.b.move = ""
	bat.b.air = 0.0
	bat.b.skeleton.position = Vector3.ZERO
	bat.b.raw = Vector3.ZERO
	bat.b.shown_broken = {}
	bat.b.limp = {}
	if wounded:
		bat.b.set_detail(bat.b.detail)
	bat.b.hide()                            # life places it on its circuit before it can be challenged


func _bat_think(dt: float) -> void:
	if not bat.idle():
		return
	var gap := _flat(pet.at - bat.at)
	var d := gap.length()
	if d > 8.0 and _can_face(hog):
		_against(hog)
		_new_bat()
		say("night_left")
		return
	_pause -= dt
	bat.vel = Vector3.ZERO
	if _pause > 0.0:
		return
	var turn := _turn(bat, _bearing(bat), t.bat_turn, dt)
	bat.b.set_meta("turn", turn)
	if d > 0.01 and bat.fwd().dot(gap.normalized()) < 0.94:
		return
	var grounded := bat.f.broken("wings")
	if d > (1.2 if grounded else t.bat_swoop_reach):
		bat.vel = bat.fwd() * 2.5
		bat.at += bat.vel * dt
	else:
		begin(bat, "shove" if grounded else "swoop")


## Commit to a line before the warning. No homing on the way down.
func _swoop(dt: float) -> void:
	bat.left -= dt
	var k := clampf(1.0 - bat.left / bat.full, 0.0, 1.0)
	if bat.phase == "tell":
		bat.air = lerpf(bat.high, 0.55, smoothstep(0.0, 0.42, k))
		if bat.left <= 0.0:
			bat.from = bat.at
			bat.high = bat.air
			_start(bat, "swoop", "live", t.bat_swoop_live)
			say("live", {"who": "bat", "move": "swoop", "at": bat.at})
	else:
		bat.at = bat.from.lerp(bat.to, smoothstep(0.0, 1.0, k))
		bat.air = bat.high * (1.0 - smoothstep(0.0, 0.9, k))


# ---------------------------------------------------------------- the stream

func _new_otter() -> void:
	otter_mood = "swim"
	otter.f = Rules.otter(t)
	otter.move = ""
	otter.phase = "rest"
	otter.vel = Vector3.ZERO
	otter.push = Vector3.ZERO
	otter.air = 0.0
	otter.safe = 0.0
	otter.at = Vector3(-6.0, 0, Map.stream(-6.0))
	otter.face = 0.0
	otter.b.size = t.otter_size
	var wounded := otter.b.raw != Vector3.ZERO or otter.b.flash > 0.0
	otter.b.still()
	otter.b.move = ""
	otter.b.raw = Vector3.ZERO
	otter.b.shown_broken = {}
	otter.b.limp = {}
	if wounded:
		otter.b.set_detail(otter.b.detail)
	otter.b.show()
	_pose_now(otter)


## Preview the same target on the buttons that a ready attack will challenge.
func target_name() -> String:
	if bat_mood == "fly" and night() and bat.b.visible and not fighting() and moss_mood != "guard" and not Map.wet(pet.at):
		if pet.at.distance_to(_flat(bat.b.position)) <= 3.5:
			return "bat"
	if otter_mood == "swim" and not fighting() and moss_mood != "guard" and Map.wet(pet.at):
		if pet.at.distance_to(_flat(otter.b.position)) <= 3.5:
			return "otter"
	return super()


## Start only when a real move begins. A buffered or unavailable action cannot take over another fight.
func begin(s: Half, move: String) -> void:
	if s == bat and move == "swoop":
		s.high = s.air
		s.face = _bearing(s)
		s.to = s.at + s.fwd() * clampf(s.at.distance_to(pet.at) - 0.72, 0.0, t.bat_swoop_reach)
	elif s == pet and bat_mood == "fly" and target_name() == "bat":
		_against(bat)
		bat_mood = "fight"
		bat.at = _flat(bat.b.position)
		bat.air = bat.b.position.y
		bat.face = _bearing(bat)
		_show(bat, 0.0)
		_pause = 0.0
		time = 0.0
		say("night_fight", {"at": bat.at})
	elif s == pet and otter_mood == "swim" and target_name() == "otter":
		_against(otter)
		otter_mood = "fight"
		otter.at = _flat(otter.b.position)
		otter.face = _bearing(otter)
		otter.b.show()
		_show(otter, 0.0)
		_ashore = 0.0
		_river_move = ""
		_pause = 0.65
		time = 0.0
		say("river_fight", {"at": otter.at})
	super(s, move)


func _aim_for(s: Half, move: String) -> String:
	if s == bat:
		return "claws" if move == "swoop" else ""
	if s.foe == bat:
		return "wings" if move == "dive" and not bat.f.broken("wings") else ""
	if s == otter:
		return {"charge": "legs", "strike": "neck", "splash": "claws"}.get(move, "")
	if s.foe == otter and move != "bite":
		var part: String = Rules.GOES_FOR.otter.get(move, "")
		return "" if otter.f.broken(part) else part
	return super(s, move)


func _river_think(dt: float) -> void:
	var gap := _flat(pet.at - otter.at)
	var d := gap.length()
	var bank := absf(pet.at.z - Map.stream(pet.at.x)) - Map.WET
	_ashore = _ashore + dt if bank > 1.5 or d > 7.0 else 0.0
	if not otter.idle():
		return
	if _ashore > 2.0 and _can_face(hog):
		var here := otter.at
		_against(hog)
		_new_otter()
		otter.at = here
		_pose_now(otter)
		say("river_left")
		return
	# Hold the first waterline while the opening move lands. Otherwise it swims
	# under the leaping pet and rotates its shoulder out from beneath the paws.
	_pause -= dt
	if _river_move == "" and _pause > 0.0:
		return
	var turn := _turn(otter, _bearing(otter), t.otter_turn, dt)
	otter.b.set_meta("turn", turn)
	var ahead := otter.fwd().dot(gap.normalized()) if d > 0.01 else 1.0
	otter.vel = Vector3.ZERO
	if _ashore > 0.0:
		return
	var along := Map.wet(otter.at + otter.fwd() * 2.5)
	if _pause <= 0.0:
		var m := Rules.otter_choice(otter.f, d, ahead, along, _river_move)
		if m != "":
			_river_move = m
			begin(otter, m)
			return
	# Close the distance along the water, even if the target is across a bend.
	if d > 1.35:
		var x := move_toward(otter.at.x, pet.at.x, 1.0)
		var mid := Map.stream(x)
		var toward := Vector3(x, 0, clampf(pet.at.z, mid - 1.25, mid + 1.25))
		var next := otter.at.move_toward(toward, dt * (1.6 if otter.f.broken("legs") else 2.7))
		otter.vel = (next - otter.at) / maxf(dt, 0.0001)
		otter.at = next


# ---------------------------------------------------------------- Old Moss

func say(kind: String, d: Dictionary = {}) -> void:
	super(kind, d)
	story.hear(kind, self)


## A spot on his round: 0 is in front of the ladder, and he goes round with the sun.
func moss_spot(a: float, r: float) -> Vector3:
	return Map.TREE + (Map.LADDER_WAY as Vector3).rotated(Vector3.UP, a) * r


## You in the tall grass, close enough to see him, and he has no idea. Not while the boar is on you.
func watching() -> bool:
	return hidden and not mine and moss_mood in ["round", "push", "sit"] and over == "" and not fighting() and _flat(pet.at - Map.TREE).length() < t.moss_watch


## Nearly back at the ladder: time for the narrator to start a sentence, not to end it.
func moss_soon() -> bool:
	var secs: float = (TAU - PUSH_AT - _moss_at) * t.moss_round / t.moss_walk
	return moss_mood == "round" and secs > 1.2 and secs < 3.0


## Whole again, and whoever you were, forgotten.
func _new_moss() -> void:
	moss.f = Rules.moss(t)
	moss.push = Vector3.ZERO
	moss.safe = 0.0
	moss.air = 0.0
	moss.b.limp = {}
	moss.b.shown_broken = {}
	moss.b.raw = Vector3.ZERO
	moss.b.set_detail(moss.b.detail)
	if mine:                                 # except those. They don't grow back
		moss.b.show_break("antlers")


## Beaten. He lies down, and what's left of his antlers comes off.
func _moss_yields() -> void:
	mine = true
	moss_mood = "down"
	_moss_left = INF
	moss.safe = INF
	moss.b.limp = {}
	if not moss.f.broken("antlers"):
		moss.b.show_break("antlers")
	say("mine", {"at": moss.at, "watched": moss_watched})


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


## He walks back to his round from wherever he is, and goes on from there.
func _moss_back() -> void:
	moss.move = ""
	moss.phase = "rest"
	moss_mood = "back"
	moss_notice = 0.0
	_moss_at = clampf(fposmod((Map.LADDER_WAY as Vector3).signed_angle_to(_flat(moss.at - Map.TREE), Vector3.UP), TAU), 0.05, TAU - PUSH_AT - 0.05)


## How sure he gets per second. He looks where he's going, so there's room behind him for something small and quiet.
func _moss_senses() -> float:
	var gap := _flat(pet.at - moss.at)
	var d := gap.length()
	if mine:                                  # he knows who you are now
		return 0.0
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
	_ladder_falls(dt)
	if moss_mood == "fight":                 # the fight itself moves him (brawl_sim.gd). Gone from his tree long enough, and he leaves it at that
		_moss_left = _moss_left - dt if _flat(pet.at - Map.TREE).length() > t.moss_far else t.moss_lose_secs
		if _moss_left <= 0.0 and moss.idle() and over == "" and _can_face(hog):
			_against(hog)
			_new_moss()
			_moss_back()
			say("ruler_calm")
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
	match moss_mood:
		"round":
			_moss_at += t.moss_walk * (0.7 if mine else 1.0) / t.moss_round * dt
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
			turn = _turn(moss, _moss_to(pet.at), 2.2, dt)
			if moss.move == "" and boar_mood == "fight":        # one at a time. He lets the boar have you
				_moss_back()
				say("ruler_calm")
			elif moss.move == "" and _can_face(moss):
				_moss_fight(false)
				return
		"down":                                  # catching his breath. Then up, and back to it
			_moss_left -= dt
			if _moss_left <= 0.0:
				_moss_back()
		"back":
			var to := moss_spot(_moss_at, t.moss_round)
			turn = _turn(moss, _moss_to(to), 1.6, dt)
			moss.at = moss.at.move_toward(to, dt * t.moss_walk * 0.7)
			if moss.at.distance_to(to) < 0.05:
				moss_mood = "round"
	moss.vel = (moss.at - was) / maxf(dt, 0.0001)
	if moss.move != "" and moss_mood != "down":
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


## The roar is over, or you hit him before he knew you were there. Now it's a fight.
func _moss_fight(surprised: bool) -> void:
	moss_mood = "fight"
	moss_met = true
	moss_notice = 0.0
	_moss_left = t.moss_lose_secs
	notice = 0.0
	_against(moss)
	moss.b.hold = {}
	moss.move = ""
	moss.phase = "rest"
	moss.safe = 0.0
	time = 0.0
	_pause = 1.4                             # the picture is his a moment longer (forest.gd SHOW)
	_last_move = ""
	say("moss_fight", {"at": moss.at, "surprised": surprised})


## He comes at you, but never far from his tree.
func _moss_think(dt: float) -> void:
	if not moss.idle():
		return
	var gap := _flat(pet.at - moss.at)
	var d := gap.length()
	var quick: float = t.boar_angry_speed if angry() else 1.0
	var turn := _turn(moss, _bearing(moss), t.moss_turn * quick, dt)
	var ahead := moss.fwd().dot(gap.normalized()) if d > 0.01 else 1.0
	_pause -= dt
	moss.vel = Vector3.ZERO
	if d > 2.7:
		var to: Vector3 = moss.at + moss.fwd() * t.moss_speed * quick * (0.6 if moss.f.broken("legs") else 1.0) * clampf(ahead, 0.15, 1.0) * dt
		if _flat(to - Map.TREE).length() < t.moss_leash or _flat(to - Map.TREE).length() < _flat(moss.at - Map.TREE).length():
			moss.vel = (to - moss.at) / maxf(dt, 0.0001)
			moss.at = to
	moss.b.set_meta("turn", turn)
	if _pause <= 0.0:
		var m := Rules.moss_choice(moss.f, d, ahead, rng.randf(), _last_move)
		if m != "":
			_last_move = m
			begin(moss, m)


func _free(s: Half) -> void:
	super(s)
	if s == bat:
		_pause = 0.32
	if s == otter:
		_pause = 0.48
	if s == moss:
		_pause = t.moss_pause * rng.randf_range(0.7, 1.3) / (t.boar_angry_speed if angry() else 1.0)


## Out of a fight he's moved by _moss(), not by the fight.
func _act(s: Half, dt: float) -> void:
	if s == bat and s.move == "swoop" and s.phase != "rest":
		_swoop(dt)
		return
	if s != moss or moss_mood in ["fight", "down"]:
		super(s, dt)


func _blow(s: Half) -> void:
	if s != moss or moss_mood == "fight":
		super(s)


func _show(s: Half, dt: float) -> void:
	if s != moss or moss_mood in ["fight", "down"]:
		if s == moss:
			moss.b.mood = ""
		super(s, dt)


func _show_moss(dt: float, turn: float) -> void:
	if moss_mood == "down" and boar == moss:              # still the one you were up against: drawn with the fight
		return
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
	moss.b.look = pet.at + Vector3(0, 0.5, 0) if moss_mood == "guard" or mine and _flat(pet.at - moss.at).length() < 6.0 else null
	moss.b.drive(dt, moss.vel.length() if moss_mood in ["round", "push", "back", "sit"] else 0.0, turn)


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
	for s: Half in [pet, hog]:
		if s.air < 0.1 and Map.wet(s.at) and _was.has(s):
			s.at = (_was[s] as Vector3).lerp(s.at, t.wet_heavy if s == hog else t.wet_light)


## The nearest he may be to there, whatever moved him, a blow of his or one of yours: inside the Forest, out of every trunk and on his leash. With a trunk on
## the end of it he stays where he was. Further out than it reaches already, because the slider moved? He's on his way in. Only in a Forest so small that
## no spot has all three does the leash give, and no more than it has to. Whatever this returns has been through _he_may().
func _where_he_may(to: Vector3) -> Vector3:
	var was: Vector3 = _was.get(moss, to)
	_measure()
	var most := maxf(maxf(t.moss_leash, _flat(was - Map.TREE).length() - t.moss_speed * _tick), _least)
	var p := to
	for i in 3:
		p = Map.TREE + _flat(p - Map.TREE).limit_length(most)
		p = Map.push_out(p.limit_length(_edge()), 0.42 * moss.b.size)
		if _he_may(p, most):
			return p
	if _he_may(was, most):
		return was
	var from := was.limit_length(_edge())                    # the Forest shrank round him, or he grew: the nearest spot that will do, now
	for r in range(0, 61):
		for a in (16 if r > 0 else 1):
			var q := from + Vector3(r * 0.15, 0, 0).rotated(Vector3.UP, TAU * a / 16.0)
			if _he_may(q, most):
				return q
	return _spot                                            # nowhere near? The one closest to his tree


var _measured := []              # the edge, the leash and the size this was worked out for
var _least := 0.0                # how long his leash has to be for there to be any spot at all. 0: as long as it is will do
var _spot := Vector3.ZERO        # the spot closest to his tree where he fits


## Is there a spot for him with the sliders where they are? Outwards from his tree, a ring at a time.
func _measure() -> void:
	var now := [_edge(), t.moss_leash, moss.b.size]
	if now == _measured:
		return
	_measured = now
	_least = 0.0
	var r: float = Map.TREE_ROOM + 0.42 * moss.b.size
	while r < 60.0:
		var many := int(TAU * r / 0.1)
		for a in many:
			_spot = Map.TREE + Vector3(r, 0, 0).rotated(Vector3.UP, TAU * a / many)
			if _he_may(_spot, r):
				_least = 0.0 if r <= t.moss_leash else r
				return
		r = t.moss_leash if r < t.moss_leash and r + 0.05 > t.moss_leash else r + 0.05          # and the end of the leash itself


func _he_may(p: Vector3, most: float) -> bool:
	return p.length() <= _edge() + 0.001 and _flat(p - Map.TREE).length() <= most + 0.001 and Map.push_out(p, 0.42 * moss.b.size).distance_to(p) < 0.001


func _fence(s: Half) -> bool:
	var held := super(s)
	if s == otter:
		var before := s.at
		var mid := Map.stream(s.at.x)
		s.at.z = clampf(s.at.z, mid - Map.WET + 0.25, mid + Map.WET - 0.25)
		return held or not s.at.is_equal_approx(before)
	if s == moss and moss_mood == "fight":
		var at_ := _where_he_may(s.at)
		held = held or not at_.is_equal_approx(s.at)
		s.at = at_
		return held
	var p := Map.push_out(s.at, 0.34 if s == pet else 0.42 * s.b.size)
	var by_him := moss_out(p, 0.30) if s != moss and moss_mood != "fight" else p      # in a fight _apart() sees to it
	if by_him != p:
		s.at = by_him
		return true
	if not p.is_equal_approx(s.at):
		if s == hog and hog.move == "charge" and hog.phase == "live" and not hog.landed and hog.fwd().dot((s.at - p).normalized()) > 0.45:
			_crashed = true
		s.at = p
		held = true
	return held


func _apart(room: float) -> void:
	if boar == hog and boar_mood != "gone" or boar == moss and moss_mood == "fight" or boar == otter or (boar == bat and bat.air <= 0.4):
		super(room)


func holds_forest() -> bool:
	return mine and lost_to == ""


## The victory records are the unlocks, even on older saves. Repeat wins cannot stack.
func _damage(s: Half) -> float:
	var base := super(s)
	if s == pet:
		if s.move == "pounce" and beaten > 0:
			return base + t.boar_pounce_bonus
		if s.move == "dive" and bat_won:
			return base + t.bat_dive_bonus
		if s.move == "strike" and otter_won:
			return base + t.otter_strike_bonus
		if s.move == "bite" and mine:
			return base + t.moss_bite_bonus
	return base


func _land(s: Half, got: Dictionary) -> void:
	if s == pet and boar == moss and moss_mood == "guard":                     # you didn't let him finish
		_moss_fight(false)
	var unseen := s == pet and boar not in [otter, bat] and (not boar_mood in ["fight", "gone"] if boar == hog else moss_mood != "fight")
	if unseen:
		if boar == hog:
			wake(true)
		else:
			_moss_fight(true)
		boar.f.lose(minf(t.ambush_dmg, boar.f.hp - 1.0))
	if s != pet:
		_took_it = {"by": s.who, "part": got.part, "side": 1 if (got.at - pet.at).dot(Vector3(cos(pet.face), 0, -sin(pet.face))) >= 0.0 else -1}
	super(s, got)
	if boar == bat and bat.move == "hurt":
		bat.air = 0.0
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
				"story": story.to_dict(), "moss_met": moss_met, "moss_watched": moss_watched, "mine": mine, "lost_to": lost_to, "scars": scars, "otter_won": otter_won, "otter_gone": false, "bat_won": bat_won, "bat_gone": false}}
	var foe := boar
	boar = hog                                 # Old Moss's wounds aren't kept: leave, and he's whole again
	var whole := hog.f
	if boar_mood == "gone":                    # a beaten boar isn't kept, only that it was beaten
		hog.f = Rules.boar(t)
	var out := super()
	hog.f = whole
	boar = foe
	out["forest"] = {"hour": hour, "day": day, "beaten": beaten, "gone": boar_mood == "gone", "fights": fights, "wins": wins,
		"story": story.to_dict(), "moss_met": moss_met, "moss_watched": moss_watched, "mine": mine, "lost_to": lost_to, "scars": scars, "otter_won": otter_won, "otter_gone": otter_mood == "gone",
		"bat_won": bat_won, "bat_gone": bat_mood == "gone"}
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
		mine = f.get("mine") is bool and f["mine"]
		otter_won = f.get("otter_won") is bool and f.otter_won
		if mine and f.get("lost_to") is String and f.lost_to in ["boar", "otter"]:
			lost_to = f.lost_to
		if lost_to == "boar" and f.get("gone") == true:
			lost_to = ""
		if otter_won and f.get("otter_gone") == true and lost_to != "otter":
			otter_mood = "gone"
			otter.b.hide()
		new_scar = {}
		_took_it = {}
		scars = Scars.clean(f.get("scars"))
		bat_won = f.get("bat_won") is bool and f.bat_won
		# Older files cannot contain a bat claim. A loss leaves a cut unless all ten seats are filled.
		if mine and f.get("bat_won") is bool and f.get("lost_to") is String and f.lost_to == "bat" and (scars.size() == Scars.MOST or scars.any(func(q): return q.by == "bat")):
			lost_to = "bat"
		if bat_won and night() and f.get("bat_gone") is bool and f.bat_gone and lost_to != "bat":
			bat_mood = "gone"
			bat.b.hide()
		pet.b.wear_scars(scars)
		if mine and not story.said.has("ruled") and not story.said.has("ruled_watched"):      # he never got to say it
			story.owed = "ruled_watched" if moss_watched else "ruled"
		_new_moss()
	_calm()
	if f is Dictionary and f.get("gone") == true:
		boar_mood = "gone"
		hog.safe = INF
		hog.f.hp = 0.0
		_start(hog, "down", "live", INF)
		for i in 40:
			_show(hog, 1.0 / 30.0)
	return true
