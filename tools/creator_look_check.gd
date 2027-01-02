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

# Render the visible game, not a model-only geometry proxy. Freeze the breathing
# phase so screenshots can be compared pixel for pixel.
func _frame_image() -> Image:
	await _frames(3)
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _fixture(parts: Dictionary) -> void:
	var d := Monster.fresh()
	d.merge({"name": "ReviewCase", "body": "Bean", "color": "Plum", "accent": "Mint",
		"mood": "Bold", "ears": "None", "top": "None", "tail": "None",
		"back": "None", "marks": "None", "snout": "Flat", "eyes": "Dot",
		"chub": 0.0, "head": 1.0, "size": 1.0, "legs": 0.0}, true)
	d.merge(parts, true)
	game.design = Monster.clean(d)
	game._refresh()
	game.view.animate = false
	game.view.act_name = ""
	game.view.t = 0.0
	game.view.queue_redraw()


func _close_color(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.025 and absf(a.g - b.g) < 0.025 and absf(a.b - b.b) < 0.025


func _gold(c: Color) -> bool:
	for shade in Look.GOLD_2D:
		if _close_color(c, shade):
			return true
	return false


func _review_occlusion() -> void:
	# With/without spikes share the same Bean head-dominated framing. A gold
	# pixel replacing a head-colour pixel in the control image is an occluded join.
	_fixture({})
	await _tap("BACK")
	var plain := await _frame_image()
	await _tap("SPIKES")
	var spiked := await _frame_image()
	var lite := Monster.COLORS["Plum"].lightened(0.22)
	var covered := 0
	var exposed := 0
	var preview: Rect2 = game.view.get_global_rect()
	var tf := root.get_final_transform()
	var bounds := Rect2i(tf * preview.position, tf * preview.end - tf * preview.position)
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var after := spiked.get_pixel(x, y)
			var before := plain.get_pixel(x, y)
			if _gold(after) and not _gold(before):
				if _close_color(before, lite) or _close_color(before, lite.darkened(0.20)):
					covered += 1
				else:
					exposed += 1
	_check(covered == 0, "hidden back spike cannot paint gold over Bean cheek (%d head pixels)" % covered)
	_check(exposed > 0, "exposed back spike retains visible gold (%d pixels)" % exposed)
	await _shot("spike_occlusion")


func _review_climb() -> void:
	_fixture({"ears": "Long"})
	await _tap("MOVE")
	await _tap("CLIMB")
	_check(game.view.act_name == "Climb", "CLIMB begins from actual MOVE tap")
	# Deterministic peak of the existing animation after the real tap, without
	# racing the CI renderer or changing the duration/distance of the action.
	game.view.act_t = game.view.act_len * 0.5
	game.view.stage = false
	game.view.queue_redraw()
	var apex := await _frame_image()
	game.view.hide()
	var blank := await _frame_image()
	game.view.show()
	game.view.stage = true
	game.view.queue_redraw()
	# Compare to the same live UI with only the creature hidden. This measures
	# the actual ink silhouette (not an assumed rect), including stray pixels
	# over the header. Require clear space before the edge to catch clipping.
	var min_y := apex.get_height()
	var max_y := -1
	var min_x := apex.get_width()
	var max_x := -1
	for y in range(apex.get_height()):
		for x in range(apex.get_width()):
			if not _close_color(apex.get_pixel(x, y), blank.get_pixel(x, y)):
				min_y = mini(min_y, y)
				max_y = maxi(max_y, y)
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
	var preview: Rect2 = game.view.get_global_rect()
	var tf := root.get_final_transform()
	var start := tf * preview.position
	var end := tf * preview.end
	_check(max_y > min_y and max_x > min_x and min_y >= ceili(start.y) + 3 and max_y <= floori(end.y) - 3
		and min_x >= ceili(start.x) + 3 and max_x <= floori(end.x) - 3,
		"CLIMB apex ink inside preview with clearance (ink y=%d..%d; preview y=%.1f..%.1f)" % [min_y, max_y, start.y, end.y])
	await _shot("climb_apex")
	game.view.act_name = ""
	game.view.animate = true
	game.view.queue_redraw()


func _review_scroll() -> void:
	# At 390x844 the ten choices fit even at huge text. A shorter upright
	# window (e.g. a browser with chrome onscreen) makes the overflow real.
	root.size = Vector2i(390, 650)
	await _frames(8)
	await _tap("COLOR")
	var scroll := game.find_child("Options", true, false) as ScrollContainer
	var target := _button("EMBER")
	if scroll == null or target == null:
		_check(false, "scrollable COLOR choice present")
		return
	var area := scroll.get_global_rect()
	_check(not area.encloses(target.get_global_rect()), "COLOR Ember initially offscreen")
	# Swipe the actual ScrollContainer and tap the revealed chip using the
	# game's normal touchscreen input. No direct scroll setters or button signals.
	var initial := scroll.scroll_vertical
	var tf := root.get_final_transform()
	var start := tf * Vector2(area.get_center().x, area.end.y - 28.0)
	var end := tf * Vector2(area.get_center().x, area.position.y + 28.0)
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = start
	touch.pressed = true
	Input.parse_input_event(touch)
	await _frames(4)
	var last := start
	for i in range(1, 7):
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = start.lerp(end, float(i) / 6.0)
		drag.relative = drag.position - last
		drag.screen_relative = drag.relative
		last = drag.position
		Input.parse_input_event(drag)
		await _frames(3)
	touch = InputEventScreenTouch.new()
	touch.index = 0
	touch.position = end
	touch.pressed = false
	Input.parse_input_event(touch)
	await _frames(16)
	_check(scroll.scroll_vertical > initial and area.encloses(target.get_global_rect()), "actual touch scroll reveals initially hidden Ember")
	var point := tf * target.get_global_rect().get_center()
	for down in [true, false]:
		touch = InputEventScreenTouch.new()
		touch.index = 0
		touch.position = point
		touch.pressed = down
		Input.parse_input_event(touch)
		await _frames(4)
	_check(game.design["color"] == "Ember" and game.view.design["color"] == "Ember", "scrolled color button activates styled recolor")
	if shots != "":
		var image := await _frame_image()
		_check(image.get_size() == Vector2i(390, 650) and image.save_png(shots.path_join("creation_scrolled_choice.png")) == OK,
			"saved 390x650 scroll evidence")
	root.size = Vector2i(390, 844)
	await _frames(8)


func _run() -> void:
	root.size = Vector2i(390, 844)
	await _frames()
	# Start at title and tap MORE, then NEW MONSTER, with a temporary user data directory supplied
	# by the runner. The real title and loader are used, not a detached preview mock.
	root.get_node("Save").clear()
	root.get_node("Settings").set_value("low_graphics", false)
	change_scene_to_file("res://scenes/title.tscn")
	await _frames(8)
	await _tap("MORE")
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
	await _review_scroll()
	settings.set_value("text_size", 1)
	settings.set_value("left_handed", false)
	await _frames(8)
	await _review_occlusion()
	await _review_climb()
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
	var last: WeakRef = weakref(game)
	current_scene.queue_free()
	await _frames(4)
	_check(last.get_ref() == null, "creator scene released before exit")
	root.get_node("Audio").hush()
	await create_timer(0.3).timeout       # let the mixer release the title loop
	print("CREATOR LOOK " + ("FAIL" if failed else "PASS"))
	quit(1 if failed else 0)
