extends RefCounted
## Keeps a made pet out of the ground: any blend can have a long neck, a trunk, horns, big wings or a tail, and any move can bring
## them down. A neck, wing or tail that would go under lifts from its root by just enough, and settles back after. One lying on its side
## lies on the ground, however wide it is.
##   var g := GroundGuard.new(skeleton, body.mesh)
##   g.move(dt, floor_height)      after the rest of the body has its pose (pet_3d.gd)

const TRUNK := ["hips", "mid", "chest"]
const LIFTS := [["neck1", "neck2", "head"], ["wingL"], ["wingR"], ["tail0", "tail1", "tail2", "tail3", "tail4", "tail5", "tail6", "tail7"]]      # each turns at its first bone
const PRESS := 0.015             # metres of fur or belly may press into the grass
const MOST := 1.6                # radians one may lift
const LET_GO := 6.0              # how fast it settles back, 1/s

var _sk: Skeleton3D
var _hips := 0
var _always := false             # a hand-shaped pet can stand up in front and lie down behind: its belly is watched whichever way up it is
var _trunk: Array = []           # [bone, its outermost skin in its own space, how far out that is]
var _lifts: Array = []           # [first bone, bones as above, how far it's lifted now, about which line]


func _init(sk: Skeleton3D, mesh: ArrayMesh, always := false) -> void:
	_sk = sk
	_always = always
	_hips = sk.find_bone("hips")
	var ways := PackedVector3Array()
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if x != 0 or y != 0 or z != 0:
					ways.append(Vector3(x, y, z).normalized())
	var want := {}                             # bone -> the outermost skin it carries, one point a way
	var trunk: Array = TRUNK + (["FL0", "FR0", "HL0", "HR0"] if always else [])
	var lifts: Array = LIFTS.duplicate()
	for i in 7:                                # a peacock's fan, piece by piece
		if sk.find_bone("fan%d" % i) >= 0:
			lifts.append(["fan%d" % i])
	for list: Array in [trunk] + lifts:
		for name: String in list:
			var at := PackedVector3Array()
			at.resize(ways.size())
			want[sk.find_bone(name)] = at
	for i in mesh.get_surface_count():
		if not mesh.surface_get_name(i) in ["body", "claws"]:
			continue
		var a := mesh.surface_get_arrays(i)
		var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var B: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var W: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		for k in range(0, P.size(), 3):
			var q := k * 4
			for j in range(k * 4 + 1, k * 4 + 4):
				if W[j] > W[q]:
					q = j
			if not want.has(B[q]):
				continue
			var p := P[k] - sk.get_bone_global_rest(B[q]).origin
			var at: PackedVector3Array = want[B[q]]
			for w in ways.size():
				if p.dot(ways[w]) > at[w].dot(ways[w]):
					at[w] = p
			want[B[q]] = at
	_trunk = _all(want, trunk)
	for list: Array in lifts:
		_lifts.append([sk.find_bone(list[0]), _all(want, list), 0.0, Vector3.RIGHT])


func _all(want: Dictionary, names: Array) -> Array:
	var out: Array = []
	for name: String in names:
		var bone := _sk.find_bone(name)
		var at := PackedVector3Array()
		var far := 0.0
		for p: Vector3 in want[bone]:
			if p != Vector3.ZERO and not p in at:
				at.append(p)
				far = maxf(far, p.length())
		if not at.is_empty():
			out.append([bone, at, far])
	return out


## `hold` 0..1: how much its teeth are going for something, so the neck leaves the head where the blow lands.
func move(dt: float, ground: float, hold: float) -> void:
	_lie(ground)
	for i in _lifts.size():
		_lift(_lifts[i], dt, ground, 1.0 - hold if i == 0 else 1.0)


## Rolled onto its side, its ribs carry it: up by as much as they'd be under.
func _lie(ground: float) -> void:
	if not _always and (_sk.global_transform * _sk.get_bone_global_pose(_hips)).basis.orthonormalized().y.y > 0.75:
		return
	var low := ground
	for p in _near(_trunk, ground):
		low = minf(low, p.y + (PRESS if _always else 0.0))
	if low < ground:
		_sk.set_bone_pose_position(_hips, _sk.get_bone_pose_position(_hips) + _sk.global_basis.inverse() * Vector3(0, ground - low, 0))


func _lift(l: Array, dt: float, ground: float, share: float) -> void:
	var root: int = l[0]
	var from := _near(l[1], ground)
	if from.is_empty() and l[2] < 0.002:
		return
	var top := (_sk.global_transform * _sk.get_bone_global_pose(root)).origin
	var low := Vector3.ZERO                    # from the root to the lowest of it
	for i in from.size():
		from[i] -= top
		if from[i].y < low.y:
			low = from[i]
	var way := Vector3(low.x, 0, low.z)
	var axis: Vector3 = (l[3] if way.length() < 0.01 else way.normalized().cross(Vector3.UP))
	l[3] = axis
	var need := 0.0
	for pass_ in 4:
		var more := 0.0
		var turned := Basis(axis, need)
		for p in from:
			var at := turned * p
			var under := ground - at.y - top.y
			if under > PRESS:
				more = maxf(more, under / maxf(0.15, Vector2(at.x, at.z).length()))
		if more <= 0.0:
			break
		need = minf(MOST, need + more)
	l[2] = maxf(need, lerpf(l[2], 0.0, 1.0 - exp(-LET_GO * dt)) if dt > 0.0 else need) * share
	if l[2] < 0.002:
		return
	var par := (_sk.global_transform * _sk.get_bone_global_pose(_sk.get_bone_parent(root))).basis.orthonormalized()
	_sk.set_bone_pose_rotation(root, (par.inverse() * Basis(axis, l[2]) * par).get_rotation_quaternion() * _sk.get_bone_pose_rotation(root))


## The skin of these bones, in the world, for the ones low enough to matter. Mostly none: a glance at each bone settles it.
func _near(bones: Array, ground: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var world := _sk.global_transform
	var size := world.basis.x.length()
	for b: Array in bones:
		var t := world * _sk.get_bone_global_pose(b[0])
		if t.origin.y - (b[2] as float) * size > ground:
			continue
		out.append_array(t * (b[1] as PackedVector3Array))
	return out
