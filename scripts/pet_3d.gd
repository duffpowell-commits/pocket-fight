extends Node3D
## The player's one blended pet, in 3D: a single skin on one skeleton, drawn in the game's look (look.gd).
## Faces -z. Every joint is moved by code (walk, breath, tail, ears, look), so any blend that shares
## these bone names moves without new animation.
##
##   pet.go_to(world_point)     walk there and stop
##   pet.look = Vector3 / null  what the head turns toward

const PetData = preload("res://scripts/pet_data.gd")
const Look = preload("res://scripts/look.gd")
const MadePet = preload("res://scripts/pets/made_pet.gd")
const GroundGuard = preload("res://scripts/pets/ground_guard.gd")
const ArmRig = preload("res://scripts/pets/arm_rig.gd")
const HandLegs = preload("res://scripts/pets/hand/hand_legs.gd")
const TUNE := {"walk_speed": [0.2, 3.0], "turn_speed": [0.5, 8.0], "stride": [0.2, 1.2], "step_height": [0.02, 0.3],
	"tail_swing": [0.0, 1.0]}
const LEGS := {"HL": 0.0, "FL": 0.25, "HR": 0.5, "FR": 0.75}      # when each foot starts its step
const GALLOP := {"HL": 0.0, "FL": 0.42, "HR": 0.12, "FR": 0.56}  # the same at a run: hind pair, then front pair
const DUTY := 0.64                                                # share of a step the foot is planted

@export var folder := "res://assets/pets/fso_owl"             # Duff's fox, snake and owl. Swap the pet here
var made: Resource = null        # a pet grown on this device (pets/made_pet.gd data()). Set it before adding to the scene: `folder` is then ignored
var walk_speed := 0.85
var turn_speed := 2.6
var stride := 0.42
var step_height := 0.10
var tail_swing := 0.35

## The owl's wings are their own part, on or off whatever the face or coat is (Duff, Dec 23 2026).
@export var wings_on := true:
	set(v):
		wings_on = v
		for w in _wings:
			w.visible = v
var wing_open := 0.0             # 0 folded on the ribs, 1 raised and spread; ease toward it with spread()
var _spread := 0.0
var _wings: Array[MeshInstance3D] = []

## A move on top of the walk, as plain numbers, all 0 at rest (beast.gd blends these). Angles in radians,
## lengths in metres, forward is -z, a positive tilt lifts the nose.
##   body    the trunk moves by this much while the feet stay put      pitch, yaw, roll   the whole trunk turns
##   arch    the back bends up or down along its length                bend               the back bends sideways
##   neck    neck and head swing (up/down, left/right, tilt)           head               the head alone
##   stretch how much longer the neck gets                             tail               the tail lifts
##   front, hind   those two feet move by this much                    flat               ears lie back
var pose := {}
var reach_for: Variant = null     # a point in the world the mouth must get to: the neck turns and stretches to it
var reach_k := 0.0               # 0 not at all, 1 all the way
var reach_most := 0.4            # how much longer the neck may get for it
var run := 0.0                   # 0 walk, 1 full gallop: longer steps, pairs of feet together
var paw := {}                    # leg name -> how far that one foot is from where the walk wants it
var hold := {}                   # leg name -> the spot in the world that paw is on, whatever the body does
var _held := {}                  # leg name -> [that spot, 0..1 how far the paw has got there]
var limp := {}                   # leg name -> 0..1, how much that foot stays off the ground

var look: Variant = null
var skeleton: Skeleton3D
var body: MeshInstance3D
var walked := 0.0                # metres walked, so a test can see it move
var _goal: Variant = null
var _pace := 0.0                 # 0 standing, 1 walking
var _phase := 0.0
var _t := 0.0
var _turn := 0.0
var _rest := {}                  # bone name -> rest position on the skeleton
var _ix := {}
var mark := 1.0                  # 1 = seen up close; more for a far camera, so dots and gold hold their size on screen
var detail := 2                  # Look.DETAIL: 0 LOW, 1 MEDIUM, 2 FULL
var _ear := 0.0
var _guard: GroundGuard            # a made pet keeps its head out of the ground
var _arms: ArmRig                # an octopus's arms, if this pet has them
var _rows: HandLegs              # a centipede's or a scorpion's little legs, if it has them
var _by_hand := false            # hand-shaped (pets/hand/): broad wings stay half open, because they're half of what you know it by
var _crouch := 0.0               # how far the body sinks at a full walk
var _reach_far := 9.0            # the longest stride these legs can plant without dragging a foot


func _ready() -> void:
	add_to_group("tunable")
	var d: PetData = made if made != null else load(folder + "/pet.res")
	skeleton = Skeleton3D.new()
	add_child(skeleton)
	for i in d.bone_names.size():
		skeleton.add_bone(d.bone_names[i])
		_ix[d.bone_names[i]] = i
		_rest[d.bone_names[i]] = d.bone_pos[i]
	for i in d.bone_names.size():
		var p := d.bone_parents[i]
		var at: Vector3 = d.bone_pos[i] - (d.bone_pos[p] if p >= 0 else Vector3.ZERO)
		if p >= 0:
			skeleton.set_bone_parent(i, p)
		skeleton.set_bone_rest(i, Transform3D(Basis(), at))
		skeleton.set_bone_pose_position(i, at)
	if made != null and made.has_meta("made") and not made.get_meta("made").get("limbs", []).is_empty():
		_arms = ArmRig.new(skeleton, made.get_meta("made").limbs)
	if made != null and made.has_meta("made"):
		var m: Dictionary = made.get_meta("made")
		_by_hand = not m.get("hand", {}).is_empty()
		for f: Array in m.get("fan", []): # each piece closes toward the tail, still a little apart
			var w: Vector3 = f[1]
			_fan.append([f[0], Quaternion(w, Vector3(w.x * 0.24, 0.10 + 0.22 * maxf(0.0, w.y), 1.0).normalized())])
		if not m.get("steps", []).is_empty():
			_rows = HandLegs.new(skeleton, m.steps)
	_fit_stride()
	body = MeshInstance3D.new()
	body.mesh = _prepare(d.mesh)
	body.skin = skeleton.create_skin_from_rest_transforms()
	skeleton.add_child(body)
	body.skeleton = NodePath("..")
	body.extra_cull_margin = 1.0
	if made != null:
		_guard = GroundGuard.new(skeleton, body.mesh, _by_hand)
	_add_wings()
	set_detail(detail_for_tier())
	var dm := get_node_or_null("/root/DebugMenu")
	if dm != null:
		dm.apply_tune(self)
	_pose(0.0)


func _add_wings() -> void:
	if made != null:                 # its wings are in the mesh, on bones of their own
		set_wing(0.0)
		return
	var path := folder + "/wings.res"
	if not ResourceLoader.exists(path):
		return
	var part = load(path)
	var at := BoneAttachment3D.new()
	at.name = "Wings"
	skeleton.add_child(at)
	at.bone_name = part.bone
	for mesh in part.meshes:
		var w := MeshInstance3D.new()
		w.mesh = Look.with_rest(mesh)
		w.visible = wings_on
		w.extra_cull_margin = 1.0
		at.add_child(w)
		_wings.append(w)
	set_wing(0.0)


var _fan := []
var fan_open := 1.0


## A peacock's fan: 1 up and spread, 0 closed behind it like a train, so it isn't between you and what you're fighting.
func set_fan(v: float) -> void:
	fan_open = clampf(v, 0.0, 1.0)
	for f: Array in _fan:
		skeleton.set_bone_pose_rotation(f[0], Quaternion.IDENTITY.slerp(f[1], 1.0 - fan_open))


var wing_tuck := 0.0            # a hand-shaped pet's broad wings laid flat, for a faint or being carried


## 0 folded, 1 open. Two blend shapes carry it (half, open), so feathers keep their length on the way.
func set_wing(v: float) -> void:
	wing_open = clampf(v, 0.0, 1.0)
	if made != null and _ix.has("wingL"):
		var fold := (1.0 - wing_open) * (0.20 if _by_hand else 0.38)
		_turn_bone("wingL", Vector3(fold * 0.9, 0, fold))
		_turn_bone("wingR", Vector3(fold * 0.9, 0, -fold))
		if wing_tuck > 0.0: # right down along its sides: from up and out to back
			for sd: float in [-1.0, 1.0]:
				var i: int = _ix["wingL" if sd < 0.0 else "wingR"]
				skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i).slerp(Quaternion(Vector3(sd * 0.60, 0.78, 0.18).normalized(), Vector3(sd * 0.30, 0.02, 1.0).normalized()), wing_tuck))
	for w in _wings:
		w.set_blend_shape_value(0, 1.0 - absf(wing_open * 2.0 - 1.0))
		w.set_blend_shape_value(1, maxf(0.0, wing_open * 2.0 - 1.0))


## Open or fold over about a third of a second.
func spread(on: bool) -> void:
	_spread = 1.0 if on else 0.0


## Take the coat off before the body goes: the renderer still asks the body about its materials while it's freed.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(body):
		for i in body.get_surface_override_material_count():
			body.set_surface_override_material(i, null)


func _prepare(m: ArrayMesh) -> ArrayMesh:
	return m if made != null else Look.with_rest(m)         # a grown pet's skin already remembers its rest. beast.gd adds a wound map


## The graphics setting picks how much is drawn: LOW, MEDIUM or FULL.
static func detail_for_tier() -> int:
	var s := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")
	var tier: int = s.get_value("tier") if s != null else 2
	return clampi(tier if tier >= 0 else 1, 0, 2)


func set_detail(n: int) -> void:
	detail = clampi(n, 0, 2)
	if made != null:
		MadePet.dress(body, made.get_meta("made"), mark, detail > 0)
	else:
		Look.dress(body, _wings, folder, mark, detail)


## Walk on the spot: every joint works, nothing travels (the speed test uses it).
var treadmill := false


func go_to(p: Vector3) -> void:
	_goal = Vector3(p.x, 0, p.z)


func walking() -> bool:
	return _goal != null


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_t += dt
	if not is_equal_approx(wing_open, _spread):
		set_wing(move_toward(wing_open, _spread, dt * 3.2))
	var want := 0.0
	var turn := 0.0
	if _goal != null:
		var to: Vector3 = _goal - global_position
		to.y = 0.0
		if to.length() < 0.12:
			_goal = null
		else:
			var a := wrapf(atan2(-to.x, -to.z) - rotation.y, -PI, PI)
			turn = clampf(a * 2.0, -1.0, 1.0)
			rotation.y += turn * turn_speed * dt * minf(1.0, 0.35 + _pace)
			want = clampf(1.15 - absf(a) * 0.7, 0.25, 1.0) * clampf(to.length() / 0.5, 0.45, 1.0)
	if treadmill:
		want = 1.0
	_turn = lerpf(_turn, turn, 1.0 - exp(-6.0 * dt))
	_pace = move_toward(_pace, want, dt * 2.4)
	var go := walk_speed * _pace * dt
	if not treadmill:
		position -= basis.z * go
	walked += go
	_phase = fposmod(_phase + go / _step() * _duty(), 1.0)
	_pose(dt)


## Blends come with short legs and long ones, and a step longer than a leg can reach would slide the foot.
## So the body sinks a little when it walks, as real animals do, and the stride stops at what is left.
func _fit_stride() -> void:
	var need := {}
	for l in LEGS:
		var j := _yz(_rest[l + "0"])
		var ho := _yz(_rest[l + "2"])
		var leg := j.distance_to(_yz(_rest[l + "1"])) + _yz(_rest[l + "1"]).distance_to(ho) - 0.004
		need[l] = [leg, j.x - ho.x, absf(ho.y - j.y)]
		var side: float = minf(absf(ho.y - j.y) + 0.17, leg * 0.8)
		_crouch = clampf(maxf(_crouch, need[l][1] - sqrt(leg * leg - side * side)), 0.0, 0.09)
	_reach_far = 9.0
	for l in need:
		var dy: float = need[l][1] - _crouch
		_reach_far = minf(_reach_far, 2.0 * (sqrt(maxf(0.0, need[l][0] * need[l][0] - dy * dy)) - need[l][2]))


## How far one planted foot travels. At a run the feet leave the ground, so the legs may swing further.
func _step() -> float:
	return maxf(minf(stride, _reach_far) * lerpf(1.0, 2.6, run), 0.05)


func _duty() -> float:
	return lerpf(DUTY, 0.40, run)


func ch(k: String) -> float:
	return pose.get(k, 0.0)


func ch3(k: String) -> Vector3:
	return pose.get(k, Vector3.ZERO)


func _turn_bone(bone: String, rot: Vector3) -> void:
	if _ix.has(bone):
		skeleton.set_bone_pose_rotation(_ix[bone], Quaternion.from_euler(rot))


func _pose(dt: float) -> void:
	if not _fan.is_empty():
		set_fan(fan_open)                    # from its own pose every time: the ground lifts it from there
	var g := _pace
	var w := _phase * TAU
	var breath := sin(_t * 1.9) * (1.0 - g * 0.6)
	# the trunk: a bob twice a step, a little roll, and a bend into the turn
	var sink := _belly_room()
	skeleton.set_bone_pose_position(_ix["hips"], _rest["hips"] + Vector3(sin(w) * 0.010 * g, ((cos(w * 2.0) * 0.010 - 0.016 - _crouch) * g + sin(w) * 0.05 * run) * sink + breath * 0.003, 0) + ch3("body"))
	var gal := sin(w + 0.9) * run * 0.13 * sink                    # a gallop rocks the trunk and flexes the back
	_turn_bone("hips", Vector3(sin(w * 2.0) * 0.015 * g + gal + ch("pitch"), _turn * 0.10 + ch("yaw"), sin(w) * 0.035 * g * (1.0 - run) + ch("roll")))
	_turn_bone("mid", Vector3(breath * 0.008 - gal * 0.9 + ch("arch"), _turn * 0.14 - sin(w) * 0.03 * g + ch("bend"), -sin(w) * 0.03 * g))
	_turn_bone("chest", Vector3(-breath * 0.010 - gal * 0.6 + ch("arch"), _turn * 0.12 + sin(w) * 0.02 * g + ch("bend"), -sin(w) * 0.03 * g))
	# the head looks where it is going, or at whoever is looking at it
	var aim := Vector2(_turn * 0.45, 0.0)
	if look is Vector3 and g < 0.4:
		var p := to_local(look) - (_rest["head"] as Vector3)
		if p.z < 0.6 * p.length():
			aim = Vector2(clampf(atan2(-p.x, -p.z), -1.0, 1.0), clampf(atan2(p.y, Vector2(p.x, p.z).length()), -0.5, 0.45))
	var k := 1.0 - exp(-4.0 * dt) if dt > 0.0 else 1.0
	_aim = _aim.lerp(aim + Vector2(sin(_t * 0.7) * 0.05, sin(_t * 1.1) * 0.02), k)
	var nk := ch3("neck") / 3.0
	for b in ["neck1", "neck2", "head"]:
		var own := ch3("head") if b == "head" else Vector3.ZERO
		_turn_bone(b, Vector3(_aim.y / 3.0 + sin(w * 2.0 + 0.6) * 0.018 * g, _aim.x / 3.0, _aim.x * -0.04) + nk + own)
		var par: String = {"neck1": "chest", "neck2": "neck1", "head": "neck2"}[b]
		skeleton.set_bone_pose_position(_ix[b], ((_rest[b] as Vector3) - (_rest[par] as Vector3)) * (1.0 + ch("stretch")))
	if reach_for is Vector3 and reach_k > 0.0:
		_reach()
	for i in 8:
		var lag := _t * lerpf(1.3, 2.6, g) - i * 0.55
		_turn_bone("tail%d" % i, Vector3(sin(lag * 0.6) * 0.04 + ch("tail") / 8.0, sin(lag) * tail_swing * (0.10 + 0.045 * i) - _turn * 0.05, 0))
	# an ear flicks now and then
	_ear = maxf(0.0, _ear - dt * 4.0)
	if randf() < dt * 0.35:
		_ear = 1.0
	_turn_bone("earL", Vector3(ch("flat"), 0, sin(_ear * PI) * 0.25))
	_turn_bone("earR", Vector3(ch("flat") - g * 0.05, 0, sin(_ear * PI * 2.0) * 0.08))
	for l in LEGS:
		var h: Array = _held.get(l, [Vector3.ZERO, 0.0])
		_held[l] = [hold.get(l, h[0]), move_toward(h[1], 1.0 if hold.has(l) else 0.0, dt * 3.4)]
		_leg(l, g)
	_tail_off_ground()
	if _guard != null:
		_guard.move(dt, global_position.y, reach_k)
	if _arms != null:
		_arms.move(dt, global_position.y)
	if _rows != null:
		_rows.move(_t, _phase, g, run, _step() / _duty(), skeleton.position.y + maxf(0.0, 1.0 - skeleton.basis.y.y), -skeleton.position.y)


## 1 for an animal on legs, 0 for a snake: with its belly on the ground there's nothing to sink into, so it doesn't bob or gallop.
func _belly_room() -> float:
	if made == null:
		return 1.0
	return clampf((minf((_rest["chest"] as Vector3).y, (_rest["hips"] as Vector3).y) - 0.17) / 0.13, 0.0, 1.0)


## A long tail in a crouch would go through the ground: lift it from the root until none of it does, and let it lie back down past the bend.
func _tail_off_ground() -> void:
	if absf(skeleton.basis.y.y) < 0.8:                # rolled over: there is no such thing as under it
		return
	for pass_ in 5:
		var at: Array[Vector3] = []
		for i in 8:
			at.append((skeleton.global_transform * skeleton.get_bone_global_pose(_ix["tail%d" % i])).origin)
		at.append(at[7] + (at[7] - at[6]) * 1.6)         # the rattle, past the last joint
		var up := 0.0
		for i in range(1, 9):
			var far := Vector2(at[i].x - at[0].x, at[i].z - at[0].z).length()
			var under := global_position.y + 0.07 * scale.y - at[i].y
			if under > 0.0:
				up = maxf(up, atan2(at[i].y + under - at[0].y, far) - atan2(at[i].y - at[0].y, far))
		if up <= 0.0:
			return
		for i in 2:
			var ix: int = _ix["tail%d" % i]
			skeleton.set_bone_pose_rotation(ix, skeleton.get_bone_pose_rotation(ix) * Quaternion(Vector3.RIGHT, -minf(up * 0.55, 0.9)))


var _aim := Vector2.ZERO
const MOUTH := Vector3(0, -0.02, -0.16)          # from the head bone to the teeth


## Point the whole neck at `reach_for` and stretch it just enough, so the teeth arrive where the blow lands.
func _reach() -> void:
	var chest := skeleton.global_transform * skeleton.get_bone_global_pose(_ix["chest"])
	var base: Vector3 = (_rest["neck1"] as Vector3) - (_rest["chest"] as Vector3)
	var tip: Vector3 = (_rest["head"] as Vector3) + MOUTH - (_rest["neck1"] as Vector3)
	var want: Vector3 = chest.affine_inverse() * (reach_for as Vector3) - base
	if want.length() < 0.05 or want.z > 0.0:                   # behind it: no neck does that
		return
	var q := Quaternion(tip.normalized(), want.normalized())
	var long := clampf(want.length() / tip.length() - 1.0, 0.0, reach_most)
	var share := {"neck1": 1.0, "neck2": 0.0, "head": 0.0}
	if _by_hand:                                               # hardly any neck: the head can't fold under, and all of what there is bends
		var few := 1.0 - smoothstep(0.16, 0.40, (_rest["head"] as Vector3).distance_to(_rest["neck1"]))
		q = Quaternion.IDENTITY.slerp(q, minf(1.0, deg_to_rad(lerpf(120.0, 58.0, few)) / maxf(q.get_angle(), 0.01)))
		share = {"neck1": 1.0 - 0.55 * few, "neck2": 0.30 * few, "head": 0.25 * few}
	for b: String in ["neck1", "neck2", "head"]:
		var i: int = _ix[b]
		var par: String = {"neck1": "chest", "neck2": "neck1", "head": "neck2"}[b]
		var at: Vector3 = ((_rest[b] as Vector3) - (_rest[par] as Vector3)) * (1.0 + (long if b != "neck1" else 0.0))
		skeleton.set_bone_pose_position(i, skeleton.get_bone_pose_position(i).lerp(at, reach_k))
		skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i).slerp(Quaternion.IDENTITY.slerp(q, share[b]), reach_k))


## Put one foot where the walk wants it, then bend the leg to reach (two bones, in the leg's own plane).
func _leg(l: String, g: float) -> void:
	var j: Vector3 = _rest[l + "0"]
	var kn: Vector3 = _rest[l + "1"]
	var ho: Vector3 = _rest[l + "2"]
	var ft: Vector3 = _rest[l + "3"]
	var u := fposmod(_phase + lerpf(LEGS[l], GALLOP[l], run), 1.0)
	var duty := _duty()
	var along := 0.0
	var lift := 0.0
	var curl := 0.0
	if u < duty:
		along = lerpf(-0.5, 0.5, u / duty)          # planted: slides back exactly as fast as the body goes on
	else:
		var s := (u - duty) / (1.0 - duty)
		along = lerpf(0.5, -0.5, s * s * (3.0 - 2.0 * s))
		lift = sin(s * PI)
		curl = sin(minf(1.0, s * 1.25) * PI)
	var off: float = limp.get(l, 0.0)
	var foot := ft + Vector3(0, maxf(lift * step_height * g * (1.0 + run), off * 0.10), along * _step() * g * (1.0 - off * 0.7)) + ch3("front" if l[0] == "F" else "hind") + (paw.get(l, Vector3.ZERO) as Vector3)
	if ch3("splay").x != 0.0:                                 # feet apart: a braced, wide stance
		foot.x += signf(ft.x) * ch3("splay").x
	if _by_hand:                                              # no paw goes under the floor, however far the body dives
		foot.y = maxf(foot.y, ft.y - skeleton.position.y)
	var fold := curl * g * (0.75 if l[0] == "F" else 0.55)
	var par := skeleton.get_bone_global_pose(skeleton.get_bone_parent(_ix[l + "0"]))
	var top := par * (j - (_rest["chest" if l[0] == "F" else "hips"] as Vector3))
	var aside := Quaternion.IDENTITY                          # a paw that holds on to something leaves the leg's own plane
	if _held[l][1] > 0.0:
		foot = foot.lerp(skeleton.global_transform.affine_inverse() * (_held[l][0] as Vector3), smoothstep(0.0, 1.0, _held[l][1]))
		var to := foot - top
		var flat := Vector3(0, to.y, to.z).normalized() * to.length()
		aside = Quaternion(flat.normalized(), to.normalized())
		foot = top + flat
	var hock := foot + _rx(ho - ft, -fold if l[0] == "F" else -fold * 0.55)
	var a := _yz(kn - j).length()
	var b := _yz(ho - kn).length()
	var d := _yz(hock - top)
	var len := clampf(d.length(), absf(a - b) + 0.01, a + b - 0.002)
	var side := signf(_yz(ho - j).cross(_yz(kn - j)))       # knee or elbow: whichever way it bends at rest
	var knee := d.normalized().rotated(side * acos(clampf((a * a + len * len - b * b) / (2.0 * a * len), -1.0, 1.0))) * a
	var a0 := _yz(kn - j).angle_to(knee)
	var a1 := _yz(ho - kn).angle_to(d.normalized() * len - knee)
	var a2 := _yz(ft - ho).angle_to(_yz(foot - hock))
	var base := par.basis.get_rotation_quaternion().inverse()
	skeleton.set_bone_pose_rotation(_ix[l + "0"], base * aside * _q(a0))
	skeleton.set_bone_pose_rotation(_ix[l + "1"], _q(a1 - a0))
	skeleton.set_bone_pose_rotation(_ix[l + "2"], _q(a2 - a1))
	skeleton.set_bone_pose_rotation(_ix[l + "3"], _q(curl * g * -0.35 - a2))


static func _yz(v: Vector3) -> Vector2:
	return Vector2(v.y, v.z)


static func _q(a: float) -> Quaternion:
	return Quaternion(Vector3.RIGHT, a)


static func _rx(v: Vector3, a: float) -> Vector3:
	return v.rotated(Vector3.RIGHT, a)
