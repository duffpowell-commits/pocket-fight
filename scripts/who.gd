extends Node3D
## WHO ARE YOU?: four people in the meadow. Tap one and they step forward. THIS IS ME takes them as they are; MAKE IT YOURS opens the player
## maker (Duff, Dec 30 2026: "There a way to add the customizable player?" "Yes, start it"): face, hair, extras and clothes, and drag to turn.
## Who walks with your pet from now on (person.gd, people/wardrobe.gd).

const UI = preload("res://scripts/ui.gd")
const Person = preload("res://scripts/person.gd")
const Wardrobe = preload("res://scripts/people/wardrobe.gd")
const Meadow = preload("res://scripts/meadow.gd")
const APART := 0.92
const PANEL_WIDE := 500.0          # the maker's panel, in the same units as every button
const PANEL_TOP := 0.46            # held upright (a browser window can be) the panel is under them instead, from here down
const TABS := {
	"BODY": [["size", "BUILD"], ["height", "HEIGHT"]],
	"FACE": [["face", "SHAPE"], ["skin", "SKIN"], ["eyes", "EYES"], ["eye_color", "EYE COLOR"]],
	"HAIR": [["hair", "HAIR"], ["hair_color", "HAIR COLOR"]],
	"EXTRAS": [["glasses", "GLASSES"], ["earrings", "EARRINGS"], ["freckles", "FRECKLES"], ["stubble", "STUBBLE"]],
	"CLOTHES": [["top", "TOP"], ["top_color", "TOP COLOR"], ["pants", "PANTS"], ["pants_color", "PANTS COLOR"], ["shoes", "SHOES"], ["shoe_color", "SHOE COLOR"]],
}
static var after := "res://scenes/title.tscn"

var people: Array[Person] = []
var picked := 0
var cam := Camera3D.new()
var page := "who"                  # who, or make
var tab := "BODY"
var design := {}                   # the one being made
var turned := 0.0                  # how far they're turned from facing you
var _to := 0.0
var _near := 0.0                   # 0 = head to shoes, 1 = just the head
var _made := 0.0                   # 0 = all four in view, 1 = one of them and the panel
var _root: Control
var _k := 1.0                      # upright, everything is drawn this many times bigger, as in a fight (brawl.gd)
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var s := get_node("/root/Settings")
	Meadow.build(self, s.get_value("low_graphics"))
	for i in Person.WHO.size():
		var p := Person.new()
		p.style = Person.WHO[i]
		add_child(p)
		p.position = _spot(i, false)
		p.face = PI
		p.rotation.y = PI
		people.append(p)
	var mine := Wardrobe.mine()
	picked = Person.WHO.find(mine.from)
	people[picked].position = _spot(picked, true)
	cam.fov = 28.0
	cam.near = 0.05
	cam.far = 120.0
	add_child(cam)
	_aim()
	var layer := CanvasLayer.new()
	add_child(layer)
	_root = Control.new()
	_root.theme = UI.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.gui_input.connect(_drag)
	layer.add_child(_root)
	_fit()
	get_viewport().size_changed.connect(_turned)
	var made: Variant = s.get_value("player")      # out of a file: it can be anything
	if not made is Dictionary or made.is_empty():
		_who()
	else:                                          # somebody already made: go straight back to them
		_make(mine)
		_made = 1.0
		_aim()


func upright() -> bool:
	var see := get_viewport().get_visible_rect().size
	return see.y > see.x


func _fit() -> void:
	var see := get_viewport().get_visible_rect().size
	_k = clampf(see.y / maxf(see.x, 1.0), 1.0, 1.9)
	_root.scale = Vector2.ONE * _k
	_root.anchor_right = 1.0 / _k
	_root.anchor_bottom = 1.0 / _k
	if get_viewport() is Window:
		get_viewport().oversampling_override = get_viewport().get_screen_transform().get_scale().x * _k if _k > 1.0 else 0.0


func _turned() -> void:
	if not is_inside_tree():
		return
	var was := _k
	_fit()
	if not is_equal_approx(was, _k):
		if page == "who":
			_who()
		else:
			_show()


func _exit_tree() -> void:
	if get_viewport().size_changed.is_connected(_turned):
		get_viewport().size_changed.disconnect(_turned)
	if get_viewport() is Window:
		get_viewport().oversampling_override = 0.0


func _spot(i: int, on: bool) -> Vector3:
	return Vector3((i - 1.5) * (0.76 if upright() else APART), 0, (0.35 if upright() else 0.55) if on else 0.0)


func _clear() -> void:
	for c in _root.get_children():
		_root.remove_child(c)
		c.queue_free()


# ---------------------------------------------------------------- the four

func _who() -> void:
	page = "who"
	_clear()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_to = 0.0
	for i in people.size():
		people[i].visible = true
		people[i].dress(Wardrobe.start(Person.WHO[i]))
	var row := HBoxContainer.new()                # a tall, empty button over each of them
	row.name = "Row"
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	var tall := upright()
	row.offset_top = 180 if tall else 100
	row.offset_bottom = -110 if tall else -20
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(row)
	for i in people.size():
		var b := Button.new()
		b.name = "P%d" % i
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(floorf(get_viewport().get_visible_rect().size.x / _k / 4.0) if tall else 180.0, 0)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.pressed.connect(pick.bind(i))
		row.add_child(b)
	var title := UI.label("WHO ARE YOU?", 40)
	title.anchor_right = 1.0
	title.name = "Title"
	title.offset_right = -280
	title.offset_top = 26
	title.add_theme_color_override("font_outline_color", UI.PAPER_INK)
	title.add_theme_constant_override("outline_size", 10)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(title)
	_back(leave.bind("res://scenes/title.tscn"))
	var own := UI.button("MAKE IT YOURS", func(): _make(design if design.get("from") == Person.WHO[picked] else Wardrobe.start(Person.WHO[picked])))      # backing out loses nothing
	own.name = "Own"
	own.position = Vector2(20 + (_root.get_node("Back") as Control).get_combined_minimum_size().x + 14, 14)
	own.size = Vector2(230, 72)
	_root.add_child(own)
	title.offset_left = own.position.x + maxf(230.0, own.get_combined_minimum_size().x) + 10      # between the buttons, whatever the text size
	if tall:                                 # no room for three side by side: the words under them, and this one under their feet
		title.offset_left = 0
		title.offset_right = 0
		title.offset_top = 116
		own.anchor_left = 0.5
		own.anchor_right = 0.5
		own.anchor_top = 1.0
		own.anchor_bottom = 1.0
		own.offset_left = -160
		own.offset_right = 160
		own.offset_top = -100
		own.offset_bottom = -22
	var go := UI.main(UI.button("THIS IS ME", done, 84))
	go.name = "Me"
	go.anchor_left = 1.0
	go.anchor_right = 1.0
	go.offset_left = -270
	go.offset_right = -24
	go.offset_top = 14                       # up here it covers nobody
	go.offset_bottom = 98
	_root.add_child(go)


func _back(to: Callable) -> void:
	var back := UI.button("BACK", to)
	back.name = "Back"
	back.position = Vector2(20, 14)
	_root.add_child(back)


func pick(i: int) -> void:
	picked = i
	UI.buzz(15)
	get_node("/root/Audio").sfx("click")


# ---------------------------------------------------------------- the player maker

func _make(d: Dictionary) -> void:
	design = Wardrobe.clean(d)
	page = "make"
	picked = Person.WHO.find(design.from)
	people[picked].dress(design)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP      # a finger on the meadow turns them
	_show()


func _show(scroll_to := 0) -> void:
	_clear()
	_back(_who)
	var turn := UI.button("TURN", func(): _to = snappedf(_to + PI / 2.0, PI / 2.0))
	turn.name = "Turn"
	turn.anchor_top = 1.0
	turn.anchor_bottom = 1.0
	turn.offset_left = 20
	turn.offset_right = 130
	turn.offset_top = -90
	turn.offset_bottom = -18
	if upright():
		turn.anchor_top = PANEL_TOP
		turn.anchor_bottom = PANEL_TOP
	_root.add_child(turn)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -PANEL_WIDE
	panel.offset_right = -14
	panel.offset_top = 12
	panel.offset_bottom = -12
	if upright():
		panel.anchor_left = 0.0
		panel.anchor_top = PANEL_TOP
		panel.offset_left = 12
		panel.offset_right = -12
		panel.offset_top = 0
	var box_: StyleBox = _root.theme.get_stylebox("panel", "PanelContainer").duplicate()
	box_.set_content_margin_all(14 if UI.contrast() else 30)      # the glass edge is 26 of it
	panel.add_theme_stylebox_override("panel", box_)
	_root.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 7)
	col.add_child(tabs)
	for t: String in TABS:
		var b := UI.button(t, func(): tab = t; _show())
		b.name = "Tab" + t
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", mini(UI.font_size(17), 19))      # five of them, side by side
		for m in ["normal", "hover", "pressed", "focus"]:
			var sb: StyleBox = (UI.plank("pressed" if t == tab else "normal") if not UI.contrast() else _root.theme.get_stylebox("pressed" if t == tab else "normal", "Button")).duplicate()
			sb.content_margin_left = 4
			sb.content_margin_right = 4
			b.add_theme_stylebox_override(m, sb)
		tabs.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)
	for r: Array in TABS[tab]:
		var hidden: bool = r[0] == "earrings" and design.hair in Wardrobe.COVERS_EARS
		if r[0] in ["freckles", "stubble"]:
			_switch(list, r[0], r[1])
		elif r[0] in Wardrobe.CHOICES and Wardrobe.CHOICES[r[0]].values()[0] is String and not r[0].ends_with("_color"):
			_steps(list, r[0], r[1], "UNDER THE HAIR" if hidden else "")
		else:
			_chips(list, r[0], r[1])
	var end := HBoxContainer.new()
	end.add_theme_constant_override("separation", 14)
	col.add_child(end)
	var any := UI.button("RANDOM", func():
		var d := Wardrobe.anyone(_rng)
		d.from = design.from                       # it stands where this one stood
		_wear(d))
	any.name = "Random"
	any.custom_minimum_size.x = 150
	end.add_child(any)
	var go := UI.main(UI.button("THIS IS ME", done))
	go.name = "Me"
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	end.add_child(go)
	if scroll_to > 0:
		await get_tree().process_frame
		if is_instance_valid(scroll):
			scroll.scroll_vertical = scroll_to


## One kind of thing with a name each: back, what it is, on.
func _steps(list: VBoxContainer, k: String, title: String, note: String) -> void:
	var row := HBoxContainer.new()
	row.name = k
	row.add_theme_constant_override("separation", 12)
	list.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -2)
	words.add_child(UI.label(title, 17, UI.DIM))
	var is_ := UI.label(note if note != "" else Wardrobe.CHOICES[k][design[k]], 28)
	is_.name = "Is"
	words.add_child(is_)
	for by: int in [-1, 1]:
		var b := UI.button("<" if by < 0 else ">", func(): change(k, Wardrobe.step(design, k, by)))
		b.name = "Less" if by < 0 else "More"
		b.add_theme_font_override("font", UI.DISPLAY)
		b.add_theme_font_size_override("font_size", UI.font_size(44))
		b.custom_minimum_size.x = 84
		row.add_child(b)
	row.add_child(words)
	row.move_child(words, 1)


func _chips(list: VBoxContainer, k: String, title: String) -> void:
	var box := VBoxContainer.new()
	box.name = k
	box.add_theme_constant_override("separation", 6)
	list.add_child(box)
	box.add_child(UI.label("%s: %s" % [title, (design[k] as String).to_upper()], 17, UI.DIM))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	for n: String in Wardrobe.CHOICES[k]:
		var v: Variant = Wardrobe.CHOICES[k][n]
		var b := UI.button("", func(): change(k, n))
		b.name = "C_" + n
		b.custom_minimum_size = Vector2(80, UI.MIN_TOUCH)
		b.tooltip_text = n.capitalize()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var c := Color(v if v is String else v[0])
		var sb := UI.swatch(c, n == design[k])
		if n != design[k] and c.get_luminance() < 0.18 and not UI.contrast():      # a dark one on the dark panel
			sb.line = UI.DIM
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		if n == design[k]:                         # never by color alone
			var dot := UI.label("ON", 20, Color.WHITE)
			dot.set_anchors_preset(Control.PRESET_FULL_RECT)
			dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			dot.add_theme_color_override("font_outline_color", UI.PAPER_INK)
			dot.add_theme_constant_override("outline_size", 8)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(dot)
		grid.add_child(b)


func _switch(list: VBoxContainer, k: String, title: String) -> void:
	var b := UI.button("%s: %s" % [title, "ON" if design[k] else "OFF"], func(): change(k, not design[k]))
	b.name = k
	list.add_child(b)


func change(k: String, v: Variant) -> void:
	var d := design.duplicate()
	d[k] = v
	_wear(d)


func _wear(d: Dictionary) -> void:
	design = Wardrobe.clean(d)
	people[picked].dress(design)
	UI.buzz(10)
	_show((_root.find_child("Scroll", true, false) as ScrollContainer).scroll_vertical)


func _drag(e: InputEvent) -> void:
	if page == "make" and e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_to += e.relative.x * 0.012
		turned = _to


# ---------------------------------------------------------------- both

func done() -> void:
	Wardrobe.keep(design if page == "make" else Wardrobe.start(Person.WHO[picked]))
	leave(after)


func leave(to: String) -> void:
	get_tree().change_scene_to_file(to)


## Where the camera is: all four; or one of them, in the middle of what the panel leaves free, whole or close.
func _aim() -> void:
	var see := get_viewport().get_visible_rect().size
	var half := tan(deg_to_rad(cam.fov * 0.5))
	var one := people[picked].position
	var tall: float = people[picked].skeleton.scale.x if people[picked].skeleton != null else 1.0
	if upright():
		var free := Vector2(100.0 * _k / see.y, PANEL_TOP)                     # from under BACK to the panel, as shares of the screen
		var high := lerpf(2.05 * tall, 0.62 * tall, _near)                     # how much of them that has to show
		var away := high / (2.0 * half * (free.y - free.x))
		var all := 3.35 / (2.0 * half * see.x / see.y)
		var mid := Vector3(0, 0.95, 0).lerp(Vector3(one.x, lerpf(0.93 * tall, 1.55 * tall, _near), one.z), _made)
		var back := lerpf(all, away, _made)
		cam.h_offset = 0.0
		cam.v_offset = -_made * (1.0 - free.x - free.y) * half * back           # they stand in the middle of it
		cam.look_at_from_position(mid + Vector3(0, 0.06 * back * (1.0 - _near * _made), back), mid)
		return
	var at := Vector3(0, 1.35, 5.6).lerp(Vector3(one.x, lerpf(1.28, 1.60 * tall, _near), one.z + lerpf(4.55, 1.42 * tall, _near)), _made)
	var to := Vector3(0, 1.02, 0).lerp(Vector3(one.x, lerpf(0.99, 1.50 * tall, _near), one.z), _made)
	cam.v_offset = 0.0
	cam.h_offset = _made * PANEL_WIDE / maxf(see.x, 1.0) * at.distance_to(to) * half * see.x / maxf(see.y, 1.0)
	cam.look_at_from_position(at, to)


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	var k := 1.0 - exp(-7.0 * dt)
	_made = lerpf(_made, 1.0 if page == "make" else 0.0, k)
	_near = lerpf(_near, 1.0 if page == "make" and not tab in ["BODY", "CLOTHES"] else 0.0, k)
	turned = lerp_angle(turned, _to, k)
	for i in people.size():
		var p := people[i]
		p.visible = page == "who" or i == picked
		var to := _spot(i, i == picked)
		p.position.x = to.x                      # closer together on an upright screen
		var d := to.z - p.position.z
		p.speed = move_toward(p.speed, clampf(absf(d) * 4.0, 0.0, 1.1), dt * 6.0)
		p.position.z += clampf(d, -p.speed * dt, p.speed * dt)
		p.rotation.y = PI + (turned if i == picked else 0.0)
		p.face = p.rotation.y
		if page == "make":                       # they keep an eye on you till they're turned away, then look ahead
			p.look = cam.global_position + cam.global_basis.x * cam.h_offset if absf(wrapf(turned, -PI, PI)) < 0.6 else null
		else:
			p.look = cam.global_position + Vector3(0 if i == picked else signf(picked - i) * 0.9, 0, 0)       # every face stays readable: a glance at the one you picked, no more
		p.pose(dt * signf(d) if absf(d) > 0.02 and d < 0.0 else dt)
	_aim()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if page == "make":
			_who.call_deferred()
		else:
			leave.call_deferred("res://scenes/title.tscn")
