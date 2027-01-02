extends Node3D
## Who else lives in the Forest: an otter in the stream and a bat over the trees at night. Each shares its body with the fight.
## And the rotted treehouse, with the rope ladder Old Moss keeps pushing back up (forest_sim.gd moves him) and what's cut into its post.
## forest.gd calls live() once a frame; what's far away or asleep isn't drawn.

const Pet = preload("res://scripts/pet_3d.gd")
const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/forest_map.gd")
const FAR := 24.0                            # further than this from the camera, the otter and the bat aren't drawn
const FLIES := {"front": Vector3(0, 0.20, 0.14), "hind": Vector3(0, 0.22, 0.16), "neck": Vector3(0.25, 0, 0), "pitch": 0.10, "tail": -0.5}
const SWIMS := {"neck": Vector3(0.42, 0, 0), "head": Vector3(-0.10, 0, 0), "tail": 0.4}

var otter: Pet
var bat: Pet
var _t := 0.0
var _swim := 1.0                              # which way the otter is going
var _wait := 3.0
var _rungs: Array[MeshInstance3D] = []        # the rope ladder, top rung first
var _ropes: Array[MeshInstance3D] = []
var _down := -1.0                             # how far down it hangs now, 0..1
var _lifted := false


func _ready() -> void:
	if otter == null:
		otter = _add("otter", 0.80)
		otter.position = Vector3(-6.0, 0, Map.stream(-6.0))
	if bat == null:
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
	for p: Pet in [otter, bat]:
		if p.detail != n:
			p.set_detail(n)


## `pet` is where the player's animal is, `eye` the camera.
func live(dt: float, pet: Vector3, eye: Vector3, night: bool, hour: float, yours := false, swimming := true, flying := true) -> void:
	_t += dt
	if swimming:
		_otter(dt, pet, yours)
		otter.visible = otter.position.distance_to(eye) < FAR
	if flying:
		_bat(dt, night, hour)
		bat.visible = night and bat.position.distance_to(eye) < FAR


## How far off each of them is, for the narrator.
func near(p: Vector3) -> Dictionary:
	return {"otter": otter.position.distance_to(p) if otter.visible else INF, "bat": (bat.position * Vector3(1, 0, 1)).distance_to(p) if bat.visible else INF}


## Up and down the stream with its chin up. It keeps clear of you, and stops to look when you're not too near. Once the Forest is yours it only moves over.
func _otter(dt: float, pet: Vector3, yours: bool) -> void:
	var d := pet.distance_to(otter.position)
	var scared := d < (1.6 if yours else 4.5)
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
	h.position = Map.TREE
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
	_marks(h)
	_join(h)
	_rope(h)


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


# ---------------------------------------------------------------- what's cut into the post

## A child's height, birthday by birthday. And beside it a second row that starts lower and ends far higher. Nobody explains it (scope doc, section 6).
const CHILD := [0.96, 1.03, 1.10, 1.16, 1.21]
const OTHER := [0.34, 0.50, 0.74, 1.05, 1.43, 1.85, 2.27]
const FACES := -1.95                          # which way round the trunk they are, radians from +z: toward whoever comes from home


func _marks(h: Node3D) -> void:
	var pale := "e9cf9a"
	for high: float in CHILD:
		_cut(h, -0.17, high, 0.17, 0.0, pale)
	for high: float in OTHER:
		_cut(h, 0.16, high, 0.22, 0.0, pale)
	# Over the first row somebody small, as a child draws them. Over the second an ear, an ear and a nose.
	_cut(h, -0.17, 1.47, 0.10, 0.0, pale)
	_cut(h, -0.17, 1.37, 0.10, 0.0, pale)
	_cut(h, -0.22, 1.42, 0.10, PI / 2, pale)
	_cut(h, -0.12, 1.42, 0.10, PI / 2, pale)
	_cut(h, 0.10, 2.52, 0.15, 1.05, pale)
	_cut(h, 0.23, 2.52, 0.15, -1.05, pale)
	_cut(h, 0.165, 2.42, 0.05, 0.0, pale)


## One cut of the knife: this far round from the middle of the side they're on, this high, this long, tilted.
func _cut(h: Node3D, along: float, high: float, long: float, tilt: float, color: String) -> void:
	var r := lerpf(0.62, 0.42, high / 7.5) * 0.985
	var a := FACES + along / r
	_put(h, _board(long, 0.035, 0.030), Vector3(sin(a) * r, high, cos(a) * r), color, Vector3(0, a, tilt))


# ---------------------------------------------------------------- the rope ladder

const RUNGS := Map.RUNGS


func _rope(h: Node3D) -> void:
	var at := Node3D.new()
	at.name = "Ladder"
	at.position = Map.LADDER_WAY * Map.LADDER_OUT + Vector3(0, Map.LADDER_TOP, 0)
	h.add_child(at)
	for i in RUNGS:
		_rungs.append(_piece(at, _board(0.60, 0.065, 0.06), "a9825a"))
		for side in 2:
			var c := CylinderMesh.new()
			c.top_radius = 0.018
			c.bottom_radius = 0.018
			c.height = 1.0
			c.radial_segments = 5
			_ropes.append(_piece(at, c, "d8c08c"))
	set_ladder(1.0)


func _piece(on: Node3D, mesh: Mesh, color: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = Look.thing(Color(color), 0.006)
	on.add_child(m)
	return m


## 1 = pushed up in a heap on the edge of the boards, 0 = hanging to the ground. It comes down a rung at a time, and `lifted` it goes up with the
## rung Old Moss has hold of: what's above bunches up on his paws, what's below hangs from them.
func set_ladder(up: float, lifted := false, size := 1.75) -> void:
	var down := 1.0 - clampf(up, 0.0, 1.0)
	if is_equal_approx(down, _down) and lifted == _lifted:
		return
	_down = down
	_lifted = lifted
	var grip := Map.ladder_grip(up, size) - Map.LADDER_TOP
	var takes := Map.ladder_takes(size)
	var over := clampf((up - Map.OVER) / (1.0 - Map.OVER), 0.0, 1.0)
	var last := Vector3(0, 0.02, -0.10)
	for i in RUNGS:
		var heap := clampf(i + 1 - down * RUNGS, 0.0, 1.0)                 # 0 hanging in its place, 1 in the heap
		var to := Vector3(sin(i * 2.4) * 0.05 * heap, lerpf(-Map.RUNG_GAP * (i + 1), 0.03 + 0.05 * (i % 3), heap), lerpf(0.0, -0.20 - 0.05 * (i % 4), heap))
		if lifted:
			var hang := -Map.RUNG_GAP * (i + 1)
			var on_paws := grip + 0.05 * (takes - i) if i < takes else grip - Map.RUNG_GAP * (i - takes)
			heap = smoothstep(0.0, 0.20, on_paws - hang) if i < takes else 0.0
			var held := Vector3(0, maxf(hang, on_paws), (0.07 if i % 2 == 0 else -0.07) * heap)
			to = held.lerp(Vector3(sin(i * 2.4) * 0.05, 0.03 + 0.05 * (i % 3), -0.20 - 0.05 * (i % 4)), over)
		_rungs[i].position = to
		_rungs[i].rotation = Vector3(0, sin(i * 1.7) * 0.25 * heap, 0.6 * float(i == 3) * (1.0 - heap) + sin(i * 3.1) * 0.12 * heap)
		for side in 2:
			var m := _ropes[i * 2 + side]
			var x := Vector3(-0.26 if side == 0 else 0.26, 0, 0)
			var way := to - last
			m.visible = way.length() > 0.02
			if m.visible:
				m.transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())).scaled(Vector3(1, way.length(), 1)), last + way * 0.5 + x)
		last = to
