extends Control
## Title: MEET YOUR ANIMAL (a new game) or THE FOREST, FIGHT THE BOAR, your animal's own screen, SETTINGS, version number, and under MORE
## who you are, the speed test, the first blended pet, the old monster maker (CONTINUE / NEW MONSTER), START OVER and REPORT A BUG.
## Tap the version number 5 times for the dev menu (dev builds only).

const UI = preload("res://scripts/ui.gd")
const Config = preload("res://scripts/config.gd")
const SettingsSheet = preload("res://scripts/settings_sheet.gd")
const BugReport = preload("res://scripts/bug_report.gd")

const Brawl = preload("res://scripts/brawl.gd")
const Forest = preload("res://scripts/forest.gd")
const MyPet = preload("res://scripts/pets/my_pet.gd")
const NewPet = preload("res://scripts/new_pet.gd")
const Who = preload("res://scripts/who.gd")
const SaveFile = preload("res://scripts/save_game.gd")
const Kept = preload("res://scripts/kept.gd")
const ClearNote = preload("res://scripts/clear_note.gd")

const ART := preload("res://assets/art/title_forest.webp")
const LOGO := preload("res://assets/art/logo.png")

var _ver_taps := 0
var _resetting := false
var _reset_epoch := ""
var _waiting := []
var _reset_status: Label
var _retry: Button
var _asked_at := 0


func _ready() -> void:
	get_node("/root/Settings").changed.connect(_on_setting)
	get_node("/root/Audio").music("music_loop")
	_resume_title()


## Check the journal before exposing or growing a pet. Recovery is idempotent, including after a cold close.
func _resume_title() -> void:
	var record := Forest.journal()
	if record.has("blocked"):
		_lock_title()
		_retry.text = "RETRY"
		_failed_reset("Can't read saved progress. Allow storage and try again.")
		return
	if record.get("pending") == true:
		_reset_epoch = record.epoch
		_lock_title()
		_clear_files()
		return
	if _resetting:
		_resetting = false
		UI.close_sheet(_reset_status.get_parent())
	_build()
	MyPet.warm()


func _on_setting(key: String) -> void:
	if not _resetting and key in ["text_size", "high_contrast"]:
		_build()


func _build() -> void:
	for c in get_children():
		if not c.is_in_group("sheet"):
			remove_child(c)                # now, so the rebuilt parts keep their names
			c.queue_free()
	theme = UI.theme()
	var bg := TextureRect.new()                # the Forest at the end of a day (tools/title_art.gd), the pet at the left, room for the buttons at the right
	bg.texture = ART
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.45, 0.45, 0.45) if UI.contrast() else Color.WHITE
	add_child(bg)
	move_child(bg, 0)
	# Wide (Dec 22 2026): the name on the left, everything you can press on the right, two to a row.
	var logo := VBoxContainer.new()
	logo.name = "Logo"
	logo.anchor_right = 0.42
	logo.anchor_bottom = 1.0
	logo.offset_left = 32
	logo.offset_top = 26
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)
	var name_ := TextureRect.new()
	name_.name = "Name"
	name_.texture = LOGO
	name_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	name_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	name_.custom_minimum_size = Vector2(0, 176)
	name_.tooltip_text = Config.game_title()
	logo.add_child(name_)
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
	# A new game starts with the interview. Once there's an animal, the Forest comes first.
	var has: Dictionary = MyPet.recipe()
	var meet := func(): NewPet.own = not has.is_empty(); NewPet.after = "res://scenes/title.tscn" if NewPet.own else "res://scenes/forest.tscn"; Who.after = "res://scenes/new_pet.tscn"; get_node("/root/Loader").go("res://scenes/new_pet.tscn" if NewPet.own else "res://scenes/who.tscn")
	var woods := func(): get_node("/root/Loader").go("res://scenes/forest.tscn", MyPet.first())
	var back := Forest.saved()
	var first := has.is_empty() and not back
	col.add_child(UI.main(UI.button("MEET YOUR ANIMAL" if first else "BACK TO THE FOREST" if back else "THE FOREST", meet if first else woods, 88)))
	var grid := UI.columns()
	col.add_child(grid)
	grid.add_child(UI.button("FIGHT THE BOAR" if Brawl.saved_fight().is_empty() else "BACK TO THE BOAR", func(): get_node("/root/Loader").go("res://scenes/brawl.tscn", MyPet.first())))
	if not first:
		grid.add_child(UI.button("MEET YOUR ANIMAL" if has.is_empty() else (has.name.to_upper() if has.name != "" else "YOUR ANIMAL"), meet))
	grid.add_child(UI.button("SETTINGS", func(): SettingsSheet.open(self)))
	grid.add_child(UI.button("MORE", _more))
	var ver := UI.label(Config.version_label(), 18, UI.DIM)
	ver.name = "Version"
	ver.add_theme_color_override("font_outline_color", UI.PAPER_INK)
	ver.add_theme_constant_override("outline_size", 6)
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
	grid.add_child(UI.button("BLENDED PET", func(): get_tree().change_scene_to_file("res://scenes/pet_test.tscn")))
	grid.add_child(UI.button("WHO YOU ARE", func(): Who.after = "res://scenes/title.tscn"; get_node("/root/Loader").go("res://scenes/who.tscn")))
	grid.add_child(UI.button("REPORT A BUG", func(): BugReport.open(self)))
	var save: Node = get_node("/root/Save")
	if save.exists():
		var d: Dictionary = save.read()
		var who := str((d.get("monster", {}) as Dictionary).get("name", "your monster")) if d.get("monster") is Dictionary else "your monster"
		grid.add_child(UI.button("CONTINUE  (%s)" % who.to_upper(), func(): _play(true)))
	grid.add_child(UI.button("NEW MONSTER", func(): _play(false)))
	if not MyPet.recipe().is_empty():
		grid.add_child(UI.button("START OVER", func(): UI.close_sheet(box); _start_over()))
	box.add_child(UI.button("BACK", func(): UI.close_sheet(box)))


## You only get one animal, so a new one means the old one and its Forest are gone. Ask first.
func _start_over() -> void:
	var r: Dictionary = MyPet.recipe()
	var who: String = r.name if r.get("name", "") != "" else "Your animal"
	var box := UI.sheet(self)
	box.add_child(UI.label("START OVER?", 28, UI.key("warn")))
	box.add_child(UI.label("%s and the days you had in the Forest will be gone for good." % who, 22))
	box.add_child(UI.button("KEEP %s" % (r.name.to_upper() if r.get("name", "") != "" else "IT"), func(): UI.close_sheet(box), 88))
	var warning := UI.label("", 22, UI.key("warn"))
	warning.hide()
	box.add_child(warning)
	box.add_child(UI.button("YES, START OVER", func():
		# Until the browser proves that the old Forest cannot return, leave every file alone.
		var epoch := "%d-%d" % [Kept.now(), randi()]
		if not Forest.forget_note(epoch, true):
			# If read-back itself is unavailable, do not offer KEEP against an uncertain intent.
			var record := Forest.journal()
			if record.has("blocked") or record.get("pending") == true:
				_resume_title()
				return
			warning.text = "Couldn't start over. Your saves are unchanged. Check storage and try again."
			warning.show()
			return
		_resume_title()))


func _lock_title() -> void:
	if _resetting:
		return
	_resetting = true
	for child in get_children():
		if child is CanvasItem:
			child.hide()
		child.queue_free()
	var box := UI.sheet(self)
	_reset_status = UI.label("", 22, UI.key("warn"))
	box.add_child(_reset_status)
	_retry = UI.button("RETRY RESET", _resume_title, 88)
	box.add_child(_retry)


func _failed_reset(message: String) -> void:
	_waiting.clear()
	_reset_status.text = message
	_retry.show()


func _clear_files() -> void:
	_retry.text = "RETRY RESET"
	_retry.hide()
	_reset_status.text = "Finishing your reset. Keep the game open."
	_waiting.clear()
	MyPet.let_go()
	var s := SaveFile.new()
	var paths := [NewPet.DRAFT, Brawl.save_path, MyPet.path]
	# Native keeps the pending intent in the Forest file itself until completion.
	if Kept.page != null:
		paths.append(Forest.forest_path)
	for path: String in paths:
		s.path = path
		var since := Kept.now()
		if not s.clear(Kept.page != null):
			s.free()
			_failed_reset("Reset paused. Check storage and retry to finish.")
			return
		if Kept.page != null:
			_waiting.append(Kept.ask_empty(_waiting.size(), path, since))
	s.free()
	_asked_at = Time.get_ticks_msec()
	if _waiting.is_empty():
		_finish_reset()


func _process(_dt: float) -> void:
	if _waiting.is_empty():
		return
	var ready := true
	for i in _waiting.size():
		var state := Kept.empty_state(i, _waiting[i])
		if state == Kept.NO or Time.get_ticks_msec() - _asked_at > Kept.GIVE_UP_MS:
			_failed_reset("Reset paused. Your browser hasn't confirmed all the files. Retry to finish.")
			return
		if state != Kept.YES:
			ready = false
	if ready:
		_finish_reset()


func _finish_reset() -> void:
	_waiting.clear()
	var record := Forest.journal()
	if record.get("epoch") != _reset_epoch or record.get("pending") != true or not Forest.forget_note(_reset_epoch, false):
		_failed_reset("Reset paused. Check storage and retry to finish.")
		return
	NewPet.own = false
	NewPet.after = "res://scenes/forest.tscn"
	get_node("/root/Loader").go("res://scenes/new_pet.tscn")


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
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not _resetting:
		var sheets := get_tree().get_nodes_in_group("sheet")
		if sheets.size() > 0:
			sheets[-1].queue_free()


func bug_state() -> String:
	return "title, save=%s" % get_node("/root/Save").exists()
