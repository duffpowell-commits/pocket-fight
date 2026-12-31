extends SceneTree
## (The first seventh of an arm is left out of the floor check: it lies against the belly, and goes where the belly goes.)
## How an octopus's arms move in a real fight: how far they go under the floor, how much their skin stretches or squashes,
## and how far any one spot turns in a sixtieth of a second. Needs no picture.
##   godot --headless --path . --script tools/arm_check.gd -- [lead ...]        prints one line a pet and move, then ARM CHECK PASS or FAIL

const Own = preload("res://scripts/pets/my_pet.gd")
const Recipe = Own.Recipe
const Maker = Own.Maker
const Sim = preload("res://scripts/brawl_sim.gd")
const DT := 1.0 / 60.0
const MOVES := ["pounce", "dive", "bite", "strike", "dodge"]
const ALL := ["stand", "walk", "run", "pounce", "dive", "bite", "strike", "dodge", "tossed", "bowled", "hurt", "stun", "down"]

var all_ok := true


static func five() -> Dictionary:
	var r := Recipe.fresh(["fox", "owl", "snake", "deer", "octopus"], "fox", "fox")
	r.merge({"ears": "deer", "eyes": "owl", "horns": "deer", "tail": "snake", "wings": "owl", "arms": "octopus", "back": null}, true)
	return Recipe.clean(r)


## The skin of the arms, bent the way the graphics chip bends it.
class ArmSkin:
	var P := PackedVector3Array()
	var B := PackedInt32Array()
	var W := PackedFloat32Array()
	var ring := PackedInt32Array()              # [first point of a ring, first point of the next ring down the arm]
	var rest := PackedFloat32Array()
	var shown: Array[bool] = []

	func _init(b: Node3D, shapes: RefCounted) -> void:
		var m: ArrayMesh = b.body.mesh
		for i in m.get_surface_count():
			if m.surface_get_name(i) != "claws":
				continue
			var a := m.surface_get_arrays(i)
			var n4: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
			for k in a[Mesh.ARRAY_VERTEX].size():
				if int(a[Mesh.ARRAY_TEX_UV2][k].x / 10.0) == 4:
					P.append(a[Mesh.ARRAY_VERTEX][k])
					for q in 4:
						B.append(a[Mesh.ARRAY_BONES][k * n4 + q])
						W.append(a[Mesh.ARRAY_WEIGHTS][k * n4 + q])
		var back := Transform3D(Own.MadePet.TURN, Vector3.ZERO).affine_inverse()
		for p in P:
			shown.append(Maker.field(shapes, back * p) > 0.0)              # the root of an arm is inside the body, where nobody sees it
		for arm in 8:
			for r in 28:
				ring.append((arm * 29 + r) * 10)
		for r in ring:
			for j in 9:
				rest.append(P[r + j].distance_to(P[r + j + 10]))

	func now(b: Node3D) -> PackedVector3Array:
		var sk: Skeleton3D = b.skeleton
		var M: Array[Transform3D] = []
		for i in sk.get_bone_count():
			M.append(sk.global_transform * sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse())
		var out := PackedVector3Array()
		for k in P.size():
			var v := Vector3.ZERO
			for q in 4:
				if W[k * 4 + q] > 0.0:
					v += (M[B[k * 4 + q]] * P[k]) * W[k * 4 + q]
			out.append(v)
		return out


func _initialize() -> void:
	await process_frame
	Own.path = "user://arm_check.json"
	var leads := OS.get_cmdline_user_args()
	for who in (leads if leads.size() > 0 else PackedStringArray(["five", "fox", "elephant", "snake", "giraffe", "turtle"])):
		var r := five() if who == "five" else Recipe.fresh([who, "octopus" if who != "octopus" else "fox"], who, who)
		r.arms = "octopus"
		for q: Dictionary in measure(root, r):
			all_ok = all_ok and q.ok
			print("%-9s " % who, q.line)
	print("ARM CHECK PASS" if all_ok else "ARM CHECK FAIL")
	root.get_node("Audio").hush()
	await create_timer(0.2).timeout
	quit(0 if all_ok else 1)


## Every move, or the ones asked for: [{"move", "ok", "low" (metres), "line"}]. It uses Own.path, so set that first. (tests/test_made_pets.gd asks too.)
static func measure(root: Node, r: Dictionary, moves := ALL) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	Recipe.store(Recipe.clean(r), Own.path)
	var s := Sim.new()
	root.add_child(s)
	var b: Node3D = s.pet.b
	var skin := ArmSkin.new(b, Maker.build(Recipe.clean(r)).shapes)
	for move: String in moves:
		s.reset(); s._pause = 99.0; s.boar.at = Vector3.ZERO; s.boar.face = 0.0; s.t.boar_turn = 0.0; s.t.boar_speed = 0.0
		s.pet.at = Vector3(0, 0, -2.4); s.pet.face = PI
		for i in 12: s.step(DT)
		if move in MOVES: s.press(move)
		var low := 9.0; var low_at := 0; var long := 0.0; var short := 0.0; var turn := 0.0; var turn_at := 0; var was := PackedVector3Array(); var far := 0.0; var where := [0, 0, 0]; var when := [0, 0]
		for t in 96:
			if move in MOVES:
				s.step(DT)
				s.events.clear()
			else:
				if move == "down" or move in ["tossed", "bowled", "hurt", "stun"]:
					b.move = move if t < 50 else ""
					b.phase = "live" if t < 50 else "rest"
				b.drive(DT, {"walk": 0.9, "run": 3.0}.get(move, 0.0), 0.6 if move == "walk" else 0.0)
			var v := skin.now(b)
			for i in v.size():
				if skin.shown[i] and i % 290 >= 40 and v[i].y - b.global_position.y < low: low = v[i].y - b.global_position.y; low_at = t; where[0] = i
			var e := 0
			for q in skin.ring:
				for j in 9:
					var k: float = v[q + j].distance_to(v[q + j + 10]) / b.size / skin.rest[e]
					e += 1
					if not skin.shown[q + j]: continue
					far = maxf(far, absf(k - 1.0) * skin.rest[e - 1])
					if k - 1.0 > long: long = k - 1.0; where[1] = q + j; when[0] = t
					if 1.0 - k > short: short = 1.0 - k; where[2] = q + j; when[1] = t
			var dir := PackedVector3Array()
			var back: Basis = b.global_basis.orthonormalized().inverse()
			for q in skin.ring: if skin.shown[q] and skin.shown[q + 4]: dir.append(back * (v[q + 10] + v[q + 13] + v[q + 16] - v[q] - v[q + 3] - v[q + 6]).normalized())
			for i in was.size():
				var a := rad_to_deg(was[i].angle_to(dir[i]))
				if a > turn: turn = a; turn_at = t
			was = dir
		var ok := low > -0.004 and low < 1.0
		rows.append({"move": move, "ok": ok, "low": low, "line": "%-7s lowest %7.1f mm (tick %2d)  stretch %4.1f%%  squash %4.1f%% (%.0f mm at most)  fastest turn %4.1f deg (tick %2d)  %s" % [move, low * 1000.0, low_at, long * 100.0, short * 100.0, far * 1000.0, turn, turn_at, "ok" if ok else "UNDER THE FLOOR"] + "  arm.ring low %s stretch %s @%d squash %s @%d" % [_spot(where[0]), _spot(where[1]), when[0], _spot(where[2]), when[1]]})
	s.free()
	Own.let_go()
	return rows


static func _spot(i: int) -> String:
	return "%d.%d" % [i / 290, (i % 290) / 10]
