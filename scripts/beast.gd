extends "res://scripts/pet_3d.gd"
## An animal that fights: the blended body plus moves, wounds and places you can hit. brawl_sim.gd tells it
## where it is and what it's doing; this makes the skeleton do it, and says where its teeth and parts really are,
## so a blow lands where you see it land.

const MyPet = preload("res://scripts/pets/my_pet.gd")
const Scars = preload("res://scripts/scars.gd")

## Wind-up and blow for each move, as pose numbers (pet_3d.gd `pose`). The walk carries on underneath.
const MOVES := {
	"bite": {"tell": {"body": Vector3(0, -0.02, 0.10), "neck": Vector3(0.55, 0, 0), "head": Vector3(0.35, 0, 0), "flat": 0.5},
		"live": {"body": Vector3(0, -0.03, -0.12), "flat": 0.6, "bend": 0.10}},
	"pounce": {"tell": {"body": Vector3(0, -0.17, 0.14), "pitch": -0.10, "arch": 0.12, "neck": Vector3(0.2, 0, 0), "tail": 1.2, "flat": 0.4},
		"live": {"pitch": 0.0, "arch": -0.22, "neck": Vector3(-0.3, 0, 0), "head": Vector3(-0.2, 0, 0), "front": Vector3(0, 0.10, -0.30), "hind": Vector3(0, 0.12, 0.30), "tail": 0.6}},
	"strike": {"tell": {"body": Vector3(0, -0.10, 0.24), "arch": 0.10, "neck": Vector3(1.5, 0, 0), "head": Vector3(-1.25, 0, 0), "stretch": 0.15, "tail": 0.8, "flat": 0.7},
		"live": {"body": Vector3(0, -0.12, -0.28), "arch": -0.10, "flat": 1.0, "tail": 1.4}},
	"dive": {"tell": {"pitch": 0.55, "arch": 0.16, "neck": Vector3(-0.9, 0, 0), "front": Vector3(0, 0.16, -0.05), "hind": Vector3(0, 0.10, -0.10), "tail": -0.8},
		"live": {"pitch": -0.80, "arch": 0.12, "neck": Vector3(0.7, 0, 0), "front": Vector3(0, -0.12, -0.36), "hind": Vector3(0, 0.22, 0.10), "tail": 1.4}},
	"dodge": {"tell": {}, "live": {"body": Vector3(0, -0.14, 0), "arch": 0.10, "front": Vector3(0, 0.07, -0.10), "hind": Vector3(0, 0.07, 0.10), "flat": 0.8}},
	"shove": {"tell": {"body": Vector3(0, -0.03, 0.14), "yaw": 0.25, "neck": Vector3(-0.2, 0.5, 0)},
		"live": {"body": Vector3(0, -0.02, -0.22), "yaw": -0.20, "neck": Vector3(0.1, -0.5, 0)}},
	"hook": {"tell": {"body": Vector3(0, -0.10, 0.14), "pitch": -0.20, "neck": Vector3(-1.05, 0.85, 0.5), "head": Vector3(-0.1, 0, 0.3)},
		"live": {"body": Vector3(0, 0.06, -0.18), "pitch": 0.24, "neck": Vector3(0.75, -0.65, -0.55), "head": Vector3(0.25, 0, -0.25), "stretch": 0.15}},
	"charge": {"tell": {"body": Vector3(0, -0.05, 0.16), "pitch": -0.10, "neck": Vector3(-0.55, 0, 0), "head": Vector3(0.1, 0, 0), "tail": 1.6},
		"live": {"pitch": -0.05, "neck": Vector3(-0.45, 0, 0), "head": Vector3(0.05, 0, 0), "tail": 1.8, "flat": 0.6}},
	"fling": {"tell": {"body": Vector3(0, -0.10, 0.04), "pitch": -0.24, "neck": Vector3(-1.0, 0, 0), "head": Vector3(-0.3, 0, 0)},
		"live": {"body": Vector3(0, 0.0, -0.05), "pitch": 0.10, "neck": Vector3(1.0, 0, 0), "head": Vector3(0.6, 0, 0)}},
	"tossed": {"live": {"arch": 0.22, "neck": Vector3(-0.5, 0.3, 0.2), "head": Vector3(-0.2, 0, 0), "front": Vector3(0, 0.12, 0.10), "hind": Vector3(0, 0.14, -0.12), "tail": 1.0, "flat": 1.0}},
	"bowled": {"live": {"arch": 0.30, "body": Vector3(0, -0.16, 0), "neck": Vector3(-0.8, 0, 0), "head": Vector3(-0.4, 0, 0), "front": Vector3(0, 0.16, 0.12), "hind": Vector3(0, 0.18, -0.14), "tail": 0.4, "flat": 1.0}},
	"hurt": {"live": {"body": Vector3(0, -0.05, 0.14), "arch": 0.10, "roll": 0.12, "neck": Vector3(0.6, 0.5, 0.2), "flat": 0.8}},
	"stun": {"live": {"body": Vector3(0, -0.16, 0), "roll": 0.10, "neck": Vector3(-0.45, 0.2, 0.3), "head": Vector3(0, 0, 0.25), "tail": -0.8, "flat": 0.9, "splay": Vector3(0.07, 0, 0)}},
	"down": {"live": {"body": Vector3(0, -0.30, 0), "roll": 1.25, "neck": Vector3(-0.5, 0, 0.3), "head": Vector3(-0.3, 0, 0), "tail": -1.5, "flat": 0.9}},
	"carried": {"live": {"pitch": 0.30, "arch": -0.28, "roll": 0.18, "neck": Vector3(-1.1, 0.25, 0.15), "head": Vector3(-0.35, 0, 0.1), "front": Vector3(0, 0.06, 0.06), "hind": Vector3(0, 0.02, 0.06), "tail": 2.6, "flat": 1.0}},      # over somebody's arms, everything hanging
	"graze": {"live": {"neck": Vector3(-1.05, 0, 0), "head": Vector3(0.25, 0, 0), "body": Vector3(0, -0.03, 0)}},
	"doze": {"live": {"body": Vector3(0, -0.30, 0), "neck": Vector3(-0.85, 0.35, 0.15), "head": Vector3(-0.15, 0, 0.1), "flat": 0.8, "tail": -0.8, "front": Vector3(0, 0.02, -0.14), "hind": Vector3(0, 0.02, 0.10)}},
	"creep": {"live": {"body": Vector3(0, -0.15, 0), "neck": Vector3(-0.35, 0, 0), "head": Vector3(0.25, 0, 0), "flat": 0.9, "tail": -0.3}},
	"alert": {"live": {"body": Vector3(0, 0.02, 0.05), "neck": Vector3(0.30, 0, 0), "head": Vector3(0.05, 0, 0), "flat": -0.2}},
	"gore": {"tell": {"body": Vector3(0, -0.08, 0.16), "pitch": -0.16, "yaw": 0.16, "neck": Vector3(-1.05, 0.75, 0.35), "head": Vector3(-0.35, 0, 0.25)},
		"live": {"body": Vector3(0, 0.05, -0.20), "pitch": 0.26, "yaw": -0.12, "neck": Vector3(0.45, -0.70, -0.45), "head": Vector3(0.25, 0, -0.2), "stretch": 0.18}},
	"slam": {"tell": {"body": Vector3(0, 0.04, 0.12), "pitch": 0.85, "arch": 0.05, "neck": Vector3(-0.35, 0, 0), "front": Vector3(0, 0.62, -0.06), "splay": Vector3(0.04, 0, 0)},
		"live": {"body": Vector3(0, -0.12, -0.10), "pitch": -0.16, "arch": -0.05, "neck": Vector3(-0.25, 0, 0), "head": Vector3(0.2, 0, 0), "front": Vector3(0, 0.0, -0.12), "splay": Vector3(0.10, 0, 0)}},
	"bellow": {"tell": {"body": Vector3(0, -0.10, 0.18), "pitch": 0.20, "neck": Vector3(0.75, 0, 0), "head": Vector3(-0.55, 0, 0), "splay": Vector3(0.06, 0, 0)},
		"live": {"body": Vector3(0, -0.06, -0.16), "pitch": -0.06, "neck": Vector3(-0.20, 0, 0), "head": Vector3(0.25, 0, 0), "stretch": 0.30, "splay": Vector3(0.09, 0, 0), "flat": 1.0}},
	"yield": {"live": {"body": Vector3(0, -0.36, 0), "pitch": -0.02, "neck": Vector3(-0.75, 0.30, 0.12), "head": Vector3(-0.20, 0, 0.10), "flat": 0.9, "tail": -0.8, "front": Vector3(0, 0.0, -0.22), "hind": Vector3(0, 0.02, 0.12), "splay": Vector3(0.08, 0, 0)}},
	# Old Moss: sat down like a bear, lying down, up on his hind legs at the ladder, and the roar.
	"sit": {"live": {"body": Vector3(0, -0.20, 0.10), "pitch": 0.55, "arch": 0.06, "neck": Vector3(-0.55, 0, 0), "head": Vector3(-0.15, 0, 0), "front": Vector3(0, 0, 0.10), "hind": Vector3(0, 0.02, -0.16), "splay": Vector3(0.06, 0, 0), "tail": -0.4}},
	"rest": {"live": {"body": Vector3(0, -0.30, 0), "neck": Vector3(-0.85, 0.25, 0.10), "head": Vector3(-0.10, 0, 0.08), "flat": 0.7, "tail": -0.6, "front": Vector3(0, 0.02, -0.16), "hind": Vector3(0, 0.02, 0.10)}},
	"rise": {"live": {"body": Vector3(0, 0.02, 0.0), "pitch": 1.0, "arch": 0.05, "neck": Vector3(0.10, 0, 0), "head": Vector3(0.15, 0, 0), "hind": Vector3(0, 0, 0.0)}},
	"roar": {"tell": {"body": Vector3(0, 0.02, 0.12), "pitch": 0.78, "neck": Vector3(0.35, 0, 0), "head": Vector3(0.20, 0, 0), "front": Vector3(0, 0.44, 0.02), "splay": Vector3(0.05, 0, 0), "flat": 0.2},
		"live": {"body": Vector3(0, 0.0, -0.04), "pitch": 0.56, "arch": -0.04, "neck": Vector3(-0.62, 0, 0), "head": Vector3(-0.02, 0, 0), "stretch": 0.18, "front": Vector3(0, 0.52, -0.22), "splay": Vector3(0.08, 0, 0), "flat": 0.9}},
	"win": {"live": {"body": Vector3(0, 0.02, 0.04), "pitch": 0.12, "neck": Vector3(0.8, 0, 0), "head": Vector3(0.5, 0, 0), "tail": 2.2}},
}
## Moves whose teeth go exactly where they're aimed: move -> how much longer the neck may get.
const REACH := {"bite": 0.7, "strike": 2.6}
## How fast the body gets to a pose, 1/s: a slow coil, a snap, a loose way back.
const SNAP := {"tell": 13.0, "live": 42.0, "rest": 8.0}

## Where you can be hit: part -> balls on bones [bone, offset, radius]. "" is the trunk.
const PET_BALLS := {
	"neck": [["neck2", Vector3(0, -0.02, 0.0), 0.16], ["head", Vector3(0, 0.02, -0.12), 0.18], ["head", Vector3(0, -0.05, -0.30), 0.13]],
	"claws": [["FL2", Vector3(0, -0.02, 0), 0.13], ["FR2", Vector3(0, -0.02, 0), 0.13], ["FL1", Vector3(0, -0.06, 0), 0.13], ["FR1", Vector3(0, -0.06, 0), 0.13]],
	"legs": [["HL1", Vector3(0, -0.04, 0.06), 0.16], ["HR1", Vector3(0, -0.04, 0.06), 0.16], ["HL2", Vector3(0, -0.06, -0.04), 0.14], ["HR2", Vector3(0, -0.06, -0.04), 0.14]],
	"": [["chest", Vector3(0, 0, -0.03), 0.24], ["mid", Vector3(0, 0, 0), 0.23], ["hips", Vector3(0, 0, 0), 0.21]],
}
# The two wing meshes hinge on the chest. Aim at the roots, not the empty air between beats.
const BAT_BALLS := {
	"wings": [["chest", Vector3(0.13, 0.08, 0), 0.19], ["chest", Vector3(-0.13, 0.08, 0), 0.19]],
	"": PET_BALLS[""] + [["head", Vector3(0, 0, -0.06), 0.16]],
}
const OTTER_BALLS := {
	"legs": PET_BALLS["claws"],
	"neck": [["neck1", Vector3.ZERO, 0.16], ["neck2", Vector3.ZERO, 0.16]],
	"snout": [["head", Vector3(0, -0.02, -0.12), 0.17]],
	"": PET_BALLS[""],
}
const BOAR_BALLS := {
	"tusks": [["head", Vector3(0.11, -0.24, -0.46), 0.13], ["head", Vector3(-0.11, -0.24, -0.46), 0.13]],
	"snout": [["head", Vector3(0, -0.18, -0.44), 0.12], ["head", Vector3(0, -0.29, -0.62), 0.11]],
	"legs": [["FL1", Vector3(0, -0.10, 0), 0.13], ["FR1", Vector3(0, -0.10, 0), 0.13], ["FL3", Vector3(0, 0.02, 0), 0.11], ["FR3", Vector3(0, 0.02, 0), 0.11]],
	"": [["head", Vector3(0, 0.06, -0.02), 0.19], ["chest", Vector3(0, 0.02, 0.02), 0.30], ["mid", Vector3(0, 0.02, 0), 0.28], ["hips", Vector3(0, 0, 0.02), 0.25],
		["HL1", Vector3(0, -0.02, 0.06), 0.15], ["HR1", Vector3(0, -0.02, 0.06), 0.15], ["HL2", Vector3(0, -0.08, 0), 0.12], ["HR2", Vector3(0, -0.08, 0), 0.12]],
}
const MOSS_BALLS := {
	"antlers": [["head", Vector3(0.24, 0.42, -0.06), 0.17], ["head", Vector3(-0.24, 0.42, -0.06), 0.17], ["head", Vector3(0.44, 0.66, -0.10), 0.18], ["head", Vector3(-0.44, 0.66, -0.10), 0.18]],
	"throat": [["head", Vector3(0, -0.20, -0.16), 0.14], ["neck1", Vector3(0, -0.20, -0.04), 0.15]],
	"legs": [["FL1", Vector3(0, -0.04, -0.02), 0.12], ["FR1", Vector3(0, -0.04, -0.02), 0.12], ["FL3", Vector3(0, 0.03, -0.04), 0.11], ["FR3", Vector3(0, 0.03, -0.04), 0.11]],
	"": [["head", Vector3(0, 0.04, -0.22), 0.19], ["chest", Vector3(0, 0.02, 0.04), 0.29], ["mid", Vector3(0, 0.02, 0), 0.30], ["hips", Vector3(0, 0, 0.04), 0.28],
		["HL1", Vector3(0, -0.02, 0.04), 0.15], ["HR1", Vector3(0, -0.02, 0.04), 0.15]],
}
## Parts that come clean off when they break: nothing left to see, and nothing left to hit.
const COMES_OFF := ["tusks", "antlers"]
const LAID_LOW := ["down", "stun"]
## What does the hitting: move -> balls.
const WEAPONS := {
	"bite": [["head", Vector3(0, -0.02, -0.18), 0.17]],
	"pounce": [["FL3", Vector3(0, 0, -0.04), 0.20], ["FR3", Vector3(0, 0, -0.04), 0.20]],
	"strike": [["head", Vector3(0, -0.02, -0.18), 0.16]],
	"dive": [["FL3", Vector3(0, 0, 0), 0.20], ["FR3", Vector3(0, 0, 0), 0.20]],
	"shove": [["head", Vector3(0, 0, -0.10), 0.26], ["chest", Vector3(0, 0, -0.15), 0.30]],
	"hook": [["head", Vector3(0, 0, -0.12), 0.24], ["chest", Vector3(0, -0.05, -0.25), 0.26], ["head", Vector3(0.12, -0.16, -0.44), 0.20], ["head", Vector3(-0.12, -0.16, -0.44), 0.20]],
	"gore": [["head", Vector3(0, -0.10, -0.36), 0.28], ["head", Vector3(0, 0.05, -0.25), 0.26], ["head", Vector3(0.26, 0.40, -0.10), 0.24], ["head", Vector3(-0.26, 0.40, -0.10), 0.24], ["chest", Vector3(0, -0.10, -0.25), 0.26]],
	"charge": [["head", Vector3(0, -0.12, -0.30), 0.28], ["chest", Vector3(0, -0.10, -0.15), 0.32],
		["head", Vector3(0.12, -0.18, -0.46), 0.20], ["head", Vector3(-0.12, -0.18, -0.46), 0.20]],       # the tusks it lowers: they get there first
}
var kind := "pet"
var size := 1.0:
	set(v):
		size = v
		scale = Vector3.ONE * v
var move := ""                   # what it's doing; "" = just standing or walking
var phase := "rest"              # tell / live / rest
var air := 0.0                   # how high the whole animal is off the ground
var side := 1.0                  # which way this bite or hook swings
var mood := ""                   # how it stands when it isn't in a move: "" ready, or graze, doze, creep, alert
var shown_broken := {}           # part -> true once it shows
var flash := 0.0
var raw := Vector3.ZERO          # legs, neck, claws or snout: 1 = the skin there is raw
var scars := []                  # what lost fights left on it, for good (scars.gd)
var spin := Vector3.ZERO         # the whole animal turned over in the air or on the ground, around its middle
var held := 0.0                  # seconds its teeth stay in, shaking
var heave := 0.0                   # Old Moss at his ladder: 0 stooped, 1 all the way up
var claw := 0.0                  # seconds its front paws keep raking
var _jolt := {"body": Vector3.ZERO, "turn": Vector3.ZERO, "neck": Vector3.ZERO}      # knocked off its pose by a blow, and swinging back
var _jolt_v := {"body": Vector3.ZERO, "turn": Vector3.ZERO, "neck": Vector3.ZERO}
var _mats: Array[ShaderMaterial] = []
static var _made := {}            # folder -> mesh with the wound map in it


static func make(which: String, from_folder: String) -> Node3D:
	var b: Node3D = load("res://scripts/beast.gd").new()
	b.kind = which
	b.mark = 1.4                     # the fight's camera stands back
	if from_folder != "":
		b.folder = from_folder
	else:                            # the player's own pet, or the first one (pet_3d.gd) until they've made theirs
		b.made = MyPet.body()
	return b


func _ready() -> void:
	super()
	set_process(false)               # the fight moves it, frame by frame
	remove_from_group("tunable")     # its walk is part of the look; the fight's numbers have their own sliders
	stride = 0.5 if kind == "pet" else 0.42


func set_detail(n: int) -> void:
	super(n)
	_mats.clear()
	for i in body.mesh.get_surface_count():
		_keep(body.get_surface_override_material(i))
	for w in _wings:
		_keep(w.material_override)
	for m in _mats:
		m.set_shader_parameter("raw", raw)
		m.set_shader_parameter("flash", flash)      # a hit freezes the picture, and drive() waits: the flash has to come along
	wear_scars(scars)
	for p: String in shown_broken:          # drawn again, same wounds: what came off stays off
		_take_off(p)


## The scars it has from here on.
func wear_scars(list: Array) -> void:
	scars = list.duplicate(true)
	# Hard parts share hit flashes, but only these three skin shaders include the scar uniforms.
	var on := []
	for m in _mats:
		if m.shader != Look.BODY and m.shader not in MadePet.SKINS:
			continue
		if scars.is_empty():
			m.set_shader_parameter("scars", 0)
			continue
		if on.is_empty():
			on = Scars.lay(scars, body.mesh, _rest, MadePet.TURN if made != null else Basis.IDENTITY)
		m.set_shader_parameter("scars", on[3])
		m.set_shader_parameter("scar_at", on[0])
		m.set_shader_parameter("scar_along", on[1])
		m.set_shader_parameter("scar_out", on[2])


## Follow the skin vertex used by the shader, including all its bone weights.
func scar_point(s: Dictionary) -> Vector3:
	var sample := Scars.seat(s.at, s.side, body.mesh, _rest)
	if sample.is_empty():
		return Vector3.INF
	var local := Vector3.ZERO
	var total := 0.0
	for link: Vector2 in sample[5]:
		var i := int(link.x)
		var pose := skeleton.get_bone_global_pose(i) * skeleton.get_bone_global_rest(i).affine_inverse()
		local += (pose * (sample[0] as Vector3)) * link.y
		total += link.y
	return skeleton.global_transform * (local / total if total > 0.0 else sample[0])


func _keep(m: Material) -> void:
	if m is ShaderMaterial and m.shader in [Look.BODY] + MadePet.SKINS + MadePet.PARTS:
		_mats.append(m)


## One frame of body: `speed` is how fast it really travels over the ground.
func drive(dt: float, speed: float, turn: float) -> void:
	_t += dt
	var s := speed / size
	_pace = move_toward(_pace, clampf(s / 0.5, 0.0, 1.0), dt * 7.0)
	run = move_toward(run, clampf((s - 1.3) / 1.6, 0.0, 1.0), dt * 5.0)
	_turn = lerpf(_turn, clampf(turn, -1.0, 1.0), 1.0 - exp(-8.0 * dt))
	_phase = fposmod(_phase + s * dt / _step() * _duty(), 1.0)
	_swing(dt)
	_blend(dt)
	flash = maxf(0.0, flash - dt * 7.0)
	for m in _mats:
		m.set_shader_parameter("flash", flash)
	if not _fan.is_empty():                      # closed while there's something to see behind it, up again to show off
		set_fan(move_toward(fan_open, 1.0 if move == "win" else 0.0, dt * 2.5))
	if _by_hand and _ix.has("wingL"):            # broad wings beat it up into a dive, and lie flat when it's out
		var up := 1.0 if move in ["dive", "win"] and phase != "rest" else 0.0
		wing_tuck = move_toward(wing_tuck, 1.0 if move in LAID_LOW else 0.0, dt * 4.0)
		set_wing(move_toward(wing_open, up, dt * 5.0))
	if not _wings.is_empty():                    # wings up on the way to the top, out for the drop, folded again after
		var wing := 0.0
		if move == "swoop" and phase != "rest":
			wing = 1.0 if phase == "tell" else 0.5
		elif move in ["dive", "win"] and phase != "rest":
			wing = 0.45 if move == "dive" and phase == "live" else 1.0            # swept back for the drop
		elif move == "tossed":
			wing = 0.6                                                          # it throws them out, tumbling
		elif move == "dive":
			wing = 1.0 if left_up > 0.0 else 0.0                                # and flares them as it lands
		left_up = maxf(0.0, left_up - dt) if not (move == "dive" and phase == "live") else 0.16
		set_wing(move_toward(wing_open, wing, dt * (5.0 if wing_open < wing or phase == "rest" else 9.0)))
	_pose(dt)


var left_up := 0.0


## A blow of this strength (0..1) going `way` through the world, on this part. The body gives where it was hit, swings back
## past where it was, and settles, whatever else the animal is doing at the time.
func jolt(way: Vector3, power: float, part: String, down: bool = false) -> void:
	var d := (global_basis.orthonormalized().inverse() * way).limit_length(1.0)
	var p := power * (1.5 if kind == "pet" else 2.7)      # a boar is hit by something a third of its weight: show it anyway
	var front := part in ["tusks", "snout", "neck", "claws", "antlers", "throat"]
	_jolt_v["body"] += Vector3(d.x * 1.5, -0.5, d.z * 1.7) * p
	_jolt_v["turn"] += Vector3(d.z * 3.2, d.x * (-3.4 if front else 2.6), d.x * -7.5) * p
	_jolt_v["neck"] += Vector3(d.z * 9.0, d.x * -13.0, d.x * -6.0) * p * (1.5 if front else 0.7)
	if part == "legs":                                  # the leg goes out from under it
		_jolt_v["body"] += Vector3(0, -2.0, 0) * p
		_jolt_v["turn"] += Vector3(0, 0, signf(d.x + 0.001) * 5.0) * p
	if down:                                            # from above: flattened, chin to the ground
		_jolt_v["body"] += Vector3(0, -3.4, 0) * p
		_jolt_v["turn"] += Vector3(-3.0, 0, 0) * p
		_jolt_v["neck"] += Vector3(-15.0, 0, 0) * p


## Back to standing, with nothing left over from the last blow.
func still() -> void:
	pose = {}
	paw.clear()
	spin = Vector3.ZERO
	held = 0.0
	claw = 0.0
	flash = 0.0
	left_up = 0.0
	reach_k = 0.0
	reach_for = null
	set_wing(0.0)
	for k: String in _jolt:
		_jolt[k] = Vector3.ZERO
		_jolt_v[k] = Vector3.ZERO


func _swing(dt: float) -> void:
	held = maxf(0.0, held - dt)
	claw = maxf(0.0, claw - dt)
	paw.clear()
	if claw > 0.0:                                      # one paw after the other, down across the hide
		for l: String in ["FL", "FR"]:
			var s := sin(_t * 30.0 + (PI if l == "FR" else 0.0))
			paw[l] = Vector3(0, 0.10 + 0.12 * s, -0.16 + 0.10 * s)
	for k: String in _jolt:
		var pull := 150.0 if k != "neck" else 105.0
		_jolt_v[k] += (-pull * (_jolt[k] as Vector3) - 10.5 * (_jolt_v[k] as Vector3)) * dt
		_jolt[k] = (_jolt[k] as Vector3 + (_jolt_v[k] as Vector3) * dt).limit_length({"body": 0.30, "turn": 0.65, "neck": 1.15}[k])


func ch(k: String) -> float:
	var t: Vector3 = _jolt["turn"]
	var more: float = {"pitch": t.x, "yaw": t.y, "roll": t.z}.get(k, 0.0)
	if k == "yaw" and held > 0.0:
		more += sin(_t * 38.0) * 0.10                   # it shakes what it bit with its whole front
	if k == "pitch" and made != null:                       # nose down only as far as there's room under its chest
		var c: Vector3 = _rest["chest"]
		var room := c.y + minf(0.0, ch3("body").y) + air / size - 0.12
		return maxf(super(k) + more, -asin(clampf(room / absf(c.z - (_rest["hips"] as Vector3).z), 0.0, 1.0)) - minf(0.0, ch("arch")))
	return super(k) + more


func ch3(k: String) -> Vector3:
	var v := super(k)
	if k == "body":
		v += _jolt["body"]
		if made != null:                                 # a snake can't crouch as deep as a fox: its belly is already on the ground
			v.y = maxf(v.y, minf(0.0, 0.16 - (_rest["chest"] as Vector3).y))
	elif k == "neck":
		v += _jolt["neck"]
		if held > 0.0:
			v += Vector3(0, sin(_t * 38.0 + 0.5) * 0.75, cos(_t * 38.0) * 0.5)
	return v


func _blend(dt: float) -> void:
	var want: Dictionary = {}
	if move == "swoop" and phase != "rest":
		want = MOVES.dive.tell if phase == "tell" else MOVES.charge.live
	elif move == "splash" and phase != "rest":
		want = MOVES.fling[phase]
	elif move != "" and phase != "rest" and MOVES.has(move):
		want = MOVES["yield" if move == "down" and kind == "moss" else move].get(phase, {})      # he lies down, he doesn't fall over
	elif move == "" and mood != "":
		want = MOVES[mood]["live"]
		if mood == "rise":                              # half up to take it, and up with it
			want = want.duplicate()
			want.pitch = lerpf(0.50, want.pitch, heave)
	var k := 1.0 - exp(-(SNAP[phase if want.size() > 0 else "rest"] if move != "" else (4.0 if mood != "" else SNAP["rest"])) * dt)
	var keys := pose.keys()
	for c: String in want:
		if not c in keys:
			keys.append(c)
	for c: String in keys:
		var to: Variant = want.get(c, null)
		var from: Variant = pose.get(c, null)
		if to == null:
			to = Vector3.ZERO if from is Vector3 else 0.0
		if from == null:
			from = Vector3.ZERO if to is Vector3 else 0.0
		if to is Vector3 and c in ["neck", "head"]:
			to = Vector3(to.x, to.y * side, to.z * side)
		elif c in ["yaw", "roll", "bend"]:
			to = to * side
		pose[c] = lerp(from, to, k)
	if phase == "tell" and move in ["charge", "hook", "strike", "dive", "gore", "bellow"]:       # a coiled body trembles
		pose["yaw"] = pose.get("yaw", 0.0) + sin(_t * 47.0) * 0.012
	if shown_broken.has("neck") and move == "":                                 # a hurt neck hangs
		pose["neck"] = (pose.get("neck", Vector3.ZERO) as Vector3).lerp(Vector3(-0.55, 0.15, 0.2), k)
	var mid := Vector3(0, 0.5, 0)
	var over := Basis.from_euler(spin)
	skeleton.transform = Transform3D(over, mid - over * mid + Vector3(0, air / size, 0))
	var to := 1.0 if REACH.has(move) and (phase == "live" or held > 0.0) else 0.0
	reach_k = lerpf(reach_k, to, 1.0 - exp(-(46.0 if to > 0.0 else 11.0) * dt))
	if REACH.has(move):
		reach_most = REACH[move]


## How far in front of its middle its teeth land when it goes for a spot this high: a giraffe's neck isn't a fox's.
func mouth_ahead(high: float) -> float:
	if made == null:
		return 0.72                      # the first pet, measured
	var neck: Vector3 = _rest["neck1"]
	var long := ((_rest["head"] as Vector3) + MOUTH - neck).length()
	var drop := neck.y - high / size
	return maxf(maxf(0.72, 0.25 - neck.z), (-neck.z + sqrt(maxf(long * long - drop * drop, 0.0))) * size - 0.12)      # a short one stretches


func ball(b: Array) -> Vector3:
	return skeleton.global_transform * (skeleton.get_bone_global_pose(_ix[b[0]]) * (b[1] as Vector3))


func parts() -> Dictionary:
	return {"bat": BAT_BALLS, "otter": OTTER_BALLS, "pet": PET_BALLS, "boar": BOAR_BALLS, "moss": MOSS_BALLS}[kind]


func part_at(part: String) -> Vector3:
	return ball(parts()[part][0])


## The spot of a part closest to `from`: the near tusk, the near leg.
func part_near(part: String, from: Vector3) -> Vector3:
	var best := part_at(part)
	for b: Array in parts()[part]:
		var p := ball(b)
		if p.distance_squared_to(from) < best.distance_squared_to(from):
			best = p
	return best


## Did this move's teeth, claws or tusks touch `other`? Returns {} or {"part", "at"}. If more than one part is
## touched, the one the move is meant for wins (`aim`), then the closest.
## A shark has no paws to land on you with, and an owl's beak is high up. Whatever a hand-shaped pet is made of, there's something of it right where the
## move puts its front, so a blow that goes home for a fox goes home for all of them.
func _in_front(which: String) -> Array:
	if not _by_hand:
		return []
	match which:
		"pounce", "dive": return [["", Vector3(0, 0.20, -0.62) / size, 0.26 / size]]
		"bite": return [["", Vector3(0, 0.52, -mouth_ahead(0.52) - 0.10) / size, 0.30 / size]]
	return []


func touches(other: Node3D, which: String, aim: String) -> Dictionary:
	var best := {}
	var best_d := INF
	# No tusks on a swimmer. Only its actual head and chest make contact.
	var weapon: Array = WEAPONS.shove if which == "swoop" or (kind == "otter" and which == "charge") else WEAPONS[which]
	for w: Array in weapon + _in_front(which):
		var at: Vector3 = global_transform * (w[1] as Vector3) if w[0] == "" else ball(w)
		# The hand-shaped front is in root space. Against a flying target it must follow
		# the same vertical travel as the skeleton, including on a pet with no paws.
		if w[0] == "" and which == "dive" and other.kind == "bat":
			at.y += air
		var r: float = w[2] * size
		for part: String in other.parts():
			if part in COMES_OFF and other.shown_broken.has(part):
				continue
			for b: Array in other.parts()[part]:
				var p: Vector3 = other.ball(b)
				var reach: float = r + b[2] * other.size
				var d := at.distance_to(p)
				if d > reach:
					continue
				var rank := d / reach - (2.0 if part == aim else 0.0) + (0.5 if part == "" else 0.0)
				if rank < best_d:
					best_d = rank
					best = {"part": part, "at": at.lerp(p, r / reach)}
	return best


func hit_flash() -> void:
	flash = 1.0


## A part breaks where you can see it: tusks snap off, a leg drags, the skin goes raw.
func show_break(part: String) -> void:
	shown_broken[part] = true
	_wound(part)
	if part == "legs":
		limp = {"HR": 1.0} if kind == "pet" else {"FR": 1.0}
	if part == "claws":
		limp["FL"] = 0.7
	_take_off(part)


func _take_off(part: String) -> void:
	if not part in COMES_OFF:
		return
	for i in body.mesh.get_surface_count():
		if body.mesh.surface_get_name(i) == part:
			var gone := StandardMaterial3D.new()
			gone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			gone.albedo_color = Color(1, 1, 1, 0)
			body.set_surface_override_material(i, gone)


## Can you see this part on the body? (The tests ask.)
func shows(part: String) -> bool:
	for i in body.mesh.get_surface_count():
		if body.mesh.surface_get_name(i) == part:
			var m := body.get_surface_override_material(i) as StandardMaterial3D
			return m == null or m.albedo_color.a > 0.0
	return true


func _wound(part: String) -> void:
	raw = raw + {"legs": Vector3(1, 0, 0), "neck": Vector3(0, 1, 0), "claws": Vector3(0, 0, 1), "snout": Vector3(0, 0, 1), "throat": Vector3(0, 1, 0)}.get(part, Vector3.ZERO)
	raw = raw.clamp(Vector3.ZERO, Vector3.ONE)
	for m in _mats:
		m.set_shader_parameter("raw", raw)


## Every point of skin learns how close it sits to a part, once, so the shader can turn a broken part raw:
## UV2.x above 0 = legs, below 0 = neck, UV2.y = claws or snout.
func _prepare(m: ArrayMesh) -> ArrayMesh:
	if made != null:                 # a grown pet already knows where its legs and neck are
		return m
	if _made.has(folder):
		return _made[folder]
	var out := ArrayMesh.new()
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		if m.surface_get_name(i) in ["body", "head"]:
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var uv := PackedVector2Array()
			uv.resize(v.size())
			var near := {}
			for p: String in ["legs", "neck", "claws", "snout"]:
				near[p] = []
				for b: Array in parts().get("throat" if p == "neck" and kind == "moss" else p, []):
					near[p].append((_rest[b[0]] as Vector3) + (b[1] as Vector3))
			for k in v.size():
				var w := {}
				for p: String in near:
					w[p] = 0.0
					for c: Vector3 in near[p]:
						w[p] = maxf(w[p], 1.0 - smoothstep(0.07, 0.19, v[k].distance_to(c)))
				uv[k] = Vector2(w["legs"] - w["neck"], maxf(w["claws"], w["snout"]))
			a[Mesh.ARRAY_TEX_UV2] = uv
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_name(i, m.surface_get_name(i))
	_made[folder] = Look.with_rest(out)
	return _made[folder]
