extends SceneTree
func _initialize() -> void:
	await process_frame
	var w := Node3D.new()
	root.add_child(w)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("9aa3ad")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c8ccd6")
	e.ambient_light_energy = 0.45
	var we := WorldEnvironment.new()
	we.environment = e
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, -0.6, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	w.add_child(sun)
	var g := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(60, 60)
	g.mesh = pl
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("848c95")
	g.material_override = gm
	w.add_child(g)
	var p = load("res://scripts/pet_3d.gd").new()
	p.folder = "res://assets/pets/fso_owl"
	w.add_child(p)
	p.set_process(false)
	var clay := StandardMaterial3D.new()
	clay.albedo_color = Color("c9c4bb")
	clay.roughness = 0.9
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("55524e")
	for i in p.body.mesh.get_surface_count():
		var nm: String = p.body.mesh.surface_get_name(i)
		p.body.set_surface_override_material(i, dark if nm in ["eye", "claws"] else clay)
	var cam := Camera3D.new()
	cam.fov = 26.0
	w.add_child(cam)
	for v in [["front", PI, 0.10, 4.4], ["side", PI / 2, 0.06, 4.4], ["rear", 0.0, 0.10, 4.4], ["quarter", PI - 0.75, 0.16, 4.4]]:
		var f := Vector3(0, 0.52, 0.05)
		cam.position = f + Vector3(sin(v[1]) * cos(v[2]), sin(v[2]), cos(v[1]) * cos(v[2])) * v[3]
		cam.look_at(f)
		await _snap(v[0])
	# the boar fight's own camera (branch cjb131, e594212): 0.85 rad off the pet's back, 0.40 up, 4.0 + 0.62 x gap, fov 40
	cam.fov = 40.0
	for d in [2.0]:
		var f := Vector3(0, 0.30, -d * 0.48)
		var dist: float = 4.0 + d * 0.62
		cam.v_offset = -0.03 * dist
		cam.position = f + Vector3(sin(0.85) * cos(0.40), sin(0.40), cos(0.85) * cos(0.40)) * dist
		cam.look_at(f)
		await _snap("game")
		p.go_to(Vector3(0, 0, -4))
		p._pace = 1.0
		p._phase = 0.35
		p._pose(0.016)
		await _snap("game_walk")
	print("CLAY")
	quit()
func _snap(n: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/clay_%s.png" % n)
