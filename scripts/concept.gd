extends Node3D
## THE CONCEPT TEST: a small public version with only the quiz, the animal it makes, the myth maker and the boar fight (Duff, Dec 31 2026).
## The same game underneath. It's switched on by the "concept" feature of an export, never in the real game's builds; a developer can try it with
##   godot --path . -- --concept
## This scene is its opening and its ending. The rest of the game asks `Concept.on()` where the two differ.

const UI = preload("res://scripts/ui.gd")
const Recipe = preload("res://scripts/pets/pet_recipe.gd")
const Stage = preload("res://scripts/pets/pet_stage.gd")
const MyPet = preload("res://scripts/pets/my_pet.gd")
const SaveFile = preload("res://scripts/save_game.gd")
const SettingsSheet = preload("res://scripts/settings_sheet.gd")
const SCENE := "res://scenes/concept.tscn"
const LOGO := preload("res://assets/art/logo.png")
const SAMPLE := {"v": 2, "names": ["fox", "snake", "owl"], "lead": "fox", "face": "fox"}      # who stands on the opening until there's one of your own
static var force := false                 # tests
static var ending := false                # the boar fight is over: show how it went
static var won := false

var stage: Stage
var _screen: Control
var _layer: CanvasLayer


static func on() -> bool:
	return force or OS.has_feature("concept") or "--concept" in OS.get_cmdline_user_args()


func _ready() -> void:
	stage = Stage.new()
	stage.shift = Stage.BESIDE
	stage.walk = true
	add_child(stage)
	_layer = CanvasLayer.new()
	add_child(_layer)
	get_node("/root/Audio").music("music_loop")
	get_node("/root/Settings").changed.connect(func(k: String): if k in ["text_size", "high_contrast"]: _build())
	get_viewport().size_changed.connect(_build, CONNECT_DEFERRED)            # a phone turned, or a browser bar that came or went
	var r := MyPet.recipe()
	stage.show_pet(r if not r.is_empty() else Recipe.clean(SAMPLE))
	_build()


func _process(_dt: float) -> void:
	if absf(stage.spin) < 0.004:           # it turns by itself, slowly, until a finger turns it
		stage.spin = 0.004


func _build() -> void:
	if _screen != null:
		_screen.queue_free()
	_screen = Control.new()
	_screen.name = "Screen"
	_screen.theme = UI.theme()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.gui_input.connect(func(e: InputEvent): if (e is InputEventMouseMotion and e.button_mask & 1) or e is InputEventScreenDrag: stage.turn(-e.relative.x))
	_layer.add_child(_screen)
	_layer.move_child(_screen, 0)                # under an open sheet: changing the text size in SETTINGS makes this page again, and the sheet stays
	var col := VBoxContainer.new()
	col.name = "Menu"
	var last: bool = ending and not MyPet.recipe().is_empty()
	col.anchor_left = 0.50
	col.anchor_right = 1.0
	col.anchor_bottom = 1.0
	col.offset_right = -28
	col.offset_top = 14
	col.offset_bottom = -14
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 12)
	if last:                               # more to read here, so it gets a page of its own to stand on, like the myth maker's
		var p := PanelContainer.new()
		p.anchor_left = 0.50
		p.anchor_right = 1.0
		p.anchor_bottom = 1.0
		p.offset_right = -20
		p.offset_top = 14
		p.offset_bottom = -14
		_screen.add_child(p)
		p.add_child(col)
		_the_end(col)
	else:
		_screen.add_child(col)
		_opening(col)
		_make_room(col)


## Big words need the room more than the picture does. What gives way, in order: the line about ten questions once you've answered them, the logo's
## height, then the big button's. The line that says it's a concept test never does.
func _make_room(col: VBoxContainer) -> void:
	col.modulate.a = 0.0
	await get_tree().process_frame               # words know how many lines they take once they know how wide they are
	if not is_instance_valid(col) or col.is_queued_for_deletion():
		return
	var over := func() -> float: return col.get_combined_minimum_size().y - ((col.get_parent() as Control).size.y - 28.0)
	if over.call() > 0.0 and not MyPet.recipe().is_empty():
		col.get_node("Line").hide()
		col.get_node("Gap").hide()
	for q: Array in [["Logo", 72.0], ["Start", float(UI.MIN_TOUCH)]]:
		var c: Control = col.get_node(q[0])
		if over.call() > 0.0:
			c.custom_minimum_size.y = maxf(q[1], c.custom_minimum_size.y - over.call())
	col.modulate.a = 1.0


func _words(t: String, size: int, c := Color(0, 0, 0, 0)) -> Label:
	var l := UI.label(t, size, c)
	l.add_theme_color_override("font_outline_color", UI.PAPER_INK)
	l.add_theme_constant_override("outline_size", 7)
	return l


func _opening(col: VBoxContainer) -> void:
	var name_ := TextureRect.new()
	name_.name = "Logo"
	name_.texture = LOGO
	name_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	name_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	name_.custom_minimum_size = Vector2(0, 176 if MyPet.recipe().is_empty() else 128)
	name_.tooltip_text = "Wildmade"
	col.add_child(name_)
	var line := _words("Ten questions. One animal that isn’t in any book.", 22)
	line.name = "Line"
	line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	line.add_theme_constant_override("line_spacing", 0)
	col.add_child(line)
	var gap := Control.new()                      # the big button's fox ears stand up into the words otherwise
	gap.name = "Gap"
	gap.custom_minimum_size.y = 2
	col.add_child(gap)
	var r := MyPet.recipe()
	if r.is_empty():
		var b: Button = UI.main(UI.button("FIND YOUR ANIMAL", quiz, 88))
		b.name = "Start"
		col.add_child(b)
		col.add_child(UI.button("SETTINGS", func(): SettingsSheet.open(_layer)))
	else:
		var Brawl: GDScript = load("res://scripts/brawl.gd")
		var b: Button = UI.main(UI.button("BACK TO THE BOAR" if not Brawl.saved_fight().is_empty() else "FIGHT THE BOAR", fight, 88))
		b.name = "Start"
		col.add_child(b)
		var g := UI.columns()
		col.add_child(g)
		g.add_child(UI.button("MYTH MAKER", change))
		g.add_child(UI.button("ANOTHER ANIMAL", another))
		g.add_child(UI.button("SETTINGS", func(): SettingsSheet.open(_layer)))
	col.add_child(_words("This is a concept test. A full game is on the way.", 20))


## The words are in a list, so the biggest ones can't push the buttons off the page. What matters comes first in it.
func _the_end(col: VBoxContainer) -> void:
	var r := MyPet.recipe()
	var a := Recipe.animals()
	var list := ScrollContainer.new()
	list.name = "Scroll"
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.scroll_deadzone = 12
	col.add_child(list)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	list.add_child(v)
	v.add_child(_words(r.name if r.name != "" else "Your animal", 38, UI.ACCENT))
	v.add_child(_words("It beat the boar." if won else "The boar won this one.", 21, UI.key("good") if won else UI.key("bad").lightened(0.35)))
	v.add_child(_words("That’s the whole test. It’s a concept, and a full game is on the way.", 19))
	v.add_child(_words("Part %s. All yours." % Recipe.listed(r.names.map(func(k: String) -> String: return (a[k].name as String).to_lower())), 21))
	v.add_child(_words("Did it come out wrong? Its code is %s" % Recipe.code(r), 15))
	var b: Button = UI.main(UI.button("MAKE ANOTHER ANIMAL", another, 84))
	b.name = "Another"
	col.add_child(b)
	var g := UI.columns()
	col.add_child(g)
	g.add_child(UI.button("FIGHT AGAIN", fight))
	g.add_child(UI.button("MYTH MAKER", change))


func _new_pet() -> GDScript:
	return load("res://scripts/new_pet.gd")


func quiz() -> void:
	ending = false
	var N := _new_pet()
	N.own = false
	N.after = "res://scenes/brawl.tscn"
	get_tree().change_scene_to_file("res://scenes/new_pet.tscn")


## The myth maker again, on the animal you have. BACK comes straight back here, and nothing changes until it's kept.
func change() -> void:
	_new_pet().straight = true
	quiz()


## A new interview. The animal you have stays yours until the new one is kept, so nothing is thrown away here and BACK loses nothing.
## One that was left half way goes on where it was.
func another() -> void:
	var s: Node = SaveFile.new()
	s.path = _new_pet().DRAFT
	var d: Dictionary = s.read()
	var log: Array = d.get("log") if d.get("log") is Array else []
	var made := Recipe.clean(d.get("pet"))
	var old: bool = log.is_empty() or log.size() >= _new_pet().Quiz.TOTAL and not made.is_empty() and Recipe.code(made) == Recipe.code(MyPet.recipe())      # its own interview
	var ok: bool = not old or d.is_empty() or s.write({"log": [], "pet": {}, "held": {}})
	s.free()
	if ok:
		quiz()
		return
	var box := UI.sheet(_layer, 560)
	box.add_child(UI.label("Your phone couldn’t save the start of a new one, so nothing has changed. Free some space, then try again.", 22, UI.key("warn")))
	box.add_child(UI.button("OK", func(): UI.close_sheet(box), 88))


func fight() -> void:
	ending = false
	get_node("/root/Loader").go("res://scenes/brawl.tscn", MyPet.first())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var sheets := get_tree().get_nodes_in_group("sheet")
		if sheets.size() > 0:
			sheets[-1].queue_free()
