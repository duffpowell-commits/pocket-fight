extends Node3D
## Your person, a plain stand-in until Duff picks a look (Dec 24 2026: "Yes, add it"; what it looks like is still open).
## Built from simple shapes in the game's look: boots, a long coat, a scarf, a hat with a wide brim. Walks beside the pet, and stands
## back from its fights. `styles` are the looks to show Duff; the game wears the first.

const Look = preload("res://scripts/look.gd")
const STYLES := {
	"ranger": {"coat": "7a4b2f", "legs": "3b3a48", "scarf": "c9572b", "skin": "c98d62", "hat": "4c3a2a", "hat_kind": "brim", "pack": "8d7a4c"},
	"hood": {"coat": "3f5f55", "legs": "2f2c38", "scarf": "e0b04a", "skin": "a86f4a", "hat": "3f5f55", "hat_kind": "hood", "pack": "6b4a33"},
	"poncho": {"coat": "b3453a", "legs": "4a4238", "scarf": "e8d9a8", "skin": "8a5a3c", "hat": "2a2430", "hat_kind": "hair", "pack": "5c7a4a"},
	"keeper": {"coat": "d6b25e", "legs": "35506b", "scarf": "35506b", "skin": "e0ab84", "hat": "d6b25e", "hat_kind": "cap", "pack": "7a4b2f"},
}
const TALL := 1.62

var style := "ranger"
var face := 0.0
var speed := 0.0
var _leg := []
var _arm := []
var _top: Node3D
var _t := 0.0
var _phase := 0.0


func _ready() -> void:
	dress(style)


func dress(which: String) -> void:
	style = which
	for c in get_children():
		remove_child(c)
		c.free()
	_leg.clear()
	_arm.clear()
	var s: Dictionary = STYLES[which]
	for side: float in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.085 * side, 0.80, 0)
		add_child(hip)
		_part(hip, _tube(0.062, 0.075, 0.62), Vector3(0, -0.36, 0), s.legs)
		_part(hip, _ball(Vector3(0.085, 0.075, 0.14)), Vector3(0, -0.73, -0.035), "2b2230")
		_leg.append(hip)
	_top = Node3D.new()
	add_child(_top)
	var poncho: bool = which == "poncho"
	_part(_top, _tube(0.31 if poncho else 0.245, 0.10 if poncho else 0.150, 0.52 if poncho else 0.70), Vector3(0, 1.05 if poncho else 0.96, 0), s.coat)
	if not poncho:
		_part(_top, _tube(0.172, 0.166, 0.06), Vector3(0, 0.97, 0), "2f2430")                         # belt
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(0.165 * side, 1.25, 0)
		_top.add_child(arm)
		_part(arm, _tube(0.052, 0.064, 0.46), Vector3(0.03 * side, -0.22, 0), s.coat)
		_part(arm, _ball(Vector3(0.050, 0.060, 0.050)), Vector3(0.045 * side, -0.48, 0), s.skin)
		_arm.append(arm)
	_part(_top, _ball(Vector3(0.150, 0.072, 0.135)), Vector3(0, 1.315, 0), s.scarf)
	_part(_top, _tube(0.030, 0.055, 0.24), Vector3(0.09, 1.20, -0.13), s.scarf)
	_part(_top, _ball(Vector3(0.112, 0.130, 0.118)), Vector3(0, 1.460, -0.01), s.skin)
	for side: float in [-1.0, 1.0]:
		_part(_top, _ball(Vector3(0.014, 0.022, 0.010)), Vector3(0.042 * side, 1.468, -0.122), "1c1420", 0.0)
	_part(_top, _ball(Vector3(0.018, 0.022, 0.022)), Vector3(0, 1.440, -0.128), s.skin, 0.0)
	_part(_top, _box(Vector3(0.26, 0.32, 0.13)), Vector3(0, 1.10, 0.20), s.pack)
	_part(_top, _tube(0.052, 0.052, 0.34), Vector3(0, 1.295, 0.20), "c8b88a", 0.004, Vector3(0, 0, PI / 2))                  # a rolled blanket
	match s.hat_kind:
		"brim":
			_part(_top, _tube(0.205, 0.215, 0.022), Vector3(0, 1.545, 0), s.hat)
			_part(_top, _tube(0.112, 0.095, 0.12), Vector3(0, 1.610, 0), s.hat)
			_part(_top, _tube(0.116, 0.114, 0.030), Vector3(0, 1.568, 0), s.scarf, 0.0)
		"hood":
			_part(_top, _ball(Vector3(0.142, 0.158, 0.140)), Vector3(0, 1.485, 0.035), s.hat)
			_part(_top, _tube(0.055, 0.004, 0.13), Vector3(0, 1.600, 0.110), s.hat, 0.004, Vector3(0.9, 0, 0))
		"hair":
			_part(_top, _ball(Vector3(0.126, 0.105, 0.128)), Vector3(0, 1.525, 0.022), s.hat)
			_part(_top, _ball(Vector3(0.062, 0.062, 0.062)), Vector3(0, 1.625, 0.050), s.hat)
		"cap":
			_part(_top, _ball(Vector3(0.122, 0.085, 0.125)), Vector3(0, 1.545, 0.006), s.hat)
			_part(_top, _ball(Vector3(0.085, 0.014, 0.080)), Vector3(0, 1.528, -0.135), s.hat)
	pose(0.0)


## Walk toward `to`, not closer than `gap`, at the pet's pace or a bit faster when it's behind.
func follow(to: Vector3, look: Vector3, gap: float, top: float, dt: float) -> void:
	var d := to - position
	d.y = 0.0
	var want := clampf((d.length() - gap) * 1.6, 0.0, top) if d.length() > gap + (0.0 if speed > 0.1 else 0.5) else 0.0
	speed = move_toward(speed, want, dt * 9.0)
	if speed > 0.05 and d.length() > 0.01:
		position += d.normalized() * minf(speed * dt, d.length())
	var aim := d if speed > 0.25 else look - position
	if aim.length() > 0.1:
		face = lerp_angle(face, atan2(-aim.x, -aim.z), 1.0 - exp(-7.0 * dt))
	rotation.y = face
	pose(dt)


func pose(dt: float) -> void:
	_t += dt
	_phase = fposmod(_phase + speed * dt / 1.25, 1.0)
	var k := clampf(speed / 1.6, 0.0, 1.0)
	var w := sin(_phase * TAU) * (0.55 + 0.22 * clampf(speed / 5.0, 0.0, 1.0)) * k
	if _leg.is_empty():
		return
	_leg[0].rotation.x = w
	_leg[1].rotation.x = -w
	_arm[0].rotation = Vector3(-w * 0.8, 0, -0.10)
	_arm[1].rotation = Vector3(w * 0.8, 0, 0.10)
	_top.position.y = absf(cos(_phase * TAU)) * 0.030 * k + sin(_t * 1.8) * 0.004
	_top.rotation.x = -0.05 * k - 0.10 * clampf(speed / 6.0, 0.0, 1.0)
	_top.rotation.y = w * 0.10


func _part(on: Node3D, mesh: Mesh, at: Vector3, color: String, line := 0.0042, turn := Vector3.ZERO) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.rotation = turn
	var mat: ShaderMaterial = Look.thing(Color(color), line)
	if line == 0.0:
		mat.next_pass = null
	m.material_override = mat
	on.add_child(m)


static func _tube(low: float, top: float, tall: float) -> Mesh:
	var c := CylinderMesh.new()
	c.bottom_radius = low
	c.top_radius = top
	c.height = tall
	c.radial_segments = 12
	c.rings = 1
	return c


static func _ball(r: Vector3) -> Mesh:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 14
	s.rings = 8
	var a := s.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in v.size():
		v[i] = v[i] * r * 2.0
		n[i] = (n[i] / r).normalized()
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


static func _box(size: Vector3) -> Mesh:
	var b := BoxMesh.new()
	b.size = size
	return b
