extends RefCounted
## An octopus's arms, moved live: each one hangs on the chest by its root and lies along the ground on joints of its own.
## Where the chest carries an arm down, it slides out along the floor. In a leap or a quick turn the arms trail behind.
## Nothing stretches: a joint only ever turns, and at rest every arm lies the way it was drawn.
##   var rig := ArmRig.new(skeleton, data.get_meta("made").limbs)
##   rig.move(dt, floor_height)      after the rest of the body has its pose (pet_3d.gd)

const CATCH := [22.0, 9.0]       # how quickly an arm follows the body, 1/s: at its root, at its tip
const DRAG := 0.16               # how much the air pulls on it, per metre a second
const DRAG_MOST := 0.7
const AHEAD := 0.09              # seconds before the body comes down that the arms start spreading for it
const FALLING := 2.0             # metres a second; slower than this is a crouch
const DOWN := 3                  # this many pieces come down from the chest; the rest of the arm lies on the floor
const EVEN := [1.5, 1.25, 1.1]   # they share the way down: none drops more than this much of its share, so no joint folds
const FAR := 1.5                 # further than this in one frame isn't moving, it's being put somewhere

var _sk: Skeleton3D
var _chest := 0
var _arms: Array[Dictionary] = []
var _last := Vector3.INF         # where the chest was
var _wind := Vector3.ZERO
var _yaw := 0.0
var _fall := 0.0                 # how fast it's coming down


func _init(sk: Skeleton3D, limbs: Array) -> void:
	_sk = sk
	for l: Dictionary in limbs:
		var at: PackedVector3Array = l.at                  # joints, then the tip, on the resting skeleton
		var dirs := PackedVector3Array()
		var long := PackedFloat32Array()
		for j in at.size() - 1:
			long.append(at[j].distance_to(at[j + 1]))
			dirs.append((at[j + 1] - at[j]) / long[j])
		_chest = sk.get_bone_parent(l.bone)
		_arms.append({"bone": l.bone, "root": at[0] - sk.get_bone_global_rest(_chest).origin, "dirs": dirs, "long": long, "r": l.r,
			"ways": _flat(at), "now": dirs.duplicate()})


## `ground` is the height of the floor in the world.
func move(dt: float, ground: float) -> void:
	var chest := _sk.global_transform * _sk.get_bone_global_pose(_chest)
	var size := chest.basis.x.length()
	var turn := chest.basis.orthonormalized()
	var level := Basis(Vector3.UP, atan2(turn.z.x, turn.z.z)) if absf(turn.z.y) < 0.95 else Basis(Vector3.UP, _yaw)
	_yaw = level.get_euler().y
	var jump := chest.origin - _last
	var snap := dt <= 0.0 or not _last.is_finite() or jump.length() > FAR * size
	_wind = Vector3.ZERO if snap else _wind.lerp((jump / dt * -DRAG / size).limit_length(DRAG_MOST), 1.0 - exp(-14.0 * dt))
	_fall = 0.0 if snap else lerpf(_fall, maxf(0.0, -jump.y / dt / size - FALLING), 1.0 - exp(-30.0 * dt))
	_last = chest.origin
	for a in _arms:
		var dirs: PackedVector3Array = a.dirs
		var now: PackedVector3Array = a.now
		var n := dirs.size()
		var p: Vector3 = chest * (a.root as Vector3)
		var up := maxf(0.0, ground + (a.r as PackedFloat32Array)[0] * size - p.y)       # a belly pressed to the ground: the root rides up inside it
		p.y += up
		_sk.set_bone_pose_position(a.bone, a.root if up == 0.0 else chest.affine_inverse() * p)
		var ways: PackedVector3Array = a.ways
		var above := turn
		var long: PackedFloat32Array = a.long
		var r: PackedFloat32Array = a.r
		var soon := p.y - _fall * AHEAD * size                   # where the root will be in a moment
		var left := 0.0
		for j in DOWN:
			left += long[j]
		for j in n:
			var tipward := float(j) / (n - 1)
			var d := (turn * dirs[j] + _wind * lerpf(0.25, 1.0, tipward)).normalized()
			var share := (ground + r[j + 1] * size - soon) / (long[j] * size)
			if j < DOWN:
				share = maxf(share, minf(0.0, (ground + r[DOWN] * size - soon) / (left * size)) * EVEN[j])
				left -= long[j]
			d = _up_to(d, clampf(share, -1.0, 0.0 if j < DOWN else 0.5), level * ways[j])
			if not snap:
				d = now[j].slerp(d, 1.0 - exp(-lerpf(CATCH[0], CATCH[1], tipward) * dt)) if now[j].dot(d) > -0.99 else d
			# whatever else: the end of this piece stays its own thickness off the floor
			d = _up_to(d, clampf((ground + r[j + 1] * size - p.y) / (long[j] * size), -1.0, 0.92), level * ways[j])
			now[j] = d
			p += d * long[j] * size
			soon += d.y * long[j] * size
			var way := turn * dirs[j]
			var here := (Basis(Quaternion(way, d)) if way.dot(d) > -0.9999 else Basis(ways[j].cross(Vector3.UP).normalized(), PI)) * turn
			_sk.set_bone_pose_rotation(a.bone + j, (above.inverse() * here).get_rotation_quaternion())
			above = here
		a.now = now


## `d`, or the nearest way to it that rises at least `least`: what it can't go down, it goes sideways.
static func _up_to(d: Vector3, least: float, way: Vector3) -> Vector3:
	if d.y >= least:
		return d
	return (Vector3(d.x, 0, d.z) + way * minf(1.0, (least - d.y) * 5.0)).normalized() * sqrt(1.0 - least * least) + Vector3(0, least, 0)


## Which way each piece runs along the ground. The ones that come down from the chest go together, so flattening them folds nothing.
static func _flat(at: PackedVector3Array) -> PackedVector3Array:
	var to := PackedVector3Array()
	for j in at.size() - 1:
		var d := at[DOWN] - at[0] if j < DOWN else at[j + 1] - at[j]
		to.append(Vector3(d.x, 0, d.z).normalized())
	return to
