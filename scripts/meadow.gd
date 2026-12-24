extends RefCounted
## The plain grass the pet test, the speed test and the boar fight all stand on. No nodes of its own:
##   Meadow.build(self, low_graphics)


## Sky, sun, ground, far hills and grass, added under `parent`. `low` = no shadows, a fifth of the grass.
static func build(parent: Node3D, low: bool) -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("4f87b8")
	sm.sky_horizon_color = Color("f1d9b4")
	sm.ground_horizon_color = Color("b9b98a")
	sm.ground_bottom_color = Color("55663a")
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d8d6cc")
	e.ambient_light_energy = 0.95 if low else 0.70
	e.fog_enabled = true
	e.fog_light_color = Color("e6d6b6")
	e.fog_density = 0.010
	e.fog_sky_affect = 0.15
	var we := WorldEnvironment.new()
	we.environment = e
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.72, -0.75, 0)
	sun.light_color = Color("fff0d2")
	# Without shadows this renderer adds the sun up differently and everything goes dim: the same look needs more sun.
	sun.light_energy = 2.5 if low else 1.35
	sun.shadow_enabled = not low
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 14.0
	sun.shadow_blur = 1.6
	parent.add_child(sun)
	var ground := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(90, 90)
	ground.mesh = pl
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://shaders/meadow.gdshader")
	ground.material_override = gm
	parent.add_child(ground)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 9:                               # far hills
		var h := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radial_segments = 32
		s.rings = 12
		h.mesh = s
		var a := TAU * i / 9.0 + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(30.0, 38.0)
		h.position = Vector3(cos(a) * r, -1.5, sin(a) * r)
		h.scale = Vector3(rng.randf_range(16, 26), rng.randf_range(6, 13), rng.randf_range(16, 26))
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("2c4526").lerp(Color("46603a"), rng.randf())
		m.roughness = 1.0
		m.metallic_specular = 0.0
		h.material_override = m
		parent.add_child(h)
	_grass(parent, rng, low)


static func _grass(parent: Node3D, rng: RandomNumberGenerator, low: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 5:                               # one tuft: five bent blades
		var a := TAU * b / 5.0 + rng.randf()
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.012
		var root := out * 0.02
		var tip := out * rng.randf_range(0.05, 0.11) + Vector3(0, rng.randf_range(0.10, 0.20), 0)
		for q in [[root - side, 0.0], [root + side, 0.0], [tip, 1.0]]:
			st.set_color(Color(q[1], q[1], q[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(q[0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = 500 if low else 2600
	for i in mm.instance_count:
		var r := sqrt(rng.randf()) * 11.0
		var a := rng.randf() * TAU
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.5, 1.15)), Vector3(cos(a) * r, 0, sin(a) * r))
		mm.set_instance_transform(i, t)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://shaders/grass_tuft.gdshader")
	mi.material_override = gm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
