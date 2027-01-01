extends Node3D
## MEET YOUR ANIMAL: the narrator's interview, the pet it leads to, and the hand edit as a final check.
## Ends with the one pet the player keeps: saved as a recipe (pet_recipe.gd) and sent out as `kept`.
## Leaving half way is fine: answers and edits wait in their own file until a pet is kept.
## Every line the narrator says is a draft waiting for a writing review.

const UI = preload("res://scripts/ui.gd")
const Recipe = preload("res://scripts/pets/pet_recipe.gd")
const Quiz = preload("res://scripts/pets/pet_quiz.gd")
const Stage = preload("res://scripts/pets/pet_stage.gd")
const SaveFile = preload("res://scripts/save_game.gd")
const Kept = preload("res://scripts/kept.gd")
const MyPet = preload("res://scripts/pets/my_pet.gd")
const Concept = preload("res://scripts/concept.gd")
const DRAFT := "user://new_pet.json"                 # the interview, and the animal it's making
const TRIED := "user://new_pet_tried.json"           # what the myth maker is trying on the animal you have. It goes with that one alone
const NAMES := {"body": "Body", "face": "Face", "eyes": "Eyes", "ears": "Ears", "horns": "Horns", "wings": "Wings", "back": "Back", "arms": "Arms", "coat": "Coat", "tail": "Tail", "feet": "Feet"}
signal kept(recipe: Dictionary)
static var own := false                              # open on the pet they already have: only its name, colors and moves can change
static var straight := false                         # open on the hand edit, not on what the quiz said (the concept test's MYTH MAKER)
static var after := "res://scenes/title.tscn"        # where the game goes once a pet is kept, or on the way back out

var log: Array = []              # [[question, answer], ...]
var born := {}                   # what the interview made
var pet := {}                    # what the hand edit has made of it
var held := {}                   # {born, pet} while an answer is looked at again: the same animal comes back with its changes on
var page := ""                   # ask, meet, edit, colors, pick, sure, done
var stage: Stage
var _root: Control
var _dim: ColorRect
var _left: Control
var _panel: PanelContainer
var _box: VBoxContainer
var direct := false              # came straight to the hand edit: BACK leaves, there's no interview behind it
var _pick := ""                  # which part, or a number for an animal's place
var _group := "fur"
var _scroll := 0
var _name: LineEdit


func _ready() -> void:
	stage = Stage.new(); stage.grew.connect(func(real: bool): Kept.show("grown", int(real))); add_child(stage); var layer := CanvasLayer.new(); add_child(layer)
	_root = Control.new(); _root.theme = UI.theme(); _root.set_anchors_preset(Control.PRESET_FULL_RECT); _root.mouse_filter = Control.MOUSE_FILTER_STOP; _root.gui_input.connect(_drag); layer.add_child(_root)
	_dim = ColorRect.new(); _dim.set_anchors_preset(Control.PRESET_FULL_RECT); _dim.color = Color(0.02, 0.07, 0.05, 0.80); _dim.mouse_filter = Control.MOUSE_FILTER_IGNORE; _root.add_child(_dim)
	_left = Control.new(); _left.set_anchors_preset(Control.PRESET_FULL_RECT); _left.mouse_filter = Control.MOUSE_FILTER_IGNORE; _root.add_child(_left)
	_panel = PanelContainer.new(); _panel.anchor_left = 0.50; _panel.anchor_right = 1.0; _panel.anchor_bottom = 1.0; _panel.offset_left = 0; _panel.offset_right = -20; _panel.offset_top = 14; _panel.offset_bottom = -14; _root.add_child(_panel)
	_box = VBoxContainer.new(); _box.add_theme_constant_override("separation", 10); _panel.add_child(_box); _open()


## Pick up a half-finished pet, or start the interview.
func _open() -> void:
	if own:
		pet = Recipe.kept(MyPet.path); own = not pet.is_empty()
		if own: born = pet.duplicate(true); stage.show_pet(pet); mine(); return
	var s: Node = SaveFile.new(); s.path = DRAFT; var d: Dictionary = s.read() if s.exists() else {}; s.free(); log = []
	for l in (d.get("log") if d.get("log") is Array else []): # only as far as the answers still make sense
		if log.size() >= Quiz.TOTAL or not l is Array or l.size() != 2 or int(l[0]) != Quiz.next(log) or int(l[1]) < 0 or int(l[1]) > 3: break
		log.append([int(l[0]), int(l[1])])
	held = d.get("held") if d.get("held") is Dictionary else {}; direct = straight; straight = false
	if direct:
		born = Recipe.kept(MyPet.path); direct = not born.is_empty()
	if direct: # the interview, a half-finished one too, is left alone
		var t: Node = SaveFile.new(); t.path = TRIED; var had: Dictionary = t.read(); t.free(); log = []; held = {}
		pet = Recipe.clean(had.get("pet")) if Recipe.clean(had.get("on")) == born and str(had.get("mark", "")) == Recipe.mark_of(MyPet.path) else {}
		if pet.is_empty(): pet = born.duplicate(true)
		stage.show_pet(pet); edit(); return
	if log.size() < Quiz.TOTAL: ask(); return
	born = Quiz.pet(log); var e := Recipe.clean(d.get("pet")); pet = e if not e.is_empty() else born.duplicate(true); stage.show_pet(pet)
	if _changed(): edit()
	else: meet()


## A phone with no room left: say so once, where it can be read, and carry on.
func _warn(ok: bool) -> void:
	var l := _root.get_node_or_null("Full") as Label
	if ok and l != null: l.queue_free()
	if ok or l != null: return
	l = UI.label("Your phone couldn’t save this. Free some space before you close the game.", 18, UI.key("warn")); l.name = "Full"; l.anchor_right = 1.0; l.offset_top = 4; l.add_theme_color_override("font_outline_color", UI.PAPER_INK); l.add_theme_constant_override("outline_size", 8); _root.add_child(l)


func keep_draft() -> void:
	if own and page != "": Recipe.store(Recipe.clean(pet), MyPet.path); return
	if page == "done": return
	var s: Node = SaveFile.new()
	if direct: s.path = TRIED; _warn(s.write({"on": born, "mark": Recipe.mark_of(MyPet.path), "pet": pet})); s.free(); return
	s.path = DRAFT; _warn(s.write({"log": log, "pet": pet if page in ["meet", "edit", "pick", "sure", "colors"] else {}, "held": held})); s.free()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED: if page != "": keep_draft()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: back.call_deferred()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and page != "": keep_draft()


## One step back, wherever you are.
func back() -> void:
	match page:
		"ask":
			if log.is_empty(): _leave()
			else: log.pop_back(); ask()
		"meet": held = {"born": born, "pet": pet}; log.pop_back(); pet = {}; ask()
		"edit":
			if direct: _leave()
			else: meet()
		"mine": _leave()
		"pick", "sure", "colors": edit()
		"done": _leave()


## Out of the interview with no animal yet means back to the title, wherever a kept one would have gone.
func way_out() -> String:
	return after if own or page == "done" else (Concept.SCENE if Concept.on() else "res://scenes/title.tscn")


func _leave() -> void:
	keep_draft()
	if (own or page == "done") and stage.has(pet): MyPet.adopt(Recipe.clean(pet), stage.pet.made)
	var to := way_out(); own = false; get_tree().change_scene_to_file(to)
func _drag(e: InputEvent) -> void:
	if (e is InputEventMouseMotion and e.button_mask & 1) or e is InputEventScreenDrag: stage.turn(-e.relative.x)


func _clear(to: String, panel := true) -> void:
	page = to; Kept.show("page", "%s %d" % [to, log.size()])
	for c in _left.get_children(): _left.remove_child(c); c.queue_free()
	for c in _box.get_children(): _box.remove_child(c); c.queue_free()
	_panel.visible = panel; _dim.visible = to == "ask"; stage.shift = Stage.BESIDE if to != "ask" else 0.0
func _say(t: String, size := 20) -> Label:
	var l := UI.label("“%s”" % t, size, UI.DIM); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; return l
func _text(t: String, size := 18, c := Color(0, 0, 0, 0)) -> Label:
	var l := UI.label(t, size, c); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; return l
func _list() -> VBoxContainer:
	var s := ScrollContainer.new(); s.name = "Scroll"; s.size_flags_vertical = Control.SIZE_EXPAND_FILL; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.scroll_deadzone = 12; _box.add_child(s); var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); s.add_child(v); return v
func _wrap(b: Button, left := false) -> Button:
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if left: b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b
func _corner(t: String, f: Callable) -> void: # the way back, top left, clear of the pet
	var b := UI.button(t, f); b.name = "Back"; b.position = Vector2(20, 14); _left.add_child(b)


# ---- the interview
func ask() -> void:
	_clear("ask", false); var at := Quiz.next(log); var q: Dictionary = Quiz.asks[at]
	_corner("BACK", back); var n := UI.label("%d of %d" % [log.size() + 1, Quiz.TOTAL], 18, UI.DIM); n.position = Vector2(170, 38); n.autowrap_mode = TextServer.AUTOWRAP_OFF; _left.add_child(n)
	var say := VBoxContainer.new(); say.anchor_right = 0.46; say.anchor_bottom = 1.0; say.offset_left = 40; say.offset_top = 96; say.offset_bottom = -24; say.alignment = BoxContainer.ALIGNMENT_CENTER; say.add_theme_constant_override("separation", 14); say.mouse_filter = Control.MOUSE_FILTER_IGNORE; _left.add_child(say)
	if log.is_empty(): say.add_child(_say("I make films about animals. This one is about yours. I haven’t met it yet, and neither have you.", 18))
	say.add_child(_say(q.lead)); say.add_child(_text(q.ask, 30))
	var col := VBoxContainer.new(); col.name = "Answers"; col.anchor_left = 0.50; col.anchor_right = 1.0; col.anchor_bottom = 1.0; col.offset_right = -28; col.offset_top = 20; col.offset_bottom = -20; col.alignment = BoxContainer.ALIGNMENT_CENTER; col.add_theme_constant_override("separation", UI.GAP); _left.add_child(col); var qi := Quiz.next(log)
	for i in q.answers.size(): var b := _wrap(UI.button(q.answers[i].text, answer.bind(qi, i), 84), true); b.name = "A%d" % i; col.add_child(b)


func answer(q: int, a: int) -> void:
	if page != "ask" or q != Quiz.next(log): return              # a double tap answers once
	log.append([q, a]); UI.buzz(15)
	if log.size() < Quiz.TOTAL: keep_draft(); ask(); return
	born = Quiz.pet(log); pet = born.duplicate(true)
	var had := Recipe.clean(held.get("born")); if not had.is_empty() and Recipe.body_of(had) == Recipe.body_of(Recipe.clean(born)): pet = Recipe.clean(held.pet)
	held = {}; stage.show_pet(pet); meet()


func _low(k: String) -> String: return (Recipe.animals()[k].name as String).to_lower()


func meet() -> void:
	_clear("meet"); _corner("CHANGE AN ANSWER", back); var v := _list(); var why := Quiz.reasons(log, born.names); v.add_child(_say("Nobody move. There it is, in the grass."))
	v.add_child(_text("Mostly %s. %s" % [_low(born.lead), " ".join(born.names.slice(1).map(func(k: String) -> String: return "Some %s." % _low(k)))], 28, UI.ACCENT))
	for k: String in born.names:
		var a: Dictionary = Recipe.animals()[k]; var m := Recipe.move(born, k); var j := Recipe.words(born, k); v.add_child(_text(a.name + ("  gives the " + Recipe.listed(j) if j.size() > 0 else ""), 21, UI.ACCENT)); v.add_child(_text("Because %s. %s" % [why[k], a.line], 18))
		if not Concept.on(): v.add_child(_text("%s. %s" % [m.name, m.does], 17, UI.DIM))
	v.add_child(_text("From his notebook, about you", 21, UI.ACCENT))
	for t: String in Quiz.notes(log): v.add_child(_say(t, 18))
	_box.add_child(UI.button("THE MYTH MAKER" if Concept.on() else "FINAL CHECK", edit)); keep_draft()


# ---- the hand edit
func edit() -> void:
	if own: mine(); return
	var y := _scroll if page in ["pick", "edit", "sure", "colors"] else 0; _clear("edit"); _corner("BACK", back); var v := _list(); v.add_child(_text("The myth maker", 26, UI.ACCENT) if Concept.on() else _say("Last look. After this it’s yours, and it’s the only one.", 18)); v.add_child(_text("Animals, %d of %d" % [pet.names.size(), Recipe.MAX], 21, UI.ACCENT)); var g := UI.columns(3); v.add_child(g)
	for i in pet.names.size():
		var b := UI.button(Recipe.animals()[pet.names[i]].name, pick.bind(str(i))); b.name = "N%d" % i; if b.text.length() > 7: b.add_theme_font_size_override("font_size", UI.font_size(17))
		g.add_child(b)
	if pet.names.size() < Recipe.MAX: var b := UI.button("ADD ONE", pick.bind(str(pet.names.size()))); b.name = "Add"; g.add_child(b)
	v.add_child(_text("Colors", 21, UI.ACCENT)); v.add_child(_colors_button())
	v.add_child(_text("Parts", 21, UI.ACCENT)); var p := UI.columns(2); v.add_child(p)
	for q: String in Recipe.PARTS: var b := UI.button("%s\n%s" % [NAMES[q], Recipe.label(q, Recipe.who(pet, q))], pick.bind(q)); b.name = "P_" + q; b.add_theme_font_size_override("font_size", UI.font_size(18)); p.add_child(b)
	var idle: Array = pet.names.filter(func(k: String) -> bool: return Recipe.words(pet, k).is_empty())
	if idle.size() > 0: v.add_child(_text("You can’t see the %s much right now. Give it a part, or take it out." % Recipe.listed(idle.map(_low)), 17, UI.DIM))
	var many: bool = pet.names.size() > Recipe.FIGHT
	if not Concept.on(): v.add_child(_text("Moves" + (", %d of %d" % [Recipe.fighters(pet).size() if pet.fight.is_empty() else pet.fight.size(), Recipe.FIGHT] if many else ""), 21, UI.ACCENT)); _moves(v)      # the boar fight has the same moves for everyone so far, so the concept test doesn't promise others
	v.add_child(_text("Name", 21, UI.ACCENT)); v.add_child(_name_box())
	if _changed(): var u := UI.button("PUT IT BACK HOW %s" % ("IT WAS" if direct else "THE QUIZ MADE IT"), func(): var nm: String = pet.name; pet = born.duplicate(true); pet.name = nm; _scroll = 0; stage.show_pet(pet); edit()); u.name = "Undo"; _wrap(u); v.add_child(u)
	var ok := UI.button("THIS IS MY ANIMAL", sure); ok.name = "Lock"; _box.add_child(ok); keep_draft(); _to(y)


func _colors_button() -> Button:
	var now := Recipe.Maker.colors_of(pet); var cb := UI.button("CHANGE THE COLORS", colors); cb.name = "Colors"; cb.alignment = HORIZONTAL_ALIGNMENT_LEFT; cb.add_theme_font_size_override("font_size", UI.font_size(20))
	for i in 3: # three chips at the right end, clear of the glass
		var c := Panel.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_theme_stylebox_override("panel", UI.swatch(_screen(now.all[i]), false)); c.anchor_left = 1.0; c.anchor_right = 1.0; c.anchor_top = 0.5; c.anchor_bottom = 0.5
		c.offset_left = -152 + i * 38; c.offset_right = c.offset_left + 34; c.offset_top = -19; c.offset_bottom = 19; cb.add_child(c)
	return cb
func _moves(v: Control) -> void:
	var many: bool = pet.names.size() > Recipe.FIGHT
	for k: String in pet.names:
		var m := Recipe.move(pet, k); var words := "%s, from the %s. %s" % [m.name, _low(k), m.does]
		if not many: v.add_child(_text(words, 18)); continue
		var on: bool = k in (Recipe.fighters(pet) if pet.fight.is_empty() else pet.fight); var b := _wrap(UI.button(("IN  " if on else "OUT  ") + words, func(): _change(Recipe.toggle(pet, k))), true); b.name = "M_" + k; b.add_theme_font_size_override("font_size", UI.font_size(17)); b.disabled = not on and pet.fight.size() >= Recipe.FIGHT or not on and pet.fight.is_empty(); v.add_child(b)
	if many: v.add_child(_text("Your pet fights with three. Tap one to sit it out, then the one you want instead. You can change these before every fight.", 17, UI.DIM))
func _name_box() -> LineEdit:
	_name = LineEdit.new(); _name.name = "Name"; _name.text = pet.name; _name.placeholder_text = "What will you call it?"; _name.max_length = 16; _name.custom_minimum_size.y = UI.MIN_TOUCH; _name.add_theme_font_size_override("font_size", UI.font_size(24)); _name.text_changed.connect(func(t: String): pet.name = Recipe.tidy(t)); return _name


## The pet they have. Its animals and its parts are set; its name, its colors and the moves it brings are not.
func mine() -> void:
	_clear("mine"); _corner("BACK", back); var v := _list(); v.add_child(_text(_first(Recipe.listed(pet.names.map(_low))) + ". One animal.", 20, UI.ACCENT))
	v.add_child(_text("Name", 21, UI.ACCENT)); v.add_child(_name_box()); v.add_child(_text("Colors", 21, UI.ACCENT)); v.add_child(_colors_button())
	v.add_child(_text("Moves", 21, UI.ACCENT)); _moves(v); var ok := UI.button("DONE", _leave, 88); ok.name = "Done"; _box.add_child(ok); keep_draft()


func _to(y: int) -> void:
	await get_tree().process_frame
	var s := _box.get_node_or_null("Scroll") as ScrollContainer
	if s != null: s.scroll_vertical = y
func _mark() -> void: var s := _box.get_node_or_null("Scroll") as ScrollContainer; _scroll = s.scroll_vertical if s != null and page == "edit" else _scroll
func _changed() -> bool:
	for k in ["names", "colors"] + Recipe.PARTS.map(func(p: String) -> String: return "lead" if p == "body" else p): if pet[k] != born[k]: return true
	return false


func _change(to: Dictionary) -> void:
	_mark(); pet = to; stage.show_pet(pet)
	if page == "colors": colors()
	else: edit()


# ---- colors: whose (all over, or one part), which of its three, then a color. The pet changes at once and nothing grows again.
const WHOSE := {"all": "All", "face": "Face", "tail": "Tail", "wings": "Wings", "horns": "Horns", "back": "Back", "arms": "Arms", "eyes": "Eyes"}
const SLOTS := ["Main", "Second", "Markings"]
var _whose := "all"
var _slot := 0


static func _screen(v: Vector3) -> Color: return Recipe.Maker.screen(v)
func _paint(b: Button, c: Color, on: bool) -> void:
	var sb := UI.swatch(c, on)
	for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, sb)
	for st in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(st, Color.BLACK if c.get_luminance() > 0.42 else Color.WHITE)
	if c.get_luminance() > 0.42: b.add_theme_constant_override("outline_size", 0)      # dark words on a pale chip need no dark edge
func colors() -> void:
	if page != "colors": _mark(); _whose = "all"; _slot = 0
	var y := _color_scroll(); _clear("colors"); _corner("BACK", back); var can := Recipe.targets(pet); var now := Recipe.Maker.colors_of(pet)
	if not _whose in can: _whose = "all"
	if _slot >= Recipe.slots(_whose): _slot = 0
	var mine: Array = pet.colors.get(_whose, []); var bar := UI.columns(4, false); bar.add_theme_constant_override("h_separation", 8); bar.add_theme_constant_override("v_separation", 8); var v := _list(); v.add_child(bar)
	for t: String in can:
		var b := UI.button(WHOSE[t] + (" •" if pet.colors.has(t) else ""), func(): _whose = t; colors()); b.name = "W_" + t; b.add_theme_font_size_override("font_size", UI.font_size(17)); b.clip_text = true
		if t == _whose: b.add_theme_color_override("font_color", UI.ACCENT)
		bar.add_child(b)
	if _whose != "eyes":
		var three := UI.columns(3, false); three.add_theme_constant_override("h_separation", 8); v.add_child(three)
		for i in 3: var b := UI.button("%s\n%s" % [SLOTS[i], mine[i] if mine.size() > i and mine[i] != "" else ("Matching" if _whose != "all" else Recipe.animals()[Recipe.who(pet, "coat")].name)], func(): _slot = i; colors()); b.name = "S%d" % i; b.add_theme_font_size_override("font_size", UI.font_size(16)); b.clip_text = true; three.add_child(b); _paint(b, _screen(now[_whose][i]), i == _slot)
	var grid := UI.columns(4, false); grid.name = "Swatches"; grid.add_theme_constant_override("h_separation", 6); grid.add_theme_constant_override("v_separation", 6); grid.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(grid)
	for n: String in Recipe.Maker.COLORS: # a word as well as a color, so nobody has to tell them apart by eye
		var b := UI.button(n, func(): _change(Recipe.paint(pet, _whose, _slot, n))); b.name = "C_" + n; b.add_theme_font_size_override("font_size", UI.font_size(14)); b.clip_text = true; grid.add_child(b); _paint(b, Color(Recipe.Maker.COLORS[n]), mine.size() > _slot and mine[_slot] == n)
	var end := UI.columns(2, false); end.add_theme_constant_override("h_separation", 8); _box.add_child(end)
	var m := UI.button("MATCH THE REST" if not _whose in ["all", "eyes"] else ("%s COLORS" if _whose == "all" else "%s EYES") % _low(Recipe.who(pet, "coat" if _whose == "all" else "eyes")).to_upper(), func(): _change(Recipe.match_again(pet, _whose))); m.name = "Match"; m.disabled = not pet.colors.has(_whose); m.add_theme_font_size_override("font_size", UI.font_size(18)); end.add_child(m)
	var d := UI.button("DONE", edit); d.name = "Done"; d.add_theme_font_size_override("font_size", UI.font_size(18)); end.add_child(d); keep_draft(); _to(y)


## Trying one color after another shouldn't throw you back to the top.
func _color_scroll() -> int:
	var at := _box.get_node_or_null("Scroll") as ScrollContainer
	return at.scroll_vertical if at != null and page == "colors" else 0


func pick(what: String) -> void:
	_mark(); _pick = what; var k: Variant = (pet.names[int(what)] if int(what) < pet.names.size() else null) if what.is_valid_int() else Recipe.who(pet, what)
	if k != null: _group = Recipe.animals()[k].group
	_picker()


func _picker() -> void:
	_clear("pick"); _corner("BACK", back); var slot := _pick.is_valid_int(); var now: Variant = (pet.names[int(_pick)] if int(_pick) < pet.names.size() else null) if slot else Recipe.who(pet, _pick); var from: Array = Recipe.open() if slot else Recipe.offers(_pick); var full: bool = pet.names.size() >= Recipe.MAX
	_box.add_child(_text(("Swap the %s for" % _low(now) if now != null else "Add an animal") if slot else NAMES[_pick], 24, UI.ACCENT)); var groups: Dictionary = Recipe.Maker.data.groups; var split := from.size() > 12
	if split and not from.any(func(k: String) -> bool: return Recipe.animals()[k].group == _group): _group = Recipe.animals()[from[0]].group
	if split:
		var bar := UI.columns(3); _box.add_child(bar)
		for g: String in groups:
			if not from.any(func(k: String) -> bool: return Recipe.animals()[k].group == g): continue
			var b := UI.button(groups[g], func(): _group = g; _picker(), 52); b.name = "G_" + g; b.add_theme_font_size_override("font_size", UI.font_size(18)); b.disabled = g == _group; bar.add_child(b)
	var v := _list(); var grid := UI.columns(3); v.add_child(grid); var put := func(t: String, k: String, off: bool, on: bool) -> void:
		var b := UI.button(t, func(): _change(Recipe.swap(pet, int(_pick), k) if slot else Recipe.give(pet, _pick, k))); b.name = "K_" + k; b.disabled = off; b.add_theme_font_size_override("font_size", UI.font_size(18))
		if on: b.add_theme_color_override("font_color", UI.ACCENT)
		grid.add_child(b)
	if slot and now != null and pet.names.size() > Recipe.MIN: put.call("TAKE IT OUT", "", false, false)
	if not slot and _pick in Recipe.OFF: put.call(Recipe.label(_pick, null), "", now == null, now == null)
	if not slot: for k: String in pet.names: if k in from: put.call(Recipe.label(_pick, k), k, false, k == now)
	for k: String in from:
		if split and Recipe.animals()[k].group != _group or not slot and k in pet.names: continue
		put.call(Recipe.animals()[k].name if slot else Recipe.label(_pick, k), k, k in pet.names if slot else full, false)
	v.add_child(_text("That’s five animals, and five is the most. Take one out to bring in another." if full and not (slot and now != null) else ("" if slot else "An animal that isn’t in your pet yet joins it."), 17, UI.DIM))


func sure() -> void:
	var old: Dictionary = Recipe.kept(MyPet.path) if Concept.on() and not direct else {}; var goes := "" if old.is_empty() else "There’s room for one, so %s goes when you keep this one. " % (old.name if old.name != "" else "the one you have")
	_mark(); _clear("sure"); var v := VBoxContainer.new(); v.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", UI.GAP); _box.add_child(v); v.add_child(_text("Ready?" if Concept.on() else "You only get one.", 34, UI.ACCENT)); v.add_child(_text(goes + "Next it meets a boar. You can change it or make another one after the fight." if Concept.on() else "Its animals and its parts are set from here on. You can still change its color, its name, and which moves it fights with.", 20))
	var y := UI.button("KEEP %s" % (pet.name.to_upper() if pet.name != "" else "IT"), keep, 88); y.name = "Keep"; UI.whole_words(y); v.add_child(y); v.add_child(UI.button("LOOK AGAIN", edit))


func keep() -> void:
	var r := Recipe.clean(pet)
	if r.is_empty() or not Recipe.store(r, MyPet.path, not direct): # one write, in one step: a full phone says so and loses nothing
		_box.add_child(_text("Your phone couldn’t save it. Free some space, then try again.", 18, UI.key("warn"))); return
	pet = r; _clear("done"); var s: Node = SaveFile.new(); s.path = DRAFT
	if not direct: s.clear()                        # if that fails it's still its own interview, and the next one starts over it
	s.free(); stage.walk = true; stage.shift = Stage.BESIDE; var v := VBoxContainer.new(); v.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 14); _box.add_child(v)
	v.add_child(_text(r.name if r.name != "" else "No name yet", 40, UI.ACCENT)); v.add_child(_text(_first(Recipe.listed(r.names.map(_low))) + ". One animal.", 20))
	if not Concept.on(): v.add_child(_text("First fight: %s." % Recipe.listed(Recipe.fighters(r).map(func(k: String) -> String: return Recipe.move(r, k).name)), 18, UI.DIM))
	v.add_child(_say("Day one. %s Keep rolling." % ("It already knows its name." if r.name != "" else "It hasn’t got a name. I give that a week."), 19))
	var go := UI.button("MEET THE BOAR" if Concept.on() else "GO", _leave, 88); go.name = "Go"; v.add_child(go); kept.emit(r)


static func _first(s: String) -> String: return s.left(1).to_upper() + s.substr(1)
