extends RefCounted
## Draws the Forest (forest_map.gd) in the game's look, and lights it by the hour. No rules here.

const Look = preload("res://scripts/look.gd")
const Map = preload("res://scripts/forest_map.gd")
## hour -> [sun, how strong, sky top, sky at the horizon, what the unlit grass is multiplied by]
const LIGHT := [
	[0.0, "8fa6e8", 0.62, "141a3a", "2c3560", "4d5a86"], [4.8, "8fa6e8", 0.62, "1b2348", "3b4270", "535f8a"], [6.2, "ffb98a", 1.00, "5b6fa0", "f0b48c", "c4a08c"],
	[8.5, "fff0d2", 1.35, "4f87b8", "f1d9b4", "ffffff"], [16.5, "fff0d2", 1.35, "4f87b8", "f1d9b4", "ffffff"], [19.4, "ff9e62", 1.10, "544f86", "f39a5e", "d69a74"],
	[21.0, "8fa6e8", 0.66, "1b2348", "3b4270", "56628c"], [24.0, "8fa6e8", 0.62, "141a3a", "2c3560", "4d5a86"]]

var env: Environment
var sky: ProceduralSkyMaterial
var sun: DirectionalLight3D
var fire: Node3D
var low := false
var _tufts: Array[ShaderMaterial] = []
var _wood: Array[ShaderMaterial] = []            # trunks, leaves and their outlines: what can stand in the way


func build(parent: Node3D, is_low: bool) -> void:
	low = is_low
	_air(parent)
	var ground := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(130, 130)
	ground.mesh = pl
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://shaders/meadow.gdshader")
	ground.material_override = gm
	parent.add_child(ground)
	_stream(parent)
	_trees(parent)
	_grass(parent)
	_stones(parent)
	_home(parent)


func _air(parent: Node3D) -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var s := Sky.new()
	sky = ProceduralSkyMaterial.new()
	sky.sun_angle_max = 16.0
	s.sky_material = sky
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d8d6cc")
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_density = 0.008
	env.fog_sky_affect = 0.1
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = not low
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 17.0
	sun.shadow_blur = 1.2
	parent.add_child(sun)
	at(8.5)


## The Forest once it's yours: flowers come up where you walk most, fireflies after dark, and his antlers hang at home. `at_once` = it already was.
var _flowers: MultiMeshInstance3D
var _sparks: CPUParticles3D


func yours(parent: Node3D, at_once: bool) -> void:
	if _flowers != null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var spots := []
	var hearts := [Map.TREE, Map.HOME + Vector3(0, 0, -3.0), Vector3(1.0, 0, 5.5), Vector3(8.5, 0, -4.0)]
	while spots.size() < (110 if low else 320):
		var a := rng.randf() * TAU
		var p: Vector3 = hearts[spots.size() % hearts.size()] + Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * 6.5
		if Map.wet(p) or Map.in_grass(p) or p.distance_to(Map.HOME) < 2.0 or not Map.push_out(p, 0.1).is_equal_approx(p):
			continue
		var c: Color = [Color("f6ecd6"), Color("e8a33d"), Color("e8762f"), Color("c95f7e")][rng.randi() % 4]
		spots.append([Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))).scaled(Vector3.ONE * rng.randf_range(0.75, 1.35)), p), c])
	_many(parent, _flower(), spots, Look.thing(Color.WHITE, 0.004), false)
	_flowers = parent.get_child(parent.get_child_count() - 1)
	_sparks = CPUParticles3D.new()
	_sparks.amount = 30 if low else 80
	_sparks.lifetime = 5.0
	_sparks.preprocess = 5.0
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_sparks.emission_box_extents = Vector3(8, 0.9, 8)
	_sparks.gravity = Vector3.ZERO
	_sparks.spread = 180.0
	_sparks.initial_velocity_min = 0.10
	_sparks.initial_velocity_max = 0.35
	var fade := Curve.new()
	for q: Array in [[0.0, 0.0], [0.2, 1.0], [0.45, 0.2], [0.7, 1.0], [1.0, 0.0]]:
		fade.add_point(Vector2(q[0], q[1]))
	_sparks.scale_amount_curve = fade
	var disc := GradientTexture2D.new()          # a bright dot in a flat ring of glow, like the rest of the ink
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1.0, 0.5)
	disc.gradient = Gradient.new()
	disc.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	disc.gradient.offsets = PackedFloat32Array([0.0, 0.34, 0.94])
	disc.gradient.colors = PackedColorArray([Color("fff0a8"), Color(1.0, 0.80, 0.35, 0.28), Color(1.0, 0.80, 0.35, 0.0)])
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE * 0.30
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	glow.billboard_keep_scale = true
	glow.albedo_texture = disc
	dot.material = glow
	_sparks.mesh = dot
	parent.add_child(_sparks)
	_antlers(parent)
	if not at_once:
		_flowers.scale = Vector3(1, 0.01, 1)
		parent.create_tween().tween_property(_flowers, "scale:y", 1.0, 4.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Fireflies keep round whoever walks here after dark.
func sparks(at_: Vector3, dark: bool, held := true) -> void:
	if _sparks != null:
		_flowers.visible = held
		_sparks.visible = dark and held
		_sparks.position = at_ * Vector3(1, 0, 1) + Vector3(0, 1.1, 0)


static func _flower() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var petal := SphereMesh.new()
	petal.radius = 0.034
	petal.height = 0.030
	petal.radial_segments = 6
	petal.rings = 3
	for i in 5:
		var a := TAU * i / 5.0
		st.append_from(petal, 0, Transform3D(Basis(), Vector3(cos(a) * 0.040, 0.17, sin(a) * 0.040)))
	var stem := CylinderMesh.new()
	stem.top_radius = 0.006
	stem.bottom_radius = 0.008
	stem.height = 0.17
	stem.radial_segments = 4
	st.append_from(stem, 0, Transform3D(Basis(), Vector3(0, 0.085, 0)))
	return st.commit()


const TENT := Vector3(-2.3, 0.85, 1.7)       # its middle, from home
const TENT_TURN := 0.5


## They hung them over the door of the tent.
func _antlers(parent: Node3D) -> void:
	var from: ArrayMesh = load("res://assets/pets/old_moss/pet.res").mesh
	for i in from.get_surface_count():
		if from.surface_get_name(i) != "antlers":
			continue
		var a := from.surface_get_arrays(i)
		a[Mesh.ARRAY_BONES] = null
		a[Mesh.ARRAY_WEIGHTS] = null
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var n := MeshInstance3D.new()
		n.name = "Antlers"
		n.mesh = m
		n.material_override = Look.thing(Color("a98457"), 0.006)
		var turn := Basis(Vector3.UP, TENT_TURN)
		n.transform = Transform3D(turn, Map.HOME + TENT + turn * (Vector3(0, 0.68, -1.27) - Vector3(0, 0.99, -0.62)))      # a foot on each side of the ridge
		parent.add_child(n)
		var stick := CylinderMesh.new()          # what they're tied to
		stick.top_radius = 0.030
		stick.bottom_radius = 0.038
		stick.height = 0.72
		stick.radial_segments = 7
		_put(parent, stick, Map.HOME + TENT + turn * Vector3(0, 0.63, -1.40), "6b4c36", Vector3(0, TENT_TURN, PI / 2), 0.006)


## Light the place for this hour, 0..24.
func at(hour: float) -> void:
	var i := 0
	while i < LIGHT.size() - 2 and LIGHT[i + 1][0] <= hour:
		i += 1
	var a: Array = LIGHT[i]
	var b: Array = LIGHT[i + 1]
	var k := clampf((hour - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	sun.light_color = Color(a[1]).lerp(Color(b[1]), k)
	sun.light_energy = lerpf(a[2], b[2], k) * (1.85 if low else 1.0)
	sky.sky_top_color = Color(a[3]).lerp(Color(b[3]), k)
	sky.sky_horizon_color = Color(a[4]).lerp(Color(b[4]), k)
	sky.ground_horizon_color = Color("5d6f35") * Color(a[5]).lerp(Color(b[5]), k)       # past the last tree it's still forest floor
	sky.ground_bottom_color = sky.ground_horizon_color.darkened(0.3)
	env.fog_light_color = sky.sky_horizon_color
	var tint := Color(a[5]).lerp(Color(b[5]), k)
	for m in _tufts:
		m.set_shader_parameter("day", tint)
	var up := sin(clampf((hour - 5.0) / 16.0, 0.0, 1.0) * PI) if hour > 5.0 and hour < 21.0 else 0.75          # after dark it's the moon
	sun.rotation = Vector3(-lerpf(0.42, 1.05, up), -0.75 + (hour - 12.0) * 0.05 if hour > 5.0 and hour < 21.0 else 0.6, 0)
	if fire != null:
		fire.visible = hour > 18.5 or hour < 7.5


func _stream(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 121:
		var x := -60.0 + i
		for side in 2:
			st.set_uv(Vector2(x, side))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x, 0.018, Map.stream(x) + (side * 2 - 1) * (Map.WET + 0.10)))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/stream.gdshader")
	m.material_override = sm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)


func _many(parent: Node3D, mesh: Mesh, spots: Array, mat: Material, shadow := true) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i][0])
		mm.set_instance_color(i, spots[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Trunks, and leaves in flat clumps. Past the edge a wall of the same trees, so the place ends in more forest.
func _trees(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var all: Array = Map.trees().duplicate()
	for ring in 2:
		var n := 54 + ring * 14
		for i in n:
			var a := TAU * i / n + rng.randf_range(-0.04, 0.04)
			var r := Map.EDGE + 1.6 + ring * 3.4 + rng.randf_range(0.0, 1.6)
			var p := Vector3(cos(a) * r, 0, sin(a) * r)
			if absf(p.z - Map.stream(p.x)) > Map.WET + 0.8:
				all.append([p, rng.randf_range(0.28, 0.45), rng.randf_range(6.5, 9.5), rng.randi() % 3])
	var trunks := []
	var tops := []
	var greens := [Color("6d8a3f"), Color("567a3c"), Color("8a9a45")]
	for t: Array in all:
		var lean := Basis.from_euler(Vector3(rng.randf_range(-0.05, 0.05), rng.randf() * TAU, rng.randf_range(-0.05, 0.05)))
		trunks.append([Transform3D(lean.scaled(Vector3(t[1], t[2] * 0.62, t[1])), t[0] + Vector3(0, t[2] * 0.31, 0)), Color.WHITE.darkened(rng.randf() * 0.25)])
		var c: Color = greens[t[3]]
		for k in 3:
			var w: float = t[2] * [0.30, 0.25, 0.17][k] * rng.randf_range(0.9, 1.15)
			var off := Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)) * (1.0 if k > 0 else 0.4)
			tops.append([Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(w, w * 0.62, w)), t[0] + off + Vector3(0, t[2] * [0.62, 0.80, 0.95][k], 0)), c.lightened(0.10 * k).darkened(rng.randf() * 0.15)])
	var trunk := CylinderMesh.new()
	trunk.bottom_radius = 1.12
	trunk.top_radius = 0.66
	trunk.height = 1.0
	trunk.radial_segments = 8
	trunk.rings = 1
	for m: ShaderMaterial in [Look.thing(Color("543a2b"), 0.012), Look.thing(Color.WHITE, 0.016)]:
		_wood.append(m)
		_wood.append(m.next_pass)
	_many(parent, trunk, trunks, _wood[0])
	_many(parent, _clump(), tops, _wood[2])


## Trees between the camera and these two open up.
func open_to(a: Vector3, b: Vector3, face: Vector3, you: Vector3) -> void:
	for m in _wood:
		m.set_shader_parameter("see_a", a)
		m.set_shader_parameter("see_b", b)
		m.set_shader_parameter("see_c", face)
		m.set_shader_parameter("see_d", you)
		m.set_shader_parameter("see_n", 4)
		var ink := m.shader == Look.LINE                      # the outline sits behind the trunk: it goes a little sooner and all the way
		m.set_shader_parameter("see_r", 1.25 if ink else 0.95)
		m.set_shader_parameter("see_stop", -0.35 if ink else 0.45)


## A clump of leaves: a ball with a hand-cut edge.
static func _clump() -> Mesh:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 14
	s.rings = 7
	var a := s.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var p := v[i]
		var ang := atan2(p.z, p.x)
		v[i] = p * (1.0 + 0.10 * sin(ang * 5.0 + p.y * 3.0) + 0.06 * sin(ang * 9.0 - p.y * 5.0))
	a[Mesh.ARRAY_VERTEX] = v
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


## Short tufts all over, and the tall grass you can hide in.
func _grass(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var short := []
	while short.size() < (700 if low else 3000):
		var p := Vector3(rng.randf_range(-28, 28), 0, rng.randf_range(-28, 28))
		if absf(p.z - Map.stream(p.x)) > Map.WET + 0.2 and not Map.in_grass(p) and p.distance_to(Map.HOME) > 2.2:
			short.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.5, 1.15)), p), Color.WHITE])
	_many(parent, _tuft(rng, 5, 0.012, 0.16, 0.11), short, _blade_mat(1.0), false)
	var tall := []
	for g: Array in Map.GRASS:
		var n := int(g[1] * g[1] * (7.0 if low else 15.0))
		for i in n:
			var a := rng.randf() * TAU
			var r: float = sqrt(rng.randf()) * g[1]
			tall.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, rng.randf_range(0.75, 1.2) * lerpf(1.0, 0.72, r / g[1]), 1)), g[0] + Vector3(cos(a) * r, 0, sin(a) * r)), Color.WHITE])
	_many(parent, _tuft(rng, 7, 0.030, 0.98, 0.34), tall, _blade_mat(7.0), false)


func _blade_mat(tall: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/grass_tuft.gdshader")
	m.set_shader_parameter("tall", tall)
	_tufts.append(m)
	return m


static func _tuft(rng: RandomNumberGenerator, blades: int, wide: float, tall: float, out_by: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in blades:
		var a := TAU * b / blades + rng.randf()
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * wide
		var root := out * out_by * 0.3
		var mid := out * out_by * 0.55 + Vector3(0, tall * 0.62, 0)
		var tip := out * out_by * rng.randf_range(0.9, 1.5) + Vector3(0, tall * rng.randf_range(0.8, 1.1), 0)
		for q in [[root - side, 0.0], [root + side, 0.0], [mid + side * 0.8, 0.62], [root - side, 0.0], [mid + side * 0.8, 0.62], [mid - side * 0.8, 0.62], [mid - side * 0.8, 0.62], [mid + side * 0.8, 0.62], [tip, 1.0]]:
			st.set_color(Color(q[1], q[1], q[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(q[0])
	return st.commit()


func _stones(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var rocks := []
	for i in 90:
		var x := rng.randf_range(-30, 30)
		var s := rng.randf_range(0.08, 0.30)
		var p := Vector3(x, s * 0.10, Map.stream(x) + (Map.WET + rng.randf_range(0.0, 0.7)) * (1 if rng.randf() < 0.5 else -1))
		if absf(p.x - 1.0) < 1.4 and s > 0.16:
			continue
		rocks.append([Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3(s * 1.3, s * 0.8, s)), p), Color.WHITE.darkened(rng.randf() * 0.25)])
	var rock := SphereMesh.new()
	rock.radial_segments = 7
	rock.rings = 4
	rock.radius = 1.0
	rock.height = 2.0
	_many(parent, rock, rocks, Look.thing(Color("7d7562"), 0.010))


## Home: a lean-to, a fire, a log, and the narrator's camera on its three legs. There's no cap on the lens.
func _home(parent: Node3D) -> void:
	var h := Node3D.new()
	h.position = Map.HOME
	parent.add_child(h)
	var camp := Node3D.new()                     # the tent and its door
	h.add_child(camp)
	var tent := PrismMesh.new()
	tent.size = Vector3(2.5, 1.7, 2.7)
	_put(camp, tent, TENT, "c08a4e", Vector3(0, TENT_TURN, 0), 0.010)
	var door := PrismMesh.new()
	door.size = Vector3(1.2, 1.15, 0.05)
	_put(camp, door, Vector3(-2.3, 0.58, 1.7) + Vector3(-sin(0.5), 0, -cos(0.5)) * 1.36, "3a2a30", Vector3(0, 0.5, 0), 0.0)
	var log_ := CylinderMesh.new()
	log_.top_radius = 0.19
	log_.bottom_radius = 0.21
	log_.height = 1.7
	log_.radial_segments = 9
	_put(h, log_, Vector3(1.5, 0.19, 1.3), "6b4c36", Vector3(0, -0.5, PI / 2), 0.008)
	for i in 8:
		var s := SphereMesh.new()
		s.radius = 0.12
		s.height = 0.18
		s.radial_segments = 7
		s.rings = 4
		_put(h, s, Vector3(cos(TAU * i / 8.0), 0.12, sin(TAU * i / 8.0)) * Vector3(0.40, 0.5, 0.40) + Vector3(0.1, 0, 0.4), "7d7562", Vector3(0, i, 0), 0.006)
	fire = Node3D.new()
	fire.position = Vector3(0.1, 0, 0.4)
	h.add_child(fire)
	for f: Array in [[0.17, 0.52, "d9512a", 0.0], [0.11, 0.36, "f0a035", 0.03], [0.06, 0.20, "ffe29a", 0.05]]:
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = f[0]
		c.height = f[1]
		c.radial_segments = 7
		var m := MeshInstance3D.new()
		m.mesh = c
		m.position = Vector3(0, f[1] * 0.5 + 0.04, -f[3])
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.albedo_color = Color(f[2])
		m.material_override = sm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fire.add_child(m)
	var cam := Node3D.new()                      # the camera, pointed at the way out
	cam.position = Vector3(2.5, 0, -0.9)
	cam.rotation.y = 0.45
	h.add_child(cam)
	for i in 3:
		var leg := CylinderMesh.new()
		leg.top_radius = 0.018
		leg.bottom_radius = 0.022
		leg.height = 1.25
		leg.radial_segments = 6
		var a := TAU * i / 3.0
		_put(cam, leg, Vector3(sin(a) * 0.20, 0.60, cos(a) * 0.20), "4a3b33", Vector3(-cos(a) * 0.32, 0, sin(a) * 0.32), 0.004)
	var box := BoxMesh.new()
	box.size = Vector3(0.24, 0.24, 0.36)
	_put(cam, box, Vector3(0, 1.30, 0), "2f3a42", Vector3.ZERO, 0.005)
	var lens := CylinderMesh.new()
	lens.top_radius = 0.075
	lens.bottom_radius = 0.065
	lens.height = 0.16
	lens.radial_segments = 12
	_put(cam, lens, Vector3(0, 1.30, -0.25), "20262c", Vector3(-PI / 2, 0, 0), 0.004)
	var glass := CylinderMesh.new()
	glass.top_radius = 0.058
	glass.bottom_radius = 0.058
	glass.height = 0.01
	glass.radial_segments = 12
	_put(cam, glass, Vector3(0, 1.30, -0.332), "7fb4c4", Vector3(-PI / 2, 0, 0), 0.0)
	for i in 2:
		var reel := CylinderMesh.new()
		reel.top_radius = 0.10
		reel.bottom_radius = 0.10
		reel.height = 0.05
		reel.radial_segments = 12
		_put(cam, reel, Vector3(0, 1.50, -0.07 + 0.19 * i), "4a3b33", Vector3(0, 0, PI / 2), 0.004)
	see_past(camp)
	see_past(cam)


## Anything tall enough to hide an animal goes the way of the trees.
func see_past(on: Node3D) -> void:
	for m: MeshInstance3D in on.find_children("*", "MeshInstance3D", true, false):
		var mat := m.material_override as ShaderMaterial
		while mat != null:
			_wood.append(mat)
			mat = mat.next_pass as ShaderMaterial


func _put(on: Node3D, mesh: Mesh, at_: Vector3, color: String, turn: Vector3, line: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at_
	m.rotation = turn
	var mat: ShaderMaterial = Look.thing(Color(color), line)
	if line == 0.0:
		mat.next_pass = null
	m.material_override = mat
	on.add_child(m)
