extends Node3D
## Your person: one of four, picked by the player (Duff, Dec 24 2026: "hold on to all three", and "Yes, build from her" about the first).
## Sculpted by docs/people on the art branch, in the locked look. Walks beside the pet, and stands back from its fights.
## Every joint is moved by code, so any of them can wear any walk.

const Look = preload("res://scripts/look.gd")
const Pet = preload("res://scripts/pet_3d.gd")
const PetData = preload("res://scripts/pet_data.gd")
const COAT := preload("res://shaders/person.gdshader")
const WHO := ["ponytail", "locs", "bob", "waves"]
const HANG := 0.30               # they were sculpted with their arms a little out: this lets them hang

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
	var run := clampf((speed - 2.0) / 2.5, 0.0, 1.0)
	_phase = fposmod(_phase + speed * dt / lerpf(1.35, 2.5, run), 1.0)
	var k := clampf(speed / 1.2, 0.0, 1.0)
	var w := _phase * TAU
	var breath := sin(_t * 1.7)
	# the hips rise over each planted foot, shift onto it, and turn with the stride; the chest turns the other way
	var bob := -cos(w * 2.0) * lerpf(0.016, 0.045, run) * k
	var still := 1.0 - k
	_put("hips", Vector3(sin(w) * 0.018 * k * (1.0 - run) - 0.010 * still, bob - 0.012 * k - 0.030 * run, 0))
	_turn("hips", Vector3(-0.03 * k - 0.12 * run, sin(w) * 0.10 * k, sin(w) * 0.035 * k + 0.022 * still))
	_turn("spine", Vector3(-0.02 * k - 0.05 * run, -sin(w) * 0.09 * k, -sin(w) * 0.025 * k - 0.030 * still))
	_turn("chest", Vector3(breath * 0.010 - 0.02 * run, -sin(w) * 0.12 * k, sin(_t * 0.6) * 0.008 * (1.0 - k)))
	for side: Array in [["L", 0.0, 1.0], ["R", PI, -1.0]]:
		var p: float = w + side[1]
		var out: float = side[2]
		# a leg swings ahead with the knee bent, lands almost straight, and goes back carrying the weight
		var swing := sin(p) * lerpf(0.42, 0.85, run) * k
		var lift := maxf(0.0, cos(p))                       # on its way forward
		# standing still, the weight rests on the left leg and the other knee is loose, feet a little apart and turned out
		var easy := (1.0 - k) * (0.16 if out < 0.0 else 0.0)
		_turn("leg%s0" % side[0], Vector3(swing + 0.06 * k + lift * 0.22 * k * (1.0 + run) + easy * 0.9, out * -0.16 * (1.0 - k), out * lerpf(-0.050, 0.02, k)))
		var knee := (0.12 + lift * lerpf(0.85, 1.55, run)) * k + 0.02 + easy * 1.7
		_turn("leg%s1" % side[0], Vector3(-knee, 0, 0))
		_turn("leg%s2" % side[0], Vector3(clampf(knee - swing - 0.10 * k, -0.5, 0.6) * 0.75 * k - maxf(0.0, -sin(p)) * maxf(0.0, -cos(p)) * 0.5 * k, 0, 0))
		# arms go against the legs, and bend as it speeds up
		_turn("arm%s0" % side[0], Vector3(-sin(p) * lerpf(0.42, 0.75, run) * k + breath * 0.012, 0, out * (HANG - 0.05 * run + breath * 0.008)))
		_turn("arm%s1" % side[0], Vector3(0.14 + 0.22 * k + 1.15 * run - sin(p) * 0.16 * k, 0, out * 0.06))
		_turn("arm%s2" % side[0], Vector3(0.05, 0, out * 0.05))
	_look_at_it(dt, run, w, k)
	_swing_hair(dt)


func _look_at_it(dt: float, run: float, w: float, k: float) -> void:
	var aim := Vector2.ZERO
	if look is Vector3 and is_inside_tree():
		var p := to_local(look) - Vector3(0, 1.5, 0)
		if p.z < 0.3 * p.length():
			aim = Vector2(clampf(atan2(-p.x, -p.z), -1.0, 1.0), clampf(atan2(p.y, Vector2(p.x, p.z).length()), -0.6, 0.35))
	aim += Vector2(sin(_t * 0.43) * 0.07, sin(_t * 0.71) * 0.03)
	_head = _head.lerp(aim, 1.0 - exp(-5.0 * dt) if dt > 0.0 else 1.0)
	_turn("neck", Vector3(_head.y * 0.4 + 0.03 * k + 0.10 * run, _head.x * 0.4, 0))
	_turn("head", Vector3(_head.y * 0.6 + sin(w * 2.0) * 0.012 * k, _head.x * 0.6 + sin(w) * 0.04 * k, -_head.x * 0.06))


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
