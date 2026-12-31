extends RefCounted
## The rows of little legs on a hand-shaped pet (a centipede's, a scorpion's). Each has three joints of its own. They step in a wave from back to
## front, three quick steps to each one of the big legs, and curl up when the animal is off its feet.
##   var r := HandLegs.new(skeleton, rest, steps)      steps = hand_maker.gd build().steps
##   r.move(t, phase, pace, run, stride)               after the body has its pose (pet_3d.gd)

const TURN := Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0))
const QUICK := 3.0
var _sk: Skeleton3D
var _legs: Array = []


func _init(sk: Skeleton3D, steps: Array) -> void:
	_sk = sk
	for q: Dictionary in steps: _legs.append({"bone": q.bone, "par": q.par, "wave": q.wave, "sd": q.sd, "trail": q.trail, "at": q.at.map(func(p: Vector3) -> Vector3: return TURN * p)})


func move(t: float, phase: float, pace: float, run: float, stride: float, air: float, floor_: float) -> void:
	var duty := lerpf(0.66, 0.50, run); var far := stride * duty / QUICK
	for q: Dictionary in _legs:
		var at: Array = q.at; var b: int = q.bone; var par := _sk.get_bone_global_pose(q.par); var tip := par.basis.orthonormalized().y.y; var up := smoothstep(0.75, 0.35, tip); up = maxf(up, smoothstep(0.04, 0.16, air))
		if q.trail or up > 0.99: # the long back pair feels about behind it; a leg with no ground under it curls in against the belly and paddles
			var w: float = t * (1.7 + 7.0 * up) + q.wave * 9.0 + (0.0 if q.sd > 0.0 else 1.4)
			for j in 3: _sk.set_bone_pose_rotation(b + j, Quaternion.from_euler(Vector3(sin(w) * 0.10, sin(w * 0.7) * 0.16, q.sd * up * [1.45, 0.50, 0.35][j])))
			_out_of_the_ground(b, par, at, floor_)
			continue
		var rest := _sk.get_bone_global_rest(q.par); var top: Vector3 = par * (rest.affine_inverse() * (at[0] as Vector3)); var u := fposmod(phase * QUICK + q.wave * 1.55 + (0.5 if q.sd < 0.0 else 0.0), 1.0); var along := 0.0; var lift := 0.0
		if u < duty: along = lerpf(-0.5, 0.5, u / duty)
		else: var s := (u - duty) / (1.0 - duty); along = lerpf(0.5, -0.5, s * s * (3.0 - 2.0 * s)); lift = sin(s * PI)
		var toe: Vector3 = at[3] + Vector3(0, lift * (0.045 + 0.055 * at[0].y) * pace * (1.0 + 0.5 * run), along * far * pace)
		if up > 0.0: toe = toe.lerp(par * (rest.affine_inverse() * (at[3] as Vector3)), up)
		_reach(b, par, rest, at, top, toe)


## Whichever joint is lowest: the whole leg turns up from its root until that's on the floor.
func _out_of_the_ground(b: int, par: Transform3D, at: Array, floor_: float) -> void:
	for again in 3:
		var top := _sk.get_bone_global_pose(b).origin; var last := _sk.get_bone_global_pose(b + 2); var low := Vector3(0, 9, 0)
		for p: Vector3 in [_sk.get_bone_global_pose(b + 1).origin, last.origin, last * ((at[3] as Vector3) - (at[2] as Vector3))]: if p.y < low.y: low = p
		var under := floor_ + 0.02 - low.y; var way := Vector3(low.x - top.x, 0, low.z - top.z)
		if under <= 0.0 or way.length() < 0.01: return
		var up := Basis(way.normalized().cross(Vector3.UP), minf(0.9, under / way.length())); var p := par.basis.orthonormalized(); _sk.set_bone_pose_rotation(b, (p.inverse() * up * p).get_rotation_quaternion() * _sk.get_bone_pose_rotation(b))


## Three pieces to a toe: the last keeps its slant, the first two bend to meet it, knee always up and out.
func _reach(first: int, par: Transform3D, rest: Transform3D, at: Array, top: Vector3, toe: Vector3) -> void:
	var a: Vector3 = at[0]; var b: Vector3 = at[1]; var c: Vector3 = at[2]; var d: Vector3 = at[3]; var l0 := a.distance_to(b); var l1 := b.distance_to(c); var ank := toe + (c - d); var v := ank - top; var n := clampf(v.length(), absf(l0 - l1) + 0.01, l0 + l1 - 0.004); var way := v.normalized() if v.length() > 0.001 else Vector3.DOWN; ank = top + way * n
	var pole := b - (a + c) * 0.5; pole = pole - way * pole.dot(way); pole = pole.normalized() if pole.length() > 0.001 else Vector3.UP; var x := (l0 * l0 + n * n - l1 * l1) / (2.0 * n); var kn := top + way * x + pole * sqrt(maxf(0.0, l0 * l0 - x * x)); toe = ank + (toe - ank).normalized() * c.distance_to(d) if toe.distance_to(ank) > 0.001 else ank + (d - c)
	var from := par.basis.orthonormalized(); var was := rest.basis.orthonormalized(); var g0 := Basis(_between(b - a, kn - top)); var g1 := Basis(_between(c - b, ank - kn)); var g2 := Basis(_between(d - c, toe - ank))
	_sk.set_bone_pose_rotation(first, (from.inverse() * g0 * was).get_rotation_quaternion()); _sk.set_bone_pose_rotation(first + 1, (g0.inverse() * g1).get_rotation_quaternion()); _sk.set_bone_pose_rotation(first + 2, (g1.inverse() * g2).get_rotation_quaternion())


static func _between(a: Vector3, b: Vector3) -> Quaternion:
	a = a.normalized(); b = b.normalized()
	if a.dot(b) < -0.9995: return Quaternion(a.cross(Vector3.RIGHT if absf(a.x) < 0.8 else Vector3.UP).normalized(), PI)
	return Quaternion(a, b)
