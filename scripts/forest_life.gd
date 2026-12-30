extends Node3D
## Who else lives in the Forest: an otter in the stream, a bat over the trees at night, and Old Moss, asleep under a rotted treehouse.
## They're there to be watched. Nobody fights them yet. forest.gd calls live() once a frame; what's far away or asleep isn't drawn.

const Pet = preload("res://scripts/pet_3d.gd")
const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/forest_map.gd")
const FAR := 24.0                            # further than this from the camera, the otter and the bat aren't drawn
const LIES := {"body": Vector3(0, -0.30, 0), "neck": Vector3(-0.85, 0.25, 0.10), "head": Vector3(-0.10, 0, 0.08), "flat": 0.7, "tail": -0.6, "front": Vector3(0, 0.02, -0.16), "hind": Vector3(0, 0.02, 0.10)}
const STANDS := {"body": Vector3(0, 0.02, 0.04), "neck": Vector3(0.12, 0, 0), "head": Vector3(0.05, 0, 0), "flat": -0.1}
const FLIES := {"front": Vector3(0, 0.20, 0.14), "hind": Vector3(0, 0.22, 0.16), "neck": Vector3(0.25, 0, 0), "pitch": 0.10, "tail": -0.5}
const SWIMS := {"neck": Vector3(0.42, 0, 0), "head": Vector3(-0.10, 0, 0), "tail": 0.4}

signal woke                                   # Old Moss has seen you

var otter: Pet
var bat: Pet
var moss: Pet
var _t := 0.0
var _swim := 1.0                              # which way the otter is going
var _wait := 3.0
var _awake := 0.0                             # how long Old Moss has had an eye on you
var _up := false


func _ready() -> void:
	moss = _add("old_moss", 1.35)
	moss.position = Map.MOSS
	moss.rotation.y = PI * 0.80
	_pose_to(moss, LIES, 1.0)
	otter = _add("otter", 0.80)
	otter.position = Vector3(-6.0, 0, Map.stream(-6.0))
	bat = _add("bat", 0.72)
	bat.set_wing(1.0)
	_treehouse()


func _add(which: String, size: float) -> Pet:
	var p := Pet.new()
	p.folder = "res://assets/pets/" + which
	p.mark = 1.2
	add_child(p)
	p.scale = Vector3.ONE * size
	p.remove_from_group("tunable")
	p.set_process(false)
	return p


func set_detail(n: int) -> void:
	for p: Pet in [otter, bat, moss]:
		if p.detail != n:
			p.set_detail(n)


## `pet` is where the player's animal is, `eye` the camera.
func live(dt: float, pet: Vector3, eye: Vector3, night: bool, hour: float) -> void:
	_t += dt
	_moss(dt, pet)
	_otter(dt, pet)
	otter.visible = otter.position.distance_to(eye) < FAR
	_bat(dt, night, hour)
	bat.visible = night and bat.position.distance_to(eye) < FAR


## Asleep until you come close. Then he gets up and watches you, and lies down again when you've gone.
func _moss(dt: float, pet: Vector3) -> void:
	var d := pet.distance_to(moss.position)
	var up := d < (7.5 if _up else 5.5)
	if up and not _up:
		woke.emit()
	_up = up
	_awake = move_toward(_awake, 1.0 if up else 0.0, dt * (0.9 if up else 0.4))
	_pose_to(moss, STANDS if up else LIES, 1.0 - exp(-(2.6 if up else 1.4) * dt))
	moss.look = pet + Vector3(0, 0.5, 0) if up else null
	if up:                                       # a slow turn, never his back to you
		var to := pet - moss.position
		var a := wrapf(atan2(-to.x, -to.z) - moss.rotation.y, -PI, PI)
		var turn := clampf(a, -1.0, 1.0) * 0.7 * _awake
		moss.rotation.y += turn * dt
		moss._turn = lerpf(moss._turn, turn, 0.1)
		moss._pace = move_toward(moss._pace, 0.45 if absf(a) > 0.25 else 0.0, dt * 1.5)
		moss._phase = fposmod(moss._phase + moss._pace * dt * 0.8, 1.0)
	else:
		moss._pace = move_toward(moss._pace, 0.0, dt)
	_step(moss, dt)


## Up and down the stream with its chin up. It keeps clear of you, and stops to look when you're not too near.
func _otter(dt: float, pet: Vector3) -> void:
	var d := pet.distance_to(otter.position)
	var scared := d < 4.5
	if scared:
		var away := signf(otter.position.x - pet.x)
		_swim = away if away != 0.0 else 1.0
		_wait = 0.0
	_wait -= dt
	if _wait < -9.0:
		_wait = 2.5
	if absf(otter.position.x) > 15.0:
		_swim = -signf(otter.position.x)
	var going := scared or _wait < 0.0
	otter._pace = move_toward(otter._pace, 1.0 if going else 0.0, dt * 1.6)
	var speed := (2.6 if scared else 0.8) * otter._pace
	var x := otter.position.x + _swim * speed * dt
	var to := Vector3(x, -0.17 + sin(_t * 1.9) * 0.015, Map.stream(x) + sin(x * 0.9) * 0.5)
	var way := to - otter.position
	if Vector2(way.x, way.z).length() > 0.0005:
		otter.rotation.y = lerp_angle(otter.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-4.0 * dt))
	otter.position = to
	otter._phase = fposmod(otter._phase + (0.6 + speed) * dt, 1.0)
	otter.look = pet + Vector3(0, 0.4, 0) if d < 9.0 and not going else null
	_pose_to(otter, SWIMS, 1.0)
	_step(otter, dt)


## Big loops over the clearing between home and the boar, from dusk to dawn.
func _bat(dt: float, night: bool, hour: float) -> void:
	if not night:
		return
	var a := _t * 0.42 + hour * 0.1
	var at := Vector3(cos(a) * 7.5, 3.1 + sin(_t * 0.9) * 0.45, 4.0 + sin(a * 2.0) * 5.5)
	var way := at - bat.position
	bat.position = at
	if way.length() > 0.001 and way.length() < 2.0:
		bat.rotation.y = lerp_angle(bat.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-6.0 * dt))
	_pose_to(bat, FLIES, 1.0)
	bat.pose["roll"] = cos(a * 2.0) * 0.30
	bat.set_wing(0.66 + 0.34 * sin(_t * 11.0))
	_step(bat, dt)
	bat.skeleton.position.y = -0.06 * sin(_t * 11.0)      # it sinks as the wings go up


func _step(p: Pet, dt: float) -> void:
	p._t += dt
	p._pose(dt)


func _pose_to(p: Pet, to: Dictionary, k: float) -> void:
	for c: String in to:
		var from: Variant = p.pose.get(c, Vector3.ZERO if to[c] is Vector3 else 0.0)
		p.pose[c] = lerp(from, to[c], k)


## A child built it once. Half its boards are gone, and moss has the rest.
func _treehouse() -> void:
	var h := Node3D.new()
	h.name = "Treehouse"
	h.position = Map.MOSS + Vector3(1.7, 0, 2.3)
	add_child(h)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.42
	trunk.bottom_radius = 0.62
	trunk.height = 7.5
	trunk.radial_segments = 10
	_put(h, trunk, Vector3(0, 3.75, 0), "6b4a38", Vector3.ZERO)
	var crown := SphereMesh.new()
	crown.radius = 2.3
	crown.height = 3.2
	crown.radial_segments = 9
	crown.rings = 5
	_put(h, crown, Vector3(0.2, 7.6, 0), "8a8f3f", Vector3(0.2, 0.5, 0.1))
	for i in 7:                                  # the floor, two boards short
		if i in [2, 5]:
			continue
		_put(h, _board(0.30, 2.3 - 0.25 * float(i == 6)), Vector3(-1.05 + 0.35 * i, 2.75 - 0.10 * float(i == 1), 0.1), "8d6a48", Vector3(0.05 * float(i == 4), 0.03 * (i % 3 - 1), 0.04 * float(i == 6)))
	for i in 4:                                  # what's left of a wall
		_put(h, _board(1.5 - 0.22 * i, 0.10, 0.26), Vector3(-0.35 - 0.10 * i, 3.0 + 0.29 * i, -0.98), "7d5c40", Vector3(0, 0, 0.05 * (i % 2)))
	_put(h, _board(1.9, 1.5), Vector3(-0.2, 4.25, 0.1), "6f7a3a", Vector3(0.10, 0, 0.38))                     # half a roof, gone green
	for i in 6:                                  # a ladder with a rung hanging
		_put(h, _board(0.52, 0.07, 0.06), Vector3(-0.72, 0.42 + 0.42 * i, 1.12 - 0.045 * i), "8d6a48", Vector3(0, 0, 0.7 * float(i == 3)))
	for side: float in [-0.24, 0.24]:
		_put(h, _board(0.07, 0.07, 2.8), Vector3(-0.72 + side, 1.4, 1.02), "7d5c40", Vector3(-0.10, 0, 0))
	for i in 9:                                  # moss on the edges
		var s := SphereMesh.new()
		s.radius = 0.16 + 0.05 * (i % 3)
		s.height = 0.16
		s.radial_segments = 7
		s.rings = 3
		_put(h, s, Vector3(-1.05 + 0.27 * i, 2.82, 1.10 - 0.2 * (i % 2)), "7f9a3c", Vector3(0, i, 0))
	var ball := SphereMesh.new()                 # and his ball, where it was left
	ball.radius = 0.13
	ball.height = 0.26
	ball.radial_segments = 10
	ball.rings = 6
	_put(h, ball, Vector3(-1.9, 0.12, 1.0), "c9572b", Vector3.ZERO)
	_join(h)


static func _board(w: float, d: float, tall := 0.07) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(w, tall, d)
	return b


var _boards := {}                             # color -> [mesh, where], drawn as one piece a color


func _put(_on: Node3D, mesh: Mesh, at: Vector3, color: String, turn: Vector3) -> void:
	if not _boards.has(color):
		_boards[color] = []
	_boards[color].append([mesh, Transform3D(Basis.from_euler(turn), at)])


func _join(on: Node3D) -> void:
	for color: String in _boards:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for b: Array in _boards[color]:
			st.append_from(b[0], 0, b[1])
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = Look.thing(Color(color), 0.008)
		on.add_child(m)
	_boards.clear()
