extends SceneTree
## One picture of any scene from the real engine, at the shape of Duff's phone:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1560x720 --script tools/look.gd -- \
##     --scene=res://scenes/title.tscn --out=/tmp/title.png [--frames=10] [--call=method]
func _initialize() -> void:
	var o := {"scene": "", "out": "/tmp/look.png", "frames": "10", "call": ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	await process_frame
	root.get_node("Settings").values["intro_seen"] = true
	change_scene_to_file(o["scene"])
	for i in int(o["frames"]):
		await process_frame
	if o["call"] != "":
		current_scene.call(o["call"])
		for i in 6:
			await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(o["out"])
	print("LOOK ", o["out"])
	quit()
