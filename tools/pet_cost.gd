extends SceneTree
## What a pet costs to draw, for comparing two builds on the same machine. Not a phone number: a sandbox draws in software.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --script tools/pet_cost.gd -- --pet=res://assets/pets/fso_owl
const Pet = preload("res://scripts/pet_3d.gd")


func _initialize() -> void:
	var folder := "res://assets/pets/fso_owl"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pet="):
			folder = a.trim_prefix("--pet=")
	await process_frame
	var world := Node3D.new()
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, -0.7, 0)
	world.add_child(sun)
	var cam := Camera3D.new()                    # the boar fight's camera
	cam.fov = 40.0
	world.add_child(cam)
	var f := Vector3(0, 0.3, -0.96)
	cam.position = f + Vector3(sin(0.85) * cos(0.4), sin(0.4), cos(0.85) * cos(0.4)) * 5.24
	cam.look_at(f)
	var pet := Pet.new()
	pet.folder = folder
	world.add_child(pet)
	pet.set_process(false)
	for n in [0, 6, 16, -1]:
		pet.visible = n >= 0
		if n >= 0:
			pet.set_shells(n)
		for i in 3:
			await process_frame
		var t0 := Time.get_ticks_usec()
		for i in 8:
			await process_frame
		var ms := (Time.get_ticks_usec() - t0) / 8000.0
		print("COST %s layers %d: %.1f ms a frame, %d draw calls, %d triangles" % [folder.get_file(), n, ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
