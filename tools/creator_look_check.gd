extends SceneTree
## Creator-only portrait gate: actual scene, normal button taps, saved state, and real
## renderer screenshots (run with a display at --resolution 390x844).
const Monster = preload("res://scripts/monster.gd")
const Look = preload("res://scripts/look.gd")
var failed := false
var shots := ""
var game: Control

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots = arg.trim_prefix("--shots=")
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	print(("CREATOR PASS " if ok else "CREATOR FAIL ") + message)
	failed = failed or not ok

func _frames(n: int = 4) -> void:
	for i in n:
		await process_frame

func _button(prefix: String) -> Button:
	for node in root.find_children("*", "Button", true, false):
		if node.is_visible_in_tree() and not node.disabled and node.text.begins_with(prefix) and not node.is_queued_for_deletion():
			return node
	return null

func _tap(prefix: String) -> void:
	var button := _button(prefix)
	if button == null:
		_check(false, "button " + prefix)
		return
	var point := button.get_global_rect().get_center()
	var rect := root.get_visible_rect()
	_check(rect.has_point(point), "tap in viewport " + prefix)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = root.get_final_transform() * point
		event.global_position = event.position
		Input.parse_input_event(event)
		await _frames(3)

func _shot(name: String) -> void:
	if shots == "":
		return
	DirAccess.make_dir_recursive_absolute(shots)
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image != null and image.get_size() == Vector2i(390, 844), "390x844 capture " + name)
	if image != null:
		_check(image.save_png(shots.path_join("creation_" + name + ".png")) == OK, "saved screenshot " + name)

func _all_tabs() -> bool:
	var viewport := root.get_visible_rect()
	var rect: Rect2 = game.strip.get_global_rect()
	if not viewport.encloses(rect) or game.strip.get_child_count() != game.FIELDS.size():
		return false
	for b in game.strip.get_children():
		if not viewport.encloses(b.get_global_rect()) or not rect.encloses(b.get_global_rect()):
			return false
		if b.size.x + 0.5 < b.get_combined_minimum_size().x or b.size.y + 0.5 < b.get_combined_minimum_size().y:
			return false
	return true

func _run() -> void:
	root.size = Vector2i(390, 844)
	await _frames()
	# Start at title and tap NEW MONSTER, with a temporary user data directory supplied
	# by the runner. The real title and loader are used, not a detached preview mock.
	root.get_node("Save").clear()
	root.get_node("Settings").set_value("low_graphics", false)
	change_scene_to_file("res://scenes/title.tscn")
	await _frames(8)
	await _tap("NEW MONSTER")
	for i in range(900):
		if current_scene != null and current_scene.name == "Game":
			break
		await process_frame
	game = current_scene
	if game == null or game.name != "Game":
		_check(false, "title opens Game")
		quit(1)
		return
	await _frames(8)
	var styled: bool = game.view.get("creation_look") == true and game.view.design == game.design
	_check(styled, "actual creation view uses the locked style")
	_check(_all_tabs(), "all 14 tabs fully in the portrait viewport")
	var preview_rect: Rect2 = game.view.get_global_rect()
	_check(absf(preview_rect.get_center().x - root.get_visible_rect().get_center().x) < 2.0, "preview centred above tabs")
	if failed:
		print("CREATOR LOOK FAIL")
		quit(1)
		return
	# Preserve first-open state, but choose an existing deterministic seed to exercise parts
	# and make screenshot evidence reproducible on every exact-head run.
	await _shot("open")
	await _tap("MOVE")
	await _tap("CLIMB")
	_check(game.design["move"] == "Climb", "MOVE selection")
	await _shot("move")
	await _tap("DESCRIBE")
	game.find_child("DescribeText", true, false).text = "green dragon with wings and belly named Ember"
	await _tap("MAKE A NEW ONE")
	await _frames(10)
	_check(game.design["name"] == "Ember" and game.design["back"] == "Wings" and game.view.design == game.design and game.view.creation_look,
		"DESCRIBE uses the same styled view and parts")
	await _shot("describe")
	await _tap("COLOR")
	await _tap("PLUM")
	_check(game.design["color"] == "Plum" and game.view.design["color"] == "Plum" and game.view.creation_look, "COLOR recolors the styled creature")
	await _shot("color")
	var before: Dictionary = game.design.duplicate()
	game.rng.seed = 13
	await _tap("SURPRISE")
	_check(game.design != before and game.view.creation_look and game.view.design == game.design, "SURPRISE regenerates the styled creature")
	await _shot("surprise")
	await _tap("UNDO")
	_check(game.design == before and game.view.design == before, "UNDO restores the existing design")
	await _tap("EMBER")
	game.find_child("NameText", true, false).text = "LookTest"
	await _tap("SAVE NAME")
	var saved: Dictionary = root.get_node("Save").read()
	_check(game.design["name"] == "LookTest" and Monster.clean(saved["monster"]) == game.design, "name and existing save round-trip")
	# All existing tabs can be activated by their displayed coordinates.
	for f in game.FIELDS:
		var label: String = "SHAPE" if f == "shape" else Monster.TITLES[f]
		await _tap(label)
		_check(game.field == f, "tab active " + f)
	# Accessibility rebuild must not lose tabs, selection, or the styled view.
	var settings := root.get_node("Settings")
	settings.set_value("text_size", 3)
	settings.set_value("left_handed", true)
	await _frames(8)
	_check(_all_tabs() and game.view.creation_look and game.design["name"] == "LookTest", "huge text and left-handed creator retain all tabs and design")
	await _tap("2ND COLOR")
	_check(game.field == "accent", "full second-color tab still tappable at huge text")
	settings.set_value("text_size", 1)
	settings.set_value("left_handed", false)
	await _frames(8)
	# Render every existing visual part type on the actual view. This catches invalid
	# polygons or unsupported parts without minting a single new design option.
	var tested_parts := 0
	var all_parts_ok := true
	for key in ["body", "ears", "eyes", "snout", "mouth", "tail", "marks", "top", "back", "color", "accent"]:
		game.pick_field(key)
		for value in Monster.PARTS[key]:
			if key == "accent" and game.design["color"] == value:
				game.set_part("color", "Snow" if value != "Snow" else "Coal", false)
			game.set_part(key, value, false)
			await process_frame
			all_parts_ok = all_parts_ok and game.view.creation_look and game.view.design == game.design and game.design[key] == value
			tested_parts += 1
	_check(all_parts_ok, "all %d existing visual part and palette options draw in the creation view" % tested_parts)
	game.checkpoint()
	# Every approved body classification is deterministic and independent of color.
	_check(Look.coat_2d("Round") == "fur" and Look.coat_2d("Leggy") == "fur" and Look.coat_2d("Bean") == "feather"
		and Look.coat_2d("Slink") == "scale", "Duff's four coat mappings")
	current_scene.queue_free()
	await _frames(4)
	print("CREATOR LOOK " + ("FAIL" if failed else "PASS"))
	quit(1 if failed else 0)
