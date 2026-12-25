extends Control
## The game screen: the monster creator. This IS the game for the one-week test (docs/PITCH.md):
## build a monster by tapping parts, by describing it in words, or by rolling a surprise, then
## take it into one short test fight (scripts/fight.gd).
##
## Foundation pieces kept from the starter: PAUSE button, Android back = close sheet / pause,
## auto-pause + save when the app goes to the background, pause menu (resume / settings / bug /
## quit), autosave after every change + CONTINUE, left-handed layout, text size, high contrast.
## There is no GAME OVER here: a creator can't be lost. The fight has its own win / faint screens.

const UI = preload("res://scripts/ui.gd")
const SettingsSheet = preload("res://scripts/settings_sheet.gd")
const BugReport = preload("res://scripts/bug_report.gd")
const Monster = preload("res://scripts/monster.gd")
const View = preload("res://scripts/monster_view.gd")
const Fight = preload("res://scripts/fight.gd")

## The strip of tabs under the monster, in order. "shape" is the four sliders. MOVE sits second
## because it is the one choice a fight reads.
const FIELDS := ["body", "move", "color", "accent", "eyes", "ears", "snout", "mouth", "tail", "top", "back", "marks", "shape", "mood"]
const SPLIT := 0.45              # wide screen: the monster takes this much of the width
const EXAMPLES := ["a fat blue cat with horns", "grumpy red dragon named Gus", "tiny shy pink bunny with spots",
	"long green lizard, one eye, no tail", "goofy yellow duck", "black wolf with white stripes"]

var design: Dictionary = Monster.fresh()
var prev: Dictionary = {}            # one step of UNDO for describe / surprise
var wins := 0
var field := "body"
var paused := false
var over := false                    # never true here; the bot and dev menu read it
var rng := RandomNumberGenerator.new()
var last_heard: Array = []           # what the last description understood (shown + tested)
var last_missed: Array = []

var view: View
var name_btn: Button
var pause_btn: Button
var status: Label
var undo_btn: Button
var strip: Container
var options: Control
var sheet_box: VBoxContainer
var fight: Control
var _settings: Node
var _save: Node
var _portrait := false


func _ready() -> void:
	_settings = get_node("/root/Settings")
	_save = get_node("/root/Save")
	_settings.changed.connect(_on_setting)
	rng.randomize()
	var d: Dictionary = _save.read()
	if d.is_empty():
		design = Monster.surprise(rng)      # a new game hatches something, never a blank
	else:
		design = Monster.clean(d.get("monster", {}))
		var w: Variant = d.get("wins", 0)
		wins = int(w) if typeof(w) in [TYPE_INT, TYPE_FLOAT] else 0
	_build()
	resized.connect(_on_resize)
	checkpoint()
	get_node("/root/Audio").music("music_loop")


# ---------------------------------------------------------------- state + saving

func state() -> Dictionary:
	return {"monster": design, "wins": wins}


func checkpoint() -> void:
	_save.write(state())


func bug_state() -> String:
	if is_instance_valid(fight):
		return fight.bug_state()
	return "creator field %s wins %d paused %s monster %s" % [field, wins, paused, JSON.stringify(design)]


# ---------------------------------------------------------------- layout

func _on_setting(key: String) -> void:
	if key in ["text_size", "high_contrast", "left_handed"]:
		_build()


func _on_resize() -> void:
	# Native portrait and expanded web canvases share the same create flow.
	if (size.y > size.x) != _portrait:
		_build.call_deferred()


func _build() -> void:
	for c in get_children():
		if not c.is_in_group("sheet") and c != fight:
			remove_child(c)
			c.queue_free()
	_portrait = size.y > size.x
	theme = UI.theme()
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	move_child(bg, 0)

	view = View.new()
	view.design = design
	view.animate = not _settings.get_value("low_graphics")
	view.creation_look = true
	if _portrait:
		_build_portrait()
		_finish_layout()
		return
	view.fit = 1.25
	view.anchor_right = SPLIT             # wide: the monster on the left, its parts on the right
	view.anchor_bottom = 1.0
	view.offset_top = 104
	view.offset_bottom = -112
	add_child(view)
	var poke := Control.new()              # tap the monster: it hops
	poke.anchor_left = SPLIT * 0.2
	poke.anchor_right = SPLIT * 0.8
	poke.anchor_bottom = 1.0
	poke.offset_top = 120
	poke.offset_bottom = -120
	poke.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			view.act("hop")
			get_node("/root/Audio").sfx("good", 1.2))
	add_child(poke)

	var left: bool = _settings.get_value("left_handed")
	pause_btn = UI.button("PAUSE", pause)
	pause_btn.anchor_left = 0.0 if left else 1.0
	pause_btn.anchor_right = pause_btn.anchor_left
	pause_btn.offset_left = 24 if left else -174
	pause_btn.offset_right = pause_btn.offset_left + 150
	pause_btn.offset_top = 30
	pause_btn.offset_bottom = 30 + UI.MIN_TOUCH
	add_child(pause_btn)
	name_btn = UI.button("", _name_sheet)
	name_btn.anchor_right = SPLIT
	name_btn.offset_left = 190 if left else 24
	name_btn.offset_right = -12
	name_btn.offset_top = 30
	name_btn.offset_bottom = 30 + UI.MIN_TOUCH
	name_btn.clip_text = true
	add_child(name_btn)

	# status line + UNDO
	status = UI.label("", 20)
	status.anchor_right = SPLIT
	status.anchor_top = 1.0
	status.anchor_bottom = 1.0
	status.offset_left = 24
	status.offset_right = -150
	status.offset_top = -102
	status.offset_bottom = -30
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(status)
	undo_btn = UI.button("UNDO", undo)
	undo_btn.anchor_left = SPLIT
	undo_btn.anchor_right = SPLIT
	undo_btn.anchor_top = 1.0
	undo_btn.anchor_bottom = 1.0
	undo_btn.offset_left = -140
	undo_btn.offset_right = -20
	undo_btn.offset_top = -102
	undo_btn.offset_bottom = -30
	add_child(undo_btn)

	# strip of part tabs (swipe sideways)
	var strip_scroll := ScrollContainer.new()
	strip_scroll.name = "Strip"
	strip_scroll.anchor_left = SPLIT
	strip_scroll.anchor_right = 1.0
	strip_scroll.offset_right = -16
	strip_scroll.offset_top = 116
	strip_scroll.offset_bottom = 116 + UI.MIN_TOUCH + 14
	strip_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(strip_scroll)
	strip = HBoxContainer.new()
	strip.add_theme_constant_override("separation", 10)
	strip_scroll.add_child(strip)
	for f in FIELDS:
		var b := UI.button(_field_title(f), func(): pick_field(f))
		b.custom_minimum_size.x = 118
		b.toggle_mode = true
		b.set_meta("field", f)
		strip.add_child(b)

	# options for the picked tab
	var opt_scroll := ScrollContainer.new()
	opt_scroll.name = "Options"
	opt_scroll.anchor_left = SPLIT
	opt_scroll.anchor_right = 1.0
	opt_scroll.anchor_bottom = 1.0
	opt_scroll.offset_left = 0
	opt_scroll.offset_right = -16
	opt_scroll.offset_top = 116 + UI.MIN_TOUCH + 22
	opt_scroll.offset_bottom = -124
	opt_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(opt_scroll)
	options = VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_theme_constant_override("separation", 10)
	opt_scroll.add_child(options)

	# bottom bar: the three big verbs
	var bar := HBoxContainer.new()
	bar.anchor_left = SPLIT
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = 0
	bar.offset_right = -16
	bar.offset_top = -118
	bar.offset_bottom = -30
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)
	var verbs := [["DESCRIBE", describe_sheet], ["SURPRISE", surprise], ["FIGHT", open_fight]]
	if left:
		verbs.reverse()
	for v in verbs:
		var b2 := UI.button(v[0], v[1], 88)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.autowrap_mode = TextServer.AUTOWRAP_OFF
		b2.clip_text = true                 # equal thirds, whatever the text size
		b2.add_theme_font_size_override("font_size", mini(UI.font_size(24), 26))
		bar.add_child(b2)

	_finish_layout()


func _finish_layout() -> void:
	if is_instance_valid(fight):
		move_child(fight, -1)
	for sh in get_tree().get_nodes_in_group("sheet"):   # open sheets stay on top of the rebuilt screen
		if sh.get_parent() == self:
			move_child(sh, -1)
	_refresh()
	pick_field(field)


## Portrait: the preview is centred above four readable columns of tabs; no horizontal
## scrolling or half-visible labels. The choices alone scroll, with the three verbs fixed.
func _build_portrait() -> void:
	var left: bool = _settings.get_value("left_handed")
	var page := VBoxContainer.new()
	page.name = "CreatorPortrait"
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 18
	page.offset_right = -18
	page.offset_top = 18
	page.offset_bottom = -18
	page.add_theme_constant_override("separation", 10)
	add_child(page)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	page.add_child(header)
	pause_btn = UI.button("PAUSE", pause, 100)
	pause_btn.custom_minimum_size.x = 180
	pause_btn.add_theme_font_size_override("font_size", UI.font_size(30))
	name_btn = UI.button("", _name_sheet, 100)
	name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_btn.clip_text = true
	name_btn.add_theme_font_size_override("font_size", UI.font_size(30))
	if left:
		header.add_child(pause_btn)
		header.add_child(name_btn)
	else:
		header.add_child(name_btn)
		header.add_child(pause_btn)

	# This region has a real preview and poke target with matching bounds.
	var preview := Control.new()
	preview.name = "CreatorPreview"
	preview.custom_minimum_size.y = 380
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.size_flags_stretch_ratio = 1.5
	page.add_child(preview)
	view.fit = 1.0
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.add_child(view)
	var poke := Control.new()
	poke.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	poke.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			view.act("hop")
			get_node("/root/Audio").sfx("good", 1.2))
	preview.add_child(poke)

	var info := HBoxContainer.new()
	info.add_theme_constant_override("separation", 12)
	page.add_child(info)
	status = UI.label("", 26)
	status.custom_minimum_size.y = 94
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info.add_child(status)
	undo_btn = UI.button("UNDO", undo, 96)
	undo_btn.custom_minimum_size.x = 170
	undo_btn.add_theme_font_size_override("font_size", UI.font_size(30))
	info.add_child(undo_btn)

	var grid := UI.columns(4)
	grid.name = "Strip"
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	strip = grid
	page.add_child(grid)
	for f in FIELDS:
		var b := UI.button(_field_title(f), func(): pick_field(f), 104)
		b.add_theme_font_size_override("font_size", UI.font_size(30))
		b.toggle_mode = true
		b.set_meta("field", f)
		grid.add_child(b)

	var opt_scroll := ScrollContainer.new()
	opt_scroll.name = "Options"
	opt_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	opt_scroll.size_flags_stretch_ratio = 1.0
	opt_scroll.custom_minimum_size.y = 170
	opt_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(opt_scroll)
	options = VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_theme_constant_override("separation", 10)
	opt_scroll.add_child(options)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	page.add_child(bar)
	var verbs := [["DESCRIBE", describe_sheet], ["SURPRISE", surprise], ["FIGHT", open_fight]]
	if left:
		verbs.reverse()
	for v in verbs:
		var b := UI.button(v[0], v[1], 108)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", UI.font_size(30))
		bar.add_child(b)


func _field_title(f: String) -> String:
	return "SHAPE" if f == "shape" else Monster.TITLES[f]


func _refresh() -> void:
	if view == null:
		return
	view.design = design
	name_btn.text = "%s   (rename)" % design["name"].to_upper()
	undo_btn.disabled = prev.is_empty()
	if status.text == "":
		status.text = "Tap a part, DESCRIBE it, or roll a SURPRISE."


## Show the choices for one tab.
func pick_field(f: String) -> void:
	if field == "shape" and f != "shape":
		checkpoint()                        # a slider nudged by keys or wheel has no drag-end: save on leaving
	field = f
	for b in strip.get_children():
		b.set_pressed_no_signal(b.get_meta("field") == f)
		if b.get_meta("field") == f and strip.get_parent() is ScrollContainer: # wide strip only
			(strip.get_parent() as ScrollContainer).ensure_control_visible.call_deferred(b)
	for c in options.get_children():
		options.remove_child(c)
		c.queue_free()
	if f == "shape":
		for k in Monster.SHAPE:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			var l := UI.label(Monster.TITLES[k], 20)
			l.custom_minimum_size = Vector2(84, UI.MIN_TOUCH)
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(l)
			var s := HSlider.new()
			s.name = "Slider_" + k
			s.min_value = 0.0
			s.max_value = 1.0
			s.step = 0.05
			s.value = design[k]
			s.custom_minimum_size = Vector2(0, UI.MIN_TOUCH)
			s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			s.value_changed.connect(func(v: float): set_part(k, v, false))   # redraw while dragging...
			s.drag_ended.connect(func(_changed: bool): checkpoint())          # ...save once on release
			row.add_child(s)
			options.add_child(row)
		return
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	options.add_child(flow)
	for o in Monster.PARTS[f]:
		var b := UI.button(o.to_upper(), func(): set_part(f, o))
		b.custom_minimum_size.x = 118
		if _portrait:
			b.custom_minimum_size = Vector2(200, 104)
			b.add_theme_font_size_override("font_size", UI.font_size(30))
		b.toggle_mode = true
		b.set_meta("option", o)
		b.set_pressed_no_signal(design[f] == o)
		if f in ["color", "accent"]:
			_swatch(b, Monster.COLORS[o])
		flow.add_child(b)
	if f == "move":
		options.add_child(UI.label("Your move is used in a FIGHT. Looks never change a fight.", 18, UI.DIM))


## Colour chips show the colour itself; the name stays on them, so colour is never the only cue.
func _swatch(b: Button, c: Color) -> void:
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = c
		sb.set_corner_radius_all(14)
		sb.set_border_width_all(6 if st == "pressed" else 2)
		sb.border_color = Color.WHITE if st == "pressed" else Color("1b2028")
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		b.add_theme_stylebox_override(st, sb)
	var dark := c.get_luminance() > 0.5
	for n in ["font_color", "font_pressed_color", "font_hover_color"]:
		b.add_theme_color_override(n, Color("1b2028") if dark else Color.WHITE)


# ---------------------------------------------------------------- changing the monster

## One part or slider changes. Every change is saved straight away.
func set_part(key: String, value: Variant, save_now: bool = true) -> void:
	var next := design.duplicate()
	next[key] = value
	design = Monster.clean(next)
	var now: Variant = design[key]          # what it really became (clean() may have adjusted it)
	status.text = "%s: %s" % [Monster.TITLES.get(key, key.to_upper()), str(now) if typeof(now) == TYPE_STRING else "%d%%" % int(round(float(now) * 100.0))]
	if key in ["color", "accent"] and next["accent"] != design["accent"]:
		status.text = "2ND COLOR moved to %s so markings still show." % design["accent"]
	_refresh()
	if key in Monster.PARTS and field == key:
		for row in options.get_children():
			for b in row.get_children():
				if b is Button and b.has_meta("option"):
					b.set_pressed_no_signal(b.get_meta("option") == design[key])
	if key == "move":
		view.act(design["move"])
	if save_now:
		checkpoint()


func _replace(next: Dictionary, note: String) -> void:
	prev = design.duplicate()
	design = Monster.clean(next)
	status.text = note
	_refresh()
	pick_field(field)
	view.act("hop")
	checkpoint()


func surprise() -> void:
	if paused:
		return
	var d := Monster.surprise(rng)
	_replace(d, "Hatched %s. UNDO brings the last one back." % d["name"])
	get_node("/root/Audio").sfx("level")
	UI.buzz(20)


func undo() -> void:
	if prev.is_empty() or paused:
		return
	var back := prev
	prev = {}
	design = Monster.clean(back)
	status.text = "%s is back." % design["name"]
	_refresh()
	pick_field(field)
	checkpoint()


## Build from typed words. fresh=true starts from a blank monster, false changes the current one.
## Returns false (and changes nothing) when no word was understood.
func describe(text: String, fresh: bool) -> bool:
	var r: Dictionary = Monster.from_text(text, {} if fresh else design)
	last_heard = r["heard"]
	last_missed = r["missed"]
	if last_heard.is_empty() and r["design"]["name"] == (Monster.fresh()["name"] if fresh else design["name"]):
		return false
	var d: Dictionary = r["design"]
	if fresh and not ("named" in text.to_lower() or "called" in text.to_lower()):
		d["name"] = Monster.NAMES[rng.randi() % Monster.NAMES.size()]
	var note := ("Got: " + ", ".join(last_heard)) if not last_heard.is_empty() else "Named %s" % d["name"]
	if not last_missed.is_empty():
		note += ".  Missed: " + ", ".join(last_missed)
	_replace(d, note)
	return true


func describe_sheet() -> void:
	if paused:
		return
	var box := UI.sheet(self, 500)
	box.add_child(UI.label("DESCRIBE YOUR MONSTER", 26, UI.ACCENT))
	var edit := LineEdit.new()
	edit.name = "DescribeText"
	edit.placeholder_text = EXAMPLES[rng.randi() % EXAMPLES.size()]
	edit.custom_minimum_size = Vector2(0, UI.MIN_TOUCH)
	edit.add_theme_font_size_override("font_size", UI.font_size(22))
	edit.max_length = 120
	box.add_child(edit)
	var hint := UI.label("Animals, colours, parts, moods. Two colours = body, then markings. \"named Gus\" names it.", 18, UI.DIM)
	hint.name = "DescribeHint"
	box.add_child(hint)
	var go := func(fresh: bool):
		var text := edit.text if edit.text.strip_edges() != "" else edit.placeholder_text
		if describe(text, fresh):
			UI.close_sheet(box)
			get_node("/root/Audio").sfx("level")
		else:
			hint.text = "Didn't catch any of that. Try: " + EXAMPLES[rng.randi() % EXAMPLES.size()]
			hint.add_theme_color_override("font_color", UI.key("warn"))
	box.add_child(UI.button("MAKE A NEW ONE", func(): go.call(true), 88))
	box.add_child(UI.button("CHANGE THIS ONE", func(): go.call(false)))
	box.add_child(UI.button("CANCEL", func(): UI.close_sheet(box)))
	edit.text_submitted.connect(func(_t: String): go.call(true))
	edit.grab_focus.call_deferred()


func _name_sheet() -> void:
	if paused:
		return
	var box := UI.sheet(self)
	box.add_child(UI.label("NAME", 26, UI.ACCENT))
	var edit := LineEdit.new()
	edit.name = "NameText"
	edit.text = design["name"]
	edit.max_length = Monster.NAME_MAX
	edit.custom_minimum_size = Vector2(0, UI.MIN_TOUCH)
	edit.add_theme_font_size_override("font_size", UI.font_size(24))
	box.add_child(edit)
	var save := func():
		set_part("name", edit.text)
		status.text = "Named %s." % design["name"]
		UI.close_sheet(box)
	box.add_child(UI.button("SAVE NAME", save, 88))
	box.add_child(UI.button("CANCEL", func(): UI.close_sheet(box)))
	edit.text_submitted.connect(func(_t: String): save.call())
	edit.grab_focus.call_deferred()
	edit.select_all.call_deferred()


# ---------------------------------------------------------------- the test fight

func open_fight() -> void:
	if paused or is_instance_valid(fight):
		return
	checkpoint()
	fight = Fight.open(self, design)
	fight.closed.connect(func(_won: bool):
		fight = null
		get_node("/root/Audio").music("music_loop")
		status.text = "%s has %d win%s." % [design["name"], wins, "" if wins == 1 else "s"])


## Called by the fight on a win: counted and saved at once (checkpoint).
func fight_won() -> void:
	wins += 1
	checkpoint()


## Dev menu SKIP LEVEL: win the open fight, or just bank a win.
func debug_skip_level() -> void:
	if is_instance_valid(fight):
		fight.debug_win()
	else:
		fight_won()
		status.text = "%s has %d wins." % [design["name"], wins]


# ---------------------------------------------------------------- pause

func pause() -> void:
	if paused:
		return
	paused = true
	checkpoint()
	get_node("/root/Subs").clear()
	sheet_box = UI.sheet(self)
	sheet_box.add_child(UI.label("PAUSED", 30, UI.ACCENT))
	sheet_box.add_child(UI.button("RESUME", resume, 88))
	sheet_box.add_child(UI.button("SETTINGS", func(): SettingsSheet.open(self)))
	sheet_box.add_child(UI.button("REPORT A BUG", func(): BugReport.open(self)))
	sheet_box.add_child(UI.button("QUIT TO TITLE", quit_to_title))


func resume() -> void:
	if is_instance_valid(sheet_box):
		UI.close_sheet(sheet_box)
	sheet_box = null
	paused = false


func quit_to_title() -> void:
	checkpoint()
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _notification(what: int) -> void:
	match what:
		# The phone took the app away (call, home button, notification shade): pause + save.
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			pause.call_deferred()
		# Android back / back gesture: close the top sheet, else pause. Never quits.
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_go_back.call_deferred()


func _go_back() -> void:
	var sheets := get_tree().get_nodes_in_group("sheet")
	var pause_sheet: Variant = sheet_box.get_meta("sheet") if is_instance_valid(sheet_box) else null
	if paused and (sheets.is_empty() or sheets[-1] == pause_sheet or pause_sheet == null):
		resume()                            # the pause sheet is on top (or lost): un-pause, never just free it
	elif not paused and is_instance_valid(fight) and fight.ended():
		fight.leave()                       # back on the win / faint screen = back to the creator
	elif sheets.size() > 0:
		sheets[-1].queue_free()
	else:
		pause()
