extends Control
## Both thumbs of the boar fight: a floating stick on one side, five round buttons on the other. Each finger is
## followed by its own number, so moving and hitting work together (a Godot Button only ever hears one finger).
##   pad.vec = the stick, length 0..1, y down     signal pressed(move)
## LEFT-HANDED CONTROLS swaps the sides.

signal pressed(move: String)

const UI = preload("res://scripts/ui.gd")
const Rules = preload("res://scripts/brawl_rules.gd")
const RADIUS := 86.0
const FACES := {"bite": preload("res://assets/ui/sign/round_bite.png"), "dodge": preload("res://assets/ui/sign/round_dodge.png"), "strike": preload("res://assets/ui/sign/round_strike.png"),
	"pounce": preload("res://assets/ui/sign/round_pounce.png"), "dive": preload("res://assets/ui/sign/round_dive.png")}      # each three times as wide as its circle's radius
const STICK_HOME := Vector2(140, 140)        # in from the outer edge, up from the bottom
## move -> [in from the outer edge, up from the bottom, radius]. BITE is the one you tap most.
const SPOTS := {"bite": [86.0, 88.0, 62.0], "dodge": [206.0, 66.0, 46.0], "strike": [226.0, 172.0, 46.0],
	"pounce": [160.0, 262.0, 46.0], "dive": [58.0, 226.0, 46.0]}
const WHOLE := 0.999               # this much of a wait is all of it
const SLOP := 9.0                 # a thumb may miss the circle by this much

var vec := Vector2.ZERO
var left := false
var sim: Node                     # reads what's ready and what's hurt
var _stick := -1
var _origin := Vector2.ZERO
var _down := {}                   # finger -> move
var _lit := {}                    # move -> seconds its press still glows


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE        # it listens in _input, so PAUSE and sheets keep their taps


func spot(move: String) -> Vector2:
	var s: Array = SPOTS[move]
	return Vector2(s[0] if left else size.x - s[0], size.y - s[1])


func home() -> Vector2:
	return Vector2(size.x - STICK_HOME.x if left else STICK_HOME.x, size.y - STICK_HOME.y)


func button_at(p: Vector2) -> String:
	var best := ""
	var d := INF
	for m: String in SPOTS:
		var x: float = spot(m).distance_to(p) - SPOTS[m][2]
		if x < SLOP and x < d:
			d = x
			best = m
	return best


func on_stick_side(p: Vector2) -> bool:
	return (p.x > size.x * 0.55 if left else p.x < size.x * 0.45) and p.y > 110.0


func finger(id: int, p: Vector2, is_down: bool) -> void:
	if is_down:
		var m := button_at(p)
		if m != "":
			_down[id] = m
			_lit[m] = 0.14
			pressed.emit(m)
		elif _stick == -1 and on_stick_side(p):
			_stick = id
			_origin = p
			vec = Vector2.ZERO
	else:
		_down.erase(id)
		if id == _stick:
			_stick = -1
			vec = Vector2.ZERO


func drag(id: int, p: Vector2) -> void:
	if id != _stick:
		return
	vec = ((p - _origin) / RADIUS).limit_length(1.0)
	if p.distance_to(_origin) > RADIUS * 1.25:            # a thumb that wanders drags the stick along
		_origin = p - (p - _origin).limit_length(RADIUS * 1.25)


func let_go() -> void:
	_down.clear()
	_stick = -1
	vec = Vector2.ZERO


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if get_tree().get_nodes_in_group("sheet").size() > 0:
		let_go()                      # a thumb lifted over a sheet has to count, or the stick stays pushed after it
		return
	var inv := get_global_transform_with_canvas().affine_inverse()
	if e is InputEventScreenTouch:
		finger(e.index, inv * e.position, e.pressed)
	elif e is InputEventScreenDrag:
		drag(e.index, inv * e.position)
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_index == MOUSE_BUTTON_LEFT:
		finger(-2, inv * e.position, e.pressed)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION:
		drag(-2, inv * e.position)


func _process(dt: float) -> void:
	for m: String in _lit.keys():
		_lit[m] -= dt
		if _lit[m] <= 0.0:
			_lit.erase(m)
	queue_redraw()


func _draw() -> void:
	var c := _origin if _stick != -1 else home()
	draw_circle(c, RADIUS, Color(0, 0, 0, 0.18))
	draw_arc(c, RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.30), 3.0, true)
	draw_circle(c + vec * RADIUS * 0.8, 34, Color(UI.ACCENT, 0.85) if _stick != -1 else Color(1, 1, 1, 0.22))
	if _stick == -1:
		_word("MOVE", c + Vector2(0, 6), 18, Color(1, 1, 1, 0.75), 110)
	for m: String in SPOTS:
		_button(m)


func _button(m: String) -> void:
	var p := spot(m)
	var r: float = SPOTS[m][2] * (0.93 if _lit.has(m) else 1.0)
	var part: String = Rules.PET.get(m, "")
	var f: Variant = sim.pet.f if sim != null else null
	var gone: bool = f != null and part != "" and f.broken(part)
	var wait := 0.0
	if f != null:
		if m == "dodge":
			wait = clampf(sim.dodge_ready / maxf(sim.t.dodge_time + sim.t.dodge_wait, 0.01), 0.0, 1.0)
		else:
			wait = clampf(f.wait.get(m, 0.0) / maxf(sim.t.n("pet", m, "wait"), 0.01), 0.0, 1.0)
	var fill := Color(UI.PANEL, 0.84)
	if _lit.has(m):
		fill = Color(UI.ACCENT.darkened(0.35), 0.95)
	if UI.contrast():
		draw_circle(p + Vector2(1.0, 3.0), r + 3.5, UI.PAPER_INK, true, -1.0, true)      # the pen, heavier underneath
		draw_circle(p, r + 1.5, UI.PAPER_INK, true, -1.0, true)
		draw_circle(p, r, fill, true, -1.0, true)
	else:                                                    # a slice of a log in a ring of glass
		draw_texture_rect(FACES[m], Rect2(p - Vector2.ONE * r * 1.5, Vector2.ONE * r * 3.0), false, Color(0.80, 0.76, 0.72) if _lit.has(m) else Color.WHITE)
	if wait >= WHOLE and not gone:                           # it fills back up while it gets ready
		draw_circle(p, r, Color(0, 0, 0, 0.55), true, -1.0, true)
	elif wait > 0.0 and not gone:
		var pts := slice(p, r, wait)
		if not pts.is_empty():
			draw_colored_polygon(pts, Color(0, 0, 0, 0.55))
	var ink := Color(1, 1, 1, 0.45) if gone or wait > 0.0 else UI.INK
	draw_arc(p, r, 0, TAU, 48, Color(UI.PAPER, 0.35) if UI.contrast() else UI.CUT, 5.0, true)
	if f != null and part != "" and not gone:                # the rim is the health of the part this move needs
		var k: float = f.parts[part] / f.part_max
		draw_arc(p, r, -PI / 2, -PI / 2 + TAU * k, 48, UI.key("good") if k > 0.5 else UI.key("warn"), 5.0, true)
	elif not gone:
		draw_arc(p, r, 0, TAU, 48, Color(UI.ACCENT, 0.9), 5.0, true)
	var words: String = Rules.MOVE_WORDS[m]
	if gone:
		draw_arc(p, r, 0, TAU, 48, UI.key("bad"), 5.0, true)
		draw_line(p + Vector2(-r, -r) * 0.55, p + Vector2(r, r) * 0.55, Color(UI.key("bad"), 0.8), 5.0, true)
		_word(words, p + Vector2(0, 0), 17, ink, r * 1.9)
		_word("%s hurt" % Rules.WORDS[part].to_lower(), p + Vector2(0, 18), 14, UI.key("bad").lightened(0.35), r * 1.9)
		return
	var part_of: String = Rules.GOES_FOR[sim.target_name() if sim != null else "boar"].get(m, "")
	_word(words, p + Vector2(0, 0 if part_of != "" else (2 if m == "bite" else 7)), 26 if m == "bite" else 19, ink, r * 1.72)
	if part_of != "":
		_word("hits " + part_of, p + Vector2(0, 17), 15, ink, r * 1.72, UI.SMALL)


## The part of a button still to wait for. A sliver too thin to see has no shape the engine can draw, so there's none.
static func slice(p: Vector2, r: float, wait: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if wait < 0.001:
		return pts
	pts.append(p)
	for i in 25:
		pts.append(p + Vector2.UP.rotated(TAU * wait * i / 24.0) * r)
	return pts


func _word(text: String, at: Vector2, base: int, c: Color, room: float, face: Font = null) -> void:
	var font := UI.word_font() if face == null or UI.contrast() else face
	var s := UI.fit_size(text, UI.font_size(base), Vector2(room - 8.0, 60), font)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	draw_string_outline(font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 6, Color(UI.CUT, c.a))
	draw_string(font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)
