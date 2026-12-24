extends "res://scripts/pet_3d.gd"
## An animal that fights: the blended body plus moves, wounds and places you can hit. brawl_sim.gd tells it
## where it is and what it's doing; this makes the skeleton do it, and says where its teeth and parts really are,
## so a blow lands where you see it land.

## Wind-up and blow for each move, as pose numbers (pet_3d.gd `pose`). The walk carries on underneath.
const MOVES := {
	"bite": {"tell": {"body": Vector3(0, -0.02, 0.10), "neck": Vector3(0.55, 0, 0), "head": Vector3(0.35, 0, 0), "flat": 0.5},
		"live": {"body": Vector3(0, -0.03, -0.12), "flat": 0.6, "bend": 0.10}},
	"pounce": {"tell": {"body": Vector3(0, -0.17, 0.14), "pitch": -0.10, "arch": 0.12, "neck": Vector3(0.2, 0, 0), "tail": 1.2, "flat": 0.4},
		"live": {"pitch": 0.0, "arch": -0.22, "neck": Vector3(-0.3, 0, 0), "head": Vector3(-0.2, 0, 0), "front": Vector3(0, 0.10, -0.30), "hind": Vector3(0, 0.12, 0.30), "tail": 0.6}},
	"strike": {"tell": {"body": Vector3(0, -0.06, 0.16), "arch": 0.10, "neck": Vector3(1.5, 0, 0), "head": Vector3(-1.25, 0, 0), "stretch": 0.15, "tail": 0.8, "flat": 0.7},
		"live": {"body": Vector3(0, -0.10, -0.18), "arch": -0.06, "flat": 1.0, "tail": 1.0}},
	"dive": {"tell": {"pitch": 0.35, "arch": 0.14, "neck": Vector3(-0.7, 0, 0), "front": Vector3(0, 0.16, -0.05), "hind": Vector3(0, 0.10, -0.10), "tail": -0.8},
		"live": {"pitch": -0.55, "arch": 0.10, "neck": Vector3(0.5, 0, 0), "front": Vector3(0, -0.10, -0.34), "hind": Vector3(0, 0.22, 0.10), "tail": 1.4}},
	"dodge": {"tell": {}, "live": {"body": Vector3(0, -0.14, 0), "arch": 0.10, "front": Vector3(0, 0.07, -0.10), "hind": Vector3(0, 0.07, 0.10), "flat": 0.8}},
	"shove": {"tell": {"body": Vector3(0, -0.03, 0.14), "yaw": 0.25, "neck": Vector3(-0.2, 0.5, 0)},
		"live": {"body": Vector3(0, -0.02, -0.22), "yaw": -0.20, "neck": Vector3(0.1, -0.5, 0)}},
	"hook": {"tell": {"body": Vector3(0, -0.06, 0.08), "pitch": -0.14, "neck": Vector3(-0.95, 0.65, 0.4), "head": Vector3(-0.1, 0, 0.3)},
		"live": {"body": Vector3(0, 0.03, -0.14), "pitch": 0.14, "neck": Vector3(0.40, -0.55, -0.45), "head": Vector3(0.25, 0, -0.25), "stretch": 0.15}},
	"charge": {"tell": {"body": Vector3(0, -0.05, 0.16), "pitch": -0.10, "neck": Vector3(-0.55, 0, 0), "head": Vector3(0.1, 0, 0), "tail": 1.6},
		"live": {"pitch": -0.05, "neck": Vector3(-0.45, 0, 0), "head": Vector3(0.05, 0, 0), "tail": 1.8, "flat": 0.6}},
	"fling": {"tell": {"body": Vector3(0, -0.10, 0.04), "pitch": -0.24, "neck": Vector3(-1.0, 0, 0), "head": Vector3(-0.3, 0, 0)},
		"live": {"body": Vector3(0, 0.0, -0.05), "pitch": 0.10, "neck": Vector3(1.0, 0, 0), "head": Vector3(0.6, 0, 0)}},
	"hurt": {"live": {"body": Vector3(0, -0.05, 0.14), "arch": 0.10, "roll": 0.12, "neck": Vector3(0.6, 0.5, 0.2), "flat": 0.8}},
	"stun": {"live": {"body": Vector3(0, -0.16, 0), "roll": 0.10, "neck": Vector3(-0.45, 0.2, 0.3), "head": Vector3(0, 0, 0.25), "tail": -0.8, "flat": 0.9, "splay": Vector3(0.07, 0, 0)}},
	"down": {"live": {"body": Vector3(0, -0.30, 0), "roll": 1.25, "neck": Vector3(-0.5, 0, 0.3), "head": Vector3(-0.3, 0, 0), "tail": -1.5, "flat": 0.9}},
	"win": {"live": {"body": Vector3(0, 0.02, 0.04), "pitch": 0.12, "neck": Vector3(0.8, 0, 0), "head": Vector3(0.5, 0, 0), "tail": 2.2}},
}
## Moves whose teeth go exactly where they're aimed: move -> how much longer the neck may get.
const REACH := {"bite": 0.7, "strike": 2.6}
## How fast the body gets to a pose, 1/s: a slow coil, a snap, a loose way back.
const SNAP := {"tell": 13.0, "live": 42.0, "rest": 8.0}

## Where you can be hit: part -> balls on bones [bone, offset, radius]. "" is the trunk.
const PET_BALLS := {
	"neck": [["neck2", Vector3(0, 0, -0.02), 0.15], ["head", Vector3(0, 0.02, -0.12), 0.17], ["head", Vector3(0, -0.04, -0.28), 0.12]],
	"claws": [["FL2", Vector3(0, -0.02, 0), 0.13], ["FR2", Vector3(0, -0.02, 0), 0.13], ["FL1", Vector3(0, -0.04, 0), 0.13], ["FR1", Vector3(0, -0.04, 0), 0.13]],
	"legs": [["HL1", Vector3(0, -0.02, 0.06), 0.16], ["HR1", Vector3(0, -0.02, 0.06), 0.16], ["HL2", Vector3(0, -0.06, -0.02), 0.13], ["HR2", Vector3(0, -0.06, -0.02), 0.13]],
	"": [["chest", Vector3(0, 0, 0), 0.24], ["mid", Vector3(0, 0, 0), 0.24], ["hips", Vector3(0, 0, 0), 0.22]],
}
const BOAR_BALLS := {
	"tusks": [["head", Vector3(0.13, -0.24, -0.42), 0.13], ["head", Vector3(-0.13, -0.24, -0.42), 0.13]],
	"snout": [["head", Vector3(0, -0.10, -0.40), 0.12], ["head", Vector3(0, -0.24, -0.56), 0.10]],
	"legs": [["FL1", Vector3(0, -0.02, 0), 0.14], ["FR1", Vector3(0, -0.02, 0), 0.14], ["FL3", Vector3(0, 0.02, 0), 0.11], ["FR3", Vector3(0, 0.02, 0), 0.11]],
	"": [["head", Vector3(0, 0.02, -0.08), 0.20], ["chest", Vector3(0, 0.02, 0), 0.32], ["mid", Vector3(0, 0.02, 0), 0.28], ["hips", Vector3(0, 0, 0.02), 0.25]],
}
## Parts that come clean off when they break: nothing left to see, and nothing left to hit.
const COMES_OFF := ["tusks"]
## What does the hitting: move -> balls.
const WEAPONS := {
	"bite": [["head", Vector3(0, -0.02, -0.18), 0.17]],
	"pounce": [["FL3", Vector3(0, 0, -0.04), 0.20], ["FR3", Vector3(0, 0, -0.04), 0.20]],
	"strike": [["head", Vector3(0, -0.02, -0.18), 0.16]],
	"dive": [["FL3", Vector3(0, 0, 0), 0.20], ["FR3", Vector3(0, 0, 0), 0.20]],
	"shove": [["head", Vector3(0, 0, -0.10), 0.26], ["chest", Vector3(0, 0, -0.15), 0.30]],
	"hook": [["head", Vector3(0, 0, -0.12), 0.24], ["chest", Vector3(0, -0.05, -0.25), 0.26], ["head", Vector3(0.12, -0.16, -0.44), 0.20], ["head", Vector3(-0.12, -0.16, -0.44), 0.20]],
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
var shown_broken := {}           # part -> true once it shows
var flash := 0.0
var raw := Vector3.ZERO          # legs, neck, claws or snout: 1 = the skin there is raw
var _mats: Array[ShaderMaterial] = []
static var _made := {}            # folder -> mesh with the wound map in it


static func make(which: String, from_folder: String) -> Node3D:
	var b: Node3D = load("res://scripts/beast.gd").new()
	b.kind = which
	if from_folder != "":           # "" = the player's own pet (pet_3d.gd)
		b.folder = from_folder
	return b


func _ready() -> void:
	super()
	set_process(false)               # the fight moves it, frame by frame
	remove_from_group("tunable")     # its walk is part of the look; the fight's numbers have their own sliders
	stride = 0.5 if kind == "pet" else 0.42


func set_shells(n: int) -> void:
	super(n)
	_mats.clear()
	for i in body.mesh.get_surface_count():
		var m: Material = body.get_surface_override_material(i)
		while m is ShaderMaterial:
			_mats.append(m)
			m = m.next_pass
	for m in _mats:
		m.set_shader_parameter("raw", raw)
	for p: String in shown_broken:          # new fur, same wounds: what came off stays off
		_take_off(p)


## One frame of body: `speed` is how fast it really travels over the ground.
func drive(dt: float, speed: float, turn: float) -> void:
	_t += dt
	var s := speed / size
	_pace = move_toward(_pace, clampf(s / 0.5, 0.0, 1.0), dt * 7.0)
	run = move_toward(run, clampf((s - 1.3) / 1.6, 0.0, 1.0), dt * 5.0)
	_turn = lerpf(_turn, clampf(turn, -1.0, 1.0), 1.0 - exp(-8.0 * dt))
	_phase = fposmod(_phase + s * dt / _step() * _duty(), 1.0)
	_blend(dt)
	flash = maxf(0.0, flash - dt * 7.0)
	for m in _mats:
		m.set_shader_parameter("flash", flash)
	if not _wings.is_empty():                    # wings up on the way to the top, out for the drop, folded again after
		set_wing(move_toward(wing_open, 1.0 if move in ["dive", "win"] and phase != "rest" else 0.0, dt * 5.0))
	_pose(dt)


func _blend(dt: float) -> void:
	var want: Dictionary = {}
	if move != "" and phase != "rest" and MOVES.has(move):
		want = MOVES[move].get(phase, {})
	var k := 1.0 - exp(-SNAP[phase if want.size() > 0 else "rest"] * dt)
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
	if phase == "tell" and move in ["charge", "hook", "strike", "dive"]:       # a coiled body trembles
		pose["yaw"] = pose.get("yaw", 0.0) + sin(_t * 47.0) * 0.012
	if shown_broken.has("neck") and move == "":                                 # a hurt neck hangs
		pose["neck"] = (pose.get("neck", Vector3.ZERO) as Vector3).lerp(Vector3(-0.55, 0.15, 0.2), k)
	skeleton.position.y = air / size
	var to := 1.0 if REACH.has(move) and phase == "live" else 0.0
	reach_k = lerpf(reach_k, to, 1.0 - exp(-(46.0 if to > 0.0 else 11.0) * dt))
	if REACH.has(move):
		reach_most = REACH[move]


func ball(b: Array) -> Vector3:
	return skeleton.global_transform * (skeleton.get_bone_global_pose(_ix[b[0]]) * (b[1] as Vector3))


func parts() -> Dictionary:
	return PET_BALLS if kind == "pet" else BOAR_BALLS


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
func touches(other: Node3D, which: String, aim: String) -> Dictionary:
	var best := {}
	var best_d := INF
	for w: Array in WEAPONS[which]:
		var at := ball(w)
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
		limp = {"FR": 1.0} if kind == "boar" else {"HR": 1.0}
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
	raw = raw + {"legs": Vector3(1, 0, 0), "neck": Vector3(0, 1, 0), "claws": Vector3(0, 0, 1), "snout": Vector3(0, 0, 1)}.get(part, Vector3.ZERO)
	raw = raw.clamp(Vector3.ZERO, Vector3.ONE)
	for m in _mats:
		m.set_shader_parameter("raw", raw)


## Every point of skin learns how close it sits to a part, once, so the shader can turn a broken part raw:
## UV2.x above 0 = legs, below 0 = neck, UV2.y = claws or snout.
func _prepare(m: ArrayMesh) -> ArrayMesh:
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
				for b: Array in parts().get(p, []):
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
	_made[folder] = out
	return out
