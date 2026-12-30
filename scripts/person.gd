extends Node3D
## Your person: one of four, picked by the player (Duff, Dec 24 2026: "hold on to all three", and "Yes, build from her" about the first).
## Sculpted by docs/people on the art branch, in the locked look. Walks beside the pet, and stands back from its fights.
## Every joint is moved by code, so any of them can wear any walk.

const Look = preload("res://scripts/look.gd")
const Pet = preload("res://scripts/pet_3d.gd")
const PetData = preload("res://scripts/pet_data.gd")
const COAT := preload("res://shaders/person.gdshader")
const WHO := ["ponytail", "locs", "bob", "waves"]
const HANG := 0.34               # they were sculpted with their arms a little out: this lets them hang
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

var style := ""
var face := 0.0
var speed := 0.0
var detail := 2
var look: Variant = null         # a point in the world to look at, or null
var skeleton: Skeleton3D
var body: MeshInstance3D
var _ix := {}
var _t := 0.0
var _phase := 0.0
var _head := Vector2.ZERO
var _sway := Vector2.ZERO
var _was := Vector3.INF
var _tilt := 0.0


## The one the player picked.
static func picked() -> String:
	var s := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")
	var who: String = s.get_value("person") if s != null else WHO[0]
	return who if who in WHO else WHO[0]


func _ready() -> void:
	_t = randf() * 10.0
	dress(style if style in WHO else picked())


func dress(which: String) -> void:
	style = which
	if skeleton != null:
		skeleton.free()
	_ix.clear()
	var folder := "res://assets/people/" + which
	var d: PetData = load(folder + "/pet.res")
	skeleton = Skeleton3D.new()
	add_child(skeleton)
	for i in d.bone_names.size():
		skeleton.add_bone(d.bone_names[i])
		_ix[d.bone_names[i]] = i
	for i in d.bone_names.size():
		var p := d.bone_parents[i]
		var at: Vector3 = d.bone_pos[i] - (d.bone_pos[p] if p >= 0 else Vector3.ZERO)
		if p >= 0:
			skeleton.set_bone_parent(i, p)
		skeleton.set_bone_rest(i, Transform3D(Basis(), at))
		skeleton.set_bone_pose_position(i, at)
	body = MeshInstance3D.new()
	body.mesh = Look.with_rest(d.mesh)
	body.skin = skeleton.create_skin_from_rest_transforms()
	skeleton.add_child(body)
	body.skeleton = NodePath("..")
	body.extra_cull_margin = 0.5
	set_detail(Pet.detail_for_tier())
	pose(0.0)


## 0 LOW, 1 MEDIUM, 2 FULL, like the animals. Their own shader: the same two tones, dots and pen, but smooth and clean.
func set_detail(n: int) -> void:
	detail = n
	for i in body.mesh.get_surface_count():
		var head: bool = body.mesh.surface_get_name(i) == "head"
		var m := ShaderMaterial.new()
		m.shader = COAT
		m.set_shader_parameter("color_tex", load("res://assets/people/%s/pet_%d_color.png" % [style, int(head)]))
		m.set_shader_parameter("detail", n)
		m.set_shader_parameter("dots", 0.0 if head else 1.0)
		m.set_shader_parameter("cast", 0.0)
		if n > 0:
			m.next_pass = Look.line(0.0040)
			(m.next_pass as ShaderMaterial).set_shader_parameter("by_color", true)     # thin round the eyes, nose and mouth
		body.set_surface_override_material(i, m)


## In the Forest they walk where your pet goes, and sometimes that's between it and you: they break up into dots like a tree does, so you always
## see what it's doing. `a` and `b` are the places to keep in sight.
func open_to(a: Vector3, b: Vector3) -> void:
	for i in body.get_surface_override_material_count():
		var m := body.get_surface_override_material(i) as ShaderMaterial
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
	if what == NOTIFICATION_PREDELETE and is_instance_valid(body):
		for i in body.get_surface_override_material_count():
			body.set_surface_override_material(i, null)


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
		_turn("arm%s0" % side[0], Vector3(-sin(p) * lerpf(0.42, 0.75, run) * k + breath * 0.012, 0, out * (HANG - 0.05 * run + breath * 0.008)))
		_turn("arm%s1" % side[0], Vector3(0.14 + 0.22 * k + 1.15 * run - sin(p) * 0.16 * k, 0, out * 0.06))
		_turn("arm%s2" % side[0], Vector3(0.05, 0, out * 0.05))
	_stand(1.0 - smoothstep(0.0, 0.35, speed), breath)
	_look_at_it(dt, run, w, k)
	_swing_hair(dt)


## Standing: the weight settles on one leg, that hip rides up and the shoulders lean back over it. Both feet stay where they are on the ground,
## and the knees find their own bend.
func _stand(much: float, breath: float) -> void:
	if much <= 0.001:
		return
	var s: Dictionary = STANCE[style]
	var w := -1.0 if s.on == "L" else 1.0            # their left is -x
	var tall := skeleton.get_bone_global_rest(_ix["head"]).origin.y / 1.47
	_mix("hips", Vector3(-0.02, s.turn, w * s.roll), much)
	_put("hips", skeleton.get_bone_pose_position(_ix["hips"]).lerp(skeleton.get_bone_rest(_ix["hips"]).origin + Vector3(w * s.hip, -0.016 + breath * 0.0012, 0), much) - skeleton.get_bone_rest(_ix["hips"]).origin)
	_mix("spine", Vector3(0.02, -s.turn * 0.5, -w * s.roll * 1.15), much)
	_mix("chest", Vector3(breath * 0.012, -s.turn * 0.6, -w * s.roll * 0.65), much)
	_tilt = s.head * much
	var hips := skeleton.get_bone_global_pose(_ix["hips"])
	for side: Array in [["L", -1.0], ["R", 1.0]]:
		var f: Array = s[side[0]]
		var ankle := Vector3(side[1] * f[0] * tall, skeleton.get_bone_global_rest(_ix["leg%s2" % side[0]]).origin.y, -f[1] * tall)
		_reach("leg%s" % side[0], ankle, Vector3(side[1] * f[2], 0, -1), Basis(Vector3.UP, -side[1] * f[2]), much)
		var h: Variant = s.get("hand" + side[0])
		if h != null:
			var at: Vector3 = h[0]
			var pole: Vector3 = h[1]
			var turned: Vector3 = h[2]
			_reach("arm%s" % side[0], hips * (Vector3(side[1] * at.x, at.y, -at.z) * tall), hips.basis * Vector3(side[1] * pole.x, pole.y, -pole.z), null, much)
			_mix("arm%s2" % side[0], Vector3(turned.x, side[1] * turned.y, side[1] * turned.z), much)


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
