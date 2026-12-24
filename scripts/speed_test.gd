extends Node3D
## SPEED TEST: can the phone draw a fight? Two furred animals at fighting distance, both moving, seen from the
## fight's camera, with a big FPS number and three amounts of fur to switch between.
## RUN TEST plays all three for a few seconds each and puts the numbers on one card to screenshot.
## No phone had ever given us a number (scope doc, section 7), so this comes before the fight itself.

const UI = preload("res://scripts/ui.gd")
const Pet = preload("res://scripts/pet_3d.gd")
const Meadow = preload("res://scripts/meadow.gd")
const LEVELS := [["LIGHT", 6], ["MEDIUM", 10], ["FULL", 16]]      # name, layers of fur
const APART := 3.1               # metres between the two; noses nearly touch when both reach
const SETTLE := 1.0              # seconds thrown away after a switch (new shaders load)
const SECS := 5.0                # seconds measured per level

var measure_fps := true          # battery.gd lifts the 60 cap while this is up
var pets: Array[Pet] = []
var level := 1
var results: Array = []          # [name, average fps, slow fps, frames measured]
var running := false
var _secs := SECS
var _times: PackedFloat32Array = []
var _clock := 0.0
var _t := 0.0
var _last := 0
var _fps: Label
var _note: Label
var _run_btn: Button
var _btns: Array[Button] = []
var cam: Camera3D


func _ready() -> void:
	Meadow.build(self, false)                # full scenery and shadows: the fight's real load
	get_viewport().scaling_3d_scale = 1.0
	for i in 2:
		var p := Pet.new()
		add_child(p)
		p.position = Vector3((i * 2 - 1) * APART * 0.5, 0, 0)
		p.rotation.y = PI * 0.5 * (1 if i == 1 else -1)
		p.treadmill = true
		p._phase = i * 0.37
		pets.append(p)
	cam = Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	cam.position = Vector3(0, 2.3, 5.2)
	cam.look_at(Vector3(0, 0.45, 0))
	_hud()
	pick(1)


func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.name = "Hud"
	root.theme = UI.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	_fps = _big("", 60)
	_fps.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_fps.offset_top = 10
	root.add_child(_fps)
	_note = _big("", 20)
	_note.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_note.offset_top = 86
	root.add_child(_note)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.GAP)
	row.anchor_right = 1.0
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_left = 28
	row.offset_right = -28
	row.offset_top = -24
	row.offset_bottom = -24
	root.add_child(row)
	row.add_child(UI.button("BACK", leave))
	for i in LEVELS.size():
		var b := UI.button("FUR: " + LEVELS[i][0], func(): pick(i))
		b.toggle_mode = true
		_btns.append(b)
		row.add_child(b)
	_run_btn = UI.button("RUN TEST", run)
	row.add_child(_run_btn)
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for b: Button in row.get_children():
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _big(text: String, size: int) -> Label:
	var l := UI.label(text, size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", UI.BG)
	return l


func pick(i: int) -> void:
	if running and i != level:
		return
	_set_level(i)


func _set_level(i: int) -> void:
	level = i
	for p in pets:
		p.set_shells(LEVELS[i][1])
	for k in _btns.size():
		_btns[k].set_pressed_no_signal(k == i)
	_times.clear()
	_clock = 0.0
	_note.text = "%s fur, two animals" % LEVELS[i][0]


## All three levels in a row, then the card.
func run(secs: float = SECS) -> void:
	if running:
		return
	running = true
	_secs = secs
	results.clear()
	_run_btn.disabled = true
	_set_level(0)


func _process(dt: float) -> void:
	_t += dt
	for p in pets:                               # heads and necks work as they would in a fight
		p.look = pets[1 - pets.find(p)].global_position + Vector3(0, 0.5 + 0.3 * sin(_t * 2.0), 0)
	var now := Time.get_ticks_usec()             # real time: the engine's own dt stops counting below 8 FPS
	var real := (now - _last) / 1000000.0 if _last > 0 else dt
	_last = now
	_clock += real
	if _clock > SETTLE:
		_times.append(real)
	_fps.text = "%d FPS" % roundi(Engine.get_frames_per_second())
	if running and _clock > SETTLE + _secs and _times.size() > 1:
		results.append([LEVELS[level][0]] + summary(_times) + [_times.size()])
		if level + 1 < LEVELS.size():
			_set_level(level + 1)
		else:
			_done()


## Average FPS, and the FPS of the slowest twentieth of the frames (what a stutter feels like).
static func summary(times: PackedFloat32Array) -> Array:
	if times.is_empty():
		return [0, 0]
	var t := times.duplicate()
	t.sort()
	var all := 0.0
	for x in t:
		all += x
	var n := maxi(1, t.size() / 20)
	var slow := 0.0
	for i in n:
		slow += t[t.size() - 1 - i]
	return [maxi(1, roundi(t.size() / all)), maxi(1, roundi(n / slow))]      # under 1 FPS still reads as 1, never as nothing


func _done() -> void:
	running = false
	_run_btn.disabled = false
	var over := CanvasLayer.new()                # above the buttons
	over.layer = 5
	add_child(over)
	var box := UI.sheet(over, 640)
	box.add_child(UI.label("SPEED TEST", 28, UI.ACCENT))
	for r in results:
		box.add_child(UI.label("%s fur:  %d FPS   (slowest moments %d)" % r.slice(0, 3), 26))
	var s := DisplayServer.window_get_size()
	box.add_child(UI.label("%s, %d x %d. Screenshot this card." % [OS.get_model_name(), s.x, s.y], 18, UI.DIM))
	box.add_child(UI.button("CLOSE", func(): UI.close_sheet(box)))


func leave() -> void:
	preload("res://scripts/quality.gd").restore(get_tree())
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back.call_deferred()


func _back() -> void:
	var sheets := get_tree().get_nodes_in_group("sheet")
	if sheets.size() > 0:
		sheets[-1].queue_free()
	else:
		leave()
