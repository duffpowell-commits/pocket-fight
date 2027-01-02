extends SceneTree
## Scars on the first pet and on some grown ones, from both sides:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --script tools/scar_shot.gd -- --out=/tmp/scars
const Beast = preload("res://scripts/beast.gd")
const Scars = preload("res://scripts/scars.gd")
const Recipe = preload("res://scripts/pets/pet_recipe.gd")
const Maker = preload("res://scripts/pets/pet_maker.gd")
const MadePet = preload("res://scripts/pets/made_pet.gd")
var out := "/tmp/scars"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	root.get_node("Settings").values["tier"] = 2
	var w := Node3D.new()
	root.add_child(w)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.5, 0)
	w.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("9fb08a")
	w.add_child(env)
	var cam := Camera3D.new()
	cam.fov = 34.0
	w.add_child(cam)
	var all := []
	for side: int in [1, -1]:
		for place: String in Scars.PLACES:
			all.append({"by": "boar" if (all.size() + int(side < 0)) % 2 == 0 else "moss", "at": place, "side": side})
	var leads := ["fox", "giraffe", "shark", "snake", "octopus", "owl"]
	for i in leads.size() + 1:
		var b := Beast.new()
		b.mark = 1.4
		if i > 0:
			var lead: String = leads[i - 1]
			var recipe := Recipe.fresh([lead, "owl" if lead == "fox" else "fox"], lead, lead)
			assert(recipe.v == 2)
			b.made = MadePet.data(Maker.whole(recipe))
		w.add_child(b)
		b.wear_scars(all)
		b.drive(0.01, 0.0, 0.0)
		for side: int in [1, -1]:
			cam.look_at_from_position(Vector3(side * 2.6, 1.05, -0.5), Vector3(0, 0.5, -0.1))
			for k in 4: await process_frame
			root.get_texture().get_image().save_png("%s/pet%d_%s.png" % [out, i, "right" if side > 0 else "left"])
		b.free()
	print("SCARS ", out)
	quit()
