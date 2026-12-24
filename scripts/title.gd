extends Control
## Title: THE FOREST, FIGHT THE BOAR, BLENDED PET, SETTINGS, version number, and under MORE the speed test, the old monster maker
## (CONTINUE / NEW MONSTER) and REPORT A BUG.
## Tap the version number 5 times for the dev menu (dev builds only).

const UI = preload("res://scripts/ui.gd")
const Config = preload("res://scripts/config.gd")
const SettingsSheet = preload("res://scripts/settings_sheet.gd")
const BugReport = preload("res://scripts/bug_report.gd")

const Brawl = preload("res://scripts/brawl.gd")
const Forest = preload("res://scripts/forest.gd")
const ClearNote = preload("res://scripts/clear_note.gd")

var _ver_taps := 0


func _ready() -> void:
	get_node("/root/Settings").changed.connect(_on_setting)
	get_node("/root/Audio").music("music_loop")
	_build()


func _on_setting(key: String) -> void:
	if key in ["text_size", "high_contrast"]:
		_build()


func _build() -> void:
	for c in get_children():
		if not c.is_in_group("sheet"):
			remove_child(c)                # now, so the rebuilt parts keep their names
			c.queue_free()
	theme = UI.theme()
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	move_child(bg, 0)
	# Wide (Dec 22 2026): the name on the left, everything you can press on the right, two to a row.
	var logo := VBoxContainer.new()
	logo.name = "Logo"
	logo.anchor_right = 0.42
	logo.anchor_bottom = 1.0
	logo.offset_left = 32
	logo.alignment = BoxContainer.ALIGNMENT_CENTER
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)
	logo.add_child(UI.label(Config.game_title(), 52, UI.ACCENT))
	logo.add_child(UI.label("One pet. Everything else out there.", 19, UI.DIM))
	var note := ClearNote.new()
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_child(note)
	var col := VBoxContainer.new()
	col.name = "Menu"
	col.anchor_left = 0.42
	col.anchor_right = 1.0
	col.anchor_bottom = 1.0
	col.offset_left = 24
	col.offset_right = -40
	col.offset_top = 12
	col.offset_bottom = -56
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", UI.GAP)
	add_child(col)
	col.add_child(UI.button("BACK TO THE FOREST" if Forest.saved() else "THE FOREST", func(): get_node("/root/Loader").go("res://scenes/forest.tscn"), 88))
	var grid := UI.columns()
	col.add_child(grid)
	grid.add_child(UI.button("FIGHT THE BOAR" if Brawl.saved_fight().is_empty() else "BACK TO THE BOAR", func(): get_node("/root/Loader").go("res://scenes/brawl.tscn")))
	grid.add_child(UI.button("BLENDED PET", func(): get_tree().change_scene_to_file("res://scenes/pet_test.tscn")))
	grid.add_child(UI.button("SETTINGS", func(): SettingsSheet.open(self)))
	grid.add_child(UI.button("MORE", _more))
	var ver := UI.label(Config.version_label(), 18, UI.DIM)
	ver.name = "Version"
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.anchor_right = 1.0
	ver.offset_top = -52
	ver.offset_bottom = -12
	ver.mouse_filter = Control.MOUSE_FILTER_STOP
	ver.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			_ver_taps += 1
			if _ver_taps >= 5:
				_ver_taps = 0
				get_node("/root/DebugMenu").open())
	add_child(ver)
	for sh in get_tree().get_nodes_in_group("sheet"):
		if sh.get_parent() == self:
			move_child(sh, -1)


## What isn't the game itself: the speed test, the old monster maker, and telling us what broke.
func _more() -> void:
	var box := UI.sheet(self, 640)
	var grid := UI.columns()
	box.add_child(grid)
	grid.add_child(UI.button("SPEED TEST", func(): get_node("/root/Loader").go("res://scenes/speed_test.tscn")))
	grid.add_child(UI.button("REPORT A BUG", func(): BugReport.open(self)))
	var save: Node = get_node("/root/Save")
	if save.exists():
		var d: Dictionary = save.read()
		var who := str((d.get("monster", {}) as Dictionary).get("name", "your monster")) if d.get("monster") is Dictionary else "your monster"
		grid.add_child(UI.button("CONTINUE  (%s)" % who.to_upper(), func(): _play(true)))
	grid.add_child(UI.button("NEW MONSTER", func(): _play(false)))
	box.add_child(UI.button("BACK", func(): UI.close_sheet(box)))


func _play(resume: bool, sure: bool = false) -> void:
	var save: Node = get_node("/root/Save")
	if not resume and save.exists() and not sure:
		# Starting over throws the saved monster away: ask first.
		var d: Dictionary = save.read()
		var who := str(d["monster"].get("name", "it")) if d.get("monster") is Dictionary else "it"
		var box := UI.sheet(self)
		box.add_child(UI.label("START OVER?", 28, UI.key("warn")))
		box.add_child(UI.label("%s will be gone for good." % who, 22))
		box.add_child(UI.button("KEEP %s" % who.to_upper(), func(): UI.close_sheet(box), 88))
		box.add_child(UI.button("YES, START OVER", func(): _play(false, true)))
		return
	if not resume:
		save.clear()
	get_node("/root/Loader").go("res://scenes/game.tscn")


func _notification(what: int) -> void:
	# Android back on the title closes the top sheet; it never quits by accident.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var sheets := get_tree().get_nodes_in_group("sheet")
		if sheets.size() > 0:
			sheets[-1].queue_free()


func bug_state() -> String:
	return "title, save=%s" % get_node("/root/Save").exists()
