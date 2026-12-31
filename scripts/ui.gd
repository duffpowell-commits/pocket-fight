extends RefCounted
## One place for the look and the touch rules. Every screen builds its UI with these helpers,
## so text size, high contrast and colorblind colours apply everywhere.
##
## Wide rule (Duff, Dec 22 2026: "Lock it, widescreen"). The UI canvas is 960x540 and "expand" makes it
## wider on a phone (about 1170x540), never taller. So height is the scarce side: 540 units hold a title,
## three or four buttons and no more. Put things side by side (`columns`), and let `sheet` scroll the rest.
## (project base 1280x720, display/window/stretch/scale 1.3333, the same as The Devil You Owe.)
##
## Touch rule: the short side of the UI canvas is 540. On a typical 1080-pixel, ~420 dpi phone one
## unit is ~0.77 dp, so 48 dp is ~62 units. MIN_TOUCH = 72 leaves room for fat fingers; GAP keeps
## buttons from touching.

const MIN_TOUCH := 72
const GAP := 18
const SHEET_MARGIN := 12          # a sheet never gets closer to the top and bottom than this

## The locked look's colors (docs/style-guide.md): ink, paper and gold. Buttons are paper with ink words, panels are ink with a gold seam.
const BG := Color("1b151d")
const PANEL := Color("292029")
const INK := Color("f6ecd6")
const DIM := Color("dcc9ac")
const ACCENT := Color("ffc04d")
const PAPER := Color("f3e2bd")
const PAPER_INK := Color("2f242f")
const MAIN := Color("e8762f")               # the one button a screen is for
const InkBox = preload("res://scripts/ink_box.gd")
const SignBox = preload("res://scripts/sign_box.gd")
const DISPLAY := preload("res://assets/fonts/sign/Grandstander-Heavy.ttf")       # headings and buttons
const SMALL := preload("res://assets/fonts/sign/NationalPark-SemiBold.ttf")        # everything you read
const CARVED := Color("f8dfa4")             # words cut into a plank, with a dark edge
const CUT := Color("2e190e")

## Key gameplay colours. Normal set, then Okabe-Ito (safe for every common colour blindness).
const KEYS := {
	"good": [Color("4cc35a"), Color("009e73")],
	"bad": [Color("e5484d"), Color("d55e00")],
	"info": [Color("4f8ef7"), Color("56b4e9")],
	"warn": [Color("f2c94c"), Color("f0e442")],
}


static func _s() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")


static func key(name: String) -> Color:
	var s := _s()
	var cb: bool = s != null and s.get_value("colorblind")
	return KEYS[name][1 if cb else 0]


static func contrast() -> bool:
	var s := _s()
	return s != null and s.get_value("high_contrast")


static func font_size(base: int) -> int:
	var s := _s()
	var k: float = s.text_scale() if s != null else 1.0
	return int(round(base * k))


static func ink() -> Color:
	return Color.WHITE if contrast() else INK


## Words drawn straight on a screen (the fight's buttons and bars) use the same hand as the paper buttons.
static func word_font() -> Font:
	return ThemeDB.fallback_font if contrast() else DISPLAY


static func panel_color() -> Color:
	return Color.BLACK if contrast() else PANEL


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = font_size(22)
	var hc := contrast()
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		t.set_stylebox(state, "Button", _flat(state) if hc else plank(state))
		if not hc:
			t.set_stylebox(state, "Cool", plank(state, "cool"))
	t.set_type_variation("Cool", "Button")
	t.set_color("font_color", "Button", Color.WHITE if hc else CARVED)
	t.set_color("font_pressed_color", "Button", ACCENT if hc else CARVED)
	t.set_color("font_hover_color", "Button", Color.WHITE if hc else CARVED)
	t.set_color("font_hover_pressed_color", "Button", ACCENT if hc else CARVED)
	t.set_color("font_disabled_color", "Button", DIM if hc else Color(CARVED, 0.55))
	if not hc:
		t.default_font = SMALL
		t.set_font("font", "Button", DISPLAY)
		t.set_color("font_outline_color", "Button", CUT)
		t.set_constant("outline_size", "Button", 6)
	t.set_color("font_color", "Label", ink())
	var p: StyleBox = SignBox.new()
	if hc:
		p = StyleBoxFlat.new()
		p.bg_color = Color.BLACK
		p.set_corner_radius_all(20)
		p.set_border_width_all(3)
		p.border_color = Color.WHITE
	else:
		p.kind = "card"
	p.content_margin_left = 24 if hc else 34
	p.content_margin_right = 24 if hc else 34
	p.content_margin_top = 22 if hc else 30
	p.content_margin_bottom = 22 if hc else 30
	t.set_stylebox("panel", "PanelContainer", p)
	# Sliders: a fat grabber so a thumb can hold it.
	var grab := GradientTexture2D.new()
	grab.width = 44
	grab.height = 44
	grab.fill = GradientTexture2D.FILL_RADIAL
	grab.fill_from = Vector2(0.5, 0.5)
	grab.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, ACCENT)
	g.set_offset(1, 0.98)
	g.set_color(1, Color(ACCENT, 0))
	grab.gradient = g
	t.set_icon("grabber", "HSlider", grab)
	t.set_icon("grabber_highlight", "HSlider", grab)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("6b5a5a")
	track.content_margin_top = 8
	track.content_margin_bottom = 8
	track.set_corner_radius_all(6)
	t.set_stylebox("slider", "HSlider", track)
	return t


## A plank off a park sign with glass ends, for a button (logo B, Duff, Dec 31 2026). `kind`: "main", "warm" or "cool".
static func plank(state: String = "normal", kind := "warm") -> StyleBox:
	var b := SignBox.new()
	b.kind = kind
	b.tint = {"hover": Color(1.10, 1.10, 1.10), "pressed": Color(0.72, 0.70, 0.68), "disabled": Color(0.62, 0.58, 0.56, 0.75)}.get(state, Color.WHITE)
	for m in [[SIDE_LEFT, 20], [SIDE_RIGHT, 20], [SIDE_TOP, 8], [SIDE_BOTTOM, 8]]:
		b.set_content_margin(m[0], m[1])
	return b


## A piece of paper, cut and inked by hand: the narrator's notes. `color` for the one that matters most on a screen.
static func paper(state: String = "normal", color := PAPER) -> StyleBox:
	var b := InkBox.new()
	b.fill = {"hover": color.lightened(0.12), "pressed": Color("e2ab45"), "disabled": color.lerp(BG, 0.45)}.get(state, color)
	b.dots = 0.0 if state == "disabled" else 0.55
	b.drop = 0.0 if state in ["pressed", "disabled"] else 3.0
	for m in [[SIDE_LEFT, 18], [SIDE_RIGHT, 18], [SIDE_TOP, 10], [SIDE_BOTTOM, 10]]:
		b.set_content_margin(m[0], m[1])
	return b


## A chip that shows a color, ringed when it's the one in use.
static func swatch(c: Color, on: bool) -> StyleBox:
	var b: StyleBox = StyleBoxFlat.new() if contrast() else InkBox.new()
	if contrast():
		b.bg_color = c
		b.set_corner_radius_all(12)
		b.set_border_width_all(5 if on else 2)
		b.border_color = Color.WHITE if on else Color(0, 0, 0, 0.45)
	else:
		b.fill = c
		b.dots = 0.4
		b.line = INK if on else PAPER_INK
		b.weight = 4.2 if on else 2.2
		b.dot = Color(PAPER_INK, 0.55)
	b.set_content_margin_all(2)
	return b


## High contrast: black, white and a plain line.
static func _flat(state: String) -> StyleBox:
	var b := StyleBoxFlat.new()
	b.bg_color = Color("333333") if state == "pressed" else Color.BLACK
	b.set_corner_radius_all(14)
	b.set_border_width_all(3)
	b.border_color = Color.WHITE
	for m in [[SIDE_LEFT, 18], [SIDE_RIGHT, 18], [SIDE_TOP, 10], [SIDE_BOTTOM, 10]]:
		b.set_content_margin(m[0], m[1])
	return b


## The one a screen is for: an orange plank with a rattle, bigger words.
static func main(b: Button) -> Button:
	if not contrast():
		for state in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(state, plank(state, "main"))
		b.add_theme_color_override("font_color", Color("fff0cc"))
	b.add_theme_font_size_override("font_size", font_size(27))
	return b


static func button(text: String, on_press: Callable = Callable(), h: int = MIN_TOUCH) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS   # a finger drag that starts on a button still scrolls its list
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", font_size(23))
	if hash(text) % 2 == 0 and not contrast():
		b.theme_type_variation = "Cool"             # the glass changes from one plank to the next
	if on_press.is_valid():
		b.pressed.connect(func():
			var a: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Audio")
			if a != null:
				a.sfx("click")
			on_press.call())
	return b


static func label(text: String, size: int = 22, color: Color = Color(0, 0, 0, 0)) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size(size))
	if size >= 28 and not contrast():
		l.add_theme_font_override("font", DISPLAY)
	l.add_theme_color_override("font_color", color if color.a > 0 else ink())
	return l


## A row of equal columns for a sheet or a menu: the wide-screen way to fit more buttons without
## scrolling. Fill it like a VBox; items flow left to right, then down. Long button names wrap
## inside their column, so the biggest text size makes a taller row, not a sheet wider than the phone.
static func columns(n: int = 2, wrap := true) -> GridContainer:
	var g := GridContainer.new()
	g.columns = n
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", GAP)
	g.add_theme_constant_override("v_separation", GAP)
	g.child_entered_tree.connect(func(c: Node):
		if c is Control:
			(c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if c is Button and not contrast():                 # warm and cool glass like a checkerboard
			var at := c.get_index()
			(c as Button).theme_type_variation = "Cool" if (at / n + at % n) % 2 == 1 else ""
		if wrap and c is Button:
			whole_words(c))
	return g


## Its words go on as many lines as they need, but one word is never cut in two: a long one makes the letters smaller (Octopu-s, Vig, Dec 31 2026).
static func whole_words(b: Button) -> void:
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.resized.connect(func() -> void:
		var now := b.get_theme_font_size("font_size")
		if now != b.get_meta("fit_to", -1): b.set_meta("fit_from", now)          # somebody chose this size: start from there
		var box := b.get_theme_stylebox("normal")
		var room := Vector2(b.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT) - 2.0, INF)
		var to := fit_size("\n".join(b.text.replace("\n", " ").split(" ", false)), b.get_meta("fit_from"), room, b.get_theme_font("font"))
		if to != now:
			b.set_meta("fit_to", to)
			b.add_theme_font_size_override("font_size", to))




## A button whose size is fixed by where it sits (the fight's corner buttons): the words shrink to fit it,
## so a longer label or bigger text never pushes it over the button next door.
static func set_fitted(b: Button, text: String, base: int = 24) -> void:
	var want := font_size(base)
	if b.text == text and b.get_meta("fitted", 0) == want:
		return
	b.text = text
	b.set_meta("fitted", want)
	var room := Vector2(absf(b.offset_right - b.offset_left) - 40, b.custom_minimum_size.y - 20)
	b.add_theme_font_size_override("font_size", fit_size(text, want, room))


## The biggest font size, up to `want`, at which `text` (one line per line break) fits `room`.
static func fit_size(text: String, want: int, room: Vector2, face: Font = null) -> int:
	var f := word_font() if face == null else face
	var n := want
	while n > 12:
		var s := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, n)
		if s.x <= room.x and s.y <= room.y:
			break
		n -= 1
	return n


## In the fight: a strip across the top between the two columns of buttons, under the HP readout. The pad
## side keeps more room (combo and weapon sit there), and it mirrors with LEFT-HANDED CONTROLS.
const STICK_SIDE := 192
const PAD_SIDE := 302

static func top_strip(c: Control) -> void:
	var s := _s()
	var left: bool = s != null and s.get_value("left_handed")
	c.anchor_left = 0.0
	c.anchor_right = 1.0
	c.offset_left = PAD_SIDE if left else STICK_SIDE
	c.offset_right = -(STICK_SIDE if left else PAD_SIDE)
	var read := c.get_parent().get_node_or_null("Readout") as Control
	c.offset_top = maxf(96.0, read.get_rect().end.y + 4.0 if read != null else 0.0)
	c.offset_bottom = c.offset_top

## A sheet's heading with its close button beside it, so closing never scrolls out of reach and costs no
## row of its own. `sub` is an optional small line under the heading.
static func heading(box: VBoxContainer, title: String, close_text: String = "CLOSE", sub: String = "", on_close: Callable = Callable()) -> Button:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", GAP)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	words.add_child(label(title, 28, ACCENT))
	if not sub.is_empty():
		words.add_child(label(sub, 16, DIM))
	top.add_child(words)
	var b := button(close_text, on_close if on_close.is_valid() else func(): close_sheet(box))
	b.name = "Close"
	b.custom_minimum_size.x = 160
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(b)
	box.add_child(top)
	return b


## A list that scrolls on its own under a sheet's heading: `columns` inside, as tall as the screen has left
## after `reserve` units of heading, margins and anything else on the sheet. Returns the columns to fill.
static func scroll_list(box: VBoxContainer, n: int = 2, reserve: float = 190.0, list_name: String = "List") -> GridContainer:
	var scroll := ScrollContainer.new()
	scroll.name = list_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	box.add_child(scroll)
	var root := box.get_meta("sheet") as Control
	var fit := func(): scroll.custom_minimum_size.y = maxf(3 * MIN_TOUCH, root.get_viewport().get_visible_rect().size.y - reserve)
	fit.call()
	root.resized.connect(fit)
	var col := columns(n)
	scroll.add_child(col)
	return col

## A modal sheet: dims everything under it and swallows touches. Returns the VBox to fill.
## The sheet node itself is box.get_meta("sheet"); free it to close.
## Taller than the screen (big text, many rows)? It scrolls, so the last button is always reachable.
static func sheet(parent: Node, width: int = 460) -> VBoxContainer:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.theme = theme()
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_to_group("sheet")
	parent.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(width, parent.get_viewport().get_visible_rect().size.x - 2 * SHEET_MARGIN), 0)
	center.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.name = "SheetScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12          # a tap that wobbles is still a tap
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", GAP)
	scroll.add_child(box)
	var fit := func():
		var room := root.size.y - 2 * SHEET_MARGIN - panel.get_theme_stylebox("panel").get_minimum_size().y
		scroll.custom_minimum_size.y = minf(ceilf(box.get_combined_minimum_size().y), maxf(room, MIN_TOUCH))
	box.minimum_size_changed.connect(fit)
	root.resized.connect(fit)
	box.set_meta("sheet", root)
	return box


static func close_sheet(box: Node) -> void:
	if is_instance_valid(box) and box.has_meta("sheet"):
		box.get_meta("sheet").queue_free()


## Short haptic tick, respecting the Vibration setting.
static func buzz(ms: int = 30) -> void:
	var s := _s()
	if s != null and s.get_value("vibration"):
		Input.vibrate_handheld(ms)
