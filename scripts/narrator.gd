extends CanvasLayer
## The narrator's words: a strip of paper low in the middle, written out as he says them. He has no voice, so they show whatever the Subtitles
## setting says. forest_story.gd decides what he says; this only writes it. A sound's caption moves up out of the way (Subs.lift).

const UI = preload("res://scripts/ui.gd")
const Story = preload("res://scripts/forest_story.gd")

var line := ""
var _t := 0.0
var _strip: Control
var _rows: PackedStringArray = []        # the whole line, cut into rows before he starts, so no word jumps while it's written
var _fs := 23                    # his letters: as big as the TEXT SIZE setting asks for, if that's four rows or fewer
var _pad := Vector2(22, 11)
var _stopped := -1               # he stopped after this many letters


func _ready() -> void:
	name = "Narrator"
	layer = 3
	_strip = Control.new()
	_strip.name = "Strip"
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.visible = false
	_strip.draw.connect(_write)
	add_child(_strip)


func say(text: String) -> void:
	line = text
	_t = 0.0
	_stopped = -1
	_strip.modulate.a = 1.0
	_strip.visible = true


## He stops, there and then. What he got out stays up a moment.
func stop() -> void:
	if line != "" and _stopped < 0:
		_stopped = written()
		_t = maxf(_t, Story.secs(line) - 1.6)


## Off the screen, now: something more important is going on.
func drop() -> void:
	line = ""
	_strip.visible = false


## How many letters are on the paper.
func written() -> int:
	return _stopped if _stopped >= 0 else mini(int(_t * Story.PACE), line.length())


func showing() -> String:
	return line


func rect() -> Rect2:
	return _strip.get_rect()


## In the middle of this much room, `low` up from the bottom edge, letters this much bigger than usual. A short line gets a short strip.
func place(left: float, room: float, low: float, big: float = 1.0) -> void:
	if line == "":
		return
	var font := UI.word_font()
	_fs = int(UI.font_size(23) * big)
	_pad = Vector2(22, 11) * big
	_rows = _cut(line, room - _pad.x * 2.0)
	while _rows.size() > 4 and _fs > 14:
		_fs -= 1
		_rows = _cut(line, room - _pad.x * 2.0)
	var wide := 0.0
	for r in _rows:
		wide = maxf(wide, font.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x)
	_strip.size = Vector2(wide, font.get_height(_fs) * _rows.size()) + _pad * 2.0
	_strip.position = Vector2(left + (room - _strip.size.x) * 0.5, _strip.get_viewport_rect().size.y - low - _strip.size.y)
	_strip.queue_redraw()


## Rows no wider than this, as even as they come: one word alone on the last row looks like a mistake.
func _cut(text: String, room: float) -> PackedStringArray:
	var font := UI.word_font()
	var all := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x
	var n := maxi(1, ceili(all / room))
	while true:
		var out := PackedStringArray()
		var want := minf(room, all / n * 1.08 + 24.0)
		var row := ""
		for w in text.split(" "):
			var more := w if row == "" else row + " " + w
			if row != "" and font.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x > want:
				out.append(row)
				row = w
			else:
				row = more
		out.append(row)
		if out.size() <= n or n > 8:
			return out
		n += 1
	return PackedStringArray()


func _write() -> void:
	var box: StyleBox
	if UI.contrast():
		box = StyleBoxFlat.new()
		box.bg_color = Color.BLACK
		box.set_border_width_all(3)
		box.border_color = Color.WHITE
	else:
		box = UI.paper("normal")
		box.dots = 0.0
	_strip.draw_style_box(box, Rect2(Vector2.ZERO, _strip.size))
	var font := UI.word_font()
	var left := written()
	var y := _pad.y + font.get_ascent(_fs)
	for r in _rows:
		if left <= 0:
			break
		var x := (_strip.size.x - font.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs).x) * 0.5
		_strip.draw_string(font, Vector2(x, y), r.left(left), HORIZONTAL_ALIGNMENT_LEFT, -1, _fs, Color.WHITE if UI.contrast() else UI.PAPER_INK)
		left -= r.length() + 1
		y += font.get_height(_fs)


func step(dt: float) -> void:
	if line == "":
		return
	_t += dt
	var left := Story.secs(line) - _t
	_strip.modulate.a = clampf(left * 3.0, 0.0, 1.0)
	if left <= 0.0:
		line = ""
		_strip.visible = false
