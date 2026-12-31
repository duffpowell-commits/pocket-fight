extends Node3D
## Your person, as the player made them (scripts/people/wardrobe.gd), or one of the four they can start from. The four are locked: "Yes, that's it"
## (Duff, Dec 30 2026). Put together from parts made on the art branch (docs/people/source/wardrobe.py), which all fit each other. Walks beside
## the pet, and stands back from its fights. Every joint is moved by code, so anybody can wear any walk.

const Look = preload("res://scripts/look.gd")
const Pet = preload("res://scripts/pet_3d.gd")
const Wardrobe = preload("res://scripts/people/wardrobe.gd")
const Part = preload("res://scripts/people/person_part.gd")
const Bones = preload("res://scripts/people/people_bones.gd")
const COAT := preload("res://shaders/person.gdshader")
const FACE := preload("res://shaders/person_face.gdshader")
const WHO := Wardrobe.FROM
const PARTS := "res://assets/people/parts/"
## What a bigger body changes about how somebody stands. hang: they were sculpted with their arms a little out, and this lets them hang, short of the
## hips; out, front, up: where a hand finds the side or the front of the body; feet: how much wider they stand. Metres and radians.
const BODY := {
	"slim": {"hang": 0.34, "out": 0.0, "front": 0.0, "up": 0.0, "feet": 0.0},
	"average": {"hang": 0.28, "out": 0.026, "front": 0.032, "up": 0.015, "feet": 0.006},
	"curvy": {"hang": 0.23, "out": 0.046, "front": 0.022, "up": 0.015, "feet": 0.006},
	"broad": {"hang": 0.33, "out": 0.018, "front": 0.018, "up": 0.0, "feet": 0.018},
	"heavy": {"hang": 0.10, "out": 0.074, "front": 0.080, "up": 0.090, "feet": 0.026},
}
## How each of them stands when there's nowhere to go (Duff's coordinator, Dec 30 2026: "a pose of their own each"). `on` is the leg that carries
## the weight, L or R. Feet: out to the side, ahead, and how far the toes turn out. Hands: nothing (it hangs), or where the wrist goes, from the hips:
## out to its side, up, ahead; then which way the elbow points, and how the hand is turned.
const STANCE := {
	"ponytail": {"on": "L", "hip": 0.030, "roll": 0.075, "head": 0.05, "turn": 0.10, "L": [0.075, -0.01, 0.12], "R": [0.150, 0.075, 0.42],
		"handR": [Vector3(0.158, 0.085, 0.005), Vector3(1.0, 0.1, -0.55), Vector3(0.3, 0.0, 0.9)]},
	"locs": {"on": "R", "hip": 0.026, "roll": 0.055, "head": -0.05, "turn": -0.08, "L": [0.165, 0.045, 0.38], "R": [0.095, -0.02, 0.18],
		"handL": [Vector3(0.138, -0.030, 0.030), Vector3(0.9, 0.0, -0.8), Vector3(0.0, 0.0, 0.2)], "handR": [Vector3(0.138, -0.030, 0.030), Vector3(0.9, 0.0, -0.8), Vector3(0.0, 0.0, 0.2)]},
	"bob": {"on": "R", "hip": 0.022, "roll": 0.055, "head": 0.07, "turn": 0.06, "L": [0.090, 0.060, 0.10], "R": [0.080, -0.02, 0.20],
		"handL": [Vector3(0.030, 0.010, 0.165), Vector3(1.0, -0.2, -0.5), Vector3(0.1, 0.5, 0.5)], "handR": [Vector3(0.030, -0.005, 0.185), Vector3(1.0, -0.2, -0.5), Vector3(0.1, 0.5, 0.5)]},
	"waves": {"on": "L", "hip": 0.032, "roll": 0.070, "head": -0.04, "turn": -0.14, "L": [0.085, -0.02, 0.15], "R": [0.170, 0.060, 0.45],
		"handL": [Vector3(0.130, -0.028, 0.026), Vector3(0.9, 0.0, -0.8), Vector3(0.0, 0.0, 0.2)]},
}

var style := ""                  # one of the four, or "" for the player's own
var design := {}                 # what they're wearing now
var face := 0.0
var speed := 0.0
var detail := -1                 # -1 = whatever this phone was given
var look: Variant = null         # a point in the world to look at, or null
var kneel := 0.0                 # 0 standing, 1 down on one knee (walk_home.gd)
var arms := 0.0                  # 0 at their sides, 1 held out in front, with somebody in them
var arms_low := 0.0              # 1 = reaching down for what's on the ground
var skeleton: Skeleton3D
var parts := {}                  # slot -> MeshInstance3D: face hair ears earrings glasses base top pants shoes
var _ix := {}
var _t := 0.0
var _rests := -1.0                # how much of its standing pose it's in; under 0 = not posed yet
var _phase := 0.0
var _head := Vector2.ZERO
var _sway := Vector2.ZERO
var _was := Vector3.INF
var _tilt := 0.0


func _ready() -> void:
	_t = randf() * 10.0
	dress(Wardrobe.start(style) if style in WHO else Wardrobe.mine())


## Put this person together. Changing only a color or one part leaves the rest as it is, so it's quick enough to do on a tap.
func dress(d: Dictionary) -> void:
	d = Wardrobe.clean(d)
	var build := WHO.find(d.from)
	var head := WHO.find(d.face)
	var size: int = Wardrobe.SIZES.keys().find(d.size)
	var b: Bones = load(PARTS + "bones.res")
	if skeleton == null or design.is_empty() or design.from != d.from or design.hair != d.hair or design.size != d.size:
		if skeleton != null:
			_undress()
			skeleton.free()
		parts.clear()
		_ix.clear()
		skeleton = Skeleton3D.new()
		add_child(skeleton)
		for i in b.names.size():
			skeleton.add_bone(b.names[i])
			_ix[b.names[i]] = i
		for i in b.names.size():
			var p := b.parents[i]
			var at := _joint(b, build, size, i) - (_joint(b, build, size, p) if p >= 0 else Vector3.ZERO)
			if p >= 0:
				skeleton.set_bone_parent(i, p)
			skeleton.set_bone_rest(i, Transform3D(Basis(), at))
			skeleton.set_bone_pose_position(i, at)
	var tall: float = Wardrobe.HOW_TALL[d.height]
	skeleton.scale = Vector3.ONE * b.scale[build] * tall
	skeleton.set_bone_pose_scale(_ix["head"], Vector3.ONE * pow(tall, -0.45))       # a tall person's head isn't that much bigger
	design = d
	var bare: bool = not d.hair in Wardrobe.COVERS_EARS
	_put_on("face", "head_" + d.face, 0, size)
	_put_on("hair", "hair_" + d.hair, head)
	_put_on("ears", "ears" if bare else "", head)
	_put_on("earrings", d.earrings if bare and d.earrings != "none" else "", head)
	_put_on("glasses", "glasses_" + d.glasses if d.glasses != "none" else "", head)
	_put_on("base", "base", build, size)
	_put_on("top", "top_" + d.top, build, size)
	_put_on("pants", "pants_" + d.pants, build, size)
	_put_on("shoes", "shoes_" + d.shoes, build, size)
	for slot: String in parts:
		_color(slot)
	set_detail(detail if detail >= 0 else Pet.detail_for_tier())
	pose(0.0)


static func _joint(b: Bones, build: int, size: int, i: int) -> Vector3:
	return b.at[build][i] + (b.sizes[size - 1][i] if size > 0 else Vector3.ZERO)


func _put_on(slot: String, part: String, fit: int, size := 0) -> void:
	var m: MeshInstance3D = parts.get(slot)
	var is_ := "%s:%d:%d" % [part, fit, size]
	if m != null and m.get_meta("is") == is_:
		return
	if m != null:
		m.set_surface_override_material(0, null)
		m.free()
		parts.erase(slot)
	if part == "":
		return
	var p: Part = load(PARTS + part + ".res")
	m = MeshInstance3D.new()
	m.name = slot
	m.set_meta("is", is_)
	m.set_meta("part", part)
	m.mesh = p.cut(fit, size)
	m.skin = skeleton.create_skin_from_rest_transforms()
	skeleton.add_child(m)
	m.skeleton = NodePath("..")
	m.extra_cull_margin = 0.5
	var coat := ShaderMaterial.new()
	coat.shader = FACE if slot == "face" else COAT
	if slot == "hair":
		coat.set_shader_parameter("marks_tex", load(PARTS + "hair.png"))
	elif slot in ["base", "top", "pants", "shoes"]:
		coat.set_shader_parameter("marks_tex", load(PARTS + part + ".png"))
	coat.set_shader_parameter("dots", 1.0 if slot in ["base", "top", "pants", "shoes"] else 0.0)
	m.set_surface_override_material(0, coat)
	parts[slot] = m


func _color(slot: String) -> void:
	var m: ShaderMaterial = (parts[slot] as MeshInstance3D).get_surface_override_material(0)
	var part: String = (parts[slot] as MeshInstance3D).get_meta("part")
	var d := design
	var skin: Array = Wardrobe.SKIN[d.skin]
	var hair: Array = Wardrobe.HAIR_COLOR[d.hair_color]
	if slot == "face":
		for t: String in ["a", "b"]:
			m.set_shader_parameter("eyes_" + t, load("%seyes_%s_%s.png" % [PARTS, d.eyes, t]))
		m.set_shader_parameter("mouth_tex", load("%smouth_%s.png" % [PARTS, d.face]))
		m.set_shader_parameter("marks_tex", load(PARTS + "marks.png"))
		m.set_shader_parameter("stubble_tex", load(PARTS + "stubble.png"))
		var eye: Array = Wardrobe.EYE_COLOR[d.eye_color]
		for c: Array in [["skin", skin[0]], ["shade", skin[1]], ["lip", skin[2]], ["hair", hair[0]], ["brow", hair[2]], ["iris", eye[0]], ["iris2", eye[1]]]:
			m.set_shader_parameter(c[0], _rgb(Color(c[1])))
		m.set_shader_parameter("freckles", float(d.freckles))
		m.set_shader_parameter("stubble", float(d.stubble))
		m.set_shader_parameter("line_", (load(PARTS + "bones.res") as Bones).hairlines[d.hair])
		return
	var cols := PackedVector3Array()
	if slot == "hair":
		cols = PackedVector3Array([_rgb(Color(hair[0])), _rgb(Color(hair[1])), _rgb(Color(Wardrobe.PLAIN.gold))])
	else:
		for n: String in (load(PARTS + part + ".res") as Part).cols:
			cols.append(_rgb(Wardrobe.color(d, part, n)))
	cols.resize(12)
	m.set_shader_parameter("cols", cols)


static func _rgb(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## 0 LOW, 1 MEDIUM, 2 FULL, like the animals.
func set_detail(n: int) -> void:
	detail = n
	for slot: String in parts:
		var m: ShaderMaterial = (parts[slot] as MeshInstance3D).get_surface_override_material(0)
		if slot != "face":
			m.set_shader_parameter("detail", n)
		m.next_pass = null
		if n > 0:
			m.next_pass = Look.line(0.0040)
			(m.next_pass as ShaderMaterial).set_shader_parameter("by_color", true)     # thin round the eyes, nose and mouth


## In the Forest they walk where your pet goes, and sometimes that's between it and you: they break up into dots like a tree does, so you always
## see what it's doing. `a` and `b` are the places to keep in sight.
func open_to(a: Vector3, b: Vector3) -> void:
	for slot: String in parts:
		var m := (parts[slot] as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
		while m != null:
			m.set_shader_parameter("see_a", a)
			m.set_shader_parameter("see_b", b)
			m.set_shader_parameter("see_r", 0.45)
			m.set_shader_parameter("see_stop", 0.45)
			if m.shader == Look.LINE:
				m.set_shader_parameter("near_too", true)
			m = m.next_pass as ShaderMaterial


## Take the coat off before the body goes: the renderer still asks the body about its materials while it's freed.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_undress()


func _undress() -> void:
	for m: Variant in parts.values():
		if is_instance_valid(m):
			(m as MeshInstance3D).set_surface_override_material(0, null)


## Walk toward `to`, not closer than `gap`, at the pet's pace or a bit faster when it's behind.
func follow(to: Vector3, look_: Vector3, gap: float, top: float, dt: float) -> void:
	var d := to - position
	d.y = 0.0
	var want := clampf((d.length() - gap) * 1.6, 0.0, top) if d.length() > gap + (0.0 if speed > 0.1 else 0.5) else 0.0
	speed = move_toward(speed, want, dt * 9.0)
	if speed > 0.05 and d.length() > 0.01:
		position += d.normalized() * minf(speed * dt, d.length())
	var aim := d if speed > 0.25 else look_ - position
	if aim.length() > 0.1:
		face = lerp_angle(face, atan2(-aim.x, -aim.z), 1.0 - exp(-7.0 * dt))
	rotation.y = face
	look = look_ + Vector3(0, 0.6, 0)
	pose(dt)


func pose(dt: float) -> void:
	if skeleton == null:
		return
	_t += dt
	_tilt = 0.0
	var run := clampf((speed - 2.0) / 2.5, 0.0, 1.0)
	_phase = fposmod(_phase + speed * dt / lerpf(1.35, 2.5, run), 1.0)
	dt = absf(dt)                    # stepping back plays the walk backwards; everything that eases still goes forward
	var k := clampf(speed / 1.2, 0.0, 1.0)
	var w := _phase * TAU
	var breath := sin(_t * 1.7)
	# the hips rise over each planted foot, shift onto it, and turn with the stride; the chest turns the other way
	var bob := -cos(w * 2.0) * lerpf(0.016, 0.045, run) * k
	_put("hips", Vector3(sin(w) * 0.018 * k * (1.0 - run), bob - 0.012 * k - 0.030 * run, 0))
	_turn("hips", Vector3(-0.03 * k - 0.12 * run, sin(w) * 0.10 * k, sin(w) * 0.035 * k))
	_turn("spine", Vector3(-0.02 * k - 0.05 * run, -sin(w) * 0.09 * k, -sin(w) * 0.025 * k))
	_turn("chest", Vector3(breath * 0.010 - 0.02 * run, -sin(w) * 0.12 * k, sin(_t * 0.6) * 0.008 * (1.0 - k)))
	for side: Array in [["L", 0.0, 1.0], ["R", PI, -1.0]]:
		var p: float = w + side[1]
		var out: float = side[2]
		# a leg swings ahead with the knee bent, lands almost straight, and goes back carrying the weight
		var swing := sin(p) * lerpf(0.42, 0.85, run) * k
		var lift := maxf(0.0, cos(p))                       # on its way forward
		_turn("leg%s0" % side[0], Vector3(swing + 0.06 * k + lift * 0.22 * k * (1.0 + run), 0, out * 0.02))
		var knee := (0.12 + lift * lerpf(0.85, 1.55, run)) * k + 0.02
		_turn("leg%s1" % side[0], Vector3(-knee, 0, 0))
		_turn("leg%s2" % side[0], Vector3(clampf(knee - swing - 0.10 * k, -0.5, 0.6) * 0.75 * k - maxf(0.0, -sin(p)) * maxf(0.0, -cos(p)) * 0.5 * k, 0, 0))
		# arms go against the legs, and bend as it speeds up
		_turn("arm%s0" % side[0], Vector3(-sin(p) * lerpf(0.42, 0.75, run) * k + breath * 0.012, 0, out * (BODY[design.size].hang - 0.05 * run + breath * 0.008)))
		_turn("arm%s1" % side[0], Vector3(0.14 + 0.22 * k + 1.15 * run - sin(p) * 0.16 * k, 0, out * 0.06))
		_turn("arm%s2" % side[0], Vector3(0.05, 0, out * 0.05))
	var rests := 1.0 - smoothstep(0.0, 0.35, speed)
	_rests = rests if _rests < 0.0 else move_toward(_rests, rests, dt * 6.0)      # a sixth of a second out of a stance, so a hand never jumps
	_stand(_rests, breath)
	_hold_it(k)
	_look_at_it(dt, run, w, k)
	_swing_hair(dt)


## Standing: the weight settles on one leg, that hip rides up and the shoulders lean back over it. Both feet stay where they are on the ground,
## and the knees find their own bend.
func _stand(much: float, breath: float) -> void:
	if much <= 0.001:
		return
	var s: Dictionary = STANCE[design.from]
	var w := -1.0 if s.on == "L" else 1.0            # their left is -x
	var tall := skeleton.get_bone_global_rest(_ix["head"]).origin.y / 1.47
	var body: Dictionary = BODY[design.size]
	_mix("hips", Vector3(-0.02, s.turn, w * s.roll), much)
	_put("hips", skeleton.get_bone_pose_position(_ix["hips"]).lerp(skeleton.get_bone_rest(_ix["hips"]).origin + Vector3(w * s.hip, -0.016 + breath * 0.0012, 0), much) - skeleton.get_bone_rest(_ix["hips"]).origin)
	_mix("spine", Vector3(0.02, -s.turn * 0.5, -w * s.roll * 1.15), much)
	_mix("chest", Vector3(breath * 0.012, -s.turn * 0.6, -w * s.roll * 0.65), much)
	_tilt = s.head * much
	var hips := skeleton.get_bone_global_pose(_ix["hips"])
	for side: Array in [["L", -1.0], ["R", 1.0]]:
		var f: Array = s[side[0]]
		var ankle := Vector3(side[1] * (f[0] * tall + body.feet), skeleton.get_bone_global_rest(_ix["leg%s2" % side[0]]).origin.y, -f[1] * tall)
		_reach("leg%s" % side[0], ankle, Vector3(side[1] * f[2], 0, -1), Basis(Vector3.UP, -side[1] * f[2]), much)
		var h: Variant = s.get("hand" + side[0])
		if h != null:
			var at: Vector3 = h[0]
			at += Vector3(body.out, 0, 0) if at.x > 0.1 else Vector3(0, body.up, body.front)       # on the side, or in front
			var pole: Vector3 = h[1]
			var turned: Vector3 = h[2]
			_reach("arm%s" % side[0], hips * (Vector3(side[1] * at.x, at.y, -at.z) * tall), hips.basis * Vector3(side[1] * pole.x, pole.y, -pole.z), null, much)
			_mix("arm%s2" % side[0], Vector3(turned.x, side[1] * turned.y, side[1] * turned.z), much)


## Down on one knee, and with your pet in their arms.
func _hold_it(k: float) -> void:
	if kneel <= 0.0 and arms <= 0.0:
		return
	var tall := skeleton.get_bone_global_rest(_ix["head"]).origin.y / 1.47
	if kneel > 0.0:
		var hips := skeleton.get_bone_rest(_ix["hips"]).origin
		_put("hips", skeleton.get_bone_pose_position(_ix["hips"]).lerp(hips + Vector3(0, -0.40 * tall, 0.02), kneel) - hips)
		_mix("hips", Vector3(-0.16, 0, 0), kneel)
		var flat: float = skeleton.get_bone_global_rest(_ix["legL2"]).origin.y
		_reach("legL", Vector3(-0.12 * tall, flat, -0.24 * tall), Vector3(-0.15, 0, -1), Basis(), kneel)
		_reach("legR", Vector3(0.11 * tall, flat + 0.06, 0.34 * tall), Vector3(0.1, -0.4, -1), Basis(Vector3.RIGHT, -1.0), kneel)
	_mix("spine", Vector3(-0.30 * kneel * arms_low + 0.07 * arms * (1.0 - kneel), 0, 0), maxf(kneel, arms))
	_mix("chest", Vector3(-0.28 * kneel * arms_low + 0.05 * arms * (1.0 - kneel), 0, 0), maxf(kneel, arms))
	if arms > 0.0:
		var chest := skeleton.get_bone_global_pose(_ix["chest"])
		var body: Dictionary = BODY[design.size]
		for side: Array in [["L", -1.0], ["R", 1.0]]:
			var at := chest * (Vector3(side[1] * 0.17, lerpf(-0.13, -0.36, arms_low), -0.30 - body.front - 0.08 * arms_low) * tall)
			_reach("arm" + side[0], at, chest.basis * Vector3(side[1] * 0.8, -1.0, 0.1), null, arms)
			_mix("arm%s2" % side[0], Vector3(0.5, 0, side[1] * -0.4), arms)


## Where what they carry lies, in the world: across both forearms.
func cradle() -> Vector3:
	var l := skeleton.get_bone_global_pose(_ix["armL2"]).origin
	var r := skeleton.get_bone_global_pose(_ix["armR2"]).origin
	return skeleton.global_transform * ((l + r) * 0.5)


## Two bones and a target, all in the body's own space: the end lands on `to`, the middle joint bends toward `pole`. `flat` is how the end is turned.
func _reach(limb: String, to: Vector3, pole: Vector3, flat: Variant, much: float) -> void:
	var a: int = _ix[limb + "0"]
	var b: int = _ix[limb + "1"]
	var c: int = _ix[limb + "2"]
	var up := skeleton.get_bone_global_pose(skeleton.get_bone_parent(a))
	var from := up * skeleton.get_bone_pose_position(a)
	var d0 := skeleton.get_bone_rest(b).origin
	var d1 := skeleton.get_bone_rest(c).origin
	var l0 := d0.length()
	var l1 := d1.length()
	var way := to - from
	var far := clampf(way.length(), absf(l0 - l1) + 0.01, (l0 + l1) * 0.9995)
	way = way.normalized()
	var along := (l0 * l0 - l1 * l1 + far * far) / (2.0 * far)
	var side := (pole - way * pole.dot(way)).normalized()
	var mid := from + way * along + side * sqrt(maxf(0.0, l0 * l0 - along * along))
	var hang := up.basis.get_rotation_quaternion()
	var q0 := _arc(hang * d0, mid - from) * hang
	var q1 := _arc(q0 * d1, from + way * far - mid) * q0
	_ease(a, hang.inverse() * q0, much)
	_ease(b, q0.inverse() * q1, much)
	if flat is Basis:
		_ease(c, q1.inverse() * (flat as Basis).get_rotation_quaternion(), much)


static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	return Quaternion(a.normalized(), b.normalized())


func _ease(bone: int, q: Quaternion, much: float) -> void:
	skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(q.normalized(), much))


func _mix(bone: String, rot: Vector3, much: float) -> void:
	_ease(_ix[bone], Quaternion.from_euler(rot), much)


func _look_at_it(dt: float, run: float, w: float, k: float) -> void:
	var aim := Vector2.ZERO
	if look is Vector3 and is_inside_tree():
		var p := to_local(look) - Vector3(0, 1.5, 0)
		if p.z < 0.3 * p.length():
			aim = Vector2(clampf(atan2(-p.x, -p.z), -1.0, 1.0), clampf(atan2(p.y, Vector2(p.x, p.z).length()), -0.6, 0.35))
	aim += Vector2(sin(_t * 0.43) * 0.07, sin(_t * 0.71) * 0.03)
	_head = _head.lerp(aim, 1.0 - exp(-5.0 * dt) if dt > 0.0 else 1.0)
	_turn("neck", Vector3(_head.y * 0.4 + 0.03 * k + 0.10 * run, _head.x * 0.4, 0))
	_turn("head", Vector3(_head.y * 0.6 + sin(w * 2.0) * 0.012 * k, _head.x * 0.6 + sin(w) * 0.04 * k, -_head.x * 0.06 + _tilt))


## A ponytail trails behind and swings back.
func _swing_hair(dt: float) -> void:
	if not is_inside_tree():
		return
	var moved := Vector3.ZERO if not _was.is_finite() or dt <= 0.0 else (global_position - _was) / dt
	_was = global_position
	var pull := global_basis.inverse() * moved.limit_length(6.0)
	_sway = _sway.lerp(Vector2(-pull.z * 0.10 + sin(_phase * TAU * 2.0) * 0.06 * clampf(speed, 0.0, 1.0), -pull.x * 0.08 + sin(_t * 1.1) * 0.02), 1.0 - exp(-7.0 * dt) if dt > 0.0 else 1.0)
	_turn("tail0", Vector3(_sway.x * 0.5, 0, _sway.y))
	_turn("tail1", Vector3(_sway.x * 1.1, 0, _sway.y * 1.4))


func _turn(bone: String, rot: Vector3) -> void:
	skeleton.set_bone_pose_rotation(_ix[bone], Quaternion.from_euler(rot))


func _put(bone: String, off: Vector3) -> void:
	skeleton.set_bone_pose_position(_ix[bone], skeleton.get_bone_rest(_ix[bone]).origin + off)
