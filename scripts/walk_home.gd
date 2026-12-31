extends RefCounted
## THE WALK HOME (scope doc, card 4: losing costs "a scar and a walk home"). It's evening. Your person kneels down, picks your pet up and carries
## it home. The crew leaves its camera standing there, and then somebody switches it off. No words: the narrator has something to say about
## it in the morning (forest_story.gd "lost"). Nothing is decided here: the loss was saved the moment it happened, and forest.gd _sleep()
## makes the morning, whether you watched this or not.

const Map = preload("res://scripts/forest_map.gd")
const DUSK := 19.4               # what time it looks like, and what it gets to
const DARK := 20.7
const COME := 1.3                # seconds: there
const KNEEL := 0.8               # down
const STAY := 0.7                # a moment
const UP := 1.5                  # and up again with it
const AWAY := 5.0                # walking off
const CLICK := 0.9               # and black, before it's morning
const PACE := 1.15               # metres a second, carrying
const BACK := 3.1                # how far behind the camera stands

var f: Node                      # the Forest
var t := 0.0
var home := Vector3.FORWARD      # the way they go, clear of trunks
var spot := Vector3.ZERO         # where it was lying
var off := false                 # the camera is off
var _air := 0.0
var _yaw := 0.0                  # how it lay
var _step := 0


static func whole() -> float:
	return COME + KNEEL + STAY + UP + AWAY + CLICK


func _init(forest: Node) -> void:
	f = forest
	var sim: Node = f.sim
	spot = sim.pet.at
	home = _way(spot)
	sim.boar.at = spot - home * (BACK + 9.0)                # whoever it was has gone back to what he was doing, behind the camera
	sim.boar.b.position = sim.boar.at
	sim.pet.b.air = 0.0
	sim.pet.b.spin = Vector3.ZERO
	sim.pet.push = Vector3.ZERO
	_yaw = atan2(-home.x, -home.z) + PI / 2.0               # across the way they'll go
	sim.pet.face = _yaw
	f.person.position = Map.push_out(spot + home.rotated(Vector3.UP, 2.45) * 2.2, 0.3)
	f.person.face = atan2(-(spot - f.person.position).x, -(spot - f.person.position).z)
	f.person.speed = 0.0
	f.person.visible = true
	sim.pet.b.visible = true
	_look()
	step(0.0)


## Home, or as near to it as there's a clear way for as long as you see them go, with room for the camera behind.
func _way(from: Vector3) -> Vector3:
	var straight := (Map.HOME - from) * Vector3(1, 0, 1)
	straight = straight.normalized() if straight.length() > 1.0 else Vector3.BACK
	var best := straight
	var most := -INF
	for i in range(-12, 13):
		var d := straight.rotated(Vector3.UP, i * 0.12)
		var room := 1.6
		for k in 21:
			var p := from + d * lerpf(-BACK - 0.6, AWAY * PACE + 1.5, k / 20.0)
			room = minf(room, 1.6 - Map.push_out(p, 1.6).distance_to(p))
			if k < 6 and Map.in_grass(p):
				room -= 0.12
		var good := room * 2.0 - absf(i * 0.12) * 0.7
		if good > most:
			most = good
			best = d
	return best


## One moment of it. True when it's over.
func step(dt: float) -> bool:
	t += dt
	var pet: Node3D = f.sim.pet.b
	var who: Node3D = f.person
	var k_down := smoothstep(COME, COME + KNEEL, t)
	var k_up := smoothstep(COME + KNEEL + STAY, COME + KNEEL + STAY + UP, t)
	var gone := t - (COME + KNEEL + STAY + UP)
	who.kneel = k_down * (1.0 - smoothstep(0.25, 1.0, k_up))
	who.arms = smoothstep(COME + KNEEL * 0.3, COME + KNEEL + STAY * 0.6, t)
	who.arms_low = 1.0 - smoothstep(0.0, 0.55, k_up)
	var side := -home * 0.62                               # they kneel on this side of it, looking the way home
	if t < COME + KNEEL:
		who.follow(spot + side, spot, 0.12, 2.4, dt)
	if t >= COME:                                          # right beside it, facing it
		var ease := 1.0 - exp(-6.0 * dt)
		if gone < 0.0:
			who.speed = move_toward(who.speed, 0.0, dt * 9.0)
			who.position = who.position.lerp(spot + side, ease)
		else:
			who.speed = move_toward(who.speed, PACE, dt * 1.6)
			who.position += home * who.speed * dt
		who.face = lerp_angle(who.face, atan2(-home.x, -home.z), ease)
		who.rotation.y = who.face
		who.look = spot + Vector3(0, 0.3, 0) if k_up < 0.8 else null
		if t >= COME + KNEEL or dt == 0.0:
			who.pose(dt)
	pet.move = "carried" if t > COME + KNEEL + STAY * 0.5 else "down"
	pet.phase = "live"
	pet.look = null
	pet.reach_for = null
	var at := spot
	if k_up > 0.0:                                         # it lies across their arms by its middle, and comes up with them
		var arms: Vector3 = who.cradle()
		var middle: Vector3 = pet.ball(["mid", Vector3(0, -0.12, 0), 0.0]) - pet.global_position - Vector3(0, pet.air, 0)
		var want := arms - middle
		at = spot.lerp(Vector3(want.x, 0, want.z), smoothstep(0.0, 0.5, k_up))
		_air = lerpf(0.0, maxf(0.0, want.y), smoothstep(0.0, 0.5, k_up))
	pet.air = _air
	pet.position = at
	pet.rotation.y = who.face + PI / 2.0 if gone > 0.0 else _yaw
	f.sim.pet.at = at
	pet.drive(dt, 0.0, 0.0)
	var foot := int(who._phase * 2.0)
	if foot != _step and who.speed > 0.3:
		_step = foot
		f._sfx("step_water" if Map.wet(who.position) else "step_grass", 0.9, -16.0)
	f.place.at(lerpf(DUSK, DARK, clampf(t / (whole() - CLICK), 0.0, 1.0)))
	f.place.open_to(at + Vector3(0, 0.6, 0), who.position + Vector3(0, 1.0, 0), at + Vector3(0, 0.6, 0), who.position + Vector3(0, 1.2, 0))
	f.person.open_to(Vector3(0, -99, 0), Vector3(0, -99, 0))       # all of them, not dots
	_look()
	if not off and t >= whole() - CLICK:
		off = true
		f._sfx("click", 0.7, -4.0)
		f._black(1.0)
	elif not off:
		f._black(1.0 - smoothstep(0.0, 0.6, t))
	return t >= whole()


## The camera is on its legs in the grass, and nobody is behind it.
func _look() -> void:
	var tall: bool = f.upright()
	var from := spot - home * (BACK if not tall else BACK + 1.2) + Vector3(0, 0.85, 0) + home.cross(Vector3.UP) * 0.5
	f.cam.look_at_from_position(from, spot + home * 2.0 + Vector3(0, 0.95 if not tall else 0.7, 0), Vector3.UP)
	f.cam.v_offset = 0.0
	f.cam.h_offset = 0.0
	f.cam.fov = f._lens(46.0)


## Both of them as they were: nobody kneels in the morning.
func done() -> void:
	f.person.kneel = 0.0
	f.person.arms = 0.0
	f.person.arms_low = 0.0
	f.sim.pet.b.move = ""
	f.sim.pet.b.phase = "rest"
