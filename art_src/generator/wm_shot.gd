extends SceneTree
const Monster = preload("res://scripts/monster.gd")
const View = preload("res://scripts/monster_view.gd")
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("/home/user/wm/today")
	var says := ["cat snake zebra","zebra snake cat","owl crocodile deer","shark bunny wolf","bat bear frog","ant horse","cat","snake","zebra","lion moth goat","ant cat"]
	root.transparent_bg = true
	RenderingServer.set_default_clear_color(Color(0,0,0,0))
	for s in says:
		var r: Dictionary = Monster.from_text(s)
		print(s, " => ", r["design"])
		var v := View.new(); v.animate=false; v.stage=false; v.size=Vector2(540,540); v.fit=1.25
		v.design = r["design"]
		root.add_child(v)
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/home/user/wm/today/"+s.replace(" ","_")+".png")
		v.queue_free(); await process_frame
	quit()
